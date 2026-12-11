import { useBackend, useLocalState } from '../backend';
import { Box, Input, Section } from '../components';
import { Window } from '../layouts';
import { InputButtons } from './common/InputButtons';
import { Loader } from './common/Loader';

type KeyComboData = {
  message: string;
  title: string;
  modal_id: string;
  timeout: number;
};

export const KeyComboModal = (props, context) => {
  const { data } = useBackend<KeyComboData>(context);
  const { message = '', title, modal_id, timeout } = data;
  const [combo, setCombo] = useLocalState<string>(
    context,
    `${modal_id || 'key'}_combo`,
    '',
  );

  const onKeyDown = (event: any) => {
    const key = event.key;
    if (!key || key === 'Shift' || key === 'Control' || key === 'Alt' || key === 'Meta') {
      return;
    }
    event.preventDefault();
    const mods: string[] = [];
    if (event.ctrlKey) mods.push('Ctrl');
    if (event.altKey) mods.push('Alt');
    if (event.shiftKey) mods.push('Shift');
    const keyName =
      key === ' ' ? 'Space' : key.length === 1 ? key.toUpperCase() : key;
    setCombo([...mods, keyName].join('+'));
  };

  return (
    <Window title={title} width={340} height={280}>
      {timeout ? <Loader value={timeout} /> : null}
      <Window.Content>
        <Section title={message} fill>
          <Box mb={1}>Press the key combination you want to bind:</Box>
          <Input
            autoFocus
            fluid
            value={combo}
            placeholder="(press keys)"
            onKeyDown={onKeyDown}
          />
        </Section>
        <InputButtons input={combo} />
      </Window.Content>
    </Window>
  );
};
