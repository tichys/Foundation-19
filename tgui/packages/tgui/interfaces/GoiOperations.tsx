import { useBackend } from '../backend';
import { Box, Button, LabeledList, ProgressBar, Section } from '../components';
import { Window } from '../layouts';

type ObjectiveData = {
  id: string;
  name: string;
  description: string;
  progress: number;
  target: number;
  percent: number;
  progress_text: string;
  reward_favour: number;
  reward_relation: number;
  procurement: boolean;
  reroll_ready: boolean;
  reroll_seconds: number;
};

type AssetData = {
  id: string;
  name: string;
  description: string;
  category: string;
  tier: string;
  cost: number;
  used: number;
  max_per_round: number;
  cooldown_left: number;
  security_required: string;
  available: boolean;
  reason: string | null;
  can_request_override: boolean;
  override_seconds_left: number;
};

type DeploymentData = {
  asset_id: string;
  name: string;
  joining: boolean;
  members: number;
  max_members: number;
  seconds_left: number;
  location: string;
};

type EventEntry = {
  time: string;
  message: string;
};

type Data = {
  error?: string;
  group: string;
  relation: number;
  favour: number;
  max_favour: number;
  completed_count: number;
  max_completed: number;
  security_tag: string;
  held_item: string | null;
  objective: ObjectiveData | null;
  assets: AssetData[];
  deployments: DeploymentData[];
  events: EventEntry[];
};

const panelStyle = {
  background: '#0a0a0c',
  border: '1px solid #2a2a30',
  padding: '8px',
};

const amberStyle = {
  color: '#c2960e',
  fontWeight: 'bold',
  letterSpacing: '0.08em',
};

const dimStyle = {
  color: '#7a7a80',
};

const monoStyle = {
  fontFamily: 'Consolas, monospace',
  color: '#c8c8c8',
};

