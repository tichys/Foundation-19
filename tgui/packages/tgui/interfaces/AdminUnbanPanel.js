import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

export const AdminUnbanPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const { bans = [] } = data;

  return (
    <Window width={800} height={600} resizable>
      <Window.Content scrollable>
        <Section title={'Bans (' + bans.length + ')'}>
          {bans.length === 0 ? (
            <Box color="label">No bans.</Box>
          ) : (
            bans.map((ban) => (
              <Box
                key={ban.folder}
                mb={1}
                style={{
                  borderTop: '1px solid rgba(255,255,255,0.1)',
                  paddingTop: '4px',
                }}
              >
                <Box>
                  <b>{ban.key}</b> - CID: {ban.id} - IP: {ban.ip}
                </Box>
                <Box color="label">
                  {ban.expiry} (by {ban.by})
                </Box>
                <Box>Reason: {ban.reason}</Box>
                <Box mt={0.5}>
                  <Button
                    color="good"
                    content="Unban"
                    mr={0.5}
                    onClick={() => act('unban', { folder: ban.folder })}
                  />
                  <Button
                    content="Edit"
                    onClick={() => act('edit', { folder: ban.folder })}
                  />
                </Box>
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
