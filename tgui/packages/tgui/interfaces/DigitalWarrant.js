import { useBackend } from '../backend';
import { Box, Button, Flex, Section } from '../components';
import { Window } from '../layouts';
import { ProgramExitButtons } from './common/ProgramExitButtons';

const WarrantRow = (props, context) => {
  const { act } = useBackend(context);
  const { warrant } = props;
  const isArrest = warrant.arrestsearch === 'arrest';
  return (
    <Flex align="center" mb={0.5}>
      <Box style={{ flex: 1 }}>
        <Box style={{ color: '#e8e8e8' }}>
          {warrant.warrantname || 'Unnamed warrant'}
        </Box>
        <Box style={{ color: '#6a6a70', fontSize: '10px' }}>
          {warrant.charges || 'No charges listed'}
        </Box>
      </Box>
      <Box
        mr={1}
        style={{ color: isArrest ? '#cc2222' : '#d4a017', fontSize: '10px' }}>
        {isArrest ? 'ARREST' : 'SEARCH'}
      </Box>
      <Button
        icon="folder-open"
        content="Open"
        onClick={() => act('editwarrant', { editwarrant: warrant.id })}
      />
      <Button
        icon="print"
        content="Print"
        onClick={() => act('printwarrant', { printwarrant: warrant.id })}
      />
      {warrant.archived ? (
        <Button
          icon="undo"
          content="Restore"
          onClick={() => act('restore', { restore: warrant.id })}
        />
      ) : (
        <Button
          icon="archive"
          content="Archive"
          onClick={() => act('sendtoarchive', { sendtoarchive: warrant.id })}
        />
      )}
      <Button
        icon="trash"
        content="Delete"
        color="bad"
        onClick={() => act('deletewarrant', { deletewarrant: warrant.id })}
      />
    </Flex>
  );
};

export const DigitalWarrant = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    warrantname,
    warrantjob,
    warrantcharges,
    warrantauth,
    warrantidauth,
    type,
  } = data;
  const arrestwarrants = data.arrestwarrants || [];
  const searchwarrants = data.searchwarrants || [];
  const archivedwarrants = data.archivedwarrants || [];
  const showExit = data && data.PC_showexitprogram;

  const editing = warrantname !== undefined;
  const isArrest = type === 'arrest';

  return (
    <Window
      theme="scp_terminal"
      width={740}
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
              DIGITAL WARRANT CONSOLE
            </Box>
            <Box style={{ color: '#6a6a70', fontSize: '9px' }}>
              SECURITY DIRECTIVE MANAGEMENT
            </Box>
          </Box>

          {editing ? (
            <Section title={isArrest ? 'Arrest Warrant' : 'Search Warrant'}>
              <Box style={{ color: '#d4a017', fontSize: '10px' }}>
                SUSPECT
              </Box>
              <Box style={{ color: '#e8e8e8' }}>{warrantname}</Box>
              <Box style={{ color: '#6a6a70', fontSize: '10px' }}>
                {warrantjob}
              </Box>
              <Box mt={1} style={{ color: '#d4a017', fontSize: '10px' }}>
                CHARGES
              </Box>
              <Box style={{ whiteSpace: 'pre-wrap' }}>
                {warrantcharges || 'No charges listed'}
              </Box>
              <Box
                mt={1}
                style={{
                  color: warrantauth ? '#44ff44' : '#d4a017',
                  fontSize: '10px',
                }}>
                AUTHORIZATION
              </Box>
              <Box
                style={{ color: warrantauth ? '#44ff44' : '#d4a017' }}>
                {warrantauth || 'PENDING AUTHORIZATION'}
              </Box>
              {isArrest ? (
                <>
                  <Box mt={1} style={{ color: '#d4a017', fontSize: '10px' }}>
                    ACCESS AUTHORIZATION
                  </Box>
                  <Box
                    style={{ color: warrantidauth ? '#44ff44' : '#d4a017' }}>
                    {warrantidauth || 'PENDING AUTHORIZATION'}
                  </Box>
                </>
              ) : null}
              <Flex wrap="wrap" mt={2}>
                <Button
                  icon="user"
                  content="Change Suspect"
                  onClick={() => act('editwarrantname')}
                />
                <Button
                  icon="user-plus"
                  content="Custom Suspect"
                  onClick={() => act('editwarrantnamecustom')}
                />
                <Button
                  icon="pen"
                  content="Edit Charges"
                  onClick={() => act('editwarrantcharges')}
                />
                <Button
                  icon="signature"
                  content="Authorize"
                  onClick={() => act('editwarrantauth')}
                />
                {isArrest ? (
                  <Button
                    icon="key"
                    content="Authorize Access"
                    onClick={() => act('editwarrantidauth')}
                  />
                ) : null}
                <Button
                  icon="save"
                  content="Save"
                  color="good"
                  onClick={() => act('savewarrant')}
                />
                <Button
                  icon="print"
                  content="Print"
                  onClick={() => act('printwarrant')}
                />
                <Button
                  icon="trash"
                  content="Delete"
                  color="bad"
                  onClick={() => act('deletewarrant')}
                />
                <Button
                  icon="arrow-left"
                  content="Back"
                  onClick={() => act('sw_menu')}
                />
              </Flex>
            </Section>
          ) : (
            <Box>
              <Section
                title="Arrest Warrants"
                buttons={
                  <Button
                    icon="plus"
                    content="New Arrest Warrant"
                    color="good"
                    onClick={() => act('addwarrant', { addwarrant: 'arrest' })}
                  />
                }>
                {arrestwarrants.map((w, i) => (
                  <WarrantRow key={i} warrant={w} />
                ))}
                {arrestwarrants.length === 0 ? (
                  <Box style={{ color: '#6a6a70' }}>
                    No active arrest warrants.
                  </Box>
                ) : null}
              </Section>
              <Section
                title="Search Warrants"
                buttons={
                  <Button
                    icon="plus"
                    content="New Search Warrant"
                    color="good"
                    onClick={() => act('addwarrant', { addwarrant: 'search' })}
                  />
                }>
                {searchwarrants.map((w, i) => (
                  <WarrantRow key={i} warrant={w} />
                ))}
                {searchwarrants.length === 0 ? (
                  <Box style={{ color: '#6a6a70' }}>
                    No active search warrants.
                  </Box>
                ) : null}
              </Section>
              <Section title="Archived">
                {archivedwarrants.map((w, i) => (
                  <WarrantRow key={i} warrant={w} />
                ))}
                {archivedwarrants.length === 0 ? (
                  <Box style={{ color: '#6a6a70' }}>Archive empty.</Box>
                ) : null}
              </Section>
            </Box>
          )}
        </Box>
      </Window.Content>
    </Window>
  );
};
