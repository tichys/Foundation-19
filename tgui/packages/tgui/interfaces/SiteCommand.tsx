import { useBackend } from '../backend';
import { Box, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type SiteCommandData = {
  PC_device_theme?: string;
  intensity_score: number;
  intensity_tier: number;
  tier_name: string;
  breaches: number;
  anomalies: number;
  morale: number;
  morale_label: string;
  zones: { zone: string; value: number }[];
  reputation: { name: string; value: number; label: string }[];
  research_pool: number;
  research_projects: number;
  aftermaths: {
    scp_id: string;
    zone: string;
    structural: number;
    contamination: number;
    casualties: number;
  }[];
  station_goal: {
    id: string;
    name: string;
    description: string;
    department: string;
    progress: number;
    target: number;
    percent: number;
    completed: boolean;
    hint: string;
  } | null;
};

export const SiteCommand = (props, context) => {
  const { data } = useBackend<SiteCommandData>(context);
  const { PC_device_theme } = data;
  const {
    intensity_score = 0,
    tier_name = 'CALM',
    breaches = 0,
    anomalies = 0,
    morale = 0,
    morale_label = 'NORMAL',
    zones = [],
    reputation = [],
    research_pool = 0,
    research_projects = 0,
    aftermaths = [],
    station_goal = null,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={640} height={620}>
      <NtosWindow.Content scrollable>
        <Section title="Site Status">
          <LabeledList>
            <LabeledList.Item label="Threat Tier">
              <ProgressBar
                ranges={{ good: [1, 2], average: [3, 3], bad: [4, 5] }}
                value={data.intensity_tier}
                minValue={1}
                maxValue={5}
              >
                {tier_name} ({intensity_score})
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Active Breaches">{breaches}</LabeledList.Item>
            <LabeledList.Item label="Active Anomalies">{anomalies}</LabeledList.Item>
            <LabeledList.Item label="Facility Morale">
              {morale_label} ({morale})
            </LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="Zone Morale">
          <LabeledList>
            {zones.map((z) => (
              <LabeledList.Item key={z.zone} label={z.zone}>
                <ProgressBar value={z.value} minValue={0} maxValue={100}>
                  {z.value}
                </ProgressBar>
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>

        <Section title="Department Reputation">
          <LabeledList>
            {reputation.map((d) => (
              <LabeledList.Item key={d.name} label={d.name}>
                {d.label} ({d.value})
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>

        <Section title="Research">
          <LabeledList>
            <LabeledList.Item label="Site Research Pool">{research_pool}</LabeledList.Item>
            <LabeledList.Item label="Active Projects">{research_projects}</LabeledList.Item>
          </LabeledList>
        </Section>

        <Section title="Site Objective">
          {!station_goal ? (
            <Box color="average">No objective assigned.</Box>
          ) : (
            <LabeledList>
              <LabeledList.Item label="Objective">{station_goal.name}</LabeledList.Item>
              <LabeledList.Item label="Department">{station_goal.department}</LabeledList.Item>
              <LabeledList.Item label="Status">
                <Box color={station_goal.completed ? 'good' : 'average'}>
                  {station_goal.completed ? 'COMPLETE' : 'IN PROGRESS'}
                </Box>
              </LabeledList.Item>
              <LabeledList.Item label="Progress">
                <ProgressBar
                  ranges={{ good: [100, 100], average: [0, 99] }}
                  value={station_goal.progress}
                  minValue={0}
                  maxValue={Math.max(station_goal.target, 1)}>
                  {station_goal.progress} / {station_goal.target} ({station_goal.percent}%)
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Objective">{station_goal.hint}</LabeledList.Item>
            </LabeledList>
          )}
        </Section>

        <Section title="Breach Aftermath">
          {aftermaths.length === 0 ? (
            <Box color="good">No active aftermaths.</Box>
          ) : (
            aftermaths.map((a) => (
              <Box key={a.scp_id} mb={1}>
                <Box bold>SCP-{a.scp_id} ({a.zone})</Box>
                <Box>
                  Structural: {a.structural} | Contamination: {a.contamination} | Casualties: {a.casualties}
                </Box>
              </Box>
            ))
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
