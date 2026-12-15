import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section } from '../components';
import { Window } from '../layouts';

export const AdminPlayerNotes = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    filter = '',
    selected,
    age,
    keys = [],
    notes = [],
  } = data;
  const [filterText, setFilterText] = useLocalState(context, 'notesFilter', filter);
  const [noteText, setNoteText] = useLocalState(context, 'notesAdd', '');

  return (
    <Window width={620} height={640} resizable>
      <Window.Content scrollable>
        <Section title="Filter">
          <Input
            fluid
            monospace
            value={filterText}
            placeholder="Search ckey"
            onInput={(e, value) => setFilterText(value)}
          />
          <Box mt={1}>
            <Button
              content="Apply"
              icon="search"
              onClick={() => act('filter', { filter: filterText })}
            />
            <Button
              content="Clear"
              ml={1}
              onClick={() => {
                setFilterText('');
                act('filter', { filter: '' });
              }}
            />
          </Box>
        </Section>
        <Section title="Players with notes">
          {keys.length === 0 ? (
            <Box color="label">No keys.</Box>
          ) : (
            keys.map((key) => (
              <Button
                key={key}
                content={key}
                selected={key === selected}
                fluid
                mb={0.5}
                onClick={() => act('select', { key })}
              />
            ))
          )}
        </Section>
        {selected ? (
          <Section title={'Notes on ' + selected}>
            <Box color="label" mb={1}>
              Player age: {age}
            </Box>
            {notes.length === 0 ? (
              <Box color="label" mb={1}>
                No notes.
              </Box>
            ) : (
              notes.map((note) => (
                <Box
                  key={note.index}
                  mb={1}
                  style={{
                    borderTop: '1px solid rgba(255,255,255,0.1)',
                    paddingTop: '4px',
                  }}
                >
                  <Box>{note.content}</Box>
                  <Box color="label" fontSize="11px">
                    by {note.author} ({note.rank}) on {note.timestamp}
                  </Box>
                  {note.can_remove ? (
                    <Button
                      content="Remove"
                      color="bad"
                      mt={0.5}
                      onClick={() => act('remove', { index: note.index })}
                    />
                  ) : null}
                </Box>
              ))
            )}
            <Box mt={1}>
              <Input
                fluid
                value={noteText}
                placeholder="New note"
                onInput={(e, value) => setNoteText(value)}
              />
              <Button
                content="Add note"
                icon="plus"
                mt={1}
                disabled={!noteText}
                onClick={() => {
                  act('add', { note: noteText });
                  setNoteText('');
                }}
              />
            </Box>
          </Section>
        ) : null}
      </Window.Content>
    </Window>
  );
};
