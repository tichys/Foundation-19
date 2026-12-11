import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type Protocol = {
  scp_id: string;
  protocol: string;
  notes: string;
  severity: number;
  is_custom: boolean;
};

type ContainmentProtocolsData = {
  PC_device_theme?: string;
  protocols: Protocol[];
};

export const ContainmentProtocols = (props, context) => {
  const { act, data } = useBackend<ContainmentProtocolsData>(context);
  const { PC_device_theme, protocols = [] } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={620} height={560}>
      <NtosWindow.Content scrollable>
        {protocols.length === 0 ? (
          <Section title="Containment Protocols">
            <LabeledList>
              <LabeledList.Item label="None">No SCPs present.</LabeledList.Item>
            </LabeledList>
          </Section>
        ) : (
          protocols.map((p) => (
            <Section key={p.scp_id} title={`SCP-${p.scp_id}${p.is_custom ? ' (custom)' : ''}`}>
              <LabeledList>
                <LabeledList.Item label="Protocol">{p.protocol}</LabeledList.Item>
                <LabeledList.Item label="Severity">{p.severity}/5</LabeledList.Item>
                <LabeledList.Item label="Notes">{p.notes}</LabeledList.Item>
                <LabeledList.Item label="Actions">
                  <Button content="Customize" onClick={() => act('customize', { scp_id: p.scp_id })} />
                  <Button content="Reset" disabled={!p.is_custom} onClick={() => act('reset', { scp_id: p.scp_id })} />
                </LabeledList.Item>
              </LabeledList>
            </Section>
          ))
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
