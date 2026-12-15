import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

export const AdminJobBans = (props, context) => {
  const { act, data } = useBackend(context);
  const { target_name, target_ckey, groups = [] } = data;

  return (
    <Window width={720} height={700} resizable>
      <Window.Content scrollable>
        <Section title={'Jobbans for ' + target_name + ' (' + target_ckey + ')'}>
          <Box color="label">
            Click a role to toggle its ban. Banned roles are highlighted red;
            unbanning a job ban uses the database/legacy record as appropriate.
            New bans prompt for temp/permanent and a reason.
          </Box>
        </Section>
        {groups.map((group) => (
          <Section key={group.name} title={group.name}>
            {group.roles.map((role) => (
              <Button
                key={role.key}
                content={role.label}
                selected={!!role.banned}
                color={role.banned ? 'bad' : null}
                mr={0.5}
                mb={0.5}
                onClick={() => act('toggle', { role: role.key })}
              />
            ))}
          </Section>
        ))}
      </Window.Content>
    </Window>
  );
};
