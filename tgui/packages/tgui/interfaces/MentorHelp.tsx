import { useBackend } from '../backend';
import { Box, Button, Flex, Section } from '../components';
import { Window } from '../layouts';

type RequestMessage = {
  from: string;
  text: string;
  time: string;
  mentor: boolean;
};

type RequestData = {
  id: number;
  owner_ckey: string;
  owner_name: string;
  status: string;
  claimed_by: string | null;
  opened_at: string;
  last_activity: string;
  messages: RequestMessage[];
};

type Data = {
  muted: boolean;
  requests: RequestData[];
};

export const MentorHelp = (props, context) => {
  const { act, data } = useBackend<Data>(context);
  const requests = Array.isArray(data.requests) ? data.requests : [];

  return (
    <Window width={640} height={680} resizable title="Mentor Help">
      <Window.Content scrollable>
        <Section title="Mentor Help Inbox">
          <Flex align="center" wrap="wrap">
            <Flex.Item mr={1}>
              <Button
                icon="question"
                color="good"
                content="Ask Mentors"
                disabled={data.muted}
                onClick={() => act('send_message')}
              />
            </Flex.Item>
            <Flex.Item mr={1}>
              <Button
                icon="sync"
                content="Refresh"
                onClick={() => act('refresh')}
              />
            </Flex.Item>
            {data.muted ? (
              <Flex.Item color="bad">You are muted from mentorhelp.</Flex.Item>
            ) : (
              <Flex.Item color="label">
                Your requests and mentor replies stay available here even if chat
                scrolls past them.
              </Flex.Item>
            )}
          </Flex>
        </Section>

        {requests.length === 0 ? (
          <Section title="Requests">
            <Box color="label">
              No mentor help requests yet. Use Ask Mentors or the Mhelp verb.
            </Box>
          </Section>
        ) : (
          requests.map((request) => (
            <Section
              key={request.id}
              title={`Request #${request.id} - ${request.status}${
                request.claimed_by ? ` (${request.claimed_by})` : ''
              }`}>
              <Flex align="center" mb={0.5}>
                <Flex.Item grow={1} color="label">
                  Opened {request.opened_at}; last activity{' '}
                  {request.last_activity}
                </Flex.Item>
                {request.status !== 'closed' ? (
                  <Flex.Item>
                    <Button
                      icon="reply"
                      color="good"
                      content="Reply"
                      onClick={() =>
                        act('reply_request', { id: request.id })
                      }
                    />
                  </Flex.Item>
                ) : null}
              </Flex>
              {(request.messages || []).map((message, index) => (
                <Box key={index} mb={0.5}>
                  <Box inline color="label">
                    [{message.time}] {message.from}
                    {message.mentor ? ' (mentor)' : ''}:
                  </Box>{' '}
                  {message.text}
                </Box>
              ))}
            </Section>
          ))
        )}
      </Window.Content>
    </Window>
  );
};
