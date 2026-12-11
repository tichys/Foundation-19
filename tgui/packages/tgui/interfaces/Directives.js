import { useBackend } from '../backend';
import { Box, Section } from '../components';
import { Window } from '../layouts';
import { ProgramExitButtons } from './common/ProgramExitButtons';

export const Directives = (props, context) => {
  const { act, data } = useBackend(context);
  const showExit = data && data.PC_showexitprogram;
  const objectives = data.objectives || [];

  return (
    <Window
      theme="scp_terminal"
      width={560}
      height={560}
      buttons={showExit ? <ProgramExitButtons act={act} /> : undefined}>
      <Window.Content scrollable>
        <Section title="Command Directive">
          {data.name ? (
            <>
              <Box bold fontSize="16px" style={{ color: '#d4a017' }}>
                {data.name}
              </Box>
              <Box mt={1} style={{ color: '#c8c8c8' }}>
                {data.description}
              </Box>
              <Box mt={2} style={{ color: '#d4a017', fontSize: '10px' }}>
                OBJECTIVES
              </Box>
              {objectives.map((objective, i) => (
                <Box key={i} mt={0.5}>
                  • {objective}
                </Box>
              ))}
            </>
          ) : (
            <Box style={{ color: '#6a6a70' }}>
              No directive has been assigned for this shift.
            </Box>
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
