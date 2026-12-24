/**
 * Bee's TextArea: tgui-core 6.1.1's TextArea with Bee's Enter behaviour.
 *
 * tgui-core's TextArea always treats a plain Enter as "submit": it blocks the
 * newline, calls `onEnter` and blurs the field. That breaks writing multi-line
 * text (paper, PDA messages, newscaster, ...), so this version only does that
 * when the caller passes `onEnter`. Without `onEnter`, Enter inserts a newline.
 * Shift+Enter always inserts a newline.
 *
 * Props are identical to tgui-core's TextArea.
 */

import {
  type ChangeEvent,
  type ComponentProps,
  type KeyboardEvent,
  useEffect,
  useId,
  useLayoutEffect,
  useRef,
  useState,
} from 'react';
import { TextArea as CoreTextArea } from 'tgui-core/components';
import { isEscape, KEY } from 'tgui-core/keys';
import { classes } from 'tgui-core/react';
import { inputDebounce } from 'tgui-core/timer';
import { computeBoxClassName, computeBoxProps } from 'tgui-core/ui';

type Props = ComponentProps<typeof CoreTextArea>;

export function TextArea(props: Props) {
  const {
    autoFocus,
    autoSelect,
    className,
    disabled,
    dontUseTabForIndent,
    expensive,
    fluid,
    maxLength,
    monospace,
    onBlur,
    onChange,
    onEnter,
    onEscape,
    onKeyDown,
    placeholder,
    ref,
    selfClear,
    spellcheck = false,
    userMarkup,
    value,
    ...rest
  } = props;

  const ourRef = useRef<HTMLTextAreaElement>(null);
  const textareaRef = ref ?? ourRef;
  const [innerValue, setInnerValue] = useState(value ?? '');
  const debounceId = useId();
  // Caret position to restore after a programmatic edit (Tab, markup).
  // Setting a controlled textarea's value moves the caret to the end.
  const pendingCaret = useRef<number | null>(null);

  useLayoutEffect(() => {
    const textarea = textareaRef.current;
    if (pendingCaret.current !== null && textarea) {
      textarea.selectionStart = pendingCaret.current;
      textarea.selectionEnd = pendingCaret.current;
      pendingCaret.current = null;
    }
  });

  useEffect(() => {
    let timer: ReturnType<typeof setTimeout> | undefined;
    if (autoFocus || autoSelect) {
      timer = setTimeout(() => {
        textareaRef.current?.focus();
        if (autoSelect) {
          textareaRef.current?.select();
        }
      }, 1);
    }
    return () => clearTimeout(timer);
  }, []);

  // Follow the prop while the user isn't typing in the field.
  useEffect(() => {
    if (
      textareaRef.current &&
      document.activeElement !== textareaRef.current &&
      value !== innerValue
    ) {
      setInnerValue(value ?? '');
    }
  }, [value]);

  function emitChange(
    newValue: string,
    event:
      | ChangeEvent<HTMLTextAreaElement>
      | KeyboardEvent<HTMLTextAreaElement>,
  ) {
    if (!onChange) return;
    // Core's onChange is typed for ChangeEvent; keyboard-driven edits pass the
    // keyboard event, exactly like tgui-core does.
    const fire = () => onChange(newValue, event as any);
    if (expensive) {
      inputDebounce(
        debounceId,
        typeof expensive === 'number' ? expensive : 250,
      )(fire);
    } else {
      fire();
    }
  }

  function handleChange(event: ChangeEvent<HTMLTextAreaElement>) {
    const newValue = event.currentTarget.value;
    setInnerValue(newValue);
    emitChange(newValue, event);
  }

  function handleKeyDown(event: KeyboardEvent<HTMLTextAreaElement>) {
    onKeyDown?.(event);

    if (event.key === KEY.Enter && !event.shiftKey && onEnter) {
      event.preventDefault();
      onEnter(event.currentTarget.value, event);
      if (selfClear) {
        setInnerValue('');
      }
      event.currentTarget.blur();
      return;
    }

    if (isEscape(event.key)) {
      onEscape?.(event.currentTarget.value, event);
      event.currentTarget.blur();
      return;
    }

    if (!dontUseTabForIndent && event.key === KEY.Tab) {
      event.preventDefault();
      const {
        value: current,
        selectionStart,
        selectionEnd,
      } = event.currentTarget;
      const newValue = `${current.substring(0, selectionStart)}\t${current.substring(selectionEnd)}`;
      setInnerValue(newValue);
      pendingCaret.current = selectionStart + 1;
      emitChange(newValue, event);
      return;
    }

    if (
      userMarkup &&
      (event.ctrlKey || event.metaKey) &&
      userMarkup[event.key]
    ) {
      event.preventDefault();
      const {
        selectionStart,
        selectionEnd,
        value: current,
      } = event.currentTarget;
      const markup = userMarkup[event.key];
      const newValue = `${current.substring(0, selectionStart)}${markup}${current.substring(selectionStart, selectionEnd)}${markup}${current.substring(selectionEnd)}`;
      setInnerValue(newValue);
      pendingCaret.current = selectionEnd + markup.length * 2;
      emitChange(newValue, event);
    }
  }

  return (
    <textarea
      {...computeBoxProps(rest)}
      autoComplete="off"
      className={classes([
        'Input',
        'TextArea',
        fluid && 'Input--fluid',
        monospace && 'Input--monospace',
        disabled && 'Input--disabled',
        computeBoxClassName(rest),
        className,
      ])}
      disabled={disabled}
      maxLength={maxLength}
      onBlur={() => onBlur?.(innerValue)}
      onChange={handleChange}
      onKeyDown={handleKeyDown}
      placeholder={placeholder}
      ref={textareaRef}
      spellCheck={spellcheck}
      value={innerValue}
    />
  );
}
