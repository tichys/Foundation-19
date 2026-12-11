import { useBackend } from '../backend';
import { Button, LabeledList, Section } from '../components';
import { NtosWindow } from '../layouts';

type Offer = {
  id: string;
  offerer: string;
  department: string;
  offer_item: string;
  request_item: string;
  offer_quantity: number;
  request_quantity: number;
  time: string;
};

type TradingPostData = {
  PC_device_theme?: string;
  offers: Offer[];
  completed_trades: number;
  total_trades: number;
};

export const TradingPost = (props, context) => {
  const { act, data } = useBackend<TradingPostData>(context);
  const { PC_device_theme, offers = [], completed_trades = 0, total_trades = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={540} height={520}>
      <NtosWindow.Content scrollable>
        <Section title="Trading Post">
          <LabeledList>
            <LabeledList.Item label="Total Trades">{total_trades}</LabeledList.Item>
            <LabeledList.Item label="Recent">{completed_trades}</LabeledList.Item>
            <LabeledList.Item label="Actions">
              <Button content="Post Offer" onClick={() => act('post_offer')} />
            </LabeledList.Item>
          </LabeledList>
        </Section>
        <Section title="Open Offers">
          {offers.length === 0 ? (
            <LabeledList>
              <LabeledList.Item label="None">No open trade offers.</LabeledList.Item>
            </LabeledList>
          ) : (
            offers.map((o) => (
              <Section key={o.id} title={`${o.offerer} (${o.department})`}>
                <LabeledList>
                  <LabeledList.Item label="Offering">
                    {o.offer_quantity}x {o.offer_item}
                  </LabeledList.Item>
                  <LabeledList.Item label="Wants">
                    {o.request_quantity}x {o.request_item}
                  </LabeledList.Item>
                  <LabeledList.Item label="Actions">
                    <Button content="Accept" onClick={() => act('accept_offer', { offer_id: o.id })} />
                    <Button content="Cancel" onClick={() => act('cancel_offer', { offer_id: o.id })} />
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
