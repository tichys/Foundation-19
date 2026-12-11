/* eslint react/no-danger: "off" */
import { useBackend } from '../backend';
import { Box, Button, Section, Table } from '../components';
import { NtosWindow } from '../layouts';

export const NtosWordProcessor = (props, context) => {
  const { act, data } = useBackend(context);

  const {
    PC_device_theme,
    error,
    browsing,
    files,
    usbconnected,
    usbfiles,
    filename,
    filedata,
    redact_mode,
    redact_charges,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme}>
      <NtosWindow.Content scrollable>
        {(error && (
          <Box color="bad">
            <h2>An Error has occured:</h2>
            Additional Information: {error}
            Please try again. If the problem persists, contact your system
            administrator for assistance.
            <Button
              icon="arrow-left"
              content="Back to menu"
              onClick={() => act('PRG_backtomenu')}
            />
          </Box>
        )) ||
          (browsing && (
            <Section
              title="File Browser"
              buttons={
                <Button
                  icon="arrow-left"
                  content="Back to editor"
                  onClick={() => act('PRG_closebrowser')}
                />
              }
            >
              <Section title="Available documents (local)" level={2}>
                <Table>
                  <Table.Row header>
                    <Table.Cell>Name</Table.Cell>
                    <Table.Cell>Size (GQ)</Table.Cell>
                    <Table.Cell collapsing />
                  </Table.Row>
                  {files.map((file, i) => (
                    <Table.Row key={i}>
                      <Table.Cell>{file.name}</Table.Cell>
                      <Table.Cell>{file.size}</Table.Cell>
                      <Table.Cell collapsing>
                        <Button
                          icon="file-word"
                          onClick={() =>
                            act('PRG_openfile', { PRG_openfile: file.name })
                          }
                        >
                          Open
                        </Button>
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              </Section>
            </Section>
          )) || (
            <Section title={'Document: ' + filename}>
              <Box>
                <Button onClick={() => act('PRG_newfile')}>New</Button>
                <Button onClick={() => act('PRG_loadmenu')}>Load</Button>
                <Button onClick={() => act('PRG_savefile')}>Save</Button>
                <Button onClick={() => act('PRG_saveasfile')}>Save As</Button>
              </Box>
              <Box>
                <Button onClick={() => act('PRG_editfile')}>Edit</Button>
                <Button onClick={() => act('PRG_txtrpeview')}>Preview</Button>
                <Button onClick={() => act('PRG_taghelp')}>
                  Formatting Help
                </Button>
                <Button
                  disabled={!filedata}
                  onClick={() => act('PRG_printfile')}
                >
                  Print
                </Button>
              </Box>
              {/* This dangerouslySetInnerHTML is only ever passed data that has passed through pencode2html
               * It should be safe enough to support pencode in this way.
               */}
              {redact_mode ? (
                <Box mt={1} mb={1} bold color="bad">
                  REDACTION MODE — click any word to permanently black it out (
                  {redact_charges} charges left)
                </Box>
              ) : null}
              <Section mt={1}>
                <div
                  onClick={(event) => {
                    const el =
                      event.target.closest &&
                      event.target.closest('[data-nw-redact]');
                    if (el) {
                      event.preventDefault();
                      const idx = parseInt(el.getAttribute('data-index'), 10);
                      if (!isNaN(idx)) {
                        act('PRG_redact', { index: idx });
                      }
                    }
                  }}
                  dangerouslySetInnerHTML={{ __html: filedata }}
                />
              </Section>
            </Section>
          )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
