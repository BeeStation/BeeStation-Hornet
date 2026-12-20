import { Component, createRef, KeyboardEvent } from 'react';
import { dragStartHandler } from 'tgui/drag';
import { isEscape, KEY } from 'tgui-core/keys';
import { classes } from 'tgui-core/react';

import { WINDOW_SIZES } from '../constants';
import { eventHandlerMap } from '../handlers';
import { getCss, getTheme, timers } from '../helpers';
import { Modal, State } from '../types';

/** Primary class for the TGUI say modal. */
export class TguiSay extends Component<{}, State> {
  events: Modal['events'] = eventHandlerMap(this);
  fields: Modal['fields'] = {
    historyCounter: 0,
    innerRef: createRef(),
    lightMode: false,
    showRadioPrefix: false,
    dpi: 1,
    maxLength: 1024,
    radioPrefix: '',
    tempHistory: '',
    value: '',
  };
  timers: Modal['timers'] = timers;
  state: State = {
    buttonContent: '',
    channel: -1,
    edited: false,
    size: WINDOW_SIZES.small,
  };

  componentDidMount() {
    this.events.onComponentMount();
  }

  componentDidUpdate() {
    if (this.state.edited) {
      // The textarea is uncontrolled, so programmatic value changes
      // (history, radio prefixes, resets) are pushed to it here.
      const textarea = this.fields.innerRef.current;
      if (textarea && textarea.value !== this.fields.value) {
        textarea.value = this.fields.value;
      }
      this.events.onComponentUpdate();
    }
  }

  handleKeyDown = (event: KeyboardEvent<HTMLTextAreaElement>) => {
    const { onEnter, onKeyDown } = this.events;
    const textarea = event.currentTarget;
    onKeyDown(event.nativeEvent, textarea.value);
    if (event.key === KEY.Enter && !event.shiftKey) {
      event.preventDefault();
      onEnter(event.nativeEvent, textarea.value);
      textarea.value = '';
    }
    // Escape is handled by the modal's own onKeyDown.
  };

  render() {
    const { onClick, onContextMenu, onEscape, onInput } = this.events;
    const { innerRef, lightMode, maxLength, radioPrefix } = this.fields;
    const { buttonContent, channel, size } = this.state;
    const theme = getTheme(lightMode, radioPrefix, channel);

    return (
      <div
        className={getCss('modal', theme, size)}
        onMouseDown={dragStartHandler}
        onKeyDown={(event) => {
          if (isEscape(event.key)) {
            onEscape();
          }
        }}
      >
        <div className="top-border" />
        <div className="left-border" />
        <div className="modal__content">
          {!!theme && (
            <button
              className={getCss('button', theme)}
              onClick={onClick}
              onContextMenu={(e) => {
                e.preventDefault();
                onContextMenu();
              }}
              type="submit"
            >
              {buttonContent}
            </button>
          )}
          <textarea
            autoComplete="off"
            className={classes(['TextArea', getCss('textarea', theme)])}
            maxLength={maxLength}
            onChange={(event) => onInput(event.currentTarget.value)}
            onKeyDown={this.handleKeyDown}
            onMouseDown={(event) => {
              event.stopPropagation();
            }}
            ref={innerRef}
            spellCheck={false}
          />
        </div>
        <div className="bottom-border" />
        <div className="right-border" />
      </div>
    );
  }
}
