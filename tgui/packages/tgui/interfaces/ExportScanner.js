import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

export const ExportScanner = (props, context) => {
  const { act, data } = useBackend(context);
  const items = data.items || [];
  const currency = data.currency || '';

  return (
    <Window theme="scp_terminal" width={520} height={560}>
      <Window.Content scrollable>
        <Section
          title="Scan Log"
          buttons={
            <Button
              icon="trash"
              content="Clear"
              color="bad"
              onClick={() => act('clear')}
            />
          }>
          {items.length === 0 ? (
            <Box style={{ color: '#6a6a70' }}>
              No items scanned. Use the scanner on an item.
            </Box>
          ) : (
            items.map((item, i) => (
              <Box
                key={i}
                mb={1}
                style={{ borderBottom: '1px solid #2a2a30', paddingBottom: '4px' }}>
                <Box bold>
                  {item.name}
                  {item.amount > 1 ? ` x${item.amount}` : ''}
                </Box>
                <Box style={{ color: '#d4a017' }}>
                  {item.value} {currency}
                </Box>
                {(item.bounties || []).map((bounty, j) => (
                  <Box
                    key={j}
                    style={{ color: '#44ff44', fontSize: '10px' }}>
                    Bounty: {bounty.name} — {bounty.remaining} more for +
                    {bounty.reward} pts
                  </Box>
                ))}
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
