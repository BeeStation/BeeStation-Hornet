import { useState } from 'react';
import {
  Box,
  Button,
  Icon,
  Input,
  NoticeBox,
  Section,
  Stack,
  Table,
  Tabs,
  Tooltip,
} from '../components';
import { VirtualList } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import { MaterialAccessBar } from './Fabrication/MaterialAccessBar';
import type { Material } from './Fabrication/Types';

type Machine = {
  name: string;
  on_hold: boolean;
  location: string;
};

type LogUser = {
  name: string;
  assignment: string;
  can_ban: boolean;
  banned: boolean;
};

type Log = {
  ref: string;
  raw_materials: string;
  machine_name: string;
  area_name: string;
  action: string;
  amount: number;
  time: string;
  noun: string;
  user_data: LogUser;
};

type Data = {
  materials: Material[];
  machines: Machine[];
  logs: Log[];
  ID_required: boolean;
  ID_toggle_cooldown: number;
  can_edit_access: boolean;
};

enum Tab {
  Connections,
  Logs,
}

const actionColors: Record<string, string> = {
  deposited: 'good',
  collected: 'good',
  ejected: 'bad',
  released: 'bad',
  built: 'average',
  printed: 'average',
  smelted: 'average',
  consume: 'average',
};

const hasReadableAssignment = (assignment: string) =>
  !!assignment && assignment !== 'ID unreadable' && assignment !== 'ID_READ_FAILURE';

