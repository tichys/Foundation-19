import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type TelescienceData = {
  PC_device_theme?: string;
  has_pad: boolean;
  pad_ready: boolean;
  has_dest: boolean;
  destination: string;
};

export const Telescience = (props, context) => {
  const { act, data } = useBackend<TelescienceData>(context);
  const { PC_device_theme, has_pad = false, pad_ready = false, has_dest = false, destination = 'Unset' } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={460} height={320}>
      <NtosWindow.Content scrollable>
        <Section title="Telescience Control">
          <LabeledList>
            <LabeledList.Item label="Telepad">
              {has_pad ? (pad_ready ? 'LINKED / READY' : 'LINKED / RECHARGING') : 'NOT IN RANGE'}
            </LabeledList.Item>
            <LabeledList.Item label="Destination">{destination}</LabeledList.Item>
            <LabeledList.Item label="Actions">
              <Button content="Set Destination" onClick={() => act('set_destination')} />
              <Button
                color="good"
                content="Teleport"
                disabled={!has_pad || !pad_ready || !has_dest}
                onClick={() => act('teleport')}
              />
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
