import { useBackend } from '../backend';
import { Box, Button, Flex, Section } from '../components';
import { Window } from '../layouts';

export const TicketPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const tickets = Array.isArray(data?.tickets) ? data.tickets : [];
  const open = data?.open && typeof data.open === 'object' ? data.open : null;
  const messages = Array.isArray(open?.messages) ? open.messages : [];

  return (
    <Window width={1024} height={768} resizable>
      <Window.Content scrollable>
        <Flex>
          <Flex.Item width="50%" pr={1}>
            <Section title={'Tickets (' + tickets.length + ')'}>
              {tickets.length === 0 ? (
                <Box color="label">No tickets.</Box>
              ) : (
                tickets.map((ticket, i) => (
                  <Box
                    key={ticket?.ref || ticket?.id || i}
                    mb={1}
                    style={{
                      borderTop: '1px solid rgba(255,255,255,0.1)',
                      paddingTop: '4px',
                    }}
                  >
                    <Box
                      style={{ fontStyle: ticket?.is_selected ? 'italic' : 'normal' }}
                    >
                      Ticket #{ticket?.id} - {ticket?.owner || 'Unknown'}
                      {ticket?.connected ? '' : ' (DC)'}
                    </Box>
                    <Box color="label">{ticket?.status || 'Unknown'}</Box>
                    <Box mt={0.5}>
                      <Button
                        content="VIEW"
                        mr={0.5}
                        onClick={() => act('view', { ref: ticket?.ref })}
                      />
                      {ticket?.open ? (
                        <Button
                          content="PM"
                          mr={0.5}
                          onClick={() => act('pm', { ref: ticket?.ref })}
                        />
                      ) : null}
                      {ticket?.can_take ? (
                        <Button
                          content={ticket.take_label}
                          mr={0.5}
                          onClick={() => act('take', { ref: ticket?.ref })}
                        />
                      ) : null}
                      {ticket?.can_close ? (
                        <Button
                          content="CLOSE"
                          color="bad"
                          onClick={() => act('close', { ref: ticket?.ref })}
                        />
                      ) : null}
                    </Box>
                  </Box>
                ))
              )}
            </Section>
          </Flex.Item>
          <Flex.Item width="50%">
            {open ? (
              <Section title={'Messages for ticket #' + open.id}>
                <Button
                  content="Close view"
                  icon="times"
                  mb={1}
                  onClick={() => act('unview')}
                />
                {messages.length === 0 ? (
                  <Box color="label">No messages to display.</Box>
                ) : (
                  messages.map((msg, i) => (
                    <Box key={i} mb={0.5}>
                      [{msg?.time}] {msg?.from} -&gt; {msg?.to}: {msg?.msg}
                    </Box>
                  ))
                )}
              </Section>
            ) : (
              <Section title="Messages">
                <Box color="label">
                  Select a ticket to view its messages.
                </Box>
              </Section>
            )}
          </Flex.Item>
        </Flex>
      </Window.Content>
    </Window>
  );
};
