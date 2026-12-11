import { useBackend } from '../backend';
import { Box, Section } from '../components';
import { Window } from '../layouts';
import { ProgramExitButtons } from './common/ProgramExitButtons';

export const SiteMap = (props, context) => {
  const { act, data } = useBackend(context);
  const showExit = data && data.PC_showexitprogram;
  const deck = data.z !== undefined ? ` — Deck ${data.z}` : '';

  return (
    <Window
      theme="scp_terminal"
      width={600}
      height={680}
      buttons={showExit ? <ProgramExitButtons act={act} /> : undefined}>
      <Window.Content scrollable>
        <Section title={'Facility Map' + deck}>
          <Box mb={1} style={{ color: '#6a6a70', fontSize: '10px' }}>
            {data.x !== undefined
              ? `Your position: ${data.x}, ${data.y}, ${data.z}`
              : 'Position unavailable.'}
          </Box>
          {data.map_image ? (
            <img
              src={'data:image/png;base64,' + data.map_image}
              style={{ width: '100%', imageRendering: 'pixelated' }}
            />
          ) : (
            <Box style={{ color: '#6a6a70' }}>
              No map data available for this deck.
            </Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
