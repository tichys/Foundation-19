import { useBackend } from '../backend';
import { Box, Section } from '../components';
import { Window } from '../layouts';

export const RoundChronicle = (props, context) => {
  const { data } = useBackend(context);
  const {
    epithet = 'Foundation Round Chronicle',
    subtitle = '',
    sections = [],
  } = data;

  return (
    <Window width={760} height={640}>
      <Window.Content scrollable>
        <Section>
          <Box bold fontSize="1.4em">
            {epithet}
          </Box>
          {!!subtitle && (
            <Box color="label" mt={0.5}>
              {subtitle}
            </Box>
          )}
        </Section>
        {sections.map((section, index) => (
          <Section key={index} title={section.title}>
            {(section.lines || []).map((line, lineIndex) => (
              <Box key={lineIndex} mb={0.5}>
                {line}
              </Box>
            ))}
          </Section>
        ))}
      </Window.Content>
    </Window>
  );
};
