import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type Contract = {
  id: string;
  supplier: string;
  good: string;
  quantity: number;
  cost: number;
  signed: boolean;
  bonus_type: string;
  bonus_value: number;
};

type History = {
  supplier: string;
  good: string;
  quantity: number;
  signed_by: string;
  time: string;
};

type SupplyContractsData = {
  PC_device_theme?: string;
  contracts: Contract[];
  supply_bonuses: Record<string, number>;
  total_signed: number;
  history: History[];
};

export const SupplyContracts = (props, context) => {
  const { act, data } = useBackend<SupplyContractsData>(context);
  const { PC_device_theme, contracts = [], supply_bonuses = {}, total_signed = 0, history = [] } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={580} height={560}>
      <NtosWindow.Content scrollable>
        <Section title="Contracts">
          {contracts.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No contract offers.</LabeledList.Item>
            </LabeledList>
          ) : (
            contracts.map((c) => (
              <Section key={c.id} title={`${c.supplier} - ${c.good}`}>
                <LabeledList>
                  <LabeledList.Item label="Quantity">{c.quantity}</LabeledList.Item>
                  <LabeledList.Item label="Cost">{c.cost} credits</LabeledList.Item>
                  <LabeledList.Item label={`${c.bonus_type} bonus`}>{c.bonus_value}</LabeledList.Item>
                  <LabeledList.Item label="Actions">
                    <Button
                      content={c.signed ? 'Signed' : 'Sign Contract'}
                      disabled={c.signed}
                      onClick={() => act('sign_contract', { contract_id: c.id })}
                    />
                  </LabeledList.Item>
                </LabeledList>
              </Section>
            ))
          )}
          <Button content="Generate New Offers" onClick={() => act('generate_offers')} />
        </Section>
        <Section title="Department Bonuses">
          <LabeledList>
            {Object.keys(supply_bonuses).length === 0 ? (
              <LabeledList.Item label="None">No bonuses accrued.</LabeledList.Item>
            ) : (
              Object.entries(supply_bonuses).map(([k, v]) => (
                <LabeledList.Item key={k} label={k}>
                  +{v}
                </LabeledList.Item>
              ))
            )}
          </LabeledList>
        </Section>
        <Section title={`Signed (${total_signed})`}>
          {history.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No contracts signed yet.</LabeledList.Item>
            </LabeledList>
          ) : (
            history.map((h, i) => (
              <LabeledList.Item key={i} label={`${h.supplier} - ${h.good} x${h.quantity}`}>
                {h.signed_by} at {h.time}
              </LabeledList.Item>
            ))
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
