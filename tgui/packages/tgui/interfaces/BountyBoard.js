import { useBackend } from '../backend';
import { Box, ProgressBar, Section } from '../components';
import { Window } from '../layouts';
import { ProgramExitButtons } from './common/ProgramExitButtons';

export const BountyBoard = (props, context) => {
  const { act, data } = useBackend(context);
  const bounties = data.bounties || [];
  const showExit = data && data.PC_showexitprogram;

  return (
    <Window
      theme="scp_terminal"
      width={560}
      height={620}
      buttons={showExit ? <ProgramExitButtons act={act} /> : undefined}>
      <Window.Content scrollable>
        <Section title="Export Bounties">
          <Box mb={1} style={{ color: '#d4a017' }}>
            Available supply points: {data.points}
          </Box>
          <Box mb={1} style={{ color: '#6a6a70', fontSize: '10px' }}>
            Deliver the requested items inside crates loaded on the export
            shuttle. Progress is credited when the shuttle is sold.
          </Box>
          {bounties.length === 0 ? (
            <Box style={{ color: '#6a6a70' }}>No active bounties.</Box>
          ) : (
            bounties.map((bounty, i) => (
              <Box
                key={i}
                mb={1}
                style={{ borderBottom: '1px solid #2a2a30', paddingBottom: '4px' }}>
                <Box bold>
                  {bounty.name}{' '}
                  <Box inline style={{ color: '#44ff44' }}>
                    (+{bounty.reward} pts)
                  </Box>
                </Box>
                <Box style={{ color: '#6a6a70', fontSize: '10px' }}>
                  {bounty.description}
                </Box>
                <Box mt={0.5}>
                  <ProgressBar
                    value={
                      bounty.required ? bounty.progress / bounty.required : 0
                    }
                  />
                </Box>
                <Box style={{ fontSize: '10px' }}>
                  {bounty.progress} / {bounty.required}
                </Box>
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
