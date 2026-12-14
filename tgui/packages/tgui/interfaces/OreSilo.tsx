import { useState } from 'react';
import { DmIcon, VirtualList } from 'tgui-core/components';

import { capitalize } from '../../common/string';
import { useBackend } from '../backend';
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
import { useFuzzySearch } from '../fuzzysearch';
import { Window } from '../layouts';
import { MaterialAccessBar } from './Fabrication/MaterialAccessBar';
import type { Material } from './Fabrication/Types';

type Machine = {
  name: string;
  icon: string;
  icon_state: string;
  on_hold: boolean;
  location: string;
};

type LogUser = {
  name: string;
  assignment: string;
  automated?: boolean;
  can_be_banned: boolean;
  banned: boolean;
  ban_cooldown: number;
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
  station_silo: boolean;
  ID_required: boolean;
  ID_toggle_cooldown: number;
};

enum Tab {
  Machines,
  Logs,
}

const actionToColor: Record<string, string> = {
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
  !!assignment &&
  assignment !== 'ID unreadable' &&
  assignment !== 'ID_READ_FAILURE';

export const OreSilo = () => {
  const { act, data } = useBackend<Data>();
  const { machines = [], logs = [] } = data;
  const [currentTab, setCurrentTab] = useState<Tab>(Tab.Logs);

  return (
    <Window title="Ore Silo" width={620} height={600}>
      <Window.Content className="OreSilo">
        <Stack vertical fill>
          <Stack.Item>
            <Tabs fluid>
              <Tabs.Tab
                icon="plug"
                selected={currentTab === Tab.Machines}
                onClick={() => setCurrentTab(Tab.Machines)}
              >
                Connections
              </Tabs.Tab>
              <Tabs.Tab
                icon="book-bookmark"
                selected={currentTab === Tab.Logs}
                onClick={() => setCurrentTab(Tab.Logs)}
              >
                Logs
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          <Stack.Item grow>
            {currentTab === Tab.Machines ? (
              <MachineList
                machines={machines}
                onPause={(index) => act('hold', { id: index })}
                onRemove={(index) => act('remove', { id: index })}
              />
            ) : (
              <LogsList logs={logs} />
            )}
          </Stack.Item>
          <Stack.Item>
            <Section fill>
              <MaterialAccessBar
                availableMaterials={data.materials || []}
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

type MachineListProps = {
  machines: Machine[];
  onPause: (index: number) => void;
  onRemove: (index: number) => void;
};

const MachineList = (props: MachineListProps) => {
  const { machines, onPause, onRemove } = props;
  return machines.length > 0 ? (
    <Section fill scrollable>
      {machines.map((machine, index) => (
        <MachineDisplay
          key={`${machine.name}-${index}`}
          machine={machine}
          onPause={() => onPause(index + 1)}
          onRemove={() => onRemove(index + 1)}
        />
      ))}
    </Section>
  ) : (
    <NoticeBox>No machines connected!</NoticeBox>
  );
};

type MachineDisplayProps = {
  machine: Machine;
  onPause: () => void;
  onRemove: () => void;
};

const MachineDisplay = (props: MachineDisplayProps) => {
  const { machine, onPause, onRemove } = props;
  const locationStart = machine.name.indexOf('(');
  const rawMachineName =
    locationStart >= 0
      ? machine.name.substring(0, locationStart)
      : machine.name;
  const machineName = `${rawMachineName.trimEnd()} (${machine.location})`;

  return (
    <Box className="FabricatorRecipe">
      <Box
        className={
          machine.on_hold
            ? 'FabricatorRecipe__Title FabricatorRecipe__Title--disabled'
            : 'FabricatorRecipe__Title'
        }
      >
        <Box className="FabricatorRecipe__Icon">
          <DmIcon
            width="32px"
            height="32px"
            icon={machine.icon}
            icon_state={machine.icon_state}
          />
        </Box>
        <Box className="FabricatorRecipe__Label">{machineName}</Box>
      </Box>
      <Tooltip
        content={
          machine.on_hold
            ? `Resume ${machine.name} usage.`
            : `Put ${machine.name} on hold.`
        }
      >
        <Box
          className="FabricatorRecipe__Button FabricatorRecipe__Button--icon"
          onClick={onPause}
        >
          <Icon
            name={machine.on_hold ? 'circle-play' : 'circle-pause'}
            color={machine.on_hold ? 'good' : 'average'}
          />
        </Box>
      </Tooltip>
      <Tooltip content={`Disconnect ${machine.name}.`}>
        <Box
          className="FabricatorRecipe__Button FabricatorRecipe__Button--icon"
          onClick={onRemove}
        >
          <Icon name="trash-can" color="bad" />
        </Box>
      </Tooltip>
    </Box>
  );
};

type LogsListProps = {
  logs: Log[];
};

const LogsList = (props: LogsListProps) => {
  const { act, data } = useBackend<Data>();
  const { logs } = props;
  const toggleLockSeconds = Math.ceil(data.ID_toggle_cooldown / 10);
  const searchableLogs = logs.map((log, index) => ({
    id: index,
    log,
    searchString: [
      log.action,
      log.user_data.name,
      log.user_data.assignment,
      log.raw_materials,
      log.machine_name,
      log.area_name,
      log.noun,
    ]
      .join(' ')
      .toLowerCase(),
  }));
  const { query, setQuery, results } = useFuzzySearch({
    searchArray: searchableLogs,
    matchStrategy: 'smart',
    getSearchString: (item) => item.searchString,
  });
  const filteredLogs = query ? results.map((result) => result.log) : logs;

  return (
    <Stack vertical fill>
      <Stack.Item>
        <Section
          title="Action Logs"
          buttons={
            data.station_silo ? (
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
            ) : undefined
          }
        >
          <Stack>
            <Stack.Item grow>
              <Input
                fluid
                autoFocus
                placeholder="Search for names, locations and resources..."
                value={query}
                onChange={(_, value) => setQuery(value)}
              />
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="close"
                onClick={() => setQuery('')}
                disabled={!query}
              />
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>
      <Stack.Item grow>
        <Section fill scrollable={filteredLogs.length > 0}>
          {filteredLogs.length > 0 ? (
            <VirtualList>
              {filteredLogs.map((log) => (
                <LogEntry key={log.ref} log={log} />
              ))}
            </VirtualList>
          ) : (
            <NoticeBox textAlign="center">
              {query
                ? 'No logs seem to match your request.'
                : 'Nothing here...'}
            </NoticeBox>
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

type LogEntryProps = {
  log: Log;
};

const LogEntry = (props: LogEntryProps) => {
  const { log } = props;
  const { act } = useBackend<Data>();
  const [expanded, setExpanded] = useState(false);
  const banCooldownSeconds = Math.ceil((log.user_data.ban_cooldown || 0) / 10);
  const actionColor = actionToColor[log.action.toLowerCase()] || 'label';

  return (
    <Box className="OreSilo__Log">
      <Box onClick={() => setExpanded(!expanded)}>
        <Stack align="center" style={{ padding: '0.5em', cursor: 'pointer' }}>
          <Stack.Item>
            <Button
              disabled
              icon={expanded ? 'arrow-down' : 'arrow-right'}
              color="disabled"
            />
          </Stack.Item>
          <Stack.Item>
            <Button color={actionColor} width="8em" textAlign="center">
              {log.action.toUpperCase()}
            </Button>
          </Stack.Item>
          <Stack.Item>
            <Icon name="arrow-right" ml={1} mr={1} />
          </Stack.Item>
          <Stack.Item grow>{`${Math.abs(log.amount)} ${log.noun}`}</Stack.Item>
          <Stack.Item>
            {log.user_data.automated ? (
              log.user_data.name
            ) : (
              <Button icon="user" color="transparent">
                {hasReadableAssignment(log.user_data.assignment)
                  ? `${log.user_data.name} (${log.user_data.assignment})`
                  : log.user_data.name}
              </Button>
            )}
          </Stack.Item>
        </Stack>
      </Box>
      {expanded && (
        <Box mt={0.5}>
          <Table>
            <Table.Row className="candystripe" lineHeight="26px">
              <Table.Cell pl={1}>Time</Table.Cell>
              <Table.Cell>{log.time}</Table.Cell>
            </Table.Row>
            <Table.Row className="candystripe" lineHeight="26px">
              <Table.Cell pl={1}>Machine</Table.Cell>
              <Table.Cell>{capitalize(log.machine_name)}</Table.Cell>
            </Table.Row>
            <Table.Row className="candystripe" lineHeight="26px">
              <Table.Cell pl={1}>Location</Table.Cell>
              <Table.Cell>{log.area_name}</Table.Cell>
            </Table.Row>
            <Table.Row className="candystripe" lineHeight="26px">
              <Table.Cell pl={1}>Materials</Table.Cell>
              <Table.Cell color={log.amount > 0 ? 'good' : 'bad'}>
                {log.raw_materials}
              </Table.Cell>
            </Table.Row>
            <Table.Row className="candystripe" lineHeight="26px">
              <Table.Cell pl={1}>User</Table.Cell>
              <Table.Cell>
                <Stack align="center">
                  <Stack.Item grow>
                    {hasReadableAssignment(log.user_data.assignment)
                      ? `${log.user_data.name}, ${log.user_data.assignment}`
                      : log.user_data.name}
                  </Stack.Item>
                  {!!log.user_data.can_be_banned && (
                    <Stack.Item>
                      <Button
                        color={log.user_data.banned ? 'bad' : 'good'}
                        disabled={banCooldownSeconds > 0}
                        onClick={() => act('toggle_ban', { entry: log.ref })}
                      >
                        {banCooldownSeconds > 0
                          ? `Locked for ${banCooldownSeconds} second${banCooldownSeconds === 1 ? '' : 's'}`
                          : log.user_data.banned
                            ? 'Unban access'
                            : 'Ban access'}
                      </Button>
                    </Stack.Item>
                  )}
                </Stack>
              </Table.Cell>
            </Table.Row>
          </Table>
        </Box>
      )}
    </Box>
  );
};
