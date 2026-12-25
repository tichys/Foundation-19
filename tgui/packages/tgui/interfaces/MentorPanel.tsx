import { Component } from 'inferno';
import { useBackend } from '../backend';
import {
  Box,
  Button,
  Flex,
  Input,
  LabeledList,
  Section,
  Tabs,
} from '../components';
import { Window } from '../layouts';

type NoteData = {
  author: string;
  text: string;
  time: string;
};

type MentorRecordData = {
  ckey: string;
  rank: number;
  rank_label: string;
  active: boolean;
  online: boolean;
  added_by: string;
  added_at: string;
  promoted_at: string;
  trial_started_at: string;
  trial_days: number;
  trial_eligible: boolean;
  trial_flagged_ready: boolean;
  trial_status: string;
  last_active_at: string;
  time_online_hours: number;
  rounds_active: number;
  requests_handled: number;
  replies_sent: number;
  notes: NoteData[];
};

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

type OnlineMentorData = {
  ckey: string;
  rankLabel: string;
  name: string;
};

type AuditData = {
  time: string;
  actor: string;
  action: string;
  target: string;
  details: string;
};

type MemoData = {
  ckey: string;
  text: string;
};

type Data = {
  myCkey: string;
  rank: number;
  rankLabel: string;
  isMentor: boolean;
  isAdmin: boolean;
  own: MentorRecordData | null;
  trialDaysRequired: number;
  trialInteractionsRequired: number;
  canViewRoster: boolean;
  canViewNotes: boolean;
  canAddNotes: boolean;
  canViewAudit: boolean;
  canFullAudit: boolean;
  canReviewTrial: boolean;
  canManageRoster: boolean;
  canManageMute: boolean;
  canEditMemo: boolean;
  onlineMentors: OnlineMentorData[];
  requests: RequestData[];
  roster: MentorRecordData[];
  audit: AuditData[];
  memos: MemoData[];
};

const RANK_LABELS: Record<number, string> = {
  1: 'Trial Mentor',
  2: 'Mentor',
  3: 'Senior Mentor',
  4: 'Head Mentor',
};

export class MentorPanel extends Component {
  constructor() {
    super();
    this.state = {
      tab: 'overview',
      selected: null,
      newCkey: '',
      newRank: 1,
    };
  }

