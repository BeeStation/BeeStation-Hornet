import { isEscape, KEY } from 'common/keys';
import { range, sortBy } from 'es-toolkit';
import { Component } from 'react';
import { Tooltip } from 'tgui-core/components';

import { resolveAsset } from '../../assets';
import { useBackend } from '../../backend';
import {
  Box,
  Button,
  Dimmer,
  KeyListener,
  Stack,
  TrackOutsideClicks,
} from '../../components';
import { KeyEvent } from '../../events';
import { fetchRetry } from '../../http';
import { PreferencesMenuData } from './data';
import { TabbedMenu } from './TabbedMenu';

const CATEGORY_SCALES = {
  AI: '100%',
  CLIENT: '100%',
  COMMUNICATION: '100%',
  ROBOT: '100%',
};

type Keybinding = {
  name: string;
  description?: string;
  pref_key?: string;
  pref_value?: string;
};

type Keybindings = Record<string, Record<string, Keybinding>>;

type KeybindingsPageState = {
  keybindings?: Keybindings;
  lastKeyboardEvent?: KeyboardEvent;
  selectedKeybindings?: PreferencesMenuData['keybindings'];
  error: any;
  bindingConflict?: string;
  /**
   * The current hotkey that the user is rebinding.
   *
   * First element is the hotkey name, the second is the slot.
   */
  rebindingHotkey?: [string, number];
};

const isStandardKey = (event: KeyboardEvent): boolean => {
  return (
    event.key !== KEY.Alt &&
    event.key !== KEY.Control &&
    event.key !== KEY.Shift &&
    !isEscape(event.key)
  );
};

/**
 * Keys that JS wants to capitalize but BYOND does not.
 */
const NO_CAPS_KEYS = ['é', 'è', 'ç', 'à', 'ù'];

const KEY_CODE_TO_BYOND: Record<string, string> = {
  DEL: 'Delete',
  DOWN: 'South',
  END: 'Southwest',
  HOME: 'Northwest',
  INSERT: 'Insert',
  LEFT: 'West',
  PAGEDOWN: 'Southeast',
  PAGEUP: 'Northeast',
  RIGHT: 'East',
  SPACEBAR: 'Space',
  UP: 'North',
};

/**
 * So, as it turns out, KeyboardEvent seems to be broken with IE 11, the
 * DOM_KEY_LOCATION_X codes are all undefined. See this to see why it's 3:
 * https://developer.mozilla.org/en-US/docs/Web/API/KeyboardEvent/location
 */
const DOM_KEY_LOCATION_NUMPAD = 3;

const sortKeybindings = (array: [string, Keybinding][]) =>
  sortBy(array, [
    ([_, keybinding]) => {
      return keybinding.name;
    },
  ]);

const sortKeybindingsByCategory = (
  array: [string, Record<string, Keybinding>][],
) => sortBy(array, [([category, _]) => category]);

const formatKeyboardEvent = (event: KeyboardEvent): string => {
  let text = '';

  if (event.altKey) {
    text += 'Alt';
  }

  if (event.ctrlKey) {
    text += 'Ctrl';
  }

  if (event.shiftKey) {
    text += 'Shift';
  }

  if (event.location === DOM_KEY_LOCATION_NUMPAD) {
    text += 'Numpad';
  }

  if (isStandardKey(event)) {
    let key = event.key;
    if (!NO_CAPS_KEYS.includes(key)) {
      key = key.toUpperCase();
    }
    text += KEY_CODE_TO_BYOND[key] || key;
  }

  return text;
};

const moveToBottom = (entries: [string, unknown][], findCategory: string) => {
  entries.push(
    entries.splice(
      entries.findIndex(([category, _]) => {
        return category === findCategory;
      }),
      1,
    )[0],
  );
};

