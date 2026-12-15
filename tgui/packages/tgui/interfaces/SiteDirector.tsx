import { useBackend } from '../backend';
import { Box, Button, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type SiteDirectorData = {
  PC_device_theme?: string;
  is_command: boolean;
  lockdown_state: string;
  lockdown_reason: string;
  research_pool: number;
  research_earned: number;
  safety_rating: number;
  tech_nodes: number;
  integrity: number;
  active_breaches: number;
  tracked: number;
  contained: number;
  morale: number;
  morale_label: string;
  intensity_tier: number;
  intensity_score: number;
  reputation: { name: string; label: string }[];
  gois: { name: string; relation: number; hostile: boolean }[];
  objective: {
    name: string;
    department: string;
    progress: number;
    target: number;
    percent: number;
    completed: boolean;
    hint: string;
  } | null;
};

export const SiteDirector = (props, context) => {
  const { act, data } = useBackend<SiteDirectorData>(context);
  const { PC_device_theme } = data;
  const {
    is_command = false,
    lockdown_state = 'none',
    lockdown_reason = '',
    research_pool = 0,
    research_earned = 0,
    safety_rating = 100,
    tech_nodes = 0,
    integrity = 100,
    active_breaches = 0,
    tracked = 0,
    contained = 0,
    morale = 0,
    morale_label = 'Unknown',
    intensity_tier = 0,
    intensity_score = 0,
    reputation = [],
    gois = [],
    objective = null,
  } = data;

  const locked = lockdown_state !== 'none';

  return (
    <NtosWindow resizable theme={PC_device_theme} width={640} height={720}>
      <NtosWindow.Content scrollable>
        <Section title="Facility Status">
          <LabeledList>
            <LabeledList.Item label="Containment Integrity">
              <ProgressBar
                ranges={{ good: [80, 100], average: [50, 79], bad: [0, 49] }}
                value={integrity}
                minValue={0}
                maxValue={100}>
                {integrity}%
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Active Breaches">{active_breaches}</LabeledList.Item>
            <LabeledList.Item label="Tracked / Contained">
              {tracked} / {contained}
            </LabeledList.Item>
            <LabeledList.Item label="Facility Morale">
              {morale_label} ({morale})
            </LabeledList.Item>
            <LabeledList.Item label="Threat Tier">
              Tier {intensity_tier} ({intensity_score})
            </LabeledList.Item>
            <LabeledList.Item label="Lockdown">
              <Box color={locked ? 'bad' : 'good'}>
                {locked ? `${String(lockdown_state).toUpperCase()} - ${lockdown_reason}` : 'NONE'}
              </Box>
            </LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="Research Division">
          <LabeledList>
            <LabeledList.Item label="Site Research Pool">{research_pool}</LabeledList.Item>
            <LabeledList.Item label="Total Earned">{research_earned}</LabeledList.Item>
            <LabeledList.Item label="Safety Rating">{safety_rating}%</LabeledList.Item>
            <LabeledList.Item label="Tech Nodes Unlocked">{tech_nodes}</LabeledList.Item>
          </LabeledList>
        </Section>

        {objective ? (
          <Section title="Site Objective">
            <LabeledList>
              <LabeledList.Item label="Objective">{objective.name}</LabeledList.Item>
              <LabeledList.Item label="Department">{objective.department}</LabeledList.Item>
              <LabeledList.Item label="Progress">
                <ProgressBar
                  ranges={{ good: [100, 100], average: [0, 99] }}
                  value={objective.progress}
                  minValue={0}
                  maxValue={Math.max(objective.target, 1)}>
                  {objective.progress} / {objective.target} ({objective.percent}%)
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Status">
                {objective.completed ? 'COMPLETE' : 'IN PROGRESS'}
              </LabeledList.Item>
              <LabeledList.Item label="Requirement">{objective.hint}</LabeledList.Item>
            </LabeledList>
          </Section>
        ) : null}

        <Section title="Department Reputation">
          <LabeledList>
            {reputation.map((d) => (
              <LabeledList.Item key={d.name} label={d.name}>
                {d.label}
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>

        <Section title="Groups of Interest">
          {gois.length === 0 ? (
            <Box color="average">No tracked groups.</Box>
          ) : (
            <LabeledList>
              {gois.map((g) => (
                <LabeledList.Item key={g.name} label={g.name}>
                  <Box color={g.hostile ? 'bad' : 'good'}>
                    {g.hostile ? 'HOSTILE' : 'CORDIAL'} ({g.relation})
                  </Box>
                </LabeledList.Item>
              ))}
            </LabeledList>
          )}
        </Section>

        <Section title="O5 Emergency Authority">
          {!is_command ? (
            <Box color="average">You do not hold O5 command authority.</Box>
          ) : (
            <Box>
              <Button icon="bullhorn" content="Emergency Announcement" mr={0.5} onClick={() => act('announce')} />
              <Button icon="lock" content="Initiate Lockdown" color="bad" mr={0.5} onClick={() => act('lockdown')} />
              <Button icon="unlock" content="Lift Lockdown" mr={0.5} onClick={() => act('lift_lockdown')} />
              <Button icon="people-arrows" content="Emergency Redeployment" color="bad" mr={0.5} onClick={() => act('redeploy')} />
              <Button icon="print" content="Print Status Report" onClick={() => act('print_report')} />
            </Box>
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