  render() {
    const { act, data } = useBackend<Data>(this.context);
    const { tab: rawTab, selected, newCkey, newRank } = this.state as any;
    const requests = Array.isArray(data.requests) ? data.requests : [];
    const openRequests = requests.filter(
      (request) => request.status !== 'closed'
    ).length;
    const roster = Array.isArray(data.roster) ? data.roster : [];
    const audit = Array.isArray(data.audit) ? data.audit : [];
    const memos = Array.isArray(data.memos) ? data.memos : [];
    const onlineMentors = Array.isArray(data.onlineMentors)
      ? data.onlineMentors
      : [];
    const tabs: string[] = ['overview', 'requests'];
    if (data.canViewRoster) {
      tabs.push('roster');
    }
    if (data.canViewAudit) {
      tabs.push('audit');
    }
    tabs.push('memo');
    const tab = tabs.includes(rawTab) ? rawTab : 'overview';
    const selectedRecord =
      roster.find((record) => record.ckey === selected) || null;

    return (
      <Window width={820} height={760} resizable title="Mentor Program">
        <Window.Content scrollable>
          <Section title="Mentor Program">
            <Flex align="center" wrap="wrap">
              <Flex.Item mr={2}>
                <Box bold>{data.rankLabel || 'None'}</Box>
              </Flex.Item>
              <Flex.Item mr={2} color="label">
                Online mentors: {onlineMentors.length}
              </Flex.Item>
              <Flex.Item mr={2} color="label">
                Open requests: {openRequests}
              </Flex.Item>
              <Flex.Item>
                <Button
                  icon="sync"
                  content="Refresh"
                  onClick={() => act('refresh')}
                />
              </Flex.Item>
            </Flex>
          </Section>

          <Tabs>
            {tabs.map((tabName) => (
              <Tabs.Tab
                key={tabName}
                selected={tab === tabName}
                onClick={() => this.setState({ tab: tabName })}>
                {tabName === 'requests'
                  ? `Requests (${openRequests})`
                  : tabName === 'roster'
                    ? `Roster (${roster.length})`
                    : tabName[0].toUpperCase() + tabName.slice(1)}
              </Tabs.Tab>
            ))}
          </Tabs>

          {tab === 'overview' ? (
            <Box>
              <Section title="Your Mentor Status">
                {data.own ? (
                  <LabeledList>
                    <LabeledList.Item label="Rank">
                      {data.own.rank_label}
                    </LabeledList.Item>
                    <LabeledList.Item label="Trial Progress">
                      {data.own.trial_status}
                    </LabeledList.Item>
                    <LabeledList.Item label="Online Time">
                      {data.own.time_online_hours} hours across{' '}
                      {data.own.rounds_active} rounds
                    </LabeledList.Item>
                    <LabeledList.Item label="Interactions">
                      {data.own.requests_handled} handled,{' '}
                      {data.own.replies_sent} replies sent
                    </LabeledList.Item>
                    <LabeledList.Item label="Added">
                      by {data.own.added_by || 'system'} on {data.own.added_at}
                    </LabeledList.Item>
                    <LabeledList.Item label="Last Active">
                      {data.own.last_active_at}
                    </LabeledList.Item>
                  </LabeledList>
                ) : (
                  <Box color="label">
                    No roster record. Admin override access is active.
                  </Box>
                )}
              </Section>

              <Section title="Online Mentors">
                {onlineMentors.length === 0 ? (
                  <Box color="label">No mentors are online.</Box>
                ) : (
                  onlineMentors.map((mentor) => (
                    <Box key={mentor.ckey} mb={0.5}>
                      <Box inline bold>
                        {mentor.ckey}
                      </Box>
                      <Box inline ml={1} color="label">
                        {mentor.rankLabel}
                      </Box>
                      <Box inline ml={1}>{mentor.name}</Box>
                    </Box>
                  ))
                )}
              </Section>
            </Box>
          ) : null}

          {tab === 'requests' ? (
            <Section title={`Mentor Help Requests (${requests.length})`}>
              {requests.length === 0 ? (
                <Box color="label">No mentor requests this round.</Box>
              ) : (
                requests.map((request) => (
                  <Box
                    key={request.id}
                    mb={1}
                    style={{
                      borderBottom: '1px solid rgba(255,255,255,0.1)',
                      paddingBottom: '6px',
                    }}>
                    <Flex align="center" wrap="wrap">
                      <Flex.Item grow={1}>
                        <Box inline bold>
                          #{request.id} {request.owner_name} (
                          {request.owner_ckey})
                        </Box>
                        <Box inline ml={1} color="label">
                          [{request.status}
                          {request.claimed_by
                            ? ` - ${request.claimed_by}`
                            : ''}
                          ]
                        </Box>
                      </Flex.Item>
                      <Flex.Item>
                        <Box inline color="label" mr={1}>
                          {request.opened_at}
                        </Box>
                      </Flex.Item>
                      {request.status !== 'closed' ? (
                        <Flex.Item>
                          {(!request.claimed_by ||
                            request.claimed_by !== data.myCkey) && (
                            <Button
                              content="Claim"
                              mr={0.5}
                              onClick={() =>
                                act('claim_request', { id: request.id })
                              }
                            />
                          )}
                          <Button
                            content="Reply"
                            color="good"
                            mr={0.5}
                            onClick={() =>
                              act('reply_request', { id: request.id })
                            }
                          />
                          <Button
                            content="Close"
                            color="bad"
                            onClick={() =>
                              act('close_request', { id: request.id })
                            }
                          />
                        </Flex.Item>
                      ) : null}
                    </Flex>
                    <Box mt={0.5}>
                      {(request.messages || []).map((message, index) => (
                        <Box key={index} mb={0.25}>
                          <Box inline color="label">
                            [{message.time}] {message.from}
                            {message.mentor ? ' (mentor)' : ''}:
                          </Box>{' '}
                          {message.text}
                        </Box>
                      ))}
                    </Box>
                  </Box>
                ))
              )}
            </Section>
          ) : null}

          {tab === 'roster' && data.canViewRoster ? (
            <Box>
              {data.canManageRoster ? (
                <Section title="Add Mentor">
                  <Input
                    fluid
                    monospace
                    value={newCkey}
                    placeholder="ckey"
                    onInput={(e, value) => this.setState({ newCkey: value })}
                  />
                  <Box mt={1} color="label">
                    Rank:
                  </Box>
                  {[1, 2, 3, 4].map((rank) => (
                    <Button
                      key={rank}
                      content={RANK_LABELS[rank]}
                      selected={newRank === rank}
                      mr={0.5}
                      mb={0.5}
                      onClick={() => this.setState({ newRank: rank })}
                    />
                  ))}
                  <Box mt={1}>
                    <Button
                      content="Add Mentor"
                      icon="plus"
                      disabled={!newCkey}
                      onClick={() =>
                        act('add_mentor', { ckey: newCkey, rank: newRank })
                      }
                    />
                  </Box>
                </Section>
              ) : null}

              <Section title={`Mentor Roster (${roster.length})`}>
                {roster.length === 0 ? (
                  <Box color="label">No active mentors.</Box>
                ) : (
                  roster.map((record) => (
                    <Button
                      key={record.ckey}
                      fluid
                      mb={0.5}
                      selected={selected === record.ckey}
                      content={`${record.ckey} - ${record.rank_label}${
                        record.online ? ' [online]' : ''
                      }${record.trial_eligible ? ' [trial eligible]' : ''}${
                        record.trial_flagged_ready ? ' [ready]' : ''
                      }`}
                      onClick={() => this.setState({ selected: record.ckey })}
                    />
                  ))
                )}
              </Section>

              {selectedRecord ? (
                <Section title={`Mentor: ${selectedRecord.ckey}`}>
                  <LabeledList>
                    <LabeledList.Item label="Rank">
                      {selectedRecord.rank_label}
                    </LabeledList.Item>
                    <LabeledList.Item label="Online">
                      {selectedRecord.online ? 'Yes' : 'No'}
                    </LabeledList.Item>
                    <LabeledList.Item label="Trial">
                      {selectedRecord.trial_status}
                    </LabeledList.Item>
                    <LabeledList.Item label="Activity">
                      {selectedRecord.requests_handled} handled,{' '}
                      {selectedRecord.replies_sent} replies,{' '}
                      {selectedRecord.time_online_hours} hours,{' '}
                      {selectedRecord.rounds_active} rounds
                    </LabeledList.Item>
                    <LabeledList.Item label="Last Active">
                      {selectedRecord.last_active_at}
                    </LabeledList.Item>
                    <LabeledList.Item label="Added By">
                      {selectedRecord.added_by} on {selectedRecord.added_at}
                    </LabeledList.Item>
                  </LabeledList>

                  {data.canManageRoster ? (
                    <Box mt={1}>
                      <Box color="label" mb={0.5}>
                        Set Rank:
                      </Box>
                      {[1, 2, 3, 4].map((rank) => (
                        <Button
                          key={rank}
                          content={RANK_LABELS[rank]}
                          selected={selectedRecord.rank === rank}
                          mr={0.5}
                          mb={0.5}
                          onClick={() =>
                            act('set_rank', {
                              ckey: selectedRecord.ckey,
                              rank,
                            })
                          }
                        />
                      ))}
                    </Box>
                  ) : null}

                  <Box mt={1}>
                    {data.canAddNotes ? (
                      <Button
                        content="Add Note"
                        icon="pen"
                        mr={0.5}
                        onClick={() =>
                          act('add_note', { ckey: selectedRecord.ckey })
                        }
                      />
                    ) : null}
                    {data.canReviewTrial && selectedRecord.rank === 1 ? (
                      <Button
                        content={
                          selectedRecord.trial_flagged_ready
                            ? 'Clear Ready Flag'
                            : 'Flag Trial Ready'
                        }
                        mr={0.5}
                        onClick={() =>
                          act('toggle_trial_flag', {
                            ckey: selectedRecord.ckey,
                          })
                        }
                      />
                    ) : null}
                    {data.canManageMute ? (
                      <Button
                        content="Toggle Mhelp Mute"
                        mr={0.5}
                        onClick={() =>
                          act('toggle_mute', { ckey: selectedRecord.ckey })
                        }
                      />
                    ) : null}
                    {data.canManageRoster ? (
                      <Button
                        content="Remove Mentor"
                        color="bad"
                        onClick={() =>
                          act('remove_mentor', { ckey: selectedRecord.ckey })
                        }
                      />
                    ) : null}
                  </Box>

                  {data.canViewNotes ? (
                    <Box mt={1}>
                      <Box color="label" mb={0.5}>
                        Notes:
                      </Box>
                      {(selectedRecord.notes || []).length === 0 ? (
                        <Box color="label">No notes.</Box>
                      ) : (
                        (selectedRecord.notes || []).map((note, i) => (
                          <Box key={i} mb={0.25}>
                            <Box inline color="label">
                              [{note.time}] {note.author}:
                            </Box>{' '}
                            {note.text}
                          </Box>
                        ))
                      )}
                    </Box>
                  ) : null}
                </Section>
              ) : null}
            </Box>
          ) : null}

          {tab === 'audit' && data.canViewAudit ? (
            <Section title="Mentor Audit Log">
              {audit.length === 0 ? (
                <Box color="label">No mentor audit entries.</Box>
              ) : (
                audit.map((entry, i) => (
                  <Box key={i} mb={0.5}>
                    <Box inline color="label">
                      [{entry.time}]
                    </Box>{' '}
                    <Box inline bold>
                      {entry.actor}
                    </Box>{' '}
                    {entry.action}
                    {entry.target ? ` -> ${entry.target}` : ''}
                    {entry.details ? `: ${entry.details}` : ''}
                  </Box>
                ))
              )}
            </Section>
          ) : null}

          {tab === 'memo' ? (
            <Section title="Mentor Memo">
              {data.canEditMemo ? (
                <Button
                  content="Write Memo"
                  icon="pen"
                  mb={1}
                  onClick={() => act('write_memo')}
                />
              ) : null}
              {memos.length === 0 ? (
                <Box color="label">No mentor memos.</Box>
              ) : (
                memos.map((memo) => (
                  <Box key={memo.ckey} mb={1}>
                    <Box inline bold>
                      {memo.ckey}
                    </Box>
                    {data.canEditMemo ? (
                      <Button
                        inline
                        ml={1}
                        compact
                        color="bad"
                        content="Delete"
                        onClick={() =>
                          act('delete_memo', { ckey: memo.ckey })
                        }
                      />
                    ) : null}
                    <Box mt={0.25} style={{ whiteSpace: 'pre-wrap' }}>
                      {memo.text}
                    </Box>
                  </Box>
                ))
              )}
            </Section>
          ) : null}
        </Window.Content>
      </Window>
    );
  }
}
