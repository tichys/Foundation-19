import { useBackend } from '../backend';
import { Button, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type GasAgent = {
  id: number;
  name: string;
};

type HczGasData = {
  PC_device_theme?: string;
  gases: GasAgent[];
  gas_type: number;
  gas_name: string;
  active: boolean;
  remaining: number;
  max_gas: number;
  on_cooldown: boolean;
};

export const HczGasControl = (props, context) => {
  const { act, data } = useBackend<HczGasData>(context);
  const {
    PC_device_theme,
    gases = [],
    gas_type = 0,
    gas_name = 'None',
    active = false,
    remaining = 0,
    max_gas = 300,
    on_cooldown = false,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={480} height={460}>
      <NtosWindow.Content scrollable>
        <Section title="Gas Agent">
          {gases.map((g) => (
            <Button
              key={g.id}
              content={g.name}
              selected={gas_type === g.id}
              disabled={active}
              onClick={() => act('select_gas', { gas: g.id })}
            />
          ))}
        </Section>
        <Section title="Release">
          <LabeledList>
            <LabeledList.Item label="Selected">{gas_name}</LabeledList.Item>
            <LabeledList.Item label="Status">
              {active ? 'ACTIVE' : on_cooldown ? 'RECHARGING' : 'READY'}
            </LabeledList.Item>
            <LabeledList.Item label="Remaining">
              <ProgressBar value={remaining} minValue={0} maxValue={max_gas}>
                {remaining}
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Controls">
              <Button
                color="bad"
                content="Release"
                disabled={active || on_cooldown || gas_type === 0}
                onClick={() => act('release')}
              />
              <Button content="Stop" disabled={!active} onClick={() => act('stop')} />
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
