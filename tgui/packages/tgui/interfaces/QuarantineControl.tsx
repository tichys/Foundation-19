import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type Infection = {
  ref: string;
  name: string;
  ckey: string | null;
  pathogen_class: string;
  phase: string;
  stage: number;
  max_stages: number;
};

type QuarantineZone = {
  name: string;
  reason: string;
};

type QuarantineData = {
  PC_device_theme?: string;
  infections: Infection[];
  total: number;
  quarantine_zones: QuarantineZone[];
  here_name: string;
  here_quarantined: boolean;
};

export const QuarantineControl = (props, context) => {
  const { act, data } = useBackend<QuarantineData>(context);
  const {
    PC_device_theme,
    infections = [],
    total = 0,
    quarantine_zones = [],
    here_name = 'Unknown',
    here_quarantined = false,
  } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={520} height={520}>
      <NtosWindow.Content scrollable>
        <Section title="Quarantine Status">
          <LabeledList>
            <LabeledList.Item label="Current Area">{here_name}</LabeledList.Item>
            <LabeledList.Item label="Area State">{here_quarantined ? 'QUARANTINED' : 'CLEAR'}</LabeledList.Item>
            <LabeledList.Item label="Active Infections">{total}</LabeledList.Item>
            <LabeledList.Item label="Actions">
              <Button
                color="bad"
                content="Declare Quarantine Here"
                disabled={here_quarantined}
                onClick={() => act('declare')}
              />
              <Button content="Lift Quarantine Here" disabled={!here_quarantined} onClick={() => act('lift')} />
              <Button color="good" content="Cure All" disabled={total === 0} onClick={() => act('purge_all')} />
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section title="Active Quarantines">
          <LabeledList>
            {quarantine_zones.length === 0 ? (
              <LabeledList.Item label="None">No areas under quarantine.</LabeledList.Item>
            ) : (
              quarantine_zones.map((z, i) => (
                <LabeledList.Item key={i} label={z.name}>
                  {z.reason}
                </LabeledList.Item>
              ))
            )}
          </LabeledList>
        </Section>
        <Section title="Infections">
          <LabeledList>
            {infections.length === 0 ? (
              <LabeledList.Item label="None">No active infections detected.</LabeledList.Item>
            ) : (
              infections.map((inf) => (
                <LabeledList.Item key={inf.ref} label={inf.name}>
                  Stage {inf.stage}/{inf.max_stages} ({inf.pathogen_class}, {inf.phase})
                  <Button content="Cure" ml={1} onClick={() => act('cure', { ref: inf.ref })} />
                </LabeledList.Item>
              ))
            )}
          </LabeledList>
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
