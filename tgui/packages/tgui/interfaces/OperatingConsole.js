import { useBackend } from '../backend';
import { Box, Section } from '../components';
import { Window } from '../layouts';

const C = {
  bg: '#0a0a0c',
  panel: '#111114',
  border: '#2a2a30',
  amber: '#c2960e',
  text: '#c8c8c8',
  textDim: '#7a7a80',
  mono: 'Consolas, monospace',
};

export const OperatingConsole = (props, context) => {
  const { data } = useBackend(context);
  const { has_patient, patient, scan, procedures = [] } = data;
  const scanHtml = Array.isArray(scan) ? scan.join('') : scan || '';

  return (
    <Window width={520} height={560}>
      <Window.Content scrollable>
        <Box
          style={{
            background: C.bg,
            minHeight: '100%',
            padding: '10px',
            fontFamily: C.mono,
            color: C.text,
          }}>
          <Box
            style={{
              borderBottom: '2px solid ' + C.amber,
              paddingBottom: '6px',
              marginBottom: '10px',
            }}>
            <Box
              style={{
                color: C.amber,
                letterSpacing: '0.15em',
                fontWeight: 'bold',
              }}>
              PATIENT MONITORING
            </Box>
          </Box>

          <Section
            title="Patient Information"
            style={{ border: '1px solid ' + C.border }}>
            {has_patient ? (
              <>
                <Box mb={1} style={{ color: C.amber }}>
                  {patient}
                </Box>
                <Box dangerouslySetInnerHTML={{ __html: scanHtml }} />
              </>
            ) : (
              <Box style={{ color: C.textDim }}>No Patient Detected</Box>
            )}
          </Section>

          {has_patient && procedures.length > 0 ? (
            <Section
              title="Surgery Procedures"
              style={{ border: '1px solid ' + C.border, marginTop: '8px' }}>
              {procedures.map((proc, i) => (
                <Box key={i} mb={0.5}>
                  <Box inline style={{ color: C.amber }}>
                    {proc.name}
                  </Box>
                  {proc.tools && proc.tools.length ? (
                    <Box
                      inline
                      style={{ color: C.textDim, marginLeft: '6px' }}>
                      ({proc.tools.join(', ')})
                    </Box>
                  ) : null}
                </Box>
              ))}
            </Section>
          ) : null}
        </Box>
      </Window.Content>
    </Window>
  );
};
