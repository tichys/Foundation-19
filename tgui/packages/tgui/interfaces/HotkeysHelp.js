import { useBackend } from '../backend';
import { Box, Section, Table, Tooltip } from '../components';
import { Window } from '../layouts';

const shiftRegex = /(.*)(Shift)(.*)/;
const ctrlRegex = /(.*)(Ctrl)(.*)/;
const altRegex = /(.*)(Alt)(.*)/;

const addColorModifier = (content, regex, color) => {
  const match = content.match(regex);
  if (match) {
    return (
      <>
        {processColorModifiers(match[1])}
        <Box inline style={{ color }}>
          {match[2]}
        </Box>
        {processColorModifiers(match[3])}
      </>
    );
  }
  return null;
};

const processColorModifiers = (content) => {
  const shifted = addColorModifier(content, shiftRegex, '#88f');
  if (shifted) {
    return shifted;
  }
  const ctrled = addColorModifier(content, ctrlRegex, '#8f8');
  if (ctrled) {
    return ctrled;
  }
  const alted = addColorModifier(content, altRegex, '#fc4');
  if (alted) {
    return alted;
  }
  return ` ${content}`
    .replace('Northeast', 'Page Up')
    .replace('Southeast', 'Page Down')
    .replace('Northwest', 'Home')
    .replace('Southwest', 'End')
    .replace('North', 'Up')
    .replace('South', 'Down')
    .replace('East', 'Right')
    .replace('West', 'Left')
    .replace('Numpad', 'Numpad ');
};

const KeyBinding = (props) => <>{processColorModifiers(props.keycode)}</>;

const pillStyle = {
  border: '1px solid #444',
  borderRadius: '4px',
};

export const HotkeysHelp = (props, context) => {
  const { data } = useBackend(context);
  const hotkeys = data.hotkeys || [];

  return (
    <Window title="Hotkeys Help" width={500} height={800}>
      <Window.Content scrollable>
        <Section title="Sorted by Key">
          <Table>
            <Table.Row header>
              <Table.Cell textAlign="center" m={1}>
                Key
              </Table.Cell>
              <Table.Cell textAlign="center" m={1}>
                Binding
              </Table.Cell>
            </Table.Row>
            {hotkeys.map((hotkey) => (
              <Table.Row key={hotkey.key} className="candystripe">
                <Table.Cell bold textAlign="right" p={1}>
                  <KeyBinding keycode={hotkey.key} />
                </Table.Cell>
                <Table.Cell>
                  {hotkey.bindings.map((binding) =>
                    binding.desc ? (
                      <Tooltip
                        key={binding.name}
                        content={binding.desc}
                        position="bottom">
                        <Box inline p={1} m={1} style={pillStyle}>
                          {binding.name}
                        </Box>
                      </Tooltip>
                    ) : (
                      <Box key={binding.name} inline p={1} m={1} style={pillStyle}>
                        {binding.name}
                      </Box>
                    ),
                  )}
                </Table.Cell>
              </Table.Row>
            ))}
          </Table>
        </Section>
      </Window.Content>
    </Window>
  );
};
