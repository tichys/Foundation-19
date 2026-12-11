import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section, Stack } from '../components';
import { Window } from '../layouts';

type Quirk = {
  name: string;
  desc: string;
  genre: number;
  points: number;
  selected: boolean;
};

type QuirkPickerData = {
  quirks: Quirk[];
  spent: number;
  granted: number;
  available: number;
  remaining: number;
};

const QuirkRow = (props: { quirk: Quirk; onToggle: () => void }) => {
  const { quirk, onToggle } = props;
  return (
    <Button
      fluid
      selected={quirk.selected}
      onClick={onToggle}
      style={{
        textAlign: 'left',
        height: 'auto',
        padding: '4px 6px',
        marginBottom: '3px',
        whiteSpace: 'normal',
      }}>
      <Box bold>
        {quirk.name}{' '}
        <Box inline color={quirk.points < 0 ? '#e06' : '#6d6'}>
          ({quirk.points > 0 ? `+${quirk.points}` : quirk.points})
        </Box>
      </Box>
      <Box style={{ fontSize: '10px', opacity: 0.7 }}>{quirk.desc}</Box>
    </Button>
  );
};

export const QuirkPicker = (props, context) => {
  const { act, data } = useBackend<QuirkPickerData>(context);
  const { quirks = [], spent = 0, granted = 0, available = 0, remaining = 0 } = data;
  const [search, setSearch] = useLocalState<string>(context, 'quirk_picker_search', '');

  const filtered = quirks.filter((q) =>
    q.name.toLowerCase().includes(search.toLowerCase()),
  );
  const boons = filtered.filter((q) => q.genre > 0);
  const banes = filtered.filter((q) => q.genre < 0);
  const neutrals = filtered.filter((q) => q.genre === 0);

  const toggle = (name: string) => act('toggle', { quirk: name });

  return (
    <Window width={800} height={640} title="Traits & Banes">
      <Window.Content scrollable>
        <Section>
          <Stack align="center">
            <Stack.Item grow>
              <Input
                fluid
                placeholder="Search traits..."
                value={search}
                onInput={(e, value) => setSearch(value || '')}
              />
            </Stack.Item>
            <Stack.Item>
              <Button color="bad" onClick={() => act('clear')}>
                Clear All
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button color="good" onClick={() => act('close')}>
                Done
              </Button>
            </Stack.Item>
          </Stack>
          <Box mt={1}>
            Trait points: <b>{remaining}</b> remaining &nbsp;|&nbsp; spent {spent} / available{' '}
            {available} (granted {granted})
          </Box>
        </Section>

        <Stack>
          <Stack.Item grow>
            <Section title={`Boons (cost) — ${boons.length}`} fill>
              {boons.length === 0 ? (
                <Box color="average">None</Box>
              ) : (
                boons.map((q) => (
                  <QuirkRow key={q.name} quirk={q} onToggle={() => toggle(q.name)} />
                ))
              )}
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section title={`Banes (grant) — ${banes.length}`} fill>
              {banes.length === 0 ? (
                <Box color="average">None</Box>
              ) : (
                banes.map((q) => (
                  <QuirkRow key={q.name} quirk={q} onToggle={() => toggle(q.name)} />
                ))
              )}
            </Section>
          </Stack.Item>
        </Stack>

        {neutrals.length > 0 && (
          <Section title={`Neutral — ${neutrals.length}`} fill>
            {neutrals.map((q) => (
              <QuirkRow key={q.name} quirk={q} onToggle={() => toggle(q.name)} />
            ))}
          </Section>
        )}
      </Window.Content>
    </Window>
  );
};
