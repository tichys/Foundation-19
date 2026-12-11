import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section, Stack } from '../components';
import { Window } from '../layouts';
import { InputButtons } from './common/InputButtons';
import { Loader } from './common/Loader';

type ColorPickerData = {
  message: string;
  title: string;
  modal_id: string;
  default: string;
  presets: string[];
  timeout: number;
};

export const ColorPickerModal = (props, context) => {
  const { data } = useBackend<ColorPickerData>(context);
  const {
    message = '',
    title,
    modal_id,
    default: defaultColor = '#FFFFFF',
    presets = [],
    timeout,
  } = data;
  const [color, setColor] = useLocalState<string>(
    context,
    `${modal_id || 'color'}_color`,
    defaultColor,
  );

  return (
    <Window title={title} width={350} height={360}>
      {timeout ? <Loader value={timeout} /> : null}
      <Window.Content>
        <Section title={message} fill>
          <Stack vertical>
            <Stack.Item>
              <Box
                style={{
                  height: '48px',
                  border: '1px solid #444',
                  background: color,
                }}
              />
            </Stack.Item>
            <Stack.Item>
              <Input
                fluid
                value={color}
                onInput={(e, value) => setColor(value || '')}
                placeholder="#RRGGBB"
              />
            </Stack.Item>
            <Stack.Item>
              <Stack wrap>
                {presets.map((preset) => (
                  <Stack.Item key={preset}>
                    <Button
                      width="28px"
                      height="24px"
                      style={{ background: preset }}
                      tooltip={preset}
                      onClick={() => setColor(preset)}
                    />
                  </Stack.Item>
                ))}
              </Stack>
            </Stack.Item>
          </Stack>
        </Section>
        <InputButtons input={color} />
      </Window.Content>
    </Window>
  );
};