class KeybindingButton extends Component<{
  currentHotkey?: string;
  onClick?: () => void;
  typingHotkey?: string;
}> {
  shouldComponentUpdate(nextProps) {
    return (
      this.props.typingHotkey !== nextProps.typingHotkey ||
      this.props.currentHotkey !== nextProps.currentHotkey
    );
  }

  render() {
    const { currentHotkey, onClick, typingHotkey } = this.props;

    const child = (
      <Button
        fluid
        textAlign="center"
        captureKeys={typingHotkey === undefined}
        onClick={(event) => {
          event.stopPropagation();
          onClick?.();
        }}
        selected={typingHotkey !== undefined}
      >
        {typingHotkey || currentHotkey || 'Unbound'}
      </Button>
    );

    if (typingHotkey && onClick) {
      return (
        // onClick will cancel it
        <TrackOutsideClicks onOutsideClick={onClick} removeOnOutsideClick>
          {child}
        </TrackOutsideClicks>
      );
    } else {
      return child;
    }
  }
}

const KeybindingName = (props: { keybinding: Keybinding }) => {
  const { keybinding } = props;

  return keybinding.description ? (
    <Tooltip content={keybinding.description} position="bottom">
      <Box
        as="span"
        style={{
          borderBottom: '2px dotted rgba(255, 255, 255, 0.8)',
        }}
      >
        {keybinding.name}
      </Box>
    </Tooltip>
  ) : (
    <span>{keybinding.name}</span>
  );
};

const ResetToDefaultButton = (props: { keybindingId: string }) => {
  const { act } = useBackend<PreferencesMenuData>();

  return (
    <Button
      fluid
      textAlign="center"
      onClick={() => {
        act('reset_keybinds_to_defaults', {
          keybind_name: props.keybindingId,
        });
      }}
    >
      Reset to Defaults
    </Button>
  );
};

export class KeybindingsPage extends Component<{}, KeybindingsPageState> {
  cancelNextKeyUp?: number;
  keybindingOnClicks: Record<string, (() => void)[]> = {};
  lastKeybinds?: PreferencesMenuData['keybindings'];
  state: KeybindingsPageState = {
    lastKeyboardEvent: undefined,
    keybindings: undefined,
    selectedKeybindings: undefined,
    rebindingHotkey: undefined,
    error: false,
  };

  constructor(props) {
    super(props);

    this.handleKeyDown = this.handleKeyDown.bind(this);
    this.handleKeyUp = this.handleKeyUp.bind(this);
  }

  componentDidMount() {
    this.populateSelectedKeybindings();
    this.populateKeybindings();
  }

  componentDidUpdate() {
    const { data } = useBackend<PreferencesMenuData>();

    // keybindings is static data, so it'll pass `===` checks.
    // This'll change when resetting to defaults.
    if (data.keybindings !== this.lastKeybinds) {
      this.populateSelectedKeybindings();
    }
  }

  setRebindingHotkey(value?: string) {
    const { act } = useBackend<PreferencesMenuData>();

    this.setState((state) => {
      let selectedKeybindings = state.selectedKeybindings;
      if (!selectedKeybindings) {
        return state;
      }

      if (!state.rebindingHotkey) {
        return state;
      }

      selectedKeybindings = { ...selectedKeybindings };

      const [keybindName, slot] = state.rebindingHotkey;

      const brandishBindings = state.keybindings?.['Brandish movement keys'];
      if (value && brandishBindings?.[keybindName]) {
        const other = Object.keys(brandishBindings).find(
          (name) =>
            name !== keybindName && selectedKeybindings[name]?.includes(value),
        );
        if (other) {
          return {
            ...state,
            lastKeyboardEvent: undefined,
            rebindingHotkey: undefined,
            bindingConflict: `${value} is already assigned to ${brandishBindings[other].name}. Choose another key for this Brandish action.`,
          };
        }
      }

      if (selectedKeybindings[keybindName]) {
        if (value) {
          selectedKeybindings[keybindName][
            Math.min(selectedKeybindings[keybindName].length, slot)
          ] = value;
        } else {
          selectedKeybindings[keybindName].splice(slot, 1);
        }
      } else if (!value) {
        return state;
      } else {
        selectedKeybindings[keybindName] = [value];
      }

      act('set_keybindings', {
        keybind_name: keybindName,
        hotkeys: selectedKeybindings[keybindName],
      });

      return {
        lastKeyboardEvent: undefined,
        rebindingHotkey: undefined,
        error: false,
        bindingConflict: undefined,
        selectedKeybindings,
      };
    });
  }

