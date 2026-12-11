import { useBackend } from '../backend';
import { Button, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type Signal = {
  id: string;
  frequency: string;
  origin: string;
  difficulty: number;
  decode_progress: number;
  max_progress: number;
  attempts: number;
};

type Decoded = {
  id: string;
  frequency: string;
  origin: string;
  difficulty: number;
  data_fragment: string;
  intel_points: number;
  decoded_by: string;
  time: string;
};

type SignalData = {
  PC_device_theme?: string;
  active_signals: Signal[];
  decoded_signals: Decoded[];
  total_intercepted: number;
  total_decoded: number;
};

export const SignalInterception = (props, context) => {
  const { act, data } = useBackend<SignalData>(context);
  const {
    PC_device_theme,
    active_signals = [],
    decoded_signals = [],
    total_intercepted = 0,
    total_decoded = 0,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={560} height={560}>
      <NtosWindow.Content scrollable>
        <Section title="Interception">
          <LabeledList>
            <LabeledList.Item label="Intercepted">{total_intercepted}</LabeledList.Item>
            <LabeledList.Item label="Decoded">{total_decoded}</LabeledList.Item>
            <LabeledList.Item label="Actions">
              <Button content="Manual Scan" onClick={() => act('scan')} />
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section title="Active Signals">
          {active_signals.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No active signals.</LabeledList.Item>
            </LabeledList>
          ) : (
            active_signals.map((s) => (
              <Section key={s.id} title={`${s.frequency} - ${s.origin}`}>
                <LabeledList>
                  <LabeledList.Item label="Difficulty">{s.difficulty}/5</LabeledList.Item>
                  <LabeledList.Item label="Decode Progress">
                    <ProgressBar value={s.decode_progress} minValue={0} maxValue={s.max_progress}>
                      {s.decode_progress}/{s.max_progress}
                    </ProgressBar>
                  </LabeledList.Item>
                  <LabeledList.Item label="Actions">
                    <Button content="Attempt Decode" onClick={() => act('attempt_decode', { signal_id: s.id })} />
                  </LabeledList.Item>
                </LabeledList>
              </Section>
            ))
          )}
        </Section>
        <Section title="Decoded Signals">
          {decoded_signals.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No decoded signals.</LabeledList.Item>
            </LabeledList>
          ) : (
            decoded_signals.map((d, i) => (
              <LabeledList.Item key={i} label={`${d.frequency} - ${d.origin}`}>
                {d.data_fragment} (+{d.intel_points} intel)
              </LabeledList.Item>
            ))
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
