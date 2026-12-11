import { useBackend } from '../backend';
import { Box, Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type Cell = {
  scp_id: string;
  tier: number;
  breach_reduction: number;
  integrity_bonus: number;
  installed: string[];
};

type Upgrade = {
  id: string;
  cost: number;
  tier: number;
};

type ContainmentUpgradesData = {
  PC_device_theme?: string;
  cells: Cell[];
  upgrades: Upgrade[];
  points: number;
};

export const ContainmentUpgrades = (props, context) => {
  const { act, data } = useBackend<ContainmentUpgradesData>(context);
  const { PC_device_theme, cells = [], upgrades = [], points = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={620} height={560}>
      <NtosWindow.Content scrollable>
        <Section title="Site Research Pool">
          <Box color="good">{points} points available</Box>
        </Section>
        {cells.length === 0 ? (
          <Section title="Containment Cells">
            <LabeledList>
              <LabeledList.Item label="None">No SCPs present.</LabeledList.Item>
            </LabeledList>
          </Section>
        ) : (
          cells.map((c) => (
            <Section key={c.scp_id} title={`SCP-${c.scp_id}`}>
              <LabeledList>
                <LabeledList.Item label="Tier">{c.tier}</LabeledList.Item>
                <LabeledList.Item label="Breach Reduction">
                  {c.breach_reduction}%
                </LabeledList.Item>
                <LabeledList.Item label="Integrity Bonus">
                  {c.integrity_bonus}%
                </LabeledList.Item>
                <LabeledList.Item label="Install">
                  {upgrades.map((u) => {
                    const installed = c.installed.includes(u.id);
                    return (
                      <Button
                        key={u.id}
                        content={`${u.id} (${u.cost})`}
                        color={installed ? 'good' : undefined}
                        disabled={installed || points < u.cost}
                        tooltip={
                          installed
                            ? 'Already installed'
                            : points < u.cost
                              ? 'Insufficient research points'
                              : undefined
                        }
                        onClick={() =>
                          act('install', { scp_id: c.scp_id, upgrade: u.id })
                        }
                      />
                    );
                  })}
                </LabeledList.Item>
              </LabeledList>
            </Section>
          ))
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
