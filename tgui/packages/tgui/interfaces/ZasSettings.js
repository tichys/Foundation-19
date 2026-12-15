import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

export const ZasSettings = (props, context) => {
  const { act, data } = useBackend(context);
  const { settings = [] } = data;

  return (
    <Window width={560} height={640} resizable>
      <Window.Content scrollable>
        <Section title="Settings">
          {settings.length === 0 ? (
            <Box color="label">No settings available.</Box>
          ) : (
            settings.map((setting) => (
              <Box key={setting.key} mb={1}>
                <Box>
                  <b>{setting.name}</b> = {setting.value}
                </Box>
                <Box color="label" mb={0.5}>
                  {setting.desc}
                </Box>
                <Button
                  content="Change"
                  onClick={() => act('change', { key: setting.key })}
                />
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
