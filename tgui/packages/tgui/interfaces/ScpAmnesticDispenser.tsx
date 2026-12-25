import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

type DispenserData = {
  selected_class: string;
  stock_a: number;
  stock_b: number;
  stock_c: number;
  stock_e: number;
  cooldown_active: boolean;
  cooldown_remaining: number;
  has_access: boolean;
};

const CLASS_ROWS = [
  { id: 'A', label: 'Class-A', stockKey: 'stock_a' },
  { id: 'B', label: 'Class-B', stockKey: 'stock_b' },
  { id: 'C', label: 'Class-C', stockKey: 'stock_c' },
  { id: 'E', label: 'Class-E', stockKey: 'stock_e' },
];

export const ScpAmnesticDispenser = (props, context) => {
  const { act, data } = useBackend<DispenserData>(context);
  const cooldownSeconds = Math.ceil((data.cooldown_remaining || 0) / 10);
  const busy = !data.has_access || data.cooldown_active;

  return (
    <Window
      theme="scp_terminal"
      title="Amnestic Dispenser"
      width={480}
      height={430}>
      <Window.Content scrollable>
        <Section title="Foundation Amnestic Dispenser">
          {!data.has_access ? (
            <Box color="bad" mb={1}>
              Medical access required.
            </Box>
          ) : null}
          {CLASS_ROWS.map((cls) => {
            const stock = (data as any)[cls.stockKey] || 0;
            return (
              <Box
                key={cls.id}
                mb={1}
                p={1}
                style={{ border: '1px solid #1e1e24' }}>
                <Box inline width="90px" bold>
                  {cls.label}
                </Box>
                <Box inline mr={1}>
                  Stock: {stock}
                </Box>
                <Button
                  selected={data.selected_class === cls.id}
                  disabled={!data.has_access}
                  onClick={() => act('select_class', { class: cls.id })}>
                  Select
                </Button>
              </Box>
            );
          })}
          <Box mt={1} mb={1}>
            <Button disabled={busy} onClick={() => act('administer')}>
              Administer to Self
            </Button>{' '}
            <Button disabled={busy} onClick={() => act('dispense_injector')}>
              Dispense Injector
            </Button>
          </Box>
          {data.cooldown_active ? (
            <Box color="average">Recharging: {cooldownSeconds}s remaining.</Box>
          ) : (
            <Box color="label">Selected class: Class-{data.selected_class}</Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
