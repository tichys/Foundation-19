import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section } from '../components';
import { Window } from '../layouts';

const MODES = [
  { id: 'obj', label: 'Object' },
  { id: 'turf', label: 'Turf' },
  { id: 'mob', label: 'Mob' },
];

export const AdminSpawn = (props, context) => {
  const { act, data } = useBackend(context);
  const { mode, results = [] } = data;
  const [query, setQuery] = useLocalState(context, 'spawnQuery', '');
  const [count, setCount] = useLocalState(context, 'spawnCount', 1);

  return (
    <Window width={520} height={640} resizable>
      <Window.Content scrollable>
        <Section title="Type">
          {MODES.map((entry) => (
            <Button
              key={entry.id}
              content={entry.label}
              selected={entry.id === mode}
              onClick={() => act('mode', { mode: entry.id })}
              mr={0.5}
            />
          ))}
        </Section>
        <Section title="Search">
          <Input
            fluid
            monospace
            value={query}
            placeholder="Type path fragment (min 2 characters)"
            onInput={(e, value) => setQuery(value)}
          />
          <Box mt={1}>
            <Button
              content="Search"
              icon="search"
              onClick={() => act('search', { query })}
            />
          </Box>
        </Section>
        <Section title="Results">
          <Box color="label" mb={1}>
            Click a path to spawn it at your feet. Offset/count applied on spawn.
          </Box>
          <Box mb={1}>
            <Input
              width="60px"
              value={count}
              onInput={(e, value) => setCount(value)}
            />{' '}
            to spawn per click
          </Box>
          {results.length === 0 ? (
            <Box color="label">No results.</Box>
          ) : (
            results.map((path) => (
              <Box key={path} mb={0.5}>
                <Button
                  fluid
                  content={path}
                  onClick={() => act('spawn', { path, count })}
                />
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
