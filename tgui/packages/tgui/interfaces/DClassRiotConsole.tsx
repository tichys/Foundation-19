import { useBackend } from '../backend';
import { Box, Button, LabeledList, Section } from '../components';
import { Window } from '../layouts';

type RiotData = {
  has_access: boolean;
  can_manage: boolean;
  riot_active: boolean;
  stage: number;
  stage_name: string;
  demands: string[];
  met_demands: string[];
  rioting_count: number;
  willing_count: number;
  negotiation_progress: number;
  suppression_progress: number;
  escalation_seconds: number;
  has_negotiator: boolean;
  negotiator_name: string;
  partial_win: boolean;
  action_ready: boolean;
  reject_ready: boolean;
};

export const DClassRiotConsole = (props, context) => {
  const { act, data } = useBackend<RiotData>(context);
  const demands = data.demands || [];
  const metDemands = data.met_demands || [];
  const unmet = demands.filter((demand) => metDemands.indexOf(demand) === -1);
  const totalSeconds = data.escalation_seconds || 0;
  const minutes = Math.floor(totalSeconds / 60);
  const seconds = totalSeconds % 60;

  return (
    <Window
      theme="scp_terminal"
      title="D-Class Riot Control"
      width={560}
      height={540}>
      <Window.Content scrollable>
        <Section title="D-Class Unrest Monitor">
          {data.has_access ? null : (
            <Box color="bad" mb={1}>
              Security access required.
            </Box>
          )}
          {data.riot_active ? (
            <LabeledList>
              <LabeledList.Item label="Stage">
                {data.stage_name} (stage {data.stage})
              </LabeledList.Item>
              <LabeledList.Item label="Escalation Timer">
                {minutes}m {seconds}s
              </LabeledList.Item>
              <LabeledList.Item label="Rioting D-Class">
                {data.rioting_count} rioting / {data.willing_count} willing
              </LabeledList.Item>
              <LabeledList.Item label="Demands">
                {demands.length ? demands.join(', ') : 'None'}
              </LabeledList.Item>
              <LabeledList.Item label="Met Demands">
                {metDemands.length ? metDemands.join(', ') : 'None'}
              </LabeledList.Item>
              <LabeledList.Item label="Negotiation">
                {data.negotiation_progress}%
              </LabeledList.Item>
              <LabeledList.Item label="Suppression">
                {data.suppression_progress}%
              </LabeledList.Item>
              <LabeledList.Item label="Negotiator">
                {data.has_negotiator ? data.negotiator_name : 'None'}
              </LabeledList.Item>
            </LabeledList>
          ) : (
            <Box color="good">No active D-Class unrest detected.</Box>
          )}
        </Section>
        {data.can_manage ? (
          <Section title="Response Actions">
            <Box mb={1}>
              <Button
                content="Begin Negotiation"
                disabled={data.has_negotiator}
                onClick={() => act('negotiate')}
              />
              <Button
                content="Accept Demands (30%)"
                disabled={!data.action_ready}
                onClick={() => act('accept_demands')}
              />
              <Button
                color="bad"
                content="Authorize Suppression (25%)"
                disabled={!data.action_ready}
                onClick={() => act('authorize_suppression')}
              />
              <Button
                color="bad"
                content="Reject Demands"
                disabled={!data.reject_ready}
                onClick={() => act('reject_demands')}
              />
            </Box>
            {unmet.length ? (
              <Box>
                <Box bold mb={1}>
                  Meet Specific Demands
                </Box>
                {unmet.map((demand) => (
                  <Box key={demand} mb={1}>
                    <Button
                      content={demand}
                      onClick={() => act('meet_demand', { demand })}
                    />
                  </Box>
                ))}
              </Box>
            ) : null}
          </Section>
        ) : null}
      </Window.Content>
    </Window>
  );
};
