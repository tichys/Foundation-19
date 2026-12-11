import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';
import { GasmixParser } from './common/GasmixParser';

const MODE_NAMES = ['Default', 'Moles & Volume', 'Gas Traits'];

export const GasAnalyzer = (props, context) => {
  const { act, data } = useBackend(context);
  const { gasmixes = [], mode = 0 } = data;

  return (
    <Window theme="scp_terminal" width={520} height={480}>
      <Window.Content scrollable>
        <Section
          title="Scan Mode"
          buttons={
            <Button
              icon="sync"
              content={MODE_NAMES[mode] || 'Default'}
              onClick={() => act('switchmode')}
            />
          }>
          <Box style={{ color: '#6a6a70', fontSize: '10px' }}>
            Run the analyzer over a gas source, then reopen this panel to view
            the results.
          </Box>
        </Section>
        {gasmixes.length === 0 ? (
          <Section title="No Data">
            <Box style={{ color: '#6a6a70' }}>
              No scan data. Scan a gas source first.
            </Box>
          </Section>
        ) : (
          gasmixes.map((gasmix) => (
            <Section key={gasmix.reference} title={gasmix.name || 'Gas Mixture'}>
              <GasmixParser gasmix={gasmix} />
            </Section>
          ))
        )}
      </Window.Content>
    </Window>
  );
};
