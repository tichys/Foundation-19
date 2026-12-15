import { useBackend } from '../backend';
import { Box, Button, LabeledList, Section } from '../components';
import { Window } from '../layouts';

export const GamePanel = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    master_mode,
    round_started,
    is_secret,
    secret_force_mode,
    modes = [],
  } = data;

  return (
    <Window width={340} height={520} resizable>
      <Window.Content scrollable>
        <Section title="Game Mode">
          <LabeledList>
            <LabeledList.Item label="Current">{master_mode}</LabeledList.Item>
            {is_secret ? (
              <LabeledList.Item label="Forced Secret">
                {secret_force_mode}
              </LabeledList.Item>
            ) : null}
          </LabeledList>
          {round_started ? (
            <Box mt={1} color="label">
              The round has started; the game mode cannot be changed.
            </Box>
          ) : (
            <Box mt={1}>
              {modes.map((mode) => (
                <Box key={mode.id} mb={0.5}>
                  <Button
                    content={mode.name}
                    selected={mode.id === master_mode}
                    onClick={() => act('set_mode', { mode: mode.id })}
                  />
                </Box>
              ))}
              {is_secret ? (
                <Box mt={1}>
                  <Box color="label" mb={0.5}>
                    Force secret to:
                  </Box>
                  {modes.map((mode) => (
                    <Box key={'secret-' + mode.id} mb={0.5}>
                      <Button
                        content={mode.name}
                        selected={mode.id === secret_force_mode}
                        onClick={() => act('set_secret', { mode: mode.id })}
                      />
                    </Box>
                  ))}
                  <Box mb={0.5}>
                    <Button
                      content="Random"
                      selected={secret_force_mode === 'secret'}
                      onClick={() => act('set_secret', { mode: 'secret' })}
                    />
                  </Box>
                </Box>
              ) : null}
            </Box>
          )}
        </Section>
        <Section title="Spawning">
          <Box mb={0.5}>
            <Button
              content="Create Object"
              icon="cube"
              onClick={() => act('create_object')}
            />
          </Box>
          <Box mb={0.5}>
            <Button
              content="Create Turf"
              icon="square"
              onClick={() => act('create_turf')}
            />
          </Box>
          <Box mb={0.5}>
            <Button
              content="Create Mob"
              icon="paw"
              onClick={() => act('create_mob')}
            />
          </Box>
        </Section>
        <Section title="Atmospherics (ZAS)">
          <Box mb={0.5}>
            <Button
              content="Edit Airflow Settings"
              onClick={() => act('vsc_airflow')}
            />
          </Box>
          <Box mb={0.5}>
            <Button
              content="Edit Phoron Settings"
              onClick={() => act('vsc_phoron')}
            />
          </Box>
          <Box mb={0.5}>
            <Button
              content="Choose Default ZAS Setting"
              onClick={() => act('vsc_default')}
            />
          </Box>
        </Section>
      </Window.Content>
    </Window>
  );
};
