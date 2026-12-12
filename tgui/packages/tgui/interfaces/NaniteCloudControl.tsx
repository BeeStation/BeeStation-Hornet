import { useState } from 'react';
import {
  Box,
  Button,
  Collapsible,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import type { NaniteProgram } from './common/NaniteTypes';

type Data = {
  has_disk: BooleanLike;
  has_program: BooleanLike;
  disk: NaniteProgram;
  current_view: number;
  cloud_backup: BooleanLike;
  cloud_backups: number[];
  cloud_programs: NaniteProgram[];
  programs: { path: string; name: string; desc: string }[];
  program_categories: Record<string, { path: string; name: string; desc: string }[]>;
  has_backup: BooleanLike;
};

export function NaniteCloudControl(props) {
  return (
    <Window title="Nanite Cloud Backup Controller" width={1300} height={700}>
      <Window.Content>
        <Stack fill>
          <Stack.Item basis="33%" mr={1}>
            <ProgramLibrary />
          </Stack.Item>
          <Stack.Item basis="33%" mr={1}>
            <NaniteDiskBox />
          </Stack.Item>
          <Stack.Item basis="34%">
            <CloudStorage />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function ProgramLibrary(props) {
  const { act, data } = useBackend<Data>();
  const categories = Object.entries(data.program_categories || {});
  const [selectedCategory, setSelectedCategory] = useState(categories[0]?.[0]);
  const [detailed, setDetailed] = useState(true);
  const activeCategory = selectedCategory || categories[0]?.[0];
  const programs = (data.program_categories || {})[activeCategory] || [];
  return (
    <Section
      title="Programs"
      fill
      scrollable
      buttons={
        <>
          <Button
            icon={detailed ? 'list' : 'info'}
            onClick={() => setDetailed(!detailed)}
          >
            {detailed ? 'Compact' : 'Detailed'}
          </Button>
        </>
      }
    >
      {categories.length === 0 ? (
        <NoticeBox>No nanite programs are currently researched.</NoticeBox>
      ) : (
        <Stack fill>
          <Stack.Item width="110px" mr={1}>
            <Tabs vertical>
              {categories.map(([category]) => (
                <Tabs.Tab
                  key={category}
                  selected={category === activeCategory}
                  onClick={() => setSelectedCategory(category)}
                >
                  {category}
                </Tabs.Tab>
              ))}
            </Tabs>
          </Stack.Item>
          <Stack.Item grow basis={0}>
            {detailed ? (
            programs.map((program) => (
              <Section
                key={program.path}
                title={program.name}
                level={2}
                buttons={
                  <Button
                    icon="download"
                    onClick={() => act('download', { program_path: program.path })}
                  >
                    Download
                  </Button>
                }
              >
                {program.desc}
              </Section>
            ))
            ) : (
              <Stack vertical>
                {programs.map((program) => (
                  <Stack.Item key={program.path}>
                    <Stack align="center">
                      <Stack.Item grow basis={0}>
                        {program.name}
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          icon="download"
                          content="Download"
                          width="90px"
                          onClick={() =>
                            act('download', { program_path: program.path })
                          }
                        />
                      </Stack.Item>
                    </Stack>
                  </Stack.Item>
                ))}
              </Stack>
            )}
          </Stack.Item>
        </Stack>
      )}
    </Section>
  );
}

function NaniteDiskBox(props) {
  const { data, act } = useBackend<Data>();
  const { has_program, disk } = data;

  return (
    <Section
      title={has_program ? disk.name : 'Program'}
      fill
      scrollable
    >
      {!has_program ? (
        <NoticeBox>No Program Installed</NoticeBox>
      ) : (
        <>
          <Section
            title="Info"
            level={2}
            mb={1}
          >
            <ProgramInfoBox program={disk} editable />
          </Section>
          <ProgramEditor program={disk} />
        </>
      )}
    </Section>
  );
}

function ProgramEditor(props) {
  const { act } = useBackend<Data>();
  const { program } = props;
  const code = (label, key) => (
    <LabeledList.Item label={label}>
      <NumberInput
        value={program[key]}
        width="45px"
        step={1}
        stepPixelSize={3}
        minValue={0}
        maxValue={9999}
        onChange={(value) =>
          act('set_code', { target_code: key.replace('_code', ''), code: value })
        }
      />
    </LabeledList.Item>
  );
  const delay = (label, key) => (
    <LabeledList.Item label={label}>
      <NumberInput
        value={program[key]}
        width="45px"
        step={1}
        stepPixelSize={3}
        minValue={0}
        maxValue={3600}
        onChange={(value) =>
          act('set_delay', { target_delay: key.replace('timer_', ''), delay: value })
        }
      />
    </LabeledList.Item>
  );
  return (
    <>
      <Stack>
          <Stack.Item
            grow
            basis={0}
            style={{ marginRight: '6px' }}
          >
            <Section title="Codes">
              <LabeledList>
                {code('Activation', 'activation_code')}
                {code('Deactivation', 'deactivation_code')}
                {code('Kill', 'kill_code')}
                {!!program.can_trigger && code('Trigger', 'trigger_code')}
              </LabeledList>
            </Section>
          </Stack.Item>
          <Stack.Item grow basis={0}>
            <Section title="Delays">
              <LabeledList>
                {delay('Restart Timer', 'timer_restart')}
                {delay('Shutdown Timer', 'timer_shutdown')}
                {!!program.can_trigger && (
                  <>
                    {delay('Trigger Repeat Timer', 'timer_trigger')}
                    {delay('Trigger Delay', 'timer_trigger_delay')}
                  </>
                )}
              </LabeledList>
            </Section>
          </Stack.Item>
      </Stack>
      {!!program.has_extra_settings && (
        <ProgramExtraInfo extra_settings={program.extra_settings} editable />
      )}
    </>
  );
}

function CloudStorage(props) {
  const { data, act } = useBackend<Data>();
  const { current_view, has_program } = data;

  const [newBackupId, setNewBackupId] = useState(0);

  return current_view === 0 ? (
    <Section
      title="Cloud Storage"
      fill
      scrollable
      buttons={
        <>
          {'New Backup: '}
          <NumberInput
            value={newBackupId}
            minValue={1}
            maxValue={100}
            step={1}
            stepPixelSize={4}
            width="39px"
            onChange={(value) => setNewBackupId(value)}
          />
          <Button
            icon="plus"
            onClick={() => act('create_backup', { value: newBackupId })}
          />
        </>
      }
    >
      <NaniteCloudBackupList />
    </Section>
  ) : (
    <Section
      title={`Cloud Storage: Backup #${current_view}`}
      fill
      scrollable
      buttons={
        <>
          <Button
            icon="upload"
            color="good"
            disabled={!has_program}
            tooltip="Upload active program to cloud"
            onClick={() => act('upload_program')}
          >
            Upload
          </Button>
          <Button
            icon="arrow-left"
            onClick={() =>
              act('set_view', {
                view: 0,
              })
            }
          >
            Return
          </Button>
        </>
      }
    >
      <NaniteCloudBackupDetails />
    </Section>
  );
}

function NaniteCloudBackupList(props) {
  const { act, data } = useBackend<Data>();
  const { cloud_backups = [] } = data;

  return (
    <Stack vertical>
      {cloud_backups.map((backupNumber) => (
        <Stack.Item key={backupNumber}>
          <Stack>
            <Stack.Item grow>
              <Button fluid onClick={() => act('set_view', { view: backupNumber })}>
                {`Backup #${backupNumber}`}
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="save"
                tooltip="Save this cloud backup to disk"
                disabled={!data.has_disk}
                onClick={() => act('store_backup', { backup_id: backupNumber })}
              />
              <Button
                icon="download"
                color="bad"
                tooltip="Load the disk backup into this cloud"
                disabled={!data.has_disk || !data.has_backup}
                onClick={() => act('load_backup', { backup_id: backupNumber })}
              />
            </Stack.Item>
          </Stack>
        </Stack.Item>
      ))}
    </Stack>
  );
}

function NaniteCloudBackupDetails(props) {
  const { data } = useBackend<Data>();
  const { disk, cloud_backup, cloud_programs = [] } = data;

  if (!cloud_backup) {
    return <NoticeBox> ERROR: Backup not found</NoticeBox>;
  }

  return (
    <Stack vertical>
      {cloud_programs.map((program) => (
        <ProgramEntry key={program.id} program={program} disk={disk} />
      ))}
    </Stack>
  );
}

function ProgramEntry(props) {
  const { program, disk } = props;
  const { act } = useBackend();

  const [combineSelection, setCombineSelection] = useState(false);
  const [toCombine, setToCombine] = useState<number[]>([]);
  const [combineOp, setCombineOp] = useState('AND');

  const can_rule = disk?.can_rule || false;

  const rules = program.rules || [];
  return (
    <Stack.Item key={program.name} grow>
      <Collapsible
        title={program.name}
        buttons={
          <Button
            icon="minus-circle"
            color="bad"
            onClick={() =>
              act('remove_program', {
                program_id: program.id,
              })
            }
          />
        }
      >
        <>
          <ProgramInfoBox program={program} />
          <Stack>
              <Stack.Item
                grow
                basis={0}
                style={{ marginRight: '6px' }}
              >
                <ProgramCodes {...program} />
              </Stack.Item>
              <Stack.Item grow basis={0}>
                <ProgramDelays {...program} />
              </Stack.Item>
          </Stack>
          {!!program.has_extra_settings && (
            <ProgramExtraInfo extra_settings={program.extra_settings} />
          )}
          {(can_rule || program.has_rules) && (
            <Section
              p={1}
              title="Rules"
              buttons={
                !!can_rule && (
                  <Stack>
                    <Stack.Item>
                      <Button
                        icon="plus"
                        color="good"
                        onClick={() =>
                          act('add_rule', {
                            program_id: program.id,
                          })
                        }
                      >
                        Add Rule from Disk
                      </Button>
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        selected={combineSelection}
                        onClick={() => {
                          if (combineSelection) {
                            setCombineSelection(false);
                            if (toCombine.length <= 0) {
                              return;
                            }
                            act('combine_rules', {
                              program_id: program.id,
                              rule_ids: toCombine,
                              op: combineOp,
                            });
                          } else {
                            setCombineSelection(true);
                          }
                          setToCombine([]);
                        }}
                      >
                        Combine
                      </Button>
                    </Stack.Item>
                    <Stack.Item>
                      <Dropdown
                        width="75px"
                        disabled={!combineSelection}
                        selected={combineOp}
                        options={['AND', 'OR', 'NOR', 'NAND']}
                        onSelected={(value) => setCombineOp(value)}
                      />
                    </Stack.Item>
                  </Stack>
                )
              }
            >
              {program.has_rules ? (
                <Stack vertical>
                  {rules.map((rule) => (
                    <Stack.Item key={`${rule.id}-${rule.display}`}>
                      {combineSelection && !!rule.combinable && (
                        <Button.Checkbox
                          checked={toCombine.includes(rule.id)}
                          onClick={() => {
                            if (toCombine.includes(rule.id)) {
                              setToCombine(toCombine.filter((id) => id !== rule.id));
                            } else {
                              setToCombine([...toCombine, rule.id]);
                            }
                          }}
                        />
                      )}

                      <Button
                        icon="minus-circle"
                        color="bad"
                        onClick={() =>
                          act('remove_rule', {
                            program_id: program.id,
                            rule_id: rule.id,
                          })
                        }
                        >
                          {rule.display}
                        </Button>
                    </Stack.Item>
                  ))}
                </Stack>
              ) : (
                <Box color="bad">No Active Rules</Box>
              )}
            </Section>
          )}
        </>
      </Collapsible>
    </Stack.Item>
  );
}

function ProgramInfoBox(props) {
  const { program, editable = false } = props;

  const {
    desc,
    activated,
    use_rate,
    can_trigger,
    trigger_cost,
    trigger_cooldown,
  } = program;

  return (
    <Stack vertical p={1} mb={1}>
      <Stack.Item>
        <Stack>
          <Stack.Item>{desc}</Stack.Item>

          <Stack.Divider />

          <Stack.Item>
            <ProgramBasicInfo
              activated={activated}
              editable={editable}
              use_rate={use_rate}
              trigger_cost={trigger_cost}
              trigger_cooldown={trigger_cooldown}
              can_trigger={can_trigger}
            />
          </Stack.Item>
        </Stack>
      </Stack.Item>
    </Stack>
  );
}

function ProgramBasicInfo(props) {
  const { act } = useBackend<Data>();
  const {
    activated,
    use_rate,
    trigger_cost,
    trigger_cooldown,
    can_trigger,
    editable,
  } = props;

  return (
    <LabeledList>
      <LabeledList.Item label="Status">
        {editable ? (
          <Button
            selected={activated}
            color={activated ? 'good' : 'bad'}
            icon={activated ? 'power-off' : 'times'}
            width="80px"
            onClick={() => act('toggle_active')}
          >
            {activated ? 'Active' : 'Inactive'}
          </Button>
        ) : (
          <Box bold color={activated ? 'good' : 'bad'}>
            {activated ? 'Activated' : 'Deactivated'}
          </Box>
        )}
      </LabeledList.Item>
      <LabeledList.Item label="Use Rate">{use_rate}</LabeledList.Item>
      {!!can_trigger && (
        <>
          <LabeledList.Item label="Trigger Cost">
            {trigger_cost}
          </LabeledList.Item>
          <LabeledList.Item label="Trigger Cooldown">
            {trigger_cooldown}
          </LabeledList.Item>
        </>
      )}
    </LabeledList>
  );
}

function ProgramCodes(props) {
  const {
    activation_code,
    deactivation_code,
    kill_code,
    trigger_code,
    can_trigger,
  } = props;

  return (
    <Section title="Codes">
      <LabeledList>
        <LabeledList.Item label="Activation">
          {activation_code}
        </LabeledList.Item>
        <LabeledList.Item label="Deactivation">
          {deactivation_code}
        </LabeledList.Item>
        <LabeledList.Item label="Kill">{kill_code}</LabeledList.Item>
        {!!can_trigger && (
          <LabeledList.Item label="Trigger">{trigger_code}</LabeledList.Item>
        )}
      </LabeledList>
    </Section>
  );
}

function ProgramDelays(props) {
  const {
    timer_restart,
    timer_shutdown,
    timer_trigger,
    timer_trigger_delay,
    can_trigger,
  } = props;

  return (
    <Section title="Delays">
      <LabeledList>
        <LabeledList.Item label="Restart Timer">
          {timer_restart} s
        </LabeledList.Item>
        <LabeledList.Item label="Shutdown Timer">
          {timer_shutdown} s
        </LabeledList.Item>
        {!!can_trigger && (
          <>
            <LabeledList.Item label="Trigger Repeat Timer">
              {timer_trigger} s
            </LabeledList.Item>
            <LabeledList.Item label="Trigger Delay">
              {timer_trigger_delay} s
            </LabeledList.Item>
          </>
        )}
      </LabeledList>
    </Section>
  );
}

function ProgramExtraInfo(props) {
  const { act } = useBackend<Data>();
  const { extra_settings, editable = false, program_id } = props;

  const updateSetting = (name, value) =>
    act('set_extra_setting', {
      target_setting: name,
      value,
      ...(program_id ? { program_id } : {}),
    });

  return (
    <Section title="Extra Settings">
      <LabeledList>
        {extra_settings.map((setting) => {
          const naniteTypesDisplayMap = {
            number: (
              <>
                {setting.value}
                {setting.unit}
              </>
            ),
            text: setting.value,
            type: setting.value,
            boolean: setting.value ? setting.true_text : setting.false_text,
          };
          const control = !editable ? (
            naniteTypesDisplayMap[setting.type]
          ) : setting.type === 'type' ? (
            <Dropdown
              options={setting.types}
              selected={setting.value}
              onSelected={(value) =>
                updateSetting(setting.name, value)
              }
            />
          ) : setting.type === 'boolean' ? (
            <Button
              selected={setting.value}
              onClick={() =>
                updateSetting(setting.name, null)
              }
            >
              {setting.value ? setting.true_text : setting.false_text}
            </Button>
          ) : setting.type === 'number' ? (
            <NumberInput
              value={setting.value}
              step={1}
              stepPixelSize={3}
              minValue={setting.min}
              maxValue={setting.max}
              width="55px"
              onChange={(value) =>
                updateSetting(setting.name, value)
              }
            />
          ) : setting.type === 'text' ? (
            <Input
              value={setting.value}
              width="170px"
              onChange={(event, value) => updateSetting(setting.name, value)}
            />
          ) : (
            naniteTypesDisplayMap[setting.type]
          );
          return (
            <LabeledList.Item key={setting.name} label={setting.name}>
              {control}
            </LabeledList.Item>
          );
        })}
      </LabeledList>
    </Section>
  );
}