  handleKeyDown(keyEvent: KeyEvent) {
    const event = keyEvent.event;
    const rebindingHotkey = this.state?.rebindingHotkey;

    if (!rebindingHotkey) {
      return;
    }

    event.preventDefault();

    this.cancelNextKeyUp = keyEvent.code;

    if (isStandardKey(event)) {
      this.setRebindingHotkey(formatKeyboardEvent(event));
      return;
    } else if (isEscape(event.key)) {
      this.setRebindingHotkey(undefined);
      return;
    }

    this.setState({
      lastKeyboardEvent: event,
    });
  }

  handleKeyUp(keyEvent: KeyEvent) {
    if (this.cancelNextKeyUp === keyEvent.code) {
      this.cancelNextKeyUp = undefined;
      keyEvent.event.preventDefault();
    }

    if (this.state === null) {
      return;
    }

    const { lastKeyboardEvent, rebindingHotkey } = this.state;

    if (rebindingHotkey && lastKeyboardEvent) {
      this.setRebindingHotkey(formatKeyboardEvent(lastKeyboardEvent));
    }
  }

  getKeybindingOnClick(keybindingId: string, slot: number): () => void {
    if (!this.keybindingOnClicks[keybindingId]) {
      this.keybindingOnClicks[keybindingId] = [];
    }

    if (!this.keybindingOnClicks[keybindingId][slot]) {
      this.keybindingOnClicks[keybindingId][slot] = () => {
        if (this.state?.rebindingHotkey === undefined) {
          this.setState({
            lastKeyboardEvent: undefined,
            rebindingHotkey: [keybindingId, slot],
          });
        } else {
          this.setState({
            lastKeyboardEvent: undefined,
            rebindingHotkey: undefined,
          });
        }
      };
    }

    return this.keybindingOnClicks[keybindingId][slot];
  }

  getTypingHotkey(keybindingId: string, slot: number): string | undefined {
    if (!this.state) {
      return;
    }
    const { lastKeyboardEvent, rebindingHotkey } = this.state;

    if (!rebindingHotkey) {
      return undefined;
    }

    if (rebindingHotkey[0] !== keybindingId || rebindingHotkey[1] !== slot) {
      return undefined;
    }

    if (lastKeyboardEvent === undefined) {
      return '...';
    }

    return formatKeyboardEvent(lastKeyboardEvent);
  }

  async populateKeybindings() {
    const keybindingsResponse = await fetchRetry(
      resolveAsset('keybindings.json'),
    )
      .then((response) => response.json())
      .catch((err) => {
        this.setState({
          error: err,
        });
      });
    const keybindingsData: Keybindings = await keybindingsResponse;

    this.setState({
      keybindings: keybindingsData,
    });
  }

  populateSelectedKeybindings() {
    const { data } = useBackend<PreferencesMenuData>();

    this.lastKeybinds = data.keybindings;

    this.setState({
      bindingConflict: undefined,
      selectedKeybindings: Object.fromEntries(
        Object.entries(data.keybindings).map(([keybind, hotkeys]) => {
          return [keybind, hotkeys.filter((value) => value !== 'Unbound')];
        }),
      ),
    });
  }

