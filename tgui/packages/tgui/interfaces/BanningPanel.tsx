import type { PropsWithChildren } from 'react';
import {
  Button,
  Collapsible,
  Dropdown,
  Flex,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { TextArea } from '../components';
import { Window } from '../layouts';

type Data = {
  key_enabled: BooleanLike;
  key: string | null;
  ip_enabled: BooleanLike;
  ip: string | null;
  cid_enabled: BooleanLike;
  cid: string | null;
  duration: number;
  can_supress: BooleanLike;
  applies_to_admins: BooleanLike;
  target_is_admin: BooleanLike;
  reason: string | null;
  force_cryo_after: BooleanLike;
  ban_type: 'Server' | 'Role';
  duration_type: 'Permanent' | 'Temporary';
  ban_duration: number;
  time_units: string;
  use_last_connection: BooleanLike;
  suppressed: BooleanLike;
  selected_roles: string[];
  selected_groups: string[];
  roles: Record<string, string[]>;
};

type Act = ReturnType<typeof useBackend<Data>>['act'];

export const BanningPanel = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    key_enabled,
    key,
    ip_enabled,
    ip,
    cid_enabled,
    cid,
    applies_to_admins,
    target_is_admin,
    ban_type,
    roles,
    selected_roles,
    selected_groups,
  } = data;

  // The anti-moderator death grinder
  const hasValidKey = key_enabled && key && key.trim() !== '';
  const hasValidIp = ip_enabled && ip && ip.trim() !== '';
  const hasValidCid = cid_enabled && cid && cid.trim() !== '';
  const canSubmit = hasValidKey || hasValidIp || hasValidCid;
  const blockedAdminBan = !!target_is_admin && !applies_to_admins;

  return (
    <Window theme="admin" title="Banning Panel" width={750} height={800}>
      <Window.Content>
        <Stack vertical fill>
          {blockedAdminBan && (
            <Stack.Item>
              <NoticeBox danger style={{ whiteSpace: 'normal' }}>
                This CKEY belongs to an ADMIN. You may not ban another admin
                unless you tick &quot;Applies to admins&quot;.
              </NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item>
            <PlayerInformation />
          </Stack.Item>
          <Stack.Item>
            <Section title="Ban Reason">
              <TextArea
                height="100px"
                fluid
                onBlur={(value) => act('update_reason', { reason: value })}
              />
            </Section>
          </Stack.Item>
          {ban_type === 'Role' && (
            <Stack.Item grow>
              <Section fill scrollable title="Roles">
                <Roles
                  selected_roles={selected_roles}
                  roles={roles}
                  selected_groups={selected_groups}
                  act={act}
                />
              </Section>
            </Stack.Item>
          )}
          <Stack.Item>
            <Button.Confirm
              content="Submit"
              onClick={() => act('submit_ban')}
              // Disabled if no key OR no IP OR no CID. Look at the checkbox too so some wiseguy doesn't fuck it up by inputting then unchecking either
              disabled={!canSubmit || blockedAdminBan}
              tooltip={
                blockedAdminBan
                  ? 'Tick "Applies to admins" to ban an admin'
                  : !canSubmit
                    ? 'CKEY/IP/CID is required'
                    : null
              }
              m={0.5}
              width={7}
              height={2}
              color="green"
              textAlign="center"
            />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const PlayerInformation = (props) => {
  const { act, data } = useBackend<Data>();
  const {
    key_enabled,
    key,
    ip_enabled,
    ip,
    cid_enabled,
    cid,
    applies_to_admins,
    can_supress,
    suppressed,
    duration_type,
    ban_duration,
    time_units,
    ban_type,
    force_cryo_after, // Rest in piss, forever miss
    use_last_connection,
  } = data;

  return (
    <Section title="Player Information">
      <Stack>
        <Stack.Item grow>
          <Stack vertical>
            <IdentifierRow
              label="Key"
              placeholder="CKEY"
              enabled={key_enabled}
              value={key}
              onToggle={() => act('toggle_key')}
              onCommit={(value) => act('update_key', { key: value })}
            />
            <IdentifierRow
              label="IP"
              placeholder="IP"
              enabled={ip_enabled}
              value={ip}
              onToggle={() => act('toggle_ip')}
              onCommit={(value) => act('update_ip', { ip: value })}
            />
            <IdentifierRow
              label="CID"
              placeholder="CID"
              enabled={cid_enabled}
              value={cid}
              onToggle={() => act('toggle_cid')}
              onCommit={(value) => act('update_cid', { cid: value })}
            />
            <Stack.Item>
              <Button.Checkbox
                checked={use_last_connection}
                onClick={() => act('toggle_use_last_connection')}
                fluid
              >
                Use IP and CID from last connection of key
              </Button.Checkbox>
            </Stack.Item>
          </Stack>
        </Stack.Item>
        <Stack.Item grow>
          <Stack vertical>
            <Stack.Item>
              <Stack>
                <Stack.Item>
                  <Button.Checkbox
                    checked={force_cryo_after}
                    onClick={() => act('toggle_cryo')}
                    fluid
                  >
                    Force Cryo After
                  </Button.Checkbox>
                </Stack.Item>
                <Stack.Item>
                  <Button.Checkbox
                    checked={applies_to_admins}
                    onClick={() => act('toggle_applies_to_admins')}
                  >
                    Applies to admins
                  </Button.Checkbox>
                </Stack.Item>
                {!!can_supress && (
                  <Stack.Item>
                    <Button.Checkbox
                      color="bad"
                      checked={suppressed}
                      onClick={() => act('toggle_suppressed')}
                    >
                      Enable suppression
                    </Button.Checkbox>
                  </Stack.Item>
                )}
              </Stack>
            </Stack.Item>
            <Stack.Item>
              <LabeledList>
                <LabeledList.Item label="Duration Type">
                  <Stack align="center">
                    <Stack.Item>
                      <Dropdown
                        width="8.5em"
                        selected={duration_type}
                        options={['Permanent', 'Temporary']}
                        onSelected={(selected) =>
                          act('set_duration_type', { type: selected })
                        }
                      />
                    </Stack.Item>
                    {duration_type === 'Temporary' && (
                      <>
                        <Stack.Item>
                          <NumberInput
                            value={ban_duration}
                            animated
                            minValue={1}
                            maxValue={60}
                            step={1}
                            onChange={(value) =>
                              act('update_duration', { duration: value })
                            }
                          />
                        </Stack.Item>
                        <Stack.Item>
                          <Dropdown
                            selected={
                              Object.keys(timeUnitsMapping).find(
                                (label) =>
                                  timeUnitsMapping[label] === time_units,
                              ) ?? time_units
                            }
                            options={Object.keys(timeUnitsMapping)}
                            onSelected={(selected) =>
                              act('set_time_units', {
                                units: timeUnitsMapping[selected],
                              })
                            }
                          />
                        </Stack.Item>
                      </>
                    )}
                  </Stack>
                </LabeledList.Item>
                <LabeledList.Item label="Ban Type" verticalAlign="middle">
                  <Dropdown
                    width="8.5em"
                    selected={ban_type}
                    options={['Server', 'Role']}
                    onSelected={(selected) =>
                      act('set_ban_type', { type: selected })
                    }
                  />
                </LabeledList.Item>
              </LabeledList>
            </Stack.Item>
          </Stack>
        </Stack.Item>
      </Stack>
    </Section>
  );
};

type IdentifierRowProps = {
  label: string;
  placeholder: string;
  enabled: BooleanLike;
  value: string | null;
  onToggle: () => void;
  onCommit: (value: string) => void;
};

const IdentifierRow = (props: IdentifierRowProps) => {
  const { label, placeholder, enabled, value, onToggle, onCommit } = props;

  return (
    <Stack.Item>
      <Stack align="center">
        <Stack.Item>
          <Button.Checkbox checked={enabled} onClick={onToggle} minWidth="55px">
            {label}
          </Button.Checkbox>
        </Stack.Item>
        <Stack.Item grow>
          {!!enabled && (
            <Input
              fluid
              placeholder={placeholder}
              value={value ?? ''}
              onBlur={onCommit}
            />
          )}
        </Stack.Item>
      </Stack>
    </Stack.Item>
  );
};

type RolesProps = {
  roles: Data['roles'];
  selected_roles: string[];
  selected_groups: string[];
  act: Act;
};

const Roles = (props: RolesProps) => {
  const { roles, selected_roles, selected_groups, act } = props;
  return (
    <Stack direction="column">
      <CheckboxCollapsible
        title="Abstract"
        onClick={() => act('toggle_group', { group: 'abstract' })}
        checked={selected_groups.includes('abstract')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['abstract']}
          act={act}
        />
      </CheckboxCollapsible>

      <CheckboxCollapsible
        title="Command Roles"
        onClick={() => act('toggle_group', { group: 'command' })}
        color="blue"
        checked={selected_groups.includes('command')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['command']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Security Roles"
        onClick={() => act('toggle_group', { group: 'security' })}
        color="red"
        checked={selected_groups.includes('security')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['security']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Engineering Roles"
        onClick={() => act('toggle_group', { group: 'engineering' })}
        color="orange"
        checked={selected_groups.includes('engineering')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['engineering']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Medical Roles"
        onClick={() => act('toggle_group', { group: 'medical' })}
        color="teal"
        checked={selected_groups.includes('medical')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['medical']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Science Roles"
        color="purple"
        onClick={() => act('toggle_group', { group: 'science' })}
        checked={selected_groups.includes('science')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['science']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Supply Roles"
        color="brown"
        onClick={() => act('toggle_group', { group: 'supply' })}
        checked={selected_groups.includes('supply')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['supply']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Silicon Roles"
        color="yellow"
        onClick={() => act('toggle_group', { group: 'silicon' })}
        checked={selected_groups.includes('silicon')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['silicon']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Antagonist Positions"
        onClick={() => act('toggle_role', { selected_role: 'All Antagonists' })}
        color="black"
        checked={selected_roles.includes('All Antagonists')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['antagonist_positions']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Forced Antagonist Positions"
        onClick={() =>
          act('toggle_role', { selected_role: 'Forced Antagonists' })
        }
        color="bad"
        checked={selected_roles.includes('Forced Antagonists')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['forced_antagonist_positions']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Ghost Roles"
        onClick={() =>
          act('toggle_role', { selected_role: 'Non-Antagonist Ghost Roles' })
        }
        color="grey"
        checked={selected_roles.includes('Non-Antagonist Ghost Roles')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['ghost_roles']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Civilian"
        onClick={() => act('toggle_group', { group: 'civilian' })}
        color="grey"
        checked={selected_groups.includes('civilian')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['civilian']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Gimmick"
        onClick={() => act('toggle_group', { group: 'gimmick' })}
        color="pink"
        checked={selected_groups.includes('gimmick')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['gimmick']}
          act={act}
        />
      </CheckboxCollapsible>
      <CheckboxCollapsible
        title="Other"
        onClick={() => act('toggle_group', { group: 'other' })}
        checked={selected_groups.includes('other')}
      >
        <RolesInCategory
          selected_roles={selected_roles}
          roles={roles['other']}
          act={act}
        />
      </CheckboxCollapsible>
    </Stack>
  );
};

type CheckboxCollapsibleProps = PropsWithChildren<{
  color?: string;
  title: string;
  onClick: () => void;
  checked: boolean;
}>;

const CheckboxCollapsible = (props: CheckboxCollapsibleProps) => {
  const { color, title, onClick, checked, children } = props;
  return (
    <Flex>
      <Button.Checkbox
        onClick={onClick}
        color={color}
        checked={checked}
        tooltip="Select all for this category"
        maxHeight="20px"
        verticalAlignContent="middle"
      />
      <Collapsible title={title} color={color} inline>
        {children}
      </Collapsible>
    </Flex>
  );
};
type RolesInCategoryProps = {
  roles: string[];
  selected_roles: string[];
  act: Act;
};

const RolesInCategory = (props: RolesInCategoryProps) => {
  const { roles, selected_roles, act } = props;
  return (
    <Stack wrap width="600px">
      {roles.map((role) => {
        return (
          <Button.Checkbox
            content={role}
            key={role}
            onClick={() => act('toggle_role', { selected_role: role })}
            checked={selected_roles.includes(role)}
          />
        );
      })}
    </Stack>
  );
};

const timeUnitsMapping: Record<string, string> = {
  Seconds: 'SECOND',
  Minutes: 'MINUTE',
  Hours: 'HOUR',
  Days: 'DAY',
  Weeks: 'WEEK',
  Months: 'MONTH',
  Years: 'YEAR',
};
