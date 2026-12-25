import { useBackend } from '../backend';
import { Box, Button, Flex, Section, TextArea } from '../components';
import { Window } from '../layouts';

const C = {
  bg: '#0a0a0c',
  panel: '#111114',
  border: '#2a2a30',
  amber: '#c2960e',
  text: '#c8c8c8',
  textDim: '#7a7a80',
  bad: '#c0392b',
  good: '#4caf50',
  mono: 'Consolas, monospace',
};

const renderOption = (label, selected, crossed, onClick) => (
  <Box key={label} mb={0.5}>
    <Button.Checkbox
      checked={selected === label}
      content={crossed.includes(label) && selected !== label
        ? <s>{label}</s>
        : label}
      onClick={onClick}
    />
  </Box>
);

export const ArtifactForm = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    origins = [],
    types = [],
    triggers = [],
    artifact_origin,
    artifact_type,
    artifact_triggers,
    artifact_faults,
    artifact_details,
    crossed = [],
    has_pen,
    attached,
    attached_name,
    last_analysis,
    last_analysis_errors,
  } = data;

  return (
    <Window width={620} height={760} resizable>
      <Window.Content scrollable>
        <Box style={{ background: C.bg, minHeight: '100%', padding: '10px', fontFamily: C.mono, color: C.text }}>
          <Box style={{ borderBottom: '2px solid ' + C.border, paddingBottom: '6px', marginBottom: '10px' }}>
            <Box style={{ color: C.amber, letterSpacing: '0.15em', fontWeight: 'bold' }}>
              ANOMALY CLASSIFICATION FORM
            </Box>
          </Box>

          {!has_pen && (
            <Box style={{ color: C.bad, marginBottom: '8px' }}>
              You need a pen in hand to write on this form.
            </Box>
          )}

          <Section title="Attachment" style={{ border: '1px solid ' + C.border }}>
            {attached ? (
              <Box>
                <Box style={{ color: C.text }}>Attached to: {attached_name}</Box>
                <Box mt={1}>
                  <Button inline content="Detach Form" onClick={() => act('detach')} />
                </Box>
              </Box>
            ) : (
              <Box style={{ color: C.textDim }}>
                Not attached to an artifact. Stick the form onto one to record a classification.
              </Box>
            )}
            {attached && (
              <Box mt={1} style={{ color: last_analysis_errors ? C.amber : C.good }}>
                Verified fields: {last_analysis}/3
                {last_analysis_errors ? ' (unverified: ' + last_analysis_errors + ')' : ''}
              </Box>
            )}
          </Section>

          <Section title="Artifact Origin" style={{ border: '1px solid ' + C.border }}>
            <Flex wrap="wrap">
              {origins.map((x) => renderOption(
                x,
                artifact_origin,
                crossed,
                () => act('origin', { value: x }),
              ))}
            </Flex>
          </Section>

          <Section title="Artifact Type" style={{ border: '1px solid ' + C.border }}>
            <Flex wrap="wrap">
              {types.map((x) => renderOption(
                x,
                artifact_type,
                crossed,
                () => act('type', { value: x }),
              ))}
            </Flex>
          </Section>

          <Section title="Artifact Trigger (if applicable)" style={{ border: '1px solid ' + C.border }}>
            <Flex wrap="wrap">
              {triggers.map((x) => renderOption(
                x,
                artifact_triggers,
                crossed,
                () => act('trigger', { value: x }),
              ))}
            </Flex>
          </Section>

          <Section title="Artifact Faults" style={{ border: '1px solid ' + C.border }}>
            <TextArea
              value={artifact_faults}
              fluid
              height={5}
              onChange={(e, v) => act('fault', { value: v })}
            />
          </Section>

          <Section title="Additional Information" style={{ border: '1px solid ' + C.border }}>
            <TextArea
              value={artifact_details}
              fluid
              height={8}
              onChange={(e, v) => act('detail', { value: v })}
            />
          </Section>
        </Box>
      </Window.Content>
    </Window>
  );
};