  render() {
    if (this.state && this.state.error !== false) {
      return (
        <Dimmer
          textColor="red"
          fontSize="30px"
          textAlign="center"
          style={{
            backgroundColor: 'rgba(0, 0, 0, 0.75)',
            fontWeight: 'bold',
          }}
        >
          Error: Unable to fetch keybinding data.
          <br />
          Contact a maintainer or create an issue report by pressing Report
          Issue in the top right of the game window.
          <br />
          Reconnecting will also likely fix this issue.
          <br />
          <Box
            textAlign="left"
            fontSize="12px"
            textColor="white"
            style={{ whiteSpace: 'pre-wrap' }}
          >
            Error Details:{'\n'}
            {typeof this.state.error === 'object' &&
            Object.keys(this.state.error).includes('stack')
              ? this.state.error.stack
              : this.state.error.toString()}
          </Box>
        </Dimmer>
      );
    }
    const { act } = useBackend();
    const { data } = useBackend<PreferencesMenuData>();
    const keybindings = this.state?.keybindings;

    if (!keybindings) {
      return <Box>Loading keybindings...</Box>;
    }

    // Legacy movement actions could already share keys before migration.
    // Keep those saved choices visible and flag conflicts within this group.
    const usedBrandishKeys = new Set<string>();
    const duplicateBrandishKeys = new Set<string>();
    for (const name of Object.keys(
      keybindings['Brandish movement keys'] || {},
    )) {
      for (const key of this.state.selectedKeybindings?.[name] || []) {
        if (usedBrandishKeys.has(key)) {
          duplicateBrandishKeys.add(key);
        }
        usedBrandishKeys.add(key);
      }
    }

    const keybindingEntries = sortKeybindingsByCategory(
      Object.entries(keybindings),
    );

    moveToBottom(keybindingEntries, 'EMOTE');
    moveToBottom(keybindingEntries, 'ADMIN');

    return (
      <>
        <KeyListener
          onKeyDown={this.handleKeyDown}
          onKeyUp={this.handleKeyUp}
        />

        <Stack vertical fill>
          {duplicateBrandishKeys.size > 0 && (
            <Stack.Item>
              <Box color="bad">
                Brandish keys assigned more than once:{' '}
                {Array.from(duplicateBrandishKeys).join(', ')}. Choose unique
                keys within this group.
              </Box>
            </Stack.Item>
          )}
          {this.state.bindingConflict && (
            <Stack.Item>
              <Box color="bad">{this.state.bindingConflict}</Box>
            </Stack.Item>
          )}
          <Stack.Item grow>
            <TabbedMenu
              categoryScales={CATEGORY_SCALES}
              categoryEntries={keybindingEntries.map(
                ([category, keybindings]) => {
                  return [
                    category,
                    <Stack key={category} vertical fill>
                      {sortKeybindings(Object.entries(keybindings))
                        .filter(([keybindingId, keybinding]) => {
                          return (
                            !keybinding.pref_key ||
                            data.character_preferences.game_preferences[
                              keybinding.pref_key
                            ] === keybinding.pref_value
                          );
                        })
                        .map(([keybindingId, keybinding]) => {
                          const keys =
                            this.state.selectedKeybindings![keybindingId] || [];

                          const name = (
                            <Stack.Item basis="25%">
                              <KeybindingName keybinding={keybinding} />
                            </Stack.Item>
                          );

                          return (
                            <Stack.Item key={keybindingId}>
                              <Stack fill>
                                {name}

                                {range(0, 3).map((key) => (
                                  <Stack.Item key={key} grow basis="10%">
                                    <KeybindingButton
                                      currentHotkey={keys[key]}
                                      typingHotkey={this.getTypingHotkey(
                                        keybindingId,
                                        key,
                                      )}
                                      onClick={this.getKeybindingOnClick(
                                        keybindingId,
                                        key,
                                      )}
                                    />
                                  </Stack.Item>
                                ))}

                                <Stack.Item shrink>
                                  <ResetToDefaultButton
                                    keybindingId={keybindingId}
                                  />
                                </Stack.Item>
                              </Stack>
                            </Stack.Item>
                          );
                        })}
                    </Stack>,
                  ];
                },
              )}
            />
          </Stack.Item>

          <Stack.Item align="center">
            <Button.Confirm
              content="Reset all keybindings"
              onClick={() => act('reset_all_keybinds')}
            />
          </Stack.Item>
        </Stack>
      </>
    );
  }
}
