import { useBackend } from '../backend';
import { Box, Button, Section, TextArea } from '../components';
import { Window } from '../layouts';

// Task-force catalog is HARDCODED here, matching /datum/mtf_task_force
// entries in code/game/mtf_dispatch.dm. Rendering from a static list makes
// the selection UI immune to any backend data-pipeline failure; the DM side
// validates the selected typepath on dispatch.
const TASK_FORCES = [
  {
    id: '/datum/mtf_task_force/epsilon_11',
    name: 'Epsilon-11 "Nine-Tailed Fox"',
    description: 'Standard site response task force. Balanced infantry element for recontainment operations.',
  },
  {
    id: '/datum/mtf_task_force/epsilon_11_assault',
    name: 'Epsilon-11 "Nine-Tailed Fox" (Breacher Kit)',
    description: 'Epsilon-11 with breacher kits — heavy entry package for fortified anomalies.',
  },
  {
    id: '/datum/mtf_task_force/eta_10',
    name: 'Eta-10 "See No Evil"',
    description: 'Non-standard anomaly specialists. Optics and C4 — suited to cognitohazard and stealth work.',
  },
  {
    id: '/datum/mtf_task_force/beta_7',
    name: 'Beta-7 "Maz Hatters"',
    description: 'Hazmat-trained task force for chemical, biological and radiological anomalies.',
  },
  {
    id: '/datum/mtf_task_force/epsilon_9',
    name: 'Epsilon-9 "Fire-eaters"',
    description: 'Fire-response element. Incendiaries and smoke — built to burn anomalous outbreaks out.',
  },
  {
    id: '/datum/mtf_task_force/nu_7',
    name: 'Nu-7 "Hammer Down"',
    description: 'Battalion-strength combat element. Heavy armor and cluster munitions for site-loss scenarios.',
  },
  {
    id: '/datum/mtf_task_force/alpha_1',
    name: 'Alpha-1 "Red Right Hand"',
    description: "The O5 Council's elite detail. Send for infiltrators, rogue elements, and delicate work.",
  },
  {
    id: '/datum/mtf_task_force/omega_1',
    name: 'Omega-1 "Laws Left Hand"',
    description: 'Internal tribunal enforcement. Batons and cuffs — sent when Foundation personnel are the anomaly.',
  },
];

export const MtfDispatch = (props, context) => {
  const { act, data } = useBackend(context);
  const { selected_mtf = '', reason = '', already_dispatching = false } = data;
  const selected = TASK_FORCES.find((mtf) => mtf.id === selected_mtf);

  return (
    <Window width={420} height={560}>
      <Window.Content scrollable>
        <Section title="Select Mobile Task Force">
          {TASK_FORCES.map((mtf) => (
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
