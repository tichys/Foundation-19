import { useBackend, useLocalState } from '../backend';
import { Box, Button, Flex, Input, Section } from '../components';
import { Window } from '../layouts';

type Quirk = {
  name: string;
  desc: string;
  genre: number;
  points: number;
  selected: boolean;
  incompatible?: boolean;
};

type QuirkPickerData = {
  quirks: Quirk[];
  spent: number;
  granted: number;
  available: number;
  remaining: number;
};

const QuirkSection = (props: { title: string; list: Quirk[]; act: Function }) => {
  const { title, list, act } = props;
  return (
    <Section title={`${title} — ${list.length}`}>
      {list.length === 0 ? (
        <Box color="average">None</Box>
      ) : (
        list.map((q) => {
          const blocked = !!q.incompatible && !q.selected;
          return (
            <Box
              key={q.name}
              mb={0.5}
              p={0.5}
              style={{ border: '1px solid rgba(255,255,255,0.12)' }}>
              <Flex align="flex-start">
                <Flex.Item>
                  <Button
                    icon={q.selected ? 'check-square-o' : 'square-o'}
                    selected={!!q.selected}
                    color={blocked ? 'bad' : undefined}
                    disabled={blocked}
                    onClick={() => act('toggle', { quirk: q.name })}
                  />
                </Flex.Item>
                <Flex.Item grow ml={1}>
                  <Box bold>
                    {q.name}{' '}
                    <Box inline color={q.points < 0 ? '#e06' : '#6d6'}>
                      ({q.points > 0 ? `+${q.points}` : q.points})
                    </Box>
                  </Box>
                  <Box style={{ fontSize: '11px', opacity: 0.7 }}>{q.desc}</Box>
                  {blocked && (
                    <Box color="bad" style={{ fontSize: '10px' }}>
                      Incompatible with a selected trait
                    </Box>
                  )}
                </Flex.Item>
              </Flex>
            </Box>
          );
        })
      )}
    </Section>
  );
};

export const QuirkPicker = (props, context) => {
  const { act, data } = useBackend<QuirkPickerData>(context);
  const { quirks = [], spent = 0, granted = 0, available = 0, remaining = 0 } = data;
  const [search, setSearch] = useLocalState<string>(context, 'quirk_picker_search', '');

  const filtered = quirks
    .filter((q) => q.name.toLowerCase().includes(search.toLowerCase()))
    .sort((a, b) => a.name.localeCompare(b.name));
  const boons = filtered.filter((q) => q.genre > 0);
  const banes = filtered.filter((q) => q.genre < 0);
  const neutrals = filtered.filter((q) => q.genre === 0);

  return (
    <Window width={800} height={640} title="Traits & Banes">
      <Window.Content scrollable>
        <Section>
          <Flex align="center">
            <Flex.Item grow>
              <Input
                fluid
                placeholder="Search traits..."
                value={search}
                onInput={(e, value) => setSearch(value || '')}
              />
            </Flex.Item>
            <Flex.Item ml={1}>
              <Button color="bad" onClick={() => act('clear')}>
                Clear All
              </Button>
            </Flex.Item>
            <Flex.Item ml={1}>
              <Button color="good" onClick={() => act('close')}>
                Done
              </Button>
            </Flex.Item>
          </Flex>
          <Box mt={1}>
            Trait points: <b>{remaining}</b> remaining &nbsp;|&nbsp; spent {spent} / available{' '}
            {available} (granted {granted})
          </Box>
        </Section>
        <Flex align="flex-start">
          <Flex.Item grow mr={1}>
            <QuirkSection title="Boons (cost)" list={boons} act={act} />
          </Flex.Item>
          <Flex.Item grow>
            <QuirkSection title="Banes (grant)" list={banes} act={act} />
          </Flex.Item>
        </Flex>
        {neutrals.length > 0 && (
          <QuirkSection title="Neutral" list={neutrals} act={act} />
        )}
      </Window.Content>
    </Window>
  );
};
