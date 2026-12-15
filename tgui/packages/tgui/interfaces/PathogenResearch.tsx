import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type PathogenEntry = {
  ref: string;
  name: string;
  pathogen_class: string;
  phase: string;
  stage: number;
  max_stages: number;
  carrier: string;
  cures: string[];
};

type PathogenResearchData = {
  PC_device_theme?: string;
  diseases: PathogenEntry[];
  total: number;
};

export const PathogenResearch = (props, context) => {
  const { act, data } = useBackend<PathogenResearchData>(context);
  const { PC_device_theme, diseases = [], total = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={560} height={520}>
      <NtosWindow.Content scrollable>
        <Section title={`Active Pathogens (${total})`}>
          {diseases.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No active infections.</LabeledList.Item>
            </LabeledList>
          ) : (
            diseases.map((d) => (
              <Section key={d.ref} title={d.name}>
                <LabeledList>
                  <LabeledList.Item label="Type">{d.pathogen_class}</LabeledList.Item>
                  <LabeledList.Item label="Phase">{d.phase}</LabeledList.Item>
                  <LabeledList.Item label="Carrier">{d.carrier}</LabeledList.Item>
                  <LabeledList.Item label="Stage">
                    {d.stage}/{d.max_stages}
                  </LabeledList.Item>
                  <LabeledList.Item label="Identified Cure">
                    {d.cures && d.cures.length ? d.cures.join(', ') : 'Unidentified'}
                  </LabeledList.Item>
                  <LabeledList.Item label="Actions">
                    <Button
                      content="Publish Cure"
                      disabled={!d.cures || d.cures.length === 0}
                      onClick={() => act('publish', { ref: d.ref })}
                    />
                  </LabeledList.Item>
                </LabeledList>
              </Section>
            ))
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