export const GoiOperations = (props, context) => {
  const { act, data } = useBackend<Data>(context);
  const {
    error,
    group = 'Unknown',
    relation = 0,
    favour = 0,
    max_favour = 40,
    completed_count = 0,
    max_completed = 4,
    security_tag = '',
    held_item = null,
    objective = null,
    assets = [],
    deployments = [],
    events = [],
  } = data;

  if (error) {
    return (
      <Window width={520} height={220}>
        <Window.Content>
          <Box style={{ ...panelStyle, ...monoStyle }} p={2}>
            <Box style={amberStyle} mb={1}>GOI OPERATIONS</Box>
            <Box color="bad">{error}</Box>
          </Box>
        </Window.Content>
      </Window>
    );
  }

  const categories = Array.from(new Set(assets.map((a) => a.category)));

  return (
    <Window width={720} height={760} resizable>
      <Window.Content scrollable>
        <Box style={{ ...panelStyle, ...monoStyle }} p={2}>
          <Box style={{ ...amberStyle, borderBottom: '2px solid #2a2a30', paddingBottom: '6px', marginBottom: '10px' }}>
            GOI OPERATIONS - {group}
          </Box>

          <Section title="Liaison Status" style={panelStyle}>
            <LabeledList>
              <LabeledList.Item label="Foundation Relation">{relation}</LabeledList.Item>
              <LabeledList.Item label="Current Alert">{security_tag ? security_tag.toUpperCase() : 'UNKNOWN'}</LabeledList.Item>
              <LabeledList.Item label="Favour">
                <ProgressBar value={favour} minValue={0} maxValue={max_favour}>
                  {favour} / {max_favour}
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Completed Directives">
                {completed_count} / {max_completed}
              </LabeledList.Item>
            </LabeledList>
          </Section>

          <Section title="Active Directive" style={panelStyle}>
            {!objective ? (
              <Box style={dimStyle}>No active directive. Directives are issued automatically while you are on duty.</Box>
            ) : (
              <Box>
                <Box style={{ ...amberStyle, marginBottom: '4px' }}>{objective.name}</Box>
                <Box mb={1}>{objective.description}</Box>
                <ProgressBar value={objective.percent} minValue={0} maxValue={100} mb={1}>
                  {objective.progress_text} ({objective.percent}%)
                </ProgressBar>
                <Box style={dimStyle} mb={1}>
                  Reward: {objective.reward_favour} favour, {objective.reward_relation} relation
                </Box>
                {objective.reroll_ready ? (
                  <Box mb={1}>
                    <Button
                      icon="rotate"
                      content="Reroll Directive"
                      onClick={() => act('reroll_directive')}
                    />
                  </Box>
                ) : (
                  <Box style={dimStyle} mb={1}>
                    Directive reroll unlocks in {Math.floor(objective.reroll_seconds / 60)}:
                    {('0' + (objective.reroll_seconds % 60)).slice(-2)}
                  </Box>
                )}
                {objective.procurement ? (
                  <Box>
                    <Button
                      icon="hand-paper"
                      content="Turn In Held Item"
                      onClick={() => act('turn_in')}
                    />
                    <Box inline ml={1} style={dimStyle}>
                      Held: {held_item || 'nothing'}
                    </Box>
                  </Box>
                ) : null}
              </Box>
            )}
          </Section>

          {deployments.length > 0 && (
            <Section title="Active Deployments" style={panelStyle}>
              {deployments.map((d) => (
                <Box key={d.asset_id} mb={1}>
                  <Box bold>{d.name}</Box>
                  <Box>
                    Members: {d.members}/{d.max_members} | Location: {d.location}
                  </Box>
                  <Box style={dimStyle}>
                    {d.joining ? `Join window: ${d.seconds_left}s remaining` : 'Join window closed'}
                  </Box>
                </Box>
              ))}
            </Section>
          )}

          {categories.map((category) => (
            <Section key={category} title={category} style={panelStyle}>
              {assets.filter((a) => a.category === category).map((a) => (
                <Box key={a.id} mb={2}>
                  <Box style={{ ...amberStyle, display: 'inline-block' }} mr={1}>{a.name}</Box>
                  <Box inline style={dimStyle} mr={1}>Cost: {a.cost} favour</Box>
                  <Box inline style={dimStyle}>
                    Uses: {a.used}/{a.max_per_round}
                  </Box>
                  <Box>{a.description}</Box>
                  <Box>
                    <Button
                      icon="check"
                      content="Requisition"
                      disabled={!a.available}
                      onClick={() => act('requisition', { asset_id: a.id })}
                    />
                    {a.security_required ? (
                      <Box inline ml={1} style={dimStyle}>
                        Requires {a.security_required} or higher
                      </Box>
                    ) : null}
                    {a.cooldown_left > 0 ? (
                      <Box inline ml={1} style={dimStyle}>
                        Cooldown: {a.cooldown_left}s
                      </Box>
                    ) : null}
                    {!a.available && a.reason ? (
                      <Box style={{ color: '#c0392b' }}>{a.reason}</Box>
                    ) : null}
                    {a.can_request_override ? (
                      <Box mt={0.5}>
                        <Button
                          icon="unlock"
                          content="Request Code Override"
                          onClick={() => act('request_override', { asset_id: a.id })}
                        />
                      </Box>
                    ) : null}
                    {a.override_seconds_left > 0 ? (
                      <Box style={dimStyle}>
                        Security override active: {a.override_seconds_left}s
                      </Box>
                    ) : null}
                  </Box>
                </Box>
              ))}
            </Section>
          ))}

          <Section title="Recent Activity" style={panelStyle}>
            {events.length === 0 ? (
              <Box style={dimStyle}>No recent activity.</Box>
            ) : (
              events.slice().reverse().map((e, i) => (
                <Box key={`${e.time}-${i}`} mb={0.5}>
                  <Box inline style={dimStyle} mr={1}>[{e.time}]</Box>
                  <Box inline>{e.message}</Box>
                </Box>
              ))
            )}
          </Section>

          <Box mt={1}>
            <Button icon="sync" content="Refresh" onClick={() => act('refresh')} />
          </Box>
        </Box>
      </Window.Content>
    </Window>
  );
};
