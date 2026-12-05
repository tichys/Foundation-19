import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, LabeledList, Section, Stack, NoticeBox } from '../components';
import { Window } from '../layouts';

export const DressupMenu = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    selected_outfit = '',
    reset_equipment = true,
    target_name,
    target_alive = false,
    outfits = [],
    preview_url,
  } = data;
  const [searchText, setSearchText] = useLocalState(context, 'dressup_search', '');

  const filter = searchText;
  const needle = String(filter).toLowerCase();
  const filtered = needle
    ? outfits.filter(
        (o) => o.name.toLowerCase().includes(needle) || o.id.toLowerCase().includes(needle),
      )
    : outfits;
  // Long list: cap rendering and force the admin to narrow the search.
  const shown = filtered.slice(0, 200);
  const selected = outfits.find((o) => o.id === selected_outfit);

  return (
    <Window width={520} height={760}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Section title="Target">
              {target_name ? (
                <LabeledList>
                  <LabeledList.Item label="Mob">
                    {target_name} {!target_alive && <Box color="bad">(deleted)</Box>}
                  </LabeledList.Item>
                  <LabeledList.Item label="Reset equip">
                    <Button
                      icon={reset_equipment ? 'check-square' : 'square'}
                      color={reset_equipment ? 'good' : 'default'}
                      content={reset_equipment ? 'Yes' : 'No'}
                      onClick={() => act('toggle_reset')} />
                  </LabeledList.Item>
                </LabeledList>
              ) : (
                <NoticeBox warning>No target selected. Use right-click &gt; Dressup on a mob.</NoticeBox>
              )}
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section title="Select Outfit">
              <Input
                fluid
                value={searchText}
                placeholder="Search outfits (name or typepath)..."
                onInput={(e, value) => setSearchText(value || '')}
                mb={1} />
              <Box height={26} overflowY="auto">
                {filtered.length === 0 && (
                  <Box color="label">No outfits match "{filter}".</Box>
                )}
                {filtered.length > 200 && (
                  <Box color="average" mb={1}>
                    {filtered.length} matches, showing first 200 — refine the search.
                  </Box>
                )}
                {shown.map((outfit) => (
                  <Button
                    key={outfit.id}
                    fluid
                    color={outfit.id === selected_outfit ? 'good' : 'default'}
                    content={outfit.name}
                    title={outfit.id}
                    mb={0.5}
                    onClick={() => act('select_outfit', { outfit: outfit.id })} />
                ))}
              </Box>
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section title="Preview">
              {preview_url ? (
                <Box style={{ textAlign: 'center', padding: '4px' }}>
                  <img
                    src={preview_url}
                    alt="Outfit preview"
                    style={{
                      imageRendering: 'pixelated',
                      transform: 'scale(1.5)',
                      transformOrigin: 'center',
                      margin: '8px',
                    }} />
                </Box>
              ) : (
                <Box color="label">
                  Select an outfit to see it rendered on a dummy human.
                </Box>
              )}
            </Section>
          </Stack.Item>
          <Stack.Item>
            <Section>
              <Button
                fluid
                icon="tshirt"
                color="good"
                disabled={!selected_outfit || !target_alive}
                content={
                  selected_outfit
                    ? 'Apply: ' + (selected ? selected.name : selected_outfit)
                    : 'Select an outfit'
                }
                onClick={() => act('apply')} />
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
