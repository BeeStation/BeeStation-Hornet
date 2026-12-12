import { RefObject } from 'react';

export type Modal = {
  events: Events;
  fields: Fields;
  setState: (state: {}) => void;
  state: State;
  timers: Timers;
};

type Events = {
  onArrowKeys: (direction: number, value: string) => void;
  onBackspaceDelete: () => void;
  onClick: () => void;
  onContextMenu: () => void;
  onEscape: () => void;
  onEnter: (event: KeyboardEvent, value: string) => void;
  onForce: () => void;
  onKeyDown: (event: KeyboardEvent) => void;
  onIncrementChannel: () => void;
  onDecrementChannel: () => void;
  onInput: (event: InputEvent, value: string) => void;
  onComponentMount: () => void;
  onComponentUpdate: () => void;
  onRadioPrefix: () => void;
  onReset: (channel?: number) => void;
  onSetSize: (size: number) => void;
  onViewHistory: () => void;
};

type Fields = {
  historyCounter: number;
  innerRef: RefObject<HTMLInputElement | null>;
  lightMode: boolean;
  showRadioPrefix: boolean;
  dpi: number;
  maxLength: number;
  radioPrefix: string;
  tempHistory: string;
  value: string;
};

export type State = {
  buttonContent: string | number;
  channel: number;
  edited: boolean;
  size: number;
};

type Timers = {
  channelDebounce: (ModeDebounce) => void;
  forceDebounce: (ForceDebounce) => void;
  typingThrottle: () => void;
};

type ModeDebounce = {
  mode: boolean;
};

type ForceDebounce = {
  channel: number;
  entry: string;
};

export type DragzoneProps = {
  theme: string;
  top: boolean;
  right: boolean;
  bottom: boolean;
  left: boolean;
};
