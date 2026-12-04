import { useBackend } from '../backend';
import { Box, Button, Section, TextArea } from '../components';
import { Window } from '../layouts';

export const MtfDispatch = (props, context) => {
  const { act, data } = useBackend(context);
  const { selected_mtf = '', reason = '', already_dispatching = false, task_forces = [] } = data;
  const selected = task_forces.find((mtf) => mtf.id === selected_mtf);

  return (
    <Window width={420} height={560}>
      <Window.Content scrollable>
        <Section title="Select Mobile Task Force">
          {task_forces.map((mtf) => (
            <Button
              key={mtf.id}
              fluid
              color={mtf.id === selected_mtf ? 'good' : 'default'}
              content={mtf.name}
              mb={0.5}
              onClick={() => act('select_mtf', { mtf: mtf.id })} />
          ))}
        </Section>
        {selected && (
          <Section title="Briefing">
            <Box color="label">{selected.description}</Box>
          </Section>
        )}
        <Section title="Reason">
          <TextArea
            height={60}
            value={reason}
            placeholder="Why is this task force being dispatched? (optional)"
            onChange={(e, value) => act('update_reason', { reason: value })} />
        </Section>
        <Section>
          <Button
            fluid
            icon="paper-plane"
            color="good"
            disabled={already_dispatching}
            content={already_dispatching ? 'An MTF is already dispatching' : 'Dispatch Task Force'}
            onClick={() => act('dispatch')} />
        </Section>
      </Window.Content>
    </Window>
  );
};
