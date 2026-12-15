import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section } from '../components';
import { Window } from '../layouts';

export const EmotePanel = (props, context) => {
  const { act, data } = useBackend(context);
  const { emotes = [] } = data;
  const [search, setSearch] = useLocalState(context, 'search', '');
  const [target, setTarget] = useLocalState(context, 'target', '');

  const needle = search.trim().toLowerCase();
  const filtered = emotes.filter((emote) => {
    if (!needle) {
      return true;
    }
    return (
      String(emote.label || '').toLowerCase().includes(needle)
      || String(emote.key || '').toLowerCase().includes(needle)
    );
  });

  return (
    <Window width={470} height={620}>
      <Window.Content scrollable>
        <Section>
          <Input
            fluid
            placeholder="Search emotes..."
            value={search}
            onInput={(e, value) => setSearch(value)}
          />
          <Input
            fluid
            mt={0.5}
            placeholder="Optional target name (for target emotes)"
            value={target}
            onInput={(e, value) => setTarget(value)}
          />
        </Section>
        <Section title={`Emotes (${filtered.length})`}>
          {filtered.length === 0 ? (
            <Box color="average">No matching emotes.</Box>
          ) : (
            filtered.map((emote) => (
              <Button
                key={emote.key}
                fluid
                mb={0.3}
                content={`*${emote.key} - ${emote.label || emote.key}${emote.audible ? ' (audible)' : ''}${emote.targetted ? ' (target)' : ''}`}
                onClick={() => act('emote', { key: emote.key, target })}
              />
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
