import { useBackend, useLocalState } from '../backend';
import { Button, Section, Stack } from '../components';
import { Window } from '../layouts';
import { InputButtons } from './common/InputButtons';
import { Loader } from './common/Loader';

type CheckboxInputData = {
  items: string[];
  message: string;
  title: string;
  modal_id: string;
  timeout: number;
  min_checked: number;
  max_checked: number;
  large_buttons: boolean;
  swapped_buttons: boolean;
};

export const CheckboxInputModal = (props, context) => {
  const { data } = useBackend<CheckboxInputData>(context);
  const {
    items = [],
    message = '',
    title,
    modal_id,
    timeout,
    min_checked = 0,
    max_checked = 0,
  } = data;
  const stateKey = `${modal_id || 'checkbox'}_checked`;
  const [checked, setChecked] = useLocalState<string[]>(context, stateKey, []);

  const toggle = (item: string) => {
    if (checked.includes(item)) {
      setChecked(checked.filter((x) => x !== item));
    } else {
      setChecked([...checked, item]);
    }
  };

  const valid =
    checked.length >= min_checked &&
    (max_checked === 0 || checked.length <= max_checked);

  return (
    <Window title={title} width={325} height={420}>
      {timeout ? <Loader value={timeout} /> : null}
      <Window.Content scrollable>
        <Section title={message} fill>
          <Stack vertical fill>
            {items.map((item) => (
              <Stack.Item key={item}>
                <Button
                  fluid
                  selected={checked.includes(item)}
                  icon={checked.includes(item) ? 'check-square-o' : 'square-o'}
                  onClick={() => toggle(item)}>
                  {item}
                </Button>
              </Stack.Item>
            ))}
          </Stack>
        </Section>
        {valid ? (
          <InputButtons input={checked} />
        ) : (
          <Section>
            <Button fluid disabled>
              Select {max_checked > 0 ? `${min_checked}-${max_checked}` : `at least ${min_checked}`}
            </Button>
          </Section>
        )}
      </Window.Content>
    </Window>
  );
};
