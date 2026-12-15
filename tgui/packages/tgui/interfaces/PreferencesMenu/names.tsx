import { binaryInsertWith } from 'common/collections';
import { sortBy } from 'es-toolkit';
import { Fragment, useRef, useState } from 'react';
import {
  Button,
  FitText,
  Icon,
  Input,
  LabeledList,
  Modal,
  Section,
  Stack,
  TrackOutsideClicks,
} from 'tgui-core/components';

import type { Name } from './data';
import { ServerPreferencesFetcher } from './ServerPreferencesFetcher';

type NameWithKey = {
  key: string;
  name: Name;
};

function binaryInsertName(
  collection: NameWithKey[],
  value: NameWithKey,
): NameWithKey[] {
  return binaryInsertWith(collection, value, ({ key }) => key);
}

function sortNameWithKeyEntries(array: [string, NameWithKey[]][]) {
  return sortBy(array, [([key]) => key]);
}

type MultiNameProps = {
  handleClose: () => void;
  handleRandomizeName: (nameType: string) => void;
  handleUpdateName: (nameType: string, value: string) => void;
  names: Record<string, string>;
};

export function MultiNameInput(props: MultiNameProps) {
  const { handleUpdateName, handleRandomizeName } = props;

  return (
    <ServerPreferencesFetcher
      render={(data) => {
        if (!data) {
          return null;
        }

        const namesIntoGroups: Record<string, NameWithKey[]> = {};

        for (const [key, name] of Object.entries(data.names.types)) {
          namesIntoGroups[name.group] = binaryInsertName(
            namesIntoGroups[name.group] || [],
            {
              key,
              name,
            },
          );
        }

        return (
          <Modal>
            <TrackOutsideClicks onOutsideClick={props.handleClose}>
              <Section
                buttons={
                  <Button color="red" onClick={props.handleClose}>
                    Close
                  </Button>
                }
                title="All Names"
              >
                <LabeledList>
                  {sortNameWithKeyEntries(Object.entries(namesIntoGroups)).map(
                    ([group, names], index, collection) => (
                      <Fragment key={group}>
                        {names.map(({ key, name }) => (
                          <LabeledList.Item key={key} label={name.explanation}>
                            <Stack fill>
                              <Stack.Item grow>
                                <Button.Input
                                  fluid
                                  currentValue={props.names[key]}
                                  onCommit={(_, value) =>
                                    handleUpdateName(key, value)
                                  }
                                >
                                  {props.names[key]}
                                </Button.Input>
                              </Stack.Item>
                              {!!name.can_randomize && (
                                <Stack.Item>
                                  <Button
                                    icon="dice"
                                    tooltip="Randomize"
                                    tooltipPosition="right"
                                    onClick={() => handleRandomizeName(key)}
                                  />
                                </Stack.Item>
                              )}
                            </Stack>
                          </LabeledList.Item>
                        ))}

                        {index !== collection.length - 1 && (
                          <LabeledList.Divider />
                        )}
                      </Fragment>
                    ),
                  )}
                </LabeledList>
              </Section>
            </TrackOutsideClicks>
          </Modal>
        );
      }}
    />
  );
}

type NameInputProps = {
  handleUpdateName: (name: string) => void;
  name: string;
  openMultiNameInput: () => void;
};

export function NameInput(props: NameInputProps) {
  const [lastNameBeforeEdit, setLastNameBeforeEdit] = useState<string | null>(
    null,
  );
  const editing = lastNameBeforeEdit === props.name;
  // tgui-core 2.x Input fires onChange on Enter and again on the blur that
  // Enter causes, before we re-render. Only commit once per edit.
  const committed = useRef(false);

  function updateName(value: string) {
    if (committed.current) {
      return;
    }
    committed.current = true;
    setLastNameBeforeEdit(null);
    props.handleUpdateName(value);
  }

  // Same look as Bee's original NameInput; only the logic above changed.
  return (
    <Button
      captureKeys={!editing}
      onClick={() => {
        committed.current = false;
        setLastNameBeforeEdit(props.name);
      }}
      width="100%"
      height="28px"
    >
      <Stack fill style={{ alignItems: 'center' }} align="center">
        <Stack.Item width="20px">
          <Icon
            style={{
              color: 'rgba(255, 255, 255, 0.5)',
              fontSize: '17px',
              marginTop: '5px',
              display: 'inline-block',
            }}
            name="edit"
          />
        </Stack.Item>

        <Stack.Item
          width="160px"
          position="relative"
          textAlign="center"
          style={{
            borderBottom: '2px dotted rgba(255, 255, 255, 0.8)',
          }}
        >
          {editing ? (
            <Input
              autoSelect
              fluid
              onChange={(_, value) => updateName(value)}
              onEscape={() => {
                setLastNameBeforeEdit(null);
              }}
              value={props.name}
            />
          ) : (
            <FitText maxFontSize={16} maxWidth={130}>
              {props.name}
            </FitText>
          )}
        </Stack.Item>

        {/* We only know other names when the server tells us */}
        <ServerPreferencesFetcher
          render={(data) =>
            data?.names ? (
              <Stack.Item>
                <Button
                  as="span"
                  tooltip="Alternate Names"
                  tooltipPosition="bottom"
                  style={{
                    background: 'rgba(0, 0, 0, 0.7)',
                    position: 'absolute',
                    right: '5px',
                    top: '50%',
                    transform: 'translateY(-50%)',
                    width: '20px',
                  }}
                  onClick={(event) => {
                    props.openMultiNameInput();

                    // We're a button inside a button.
                    // Did you know that's against the W3C standard? :)
                    event.cancelBubble = true;
                    event.stopPropagation();
                  }}
                >
                  <Icon
                    name="bars"
                    style={{
                      position: 'relative',
                      left: '2px',
                      minWidth: '0px',
                    }}
                  />
                </Button>
              </Stack.Item>
            ) : null
          }
        />
      </Stack>
    </Button>
  );
}
