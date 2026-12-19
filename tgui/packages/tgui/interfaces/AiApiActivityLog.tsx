import { useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Button,
  Icon,
  Input,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';
import { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Entry = {
  id: number;
  time: string;
  source: string;
  kind: string;
  text: string;
};

type AgentCost = {
  name: string;
  cost: number;
  requests: number;
  input_tokens: number;
  output_tokens: number;
};

type ActiveItem = {
  kind: string;
  label: string;
  detail: string;
  ends_in: number | null;
};

type AgentActivity = { agent: string; items: ActiveItem[] };

type Data = {
  agent_costs: AgentCost[];
  total_cost: number;
  activity: AgentActivity[];
  kinds: string[];
  entries: Entry[];
  older: Entry[];
  has_older: BooleanLike;
  sources: string[];
};

/** A tool call with the result that followed it, if any. */
type Row = { entry: Entry; result?: Entry };

const PALETTE = [
  '#e0a458',
  '#6ab0f3',
  '#8bd17c',
  '#d98bd9',
  '#f27d72',
  '#5fd1c9',
  '#c9b458',
  '#a58bf0',
];
const GREY = '#8a8f98';
const ERROR_RED = '#ff6b6b';
const NEAR_BOTTOM_PX = 40;
const SECONDS_PER_MINUTE = 60;
const PERCENT = 100;
const SIDEBAR_WIDTH = '300px';

/** Icon for each kind of background item. */
const ITEM_ICONS: Record<string, string> = {
  work: 'cogs',
  job: 'tasks',
  reminder: 'bell',
  task: 'robot',
  watch: 'eye',
  trap: 'bolt',
  mission: 'crosshairs',
};

const formatDollars = (amount: number): string =>
  `$${amount < 1 ? amount.toFixed(4) : amount.toFixed(2)}`;

const formatSeconds = (seconds: number): string =>
  `${Math.floor(seconds / SECONDS_PER_MINUTE)}:${String(
    seconds % SECONDS_PER_MINUTE,
  ).padStart(2, '0')}`;

const KIND_TOOL_CALL = 'tool call';
const KIND_TOOL_RESULT = 'tool result';
const KIND_THINKING = 'thinking';
const KIND_EVENT = 'event';
const KIND_USAGE = 'usage';
const KIND_ERROR = 'error';
const KIND_COMPACTION = 'compaction';
const KIND_ISSUE = 'issue';
const SPEECH_KINDS = ['say', 'model text'];
const DEFAULT_HIDDEN_KINDS = [KIND_USAGE];

const toggled = (list: string[], item: string): string[] =>
  list.includes(item) ? list.filter((x) => x !== item) : [...list, item];

/** Merges entries by id, keeping them in id order. React renders them as text only. */
const mergeEntries = (current: Entry[], incoming: Entry[]): Entry[] => {
  if (!incoming.length) {
    return current;
  }
  const known = new Set(current.map((entry) => entry.id));
  const fresh = incoming.filter((entry) => !known.has(entry.id));
  if (!fresh.length) {
    return current;
  }
  return [...current, ...fresh].sort((a, b) => a.id - b.id);
};

/** Pairs each tool result with the latest unanswered call from the same source. */
const buildRows = (entries: Entry[]): Row[] => {
  const rows: Row[] = [];
  const open = new Map<string, Row>();
  for (const entry of entries) {
    if (entry.kind === KIND_TOOL_CALL) {
      const row: Row = { entry };
      open.set(entry.source, row);
      rows.push(row);
    } else if (entry.kind === KIND_TOOL_RESULT && open.has(entry.source)) {
      open.get(entry.source)!.result = entry;
      open.delete(entry.source);
    } else {
      rows.push({ entry });
    }
  }
  return rows;
};

const CostBars = (props: {
  costs: AgentCost[];
  total: number;
  colorOf: (source: string) => string;
}) => {
  const { costs, total, colorOf } = props;
  return (
    <Section title="Cost by agent">
      {costs.map((agent) => {
        const share = total > 0 ? agent.cost / total : 0;
        return (
          <Box key={agent.name} mb={1}>
            <ProgressBar value={share} color={colorOf(agent.name)}>
              {formatDollars(agent.cost)} · {Math.round(share * PERCENT)}%
            </ProgressBar>
            <Box fontSize="0.85em" color="label">
              {agent.name} · {agent.requests} requests · {agent.input_tokens} in
              / {agent.output_tokens} out
            </Box>
          </Box>
        );
      })}
      <Box bold>Total {formatDollars(total)}</Box>
    </Section>
  );
};

const ActivityPanel = (props: {
  activity: AgentActivity[];
  colorOf: (source: string) => string;
}) => (
  <Section title="Active now">
    {props.activity.length === 0 && <Box color="label">Nothing running.</Box>}
    {props.activity.map((group) => (
      <Box key={group.agent} mb={1}>
        <Box
          bold
          pl={1}
          style={{ borderLeft: `4px solid ${props.colorOf(group.agent)}` }}
        >
          {group.agent}
        </Box>
        {group.items.map((item, index) => (
          <Box key={index} ml={1} mt={0.5}>
            <Icon name={ITEM_ICONS[item.kind] ?? 'circle'} mr={1} />
            {item.label}
            {item.ends_in !== null && (
              <Box as="span" ml={1} color="label">
                {formatSeconds(item.ends_in)}
              </Box>
            )}
            {item.detail && (
              <Box fontSize="0.85em" color="label" ml={2}>
                {item.detail}
              </Box>
            )}
          </Box>
        ))}
      </Box>
    ))}
  </Section>
);

const Chip = (props: {
  color?: string;
  active: boolean;
  onClick: () => void;
  children: React.ReactNode;
}) => (
  <Button
    compact
    selected={props.active}
    color={props.active ? undefined : 'transparent'}
    style={{ borderLeft: `4px solid ${props.color ?? GREY}` }}
    onClick={props.onClick}
  >
    {props.children}
  </Button>
);

const Thinking = (props: { entry: Entry }) => {
  const [open, setOpen] = useState(false);
  const { text } = props.entry;
  return (
    <Box italic color="label" style={{ opacity: 0.7 }}>
      <Button compact color="transparent" onClick={() => setOpen(!open)}>
        {open ? '▾' : '▸'} thinking
      </Button>
      {open ? (
        <Box style={{ whiteSpace: 'pre-wrap' }}>{text}</Box>
      ) : (
        <Box as="span" ml={1}>
          {text.length > 80 ? `${text.slice(0, 80)}…` : text}
        </Box>
      )}
    </Box>
  );
};

const ToolRow = (props: { row: Row }) => {
  const { entry, result } = props.row;
  // Results are logged as "tool_name ok: ..." or "tool_name ERROR: ...".
  const resultIsError = !!result && / ERROR: /.test(result.text);
  return (
    <Box>
      <Box
        style={{ fontFamily: 'monospace', wordBreak: 'break-word' }}
        color="label"
      >
        ▸ {entry.text}
      </Box>
      {result && (
        <Box
          ml={2}
          pl={1}
          style={{
            fontFamily: 'monospace',
            whiteSpace: 'pre-wrap',
            wordBreak: 'break-word',
            borderLeft: '2px solid #444',
            color: resultIsError ? ERROR_RED : '#b8bec8',
          }}
        >
          {result.text}
        </Box>
      )}
    </Box>
  );
};

const EntryBody = (props: { row: Row }) => {
  const { entry } = props.row;
  if (entry.kind === KIND_TOOL_CALL) {
    return <ToolRow row={props.row} />;
  }
  if (entry.kind === KIND_TOOL_RESULT) {
    return (
      <Box
        style={{ fontFamily: 'monospace', whiteSpace: 'pre-wrap' }}
        color="label"
      >
        ◂ {entry.text}
      </Box>
    );
  }
  if (entry.kind === KIND_THINKING) {
    return <Thinking entry={entry} />;
  }
  if (SPEECH_KINDS.includes(entry.kind)) {
    return (
      <Box
        inline
        px={1}
        py={0.5}
        style={{
          background: 'rgba(255,255,255,0.07)',
          borderRadius: '8px',
          whiteSpace: 'pre-wrap',
          wordBreak: 'break-word',
        }}
      >
        {entry.text}
      </Box>
    );
  }
  if (entry.kind === KIND_EVENT) {
    return (
      <Box
        pl={1}
        color="label"
        style={{
          borderLeft: `3px solid ${GREY}`,
          whiteSpace: 'pre-wrap',
          wordBreak: 'break-word',
        }}
      >
        “{entry.text}”
      </Box>
    );
  }
  if (entry.kind === KIND_ISSUE) {
    return (
      <Box color="orange" bold style={{ whiteSpace: 'pre-wrap' }}>
        ⚑ Issue report: {entry.text}
      </Box>
    );
  }
  if (entry.kind === KIND_ERROR) {
    return (
      <Box color="bad" style={{ whiteSpace: 'pre-wrap' }}>
        {entry.text}
      </Box>
    );
  }
  return (
    <Box color="label" style={{ whiteSpace: 'pre-wrap' }}>
      [{entry.kind}] {entry.text}
    </Box>
  );
};

const MessageRow = (props: { row: Row; color: string }) => {
  const { entry } = props.row;
  if (entry.kind === KIND_COMPACTION) {
    return (
      <Box
        textAlign="center"
        color="label"
        my={1}
        style={{ borderTop: '1px dashed #555' }}
      >
        {entry.text || 'history compacted'}
      </Box>
    );
  }
  if (entry.kind === KIND_USAGE) {
    return (
      <Box textAlign="right" fontSize="0.85em" color="label">
        {entry.time} · {entry.source} · {entry.text}
      </Box>
    );
  }
  return (
    <Box pl={1} my={0.5} style={{ borderLeft: `4px solid ${props.color}` }}>
      <Box fontSize="0.85em">
        <Box as="span" bold style={{ color: props.color }}>
          {entry.source}
        </Box>
        <Box as="span" ml={1} color="label">
          {entry.time}
        </Box>
      </Box>
      <EntryBody row={props.row} />
    </Box>
  );
};

export const AiApiActivityLog = () => {
  const { act, data } = useBackend<Data>();
  const {
    kinds = [],
    entries = [],
    older = [],
    has_older,
    sources = [],
    agent_costs = [],
    total_cost = 0,
    activity = [],
  } = data;

  const [all, setAll] = useState<Entry[]>([]);
  const [hiddenSources, setHiddenSources] = useState<string[]>([]);
  const [hiddenKinds, setHiddenKinds] =
    useState<string[]>(DEFAULT_HIDDEN_KINDS);
  const [search, setSearch] = useState('');
  const [stick, setStick] = useState(true);
  const scroller = useRef<HTMLDivElement>(null);

  useEffect(() => {
    setAll((current) => mergeEntries(current, [...older, ...entries]));
  }, [entries, older]);

  const rows = useMemo(() => {
    const needle = search.trim().toLowerCase();
    return buildRows(all).filter(({ entry, result }) => {
      if (hiddenSources.includes(entry.source)) {
        return false;
      }
      if (hiddenKinds.includes(entry.kind)) {
        return false;
      }
      if (!needle) {
        return true;
      }
      return `${entry.source} ${entry.text} ${result?.text ?? ''}`
        .toLowerCase()
        .includes(needle);
    });
  }, [all, hiddenSources, hiddenKinds, search]);

  useEffect(() => {
    const el = scroller.current;
    if (stick && el) {
      el.scrollTop = el.scrollHeight;
    }
  }, [rows, stick]);

  const onScroll = () => {
    const el = scroller.current;
    if (el) {
      setStick(
        el.scrollHeight - el.scrollTop - el.clientHeight < NEAR_BOTTOM_PX,
      );
    }
  };

  const colorOf = (source: string) => {
    const index = Math.max(sources.indexOf(source), 0);
    return PALETTE[index % PALETTE.length];
  };

  return (
    <Window title="AI API Activity Log" width={1200} height={700}>
      <Window.Content>
        <Stack fill>
          <Stack.Item grow>
            <Stack vertical fill>
              <Stack.Item>
                <Stack wrap align="center">
                  <Stack.Item grow>
                    <Input
                      fluid
                      placeholder="Search..."
                      value={search}
                      onChange={(e, value) => setSearch(value)}
                    />
                  </Stack.Item>
                  {has_older ? (
                    <Stack.Item>
                      <Button icon="arrow-up" onClick={() => act('load_older')}>
                        Load older
                      </Button>
                    </Stack.Item>
                  ) : null}
                </Stack>
                <Box mt={0.5}>
                  {sources.map((source) => (
                    <Chip
                      key={source}
                      color={colorOf(source)}
                      active={!hiddenSources.includes(source)}
                      onClick={() =>
                        setHiddenSources(toggled(hiddenSources, source))
                      }
                    >
                      {source}
                    </Chip>
                  ))}
                </Box>
                <Box mt={0.5}>
                  {kinds.map((kind) => (
                    <Chip
                      key={kind}
                      active={!hiddenKinds.includes(kind)}
                      onClick={() => setHiddenKinds(toggled(hiddenKinds, kind))}
                    >
                      {kind}
                    </Chip>
                  ))}
                </Box>
              </Stack.Item>
              <Stack.Item grow position="relative">
                <div
                  ref={scroller}
                  onScroll={onScroll}
                  style={{
                    position: 'absolute',
                    inset: 0,
                    overflowY: 'auto',
                    padding: '4px 8px',
                    background: 'rgba(0,0,0,0.25)',
                  }}
                >
                  {rows.map((row) => (
                    <MessageRow
                      key={row.entry.id}
                      row={row}
                      color={colorOf(row.entry.source)}
                    />
                  ))}
                </div>
                {!stick && (
                  <Button
                    icon="arrow-down"
                    color="good"
                    style={{
                      position: 'absolute',
                      right: '16px',
                      bottom: '8px',
                    }}
                    onClick={() => setStick(true)}
                  >
                    Jump to latest
                  </Button>
                )}
              </Stack.Item>
            </Stack>
          </Stack.Item>
          <Stack.Item width={SIDEBAR_WIDTH}>
            <Box height="100%" style={{ overflowY: 'auto' }}>
              <ActivityPanel activity={activity} colorOf={colorOf} />
              <CostBars
                costs={agent_costs}
                total={total_cost}
                colorOf={colorOf}
              />
            </Box>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