export const OreSilo = () => {
  const { act, data } = useBackend<Data>();
  const [tab, setTab] = useState<Tab>(Tab.Logs);

  return (
    <Window title="Ore Silo" width={680} height={640}>
      <Window.Content className="OreSilo">
        <Stack vertical fill>
          <Stack.Item>
            <Tabs fluid>
              <Tabs.Tab
                icon="plug"
                selected={tab === Tab.Connections}
                onClick={() => setTab(Tab.Connections)}
              >
                Connections
              </Tabs.Tab>
              <Tabs.Tab
                icon="book-bookmark"
                selected={tab === Tab.Logs}
                onClick={() => setTab(Tab.Logs)}
              >
                Logs
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          <Stack.Item grow>
            {tab === Tab.Connections ? (
              <MachineList machines={data.machines} />
            ) : (
              <LogsList logs={data.logs} canEditAccess={data.can_edit_access} />
            )}
          </Stack.Item>
          <Stack.Item>
            <Section title="Stored Materials">
              <MaterialAccessBar
                availableMaterials={data.materials}
                onEjectRequested={(material, amount) =>
                  act('eject', { ref: material.ref, amount })
                }
              />
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const MachineList = (props: { machines: Machine[] }) => {
  const { machines } = props;
  const { act } = useBackend<Data>();
  if (!machines.length) {
    return <NoticeBox>No machines connected.</NoticeBox>;
  }

  return (
    <Section title="Connected Machines" fill scrollable>
      {machines.map((machine, index) => (
        <Box className="OreSilo__Machine" key={`${machine.name}-${index}`}>
          <Stack align="center">
            <Stack.Item grow>
              <Box bold>{machine.name}</Box>
              <Box color="label">{machine.location}</Box>
            </Stack.Item>
            <Stack.Item>
              <Tooltip content={machine.on_hold ? 'Resume material access' : 'Hold material access'}>
                <Button
                  icon={machine.on_hold ? 'circle-play' : 'circle-pause'}
                  color={machine.on_hold ? 'good' : 'average'}
                  onClick={() => act('hold', { id: index + 1 })}
                />
              </Tooltip>
            </Stack.Item>
            <Stack.Item>
              <Tooltip content="Disconnect this machine">
                <Button
                  icon="trash-can"
                  color="bad"
                  onClick={() => act('remove', { id: index + 1 })}
                />
              </Tooltip>
            </Stack.Item>
          </Stack>
        </Box>
      ))}
    </Section>
  );
};

const LogsList = (props: { logs: Log[]; canEditAccess: boolean }) => {
  const { act, data } = useBackend<Data>();
  const { logs, canEditAccess } = props;
  const toggleLockSeconds = Math.ceil(data.ID_toggle_cooldown / 10);
  const [query, setQuery] = useState('');
  const search = query.trim().toLowerCase();
  const filteredLogs = search
    ? logs.filter((log) =>
        [
          log.action,
          log.user_data.name,
          log.user_data.assignment,
          log.raw_materials,
          log.machine_name,
          log.area_name,
          log.noun,
        ]
          .join(' ')
          .toLowerCase()
          .includes(search),
      )
    : logs;

  return (
    <Stack vertical fill>
      <Stack.Item>
        <Section
          title="Action Logs"
          buttons={
            !!canEditAccess && (
              <Button
                icon="id-card"
                color={data.ID_required ? 'bad' : 'good'}
                disabled={toggleLockSeconds > 0}
                onClick={() => act('toggle_restrict')}
              >
                {toggleLockSeconds > 0
                  ? `Locked for ${toggleLockSeconds} second${toggleLockSeconds === 1 ? '' : 's'}`
                  : data.ID_required
                    ? 'Disable ID Requirement'
                    : 'Enable ID Requirement'}
              </Button>
            )
          }
        >
          <Stack>
            <Stack.Item grow>
              <Input
                fluid
                placeholder="Search names, locations, machines, or materials..."
                value={query}
                onChange={(_, value) => setQuery(value)}
              />
            </Stack.Item>
            <Stack.Item>
              <Button icon="close" onClick={() => setQuery('')} disabled={!query} />
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow>
        <Section fill scrollable={filteredLogs.length > 0}>
          {filteredLogs.length ? (
            <VirtualList>
              {filteredLogs.map((log) => (
                <LogEntry key={log.ref} log={log} />
              ))}
            </VirtualList>
          ) : (
            <NoticeBox textAlign="center">
              {search ? 'No logs match that search.' : 'No silo activity recorded yet.'}
            </NoticeBox>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

const LogEntry = (props: { log: Log }) => {
  const { log } = props;
  const { act } = useBackend<Data>();
  const [expanded, setExpanded] = useState(false);
  const color = actionColors[log.action.toLowerCase()] || 'label';
  const showSummaryAmount = !['deposited', 'ejected'].includes(
    log.action.toLowerCase(),
  );

  return (
    <Box className="OreSilo__Log">
      <Box className="OreSilo__LogSummary" onClick={() => setExpanded(!expanded)}>
        <Stack align="center">
          <Stack.Item>
            <Icon name={expanded ? 'chevron-down' : 'chevron-right'} />
          </Stack.Item>
          <Stack.Item>
            <Box
              className={`Button Button--color--${color}`}
              width="7em"
              textAlign="center"
            >
              {log.action.toUpperCase()}
            </Box>
          </Stack.Item>
          <Stack.Item grow>
            {showSummaryAmount && `${Math.abs(log.amount)} ${log.noun}`}
          </Stack.Item>
          <Stack.Item>
            <Box className="OreSilo__LogUser" color="label">
              <Icon name="user" />
              {hasReadableAssignment(log.user_data.assignment)
                ? `${log.user_data.name} (${log.user_data.assignment})`
                : log.user_data.name}
            </Box>
          </Stack.Item>
        </Stack>
      </Box>
      {expanded && (
        <Table>
          <Table.Row className="candystripe">
            <Table.Cell width="25%">Time</Table.Cell>
            <Table.Cell>{log.time}</Table.Cell>
          </Table.Row>
          <Table.Row className="candystripe">
            <Table.Cell>Machine</Table.Cell>
            <Table.Cell>{log.machine_name}</Table.Cell>
          </Table.Row>
          <Table.Row className="candystripe">
            <Table.Cell>Location</Table.Cell>
            <Table.Cell>{log.area_name}</Table.Cell>
          </Table.Row>
          <Table.Row className="candystripe">
            <Table.Cell>Materials</Table.Cell>
            <Table.Cell>{log.raw_materials}</Table.Cell>
          </Table.Row>
          <Table.Row className="candystripe">
            <Table.Cell>User</Table.Cell>
            <Table.Cell>
              <Stack align="center">
                <Stack.Item grow>
                  {hasReadableAssignment(log.user_data.assignment)
                    ? `${log.user_data.name} (${log.user_data.assignment})`
                    : log.user_data.name}
                </Stack.Item>
                {!!log.user_data.can_ban && (
                  <Stack.Item>
                    <Button
                      color={log.user_data.banned ? 'bad' : 'good'}
                      onClick={() => act('toggle_ban', { entry: log.ref })}
                    >
                      {log.user_data.banned ? 'Unban access' : 'Ban access'}
                    </Button>
                  </Stack.Item>
                )}
              </Stack>
            </Table.Cell>
          </Table.Row>
        </Table>
      )}
    </Box>
  );
};
