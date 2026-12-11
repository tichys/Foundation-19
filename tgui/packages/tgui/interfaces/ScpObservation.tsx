import { useBackend } from '../backend';
import { Button, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type ScpEntry = {
  scp_id: string;
  observed?: boolean;
};

type Observation = {
  obs_id: string;
  researcher: string;
  scp_id: string;
  duration: number;
  max_duration: number;
};

type ScpObservationData = {
  PC_device_theme?: string;
  scps: ScpEntry[];
  active_observations: Observation[];
  total_observations: number;
};

export const ScpObservation = (props, context) => {
  const { act, data } = useBackend<ScpObservationData>(context);
  const { PC_device_theme, scps = [], active_observations = [], total_observations = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={520} height={520}>
      <NtosWindow.Content scrollable>
        <Section title="Initiate Observation">
          {scps.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No SCPs present.</LabeledList.Item>
            </LabeledList>
          ) : (
            scps.map((s) => (
              <Button
                key={s.scp_id}
                content={s.observed ? `SCP-${s.scp_id} (observing)` : `Observe SCP-${s.scp_id}`}
                disabled={!!s.observed}
                onClick={() => act('begin', { scp_id: s.scp_id })}
              />
            ))
          )}
        </Section>
        <Section title={`Active Observations (${active_observations.length})`}>
          {active_observations.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No active observations.</LabeledList.Item>
            </LabeledList>
          ) : (
            active_observations.map((o) => (
              <LabeledList key={o.obs_id}>
                <LabeledList.Item label={`SCP-${o.scp_id} (${o.researcher})`}>
                  <ProgressBar value={o.duration} minValue={0} maxValue={o.max_duration}>
                    {o.duration}s / {o.max_duration}s
                  </ProgressBar>
                </LabeledList.Item>
              </LabeledList>
            ))
          )}
        </Section>
        <Section title="Totals">
          <LabeledList>
            <LabeledList.Item label="Observations Run">{total_observations}</LabeledList.Item>
          </LabeledList>
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
