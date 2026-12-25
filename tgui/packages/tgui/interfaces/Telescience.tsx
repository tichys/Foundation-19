import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type SavedDestination = {
  name: string;
  x: number;
  y: number;
  z: number;
  rack: number;
  index: number;
};

type TelescienceData = {
  PC_device_theme?: string;
  has_pad: boolean;
  pad_ready: boolean;
  has_dest: boolean;
  destination: string;
  saved_destinations?: SavedDestination[];
};

export const Telescience = (props, context) => {
  const { act, data } = useBackend<TelescienceData>(context);
  const {
    PC_device_theme,
    has_pad = false,
    pad_ready = false,
    has_dest = false,
    destination = 'Unset',
    saved_destinations = [],
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={460} height={420}>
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
            <LabeledList.Item label="Saved Coordinates">
              {saved_destinations.length === 0 ? (
                'No coordinates racks in range'
              ) : (
                saved_destinations.map((dest) => (
                  <Button
                    key={`${dest.rack}-${dest.index}`}
                    content={`${dest.name} (${dest.x}, ${dest.y}, ${dest.z})`}
                    onClick={() => act('load_saved', { rack: dest.rack, index: dest.index })}
                  />
                ))
              )}
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
