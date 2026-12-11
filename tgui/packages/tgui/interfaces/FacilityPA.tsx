import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type PaZone = {
  tag: string;
  name: string;
};

type PaPreset = {
  id: string;
  name: string;
};

type FacilityPAData = {
  PC_device_theme?: string;
  zones: PaZone[];
  selected: string;
  cooldown: number;
  last_announcement: string;
  count: number;
  presets: PaPreset[];
};

export const FacilityPA = (props, context) => {
  const { act, data } = useBackend<FacilityPAData>(context);
  const {
    PC_device_theme,
    zones = [],
    selected = '',
    cooldown = 0,
    last_announcement = '',
    count = 0,
    presets = [],
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={500} height={480}>
      <NtosWindow.Content scrollable>
        <Section title="Broadcast Zone">
          {zones.map((z) => (
            <Button
              key={z.tag}
              content={z.name}
              selected={selected === z.tag}
              onClick={() => act('select_zone', { zone: z.tag })}
            />
          ))}
        </Section>
        <Section title="Compose">
          <LabeledList>
            <LabeledList.Item label="Cooldown">{cooldown > 0 ? `${cooldown}s` : 'Ready'}</LabeledList.Item>
            <LabeledList.Item label="Broadcasts Sent">{count}</LabeledList.Item>
            <LabeledList.Item label="Last Message">{last_announcement || 'None'}</LabeledList.Item>
            <LabeledList.Item label="Actions">
              <Button content="Compose Announcement" disabled={cooldown > 0} onClick={() => act('compose')} />
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section title="Emergency Presets">
          {presets.map((p) => (
            <Button
              key={p.id}
              color="bad"
              content={p.name}
              disabled={cooldown > 0}
              onClick={() => act('emergency', { type: p.id })}
            />
          ))}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
