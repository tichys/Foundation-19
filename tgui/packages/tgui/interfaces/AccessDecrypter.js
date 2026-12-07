import { useBackend } from '../backend';
import { Box, Button, Flex, NoticeBox, ProgressBar, Section } from '../components';
import { Window } from '../layouts';
import { ProgramExitButtons } from './common/ProgramExitButtons';

const AccessButton = (props, context) => {
  const { act } = useBackend(context);
  const { access } = props;
  const blocked = !!access.blocked && !access.allowed;
  return (
    <Flex.Item mr={0.5} mb={0.5}>
      <Button
        content={access.desc}
        color={access.allowed ? 'good' : blocked ? 'bad' : undefined}
        disabled={!!access.allowed || blocked}
        tooltip={
          access.allowed
            ? 'Already present on this card'
            : blocked
              ? 'Encryption too strong for your skill level'
              : 'Decrypt this access onto the card'
        }
        onClick={() => act('PRG_execute', { PRG_execute: access.ref })}
      />
    </Flex.Item>
  );
};

export const AccessDecrypter = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    message,
    running,
    rate,
    progress = 0,
    dos_strings = [],
    regions = [],
    card_name,
  } = data;
  const showExit = data && data.PC_showexitprogram;

  return (
    <Window
      theme="scp_terminal"
      width={640}
      height={680}
      buttons={showExit ? <ProgramExitButtons act={act} /> : undefined}>
      <Window.Content scrollable>
        <Box
          style={{
            background: '#0a0a0c',
            minHeight: '100%',
            padding: '10px',
            fontFamily: '"Consolas", monospace',
            color: '#c8c8c8',
          }}>
          <Box
            style={{
              borderBottom: '2px solid #6b0000',
              paddingBottom: '6px',
              marginBottom: '10px',
            }}>
            <Box
              style={{
                color: '#d4a017',
                letterSpacing: '0.15em',
                fontWeight: 'bold',
              }}>
              ACCESS DECRYPTER
            </Box>
            <Box style={{ color: '#6a6a70', fontSize: '9px' }}>
              UNAUTHORIZED RFID CLONING TOOL
            </Box>
          </Box>

          {message ? <NoticeBox danger>{message}</NoticeBox> : null}

          {running ? (
            <Section title="Decrypting...">
              <Box style={{ color: '#d4a017', mb: 1 }}>
                Decryption rate: {rate} GQ/s
              </Box>
              <Box mb={1}>
                <ProgressBar value={progress / 100} />
              </Box>
              {dos_strings.map((line, i) => (
                <Box
                  key={i}
                  style={{
                    fontFamily: '"Consolas", monospace',
                    whiteSpace: 'pre',
                    fontSize: '10px',
                    color: '#44ff44',
                  }}>
                  {line}
                </Box>
              ))}
              <Button
                icon="stop"
                content="Halt"
                color="bad"
                mt={1}
                onClick={() => act('PRG_reset')}
              />
            </Section>
          ) : card_name ? (
            <Section title={'Card: ' + card_name}>
              <Box style={{ color: '#6a6a70', fontSize: '10px', mb: 1 }}>
                Click an access to decrypt it onto the inserted card. Green
                accesses are already present; red accesses are too strongly
                encrypted for your current skill.
              </Box>
              {regions.map((region) => (
                <Box key={region.name} mb={1}>
                  <Box style={{ color: '#d4a017', mb: 0.5 }}>
                    {region.name}
                  </Box>
                  <Flex wrap="wrap">
                    {region.accesses.map((acc) => (
                      <AccessButton key={acc.ref} access={acc} />
                    ))}
                  </Flex>
                </Box>
              ))}
              <Button
                icon="stop"
                content="Clear"
                mt={1}
                onClick={() => act('PRG_reset')}
              />
            </Section>
          ) : (
            <Section title="No Card">
              <Box style={{ color: '#6a6a70' }}>
                Insert an RFID card into the device to begin decryption.
              </Box>
            </Section>
          )}
        </Box>
      </Window.Content>
    </Window>
  );
};
