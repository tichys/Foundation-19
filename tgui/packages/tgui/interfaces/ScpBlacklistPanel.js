import { useBackend, useLocalState } from '../backend';
import { Box, Button, Dropdown, Input, LabeledList, Section, Stack } from '../components';
import { Window } from '../layouts';

const C = {
  bg: '#0a0a0c',
  border: '#2a2a30',
  borderRed: '#6b0000',
  amber: '#d4a017',
  dim: '#6a6a70',
  mono: 'Consolas, monospace',
};

const term = (extra) => ({
  fontFamily: C.mono,
  ...extra,
});

export const ScpBlacklistPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    designations = [],
    entries = [],
    players = [],
    pending_ckey,
    pending_designation,
  } = data;
  const [typedCkey, setTypedCkey] = useLocalState(context, 'bl_typed_ckey', '');
  const ready = pending_ckey && pending_designation;

  return (
    <Window theme="scp_terminal" width={520} height={620}>
      <Window.Content scrollable>
        <Box style={{ background: C.bg, minHeight: '100%', padding: '10px', fontFamily: C.mono, color: '#c8c8c8' }}>
          <Box style={{ borderBottom: `2px solid ${C.borderRed}`, paddingBottom: '6px', marginBottom: '10px' }}>
            <Box style={{ color: C.amber, letterSpacing: '0.15em', fontWeight: 'bold' }}>SCP POSSESSION BLACKLISTS</Box>
            <Box style={{ color: C.dim, fontSize: '9px' }}>ANY ANOMALY WITHOUT AN ENTRY IS PLAYABLE - CHANGES APPLY INSTANTLY</Box>
          </Box>

          <Section title="Add Ban" style={term({ border: `1px solid ${C.border}` })}>
            <Stack vertical>
              <Stack.Item>
                <LabeledList>
                  <LabeledList.Item label="Player">
                    <Dropdown
                      width="100%"
                      options={players}
                      displayText={pending_ckey ? pending_ckey : 'Select online player...'}
                      selected={pending_ckey}
                      onSelected={(value) => {
                        setTypedCkey(value);
                        act('pick_player', { ckey: value });
                      }}
                      style={term({ fontSize: '11px' })} />
                  </LabeledList.Item>
                  <LabeledList.Item label="Or type">
                    <Input
                      fluid
                      placeholder="ckey for offline players..."
                      value={typedCkey}
                      onInput={(e, v) => setTypedCkey(v)}
                      style={term({ fontSize: '11px' })} />
                  </LabeledList.Item>
                </LabeledList>
                <Box mt={1}>
                  <Button
                    content="Use typed ckey"
                    disabled={!typedCkey}
                    onClick={() => act('type_ckey', { ckey: typedCkey })}
                    style={term({ fontSize: '11px' })} />
                </Box>
              </Stack.Item>
              <Stack.Item>
                <LabeledList>
                  <LabeledList.Item label="SCP">
                    <Dropdown
                      width="100%"
                      options={designations.map((d) => 'SCP-' + d)}
                      displayText={pending_designation ? 'SCP-' + pending_designation : 'Select SCP...'}
                      selected={pending_designation ? 'SCP-' + pending_designation : undefined}
                      onSelected={(value) => act('pick_designation', { designation: value.replace('SCP-', '') })}
                      style={term({ fontSize: '11px' })} />
                  </LabeledList.Item>
                </LabeledList>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="user-slash"
                  content={ready ? `BAN ${pending_ckey} FROM SCP-${pending_designation}` : 'PICK PLAYER AND SCP'}
                  color={ready ? 'bad' : undefined}
                  disabled={!ready}
                  fluid
                  onClick={() => act('ban')}
                  style={term({ fontSize: '12px' })} />
              </Stack.Item>
            </Stack>
          </Section>

          <Section title={`Active Bans (${entries.length})`} style={term({ border: `1px solid ${C.border}`, marginTop: '8px' })}>
            {entries.length === 0 ? (
              <Box style={term({ color: C.dim, textAlign: 'center' })}>
                No bans on file.
              </Box>
            ) : (
              <LabeledList>
                {entries.map((e, i) => (
                  <LabeledList.Item key={i} label={'SCP-' + e.designation}>
                    <Box style={{ color: '#e8e8e8', display: 'inline-block', minWidth: '160px' }}>{e.ckey}</Box>
                    <Box style={{ color: C.dim, fontSize: '9px', display: 'inline-block', mr: '8px' }}>by {e.set_by}</Box>
                    <Button
                      icon="user-check"
                      content="Unban"
                      color="good"
                      onClick={() => act('unban', { ckey: e.ckey, designation: e.designation })} />
                  </LabeledList.Item>
                ))}
              </LabeledList>
            )}
          </Section>
        </Box>
      </Window.Content>
    </Window>
  );
};
