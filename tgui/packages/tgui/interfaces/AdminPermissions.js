import { useBackend, useLocalState } from '../backend';
import { Box, Button, Input, Section } from '../components';
import { Window } from '../layouts';

export const AdminPermissions = (props, context) => {
  const { act, data } = useBackend(context);
  const { admins = [], ranks = [], permissions = [] } = data;
  const [newCkey, setNewCkey] = useLocalState(context, 'permNewCkey', '');
  const [newRank, setNewRank] = useLocalState(context, 'permNewRank', '');
  const [selected, setSelected] = useLocalState(context, 'permSelected', null);

  const admin = admins.find((a) => a.ckey === selected);

  return (
    <Window width={640} height={700} resizable>
      <Window.Content scrollable>
        <Section title="Add admin">
          <Input
            fluid
            monospace
            value={newCkey}
            placeholder="ckey"
            onInput={(e, value) => setNewCkey(value)}
          />
          <Box mt={1} color="label">
            Rank:
          </Box>
          {ranks.map((rank) => (
            <Button
              key={rank}
              content={rank}
              selected={rank === newRank}
              mr={0.5}
              mb={0.5}
              onClick={() => setNewRank(rank)}
            />
          ))}
          <Box mt={1}>
            <Input
              monospace
              value={newRank}
              placeholder="Custom rank"
              onInput={(e, value) => setNewRank(value)}
            />
          </Box>
          <Button
            content="Add admin"
            icon="plus"
            mt={1}
            disabled={!newCkey}
            onClick={() => act('add', { ckey: newCkey, rank: newRank })}
          />
        </Section>
        <Section title="Admins">
          {admins.length === 0 ? (
            <Box color="label">None.</Box>
          ) : (
            admins.map((entry) => (
              <Button
                key={entry.ckey}
                content={`${entry.ckey} (${entry.rank})`}
                selected={entry.ckey === selected}
                fluid
                mb={0.5}
                onClick={() => setSelected(entry.ckey)}
              />
            ))
          )}
        </Section>
        {admin ? (
          <Section title={'Editing ' + admin.ckey}>
            <Box color="label" mb={1}>
              Rank: {admin.rank} - Permissions: {admin.rights}
            </Box>
            <Box color="label" mb={0.5}>
              Set rank:
            </Box>
            {ranks.map((rank) => (
              <Button
                key={rank}
                content={rank}
                selected={rank === admin.rank}
                mr={0.5}
                mb={0.5}
                onClick={() => act('rank', { ckey: admin.ckey, rank })}
              />
            ))}
            <Box color="label" mt={1} mb={0.5}>
              Toggle permissions:
            </Box>
            {permissions.map((perm) => (
              <Button
                key={perm.value}
                content={perm.name}
                selected={!!(admin.flags & perm.value)}
                mr={0.5}
                mb={0.5}
                onClick={() =>
                  act('permission', { ckey: admin.ckey, flag: perm.value })
                }
              />
            ))}
            <Box mt={1}>
              <Button
                content="Remove admin"
                icon="trash"
                color="bad"
                onClick={() => act('remove', { ckey: admin.ckey })}
              />
            </Box>
          </Section>
        ) : null}
      </Window.Content>
    </Window>
  );
};
