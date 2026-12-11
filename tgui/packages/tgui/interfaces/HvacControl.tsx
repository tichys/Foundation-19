import { useBackend } from '../backend';
import { Button, LabeledList, ProgressBar, Section } from '../components';
import { NtosWindow } from '../layouts';

type HvacZone = {
  name: string;
  zone: number;
  air_quality: number;
  contamination: number;
  filter_integrity: number;
  purge_active: boolean;
  emergency_vent: boolean;
};

type HvacData = {
  PC_device_theme?: string;
  zones: HvacZone[];
  overall_air: number;
  overall_contamination: number;
};

const contamRanges = {
  good: [0, 10],
  average: [11, 30],
  bad: [31, 100],
};

const qualityRanges = {
  good: [75, 100],
  average: [40, 74],
  bad: [0, 39],
};

export const HvacControl = (props, context) => {
  const { act, data } = useBackend<HvacData>(context);
  const { PC_device_theme, zones = [], overall_air = 100, overall_contamination = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={560} height={560}>
      <NtosWindow.Content scrollable>
        <Section title="Facility Ventilation">
          <LabeledList>
            <LabeledList.Item label="Average Air Quality">
              <ProgressBar ranges={qualityRanges} value={overall_air} minValue={0} maxValue={100}>
                {overall_air}%
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Average Contamination">
              <ProgressBar ranges={contamRanges} value={overall_contamination} minValue={0} maxValue={100}>
                {overall_contamination}%
              </ProgressBar>
            </LabeledList.Item>
          </LabeledList>
        </Section>

        {zones.map((z) => (
          <Section key={z.zone} title={z.name}>
            <LabeledList>
              <LabeledList.Item label="Air Quality">
                <ProgressBar ranges={qualityRanges} value={z.air_quality} minValue={0} maxValue={100}>
                  {z.air_quality}%
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Contamination">
                <ProgressBar ranges={contamRanges} value={z.contamination} minValue={0} maxValue={100}>
                  {z.contamination}%
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Filter Integrity">
                <ProgressBar ranges={qualityRanges} value={z.filter_integrity} minValue={0} maxValue={100}>
                  {z.filter_integrity}%
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Status">
                {z.emergency_vent ? 'EMERGENCY VENT' : z.purge_active ? 'PURGING' : 'NOMINAL'}
              </LabeledList.Item>
              <LabeledList.Item label="Actions">
                <Button content="Purge" disabled={z.purge_active} onClick={() => act('start_purge', { zone: z.zone })} />
                <Button
                  color="bad"
                  content="Emergency Vent"
                  disabled={z.emergency_vent}
                  onClick={() => act('emergency_vent', { zone: z.zone })}
                />
                <Button content="Replace Filter" onClick={() => act('replace_filter', { zone: z.zone })} />
              </LabeledList.Item>
            </LabeledList>
          </Section>
        ))}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
