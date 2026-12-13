/**
 * @file
 * @copyright 2021 Aleksej Komarov
 * @license MIT
 */

import {
  Box,
  DraggableControl,
  Icon,
  Input,
  Knob,
  LabeledList,
  NumberInput,
  Section,
  Slider,
} from 'tgui-core/components';

import { useLocalState } from '../backend';

export const meta = {
  title: 'Input',
  render: () => <Story />,
};

const Story = (props) => {
  const [number, setNumber] = useLocalState('number', 0);
  const [text, setText] = useLocalState('text', 'Sample text');
  return (
    <Section>
      <LabeledList>
        <LabeledList.Item label="Input (onBlur)">
          <Input value={text} onBlur={(value) => setText(value)} />
        </LabeledList.Item>
        <LabeledList.Item label="Input (onChange)">
          <Input value={text} onChange={(value) => setText(value)} />
        </LabeledList.Item>
        <LabeledList.Item label="NumberInput (onChange)">
          <NumberInput
            animated
            width="40px"
            step={1}
            stepPixelSize={5}
            value={number}
            minValue={-100}
            maxValue={100}
            onChange={(value) => setNumber(value)}
          />
        </LabeledList.Item>
        <LabeledList.Item label="NumberInput (tickWhileDragging)">
          <NumberInput
            animated
            width="40px"
            step={1}
            stepPixelSize={5}
            value={number}
            minValue={-100}
            maxValue={100}
            tickWhileDragging
            onChange={(value) => setNumber(value)}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Slider (tickWhileDragging)">
          <Slider
            step={1}
            stepPixelSize={5}
            value={number}
            minValue={-100}
            maxValue={100}
            tickWhileDragging
            onChange={(e, value) => setNumber(value)}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Knob (tickWhileDragging)">
          <Knob
            inline
            size={1}
            step={1}
            stepPixelSize={2}
            value={number}
            minValue={-100}
            maxValue={100}
            tickWhileDragging
            onChange={(e, value) => setNumber(value)}
          />
          <Knob
            ml={1}
            inline
            bipolar
            size={1}
            step={1}
            stepPixelSize={2}
            value={number}
            minValue={-100}
            maxValue={100}
            tickWhileDragging
            onChange={(e, value) => setNumber(value)}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Rotating Icon">
          <Box inline position="relative">
            <DraggableControl
              value={number}
              minValue={-100}
              maxValue={100}
              dragMatrix={[0, -1]}
              step={1}
              stepPixelSize={5}
              tickWhileDragging
              onChange={(e, value) => setNumber(value)}
            >
              {(control) => (
                <Box onMouseDown={control.handleDragStart}>
                  <Icon
                    size={4}
                    color="yellow"
                    name="times"
                    rotation={control.displayValue * 4}
                  />
                  {control.inputElement}
                </Box>
              )}
            </DraggableControl>
          </Box>
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};
