import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type FacilityLockdownData = {
  PC_device_theme?: string;
  state: string;
  reason: string;
  duration: number;
};

export const FacilityLockdown = (props, context) => {
  const { act, data } = useBackend<FacilityLockdownData>(context);
  const { PC_device_theme, state = 'none', reason = '', duration = 0 } = data;
  const active = state !== 'none';

  return (
    <NtosWindow resizable theme={PC_device_theme} width={480} height={360}>
      <NtosWindow.Content scrollable>
        <Section title="Facility Lockdown Status">
          <LabeledList>
            <LabeledList.Item label="Status">{active ? state.toUpperCase() : 'NONE'}</LabeledList.Item>
            <LabeledList.Item label="Reason">{active ? reason : 'N/A'}</LabeledList.Item>
            <LabeledList.Item label="Duration">{active ? `${duration}s` : 'N/A'}</LabeledList.Item>
          </LabeledList>
        </Section>
        <Section title="Controls">
          <Button
            content="Partial Lockdown"
            disabled={active}
            onClick={() => act('partial', { reason: 'Command directive' })}
          />
          <Button
            color="bad"
            content="Full Lockdown"
            disabled={active}
            onClick={() => act('full', { reason: 'Command directive' })}
          />
          <Button color="good" content="Lift Lockdown" disabled={!active} onClick={() => act('lift')} />
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
