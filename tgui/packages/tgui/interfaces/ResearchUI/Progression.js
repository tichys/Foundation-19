import { useBackend } from '../../backend';
import { Button } from '../../components';
import {
  EmptyState,
  MetricCard,
  ProgressMeter,
  ResearchPanel,
  SectionNote,
  SectionSubHeader,
  StatusChip,
} from './components';
import { C } from './theme';

export const ProgressionTab = (props, context) => {
  const { act, data } = useBackend(context);
  const prog = data.progression;
  if (!prog) {
    return (
      <ResearchPanel title="Researcher Record">
        <EmptyState
          icon="user-circle"
          title="Researcher progression offline"
          description="The researcher progression subsystem is not available in this round." />
      </ResearchPanel>
    );
  }
  const options = prog.spec_options || [];
  const locked = !!prog.round_active;
  return (
    <div>
      <ResearchPanel title="Researcher Record" subtitle="Your personal contribution and rank this round.">
        <div style={{ marginBottom: '2px' }}>
          <MetricCard label="Rank" value={prog.rank || 'Research Assistant'} tone="warn" icon="user-circle" />
          <MetricCard label="Level" value={prog.level || 1} tone="info" icon="level-up-alt" />
          <MetricCard label="Tests Run" value={prog.tests_completed || 0} tone="info" icon="flask" />
          <MetricCard label="Points Contributed" value={prog.points_contributed || 0} tone="good" icon="coins" />
          <MetricCard label="First Contacts" value={prog.first_contacts || 0} tone="violet" icon="eye" />
          <MetricCard label="Discoveries" value={prog.discoveries || 0} tone="warn" icon="lightbulb" />
        </div>
        <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
          <span style={{ color: C.faint, fontSize: '9px', letterSpacing: '0.08em' }}>
            EXPERIENCE
          </span>
          <span style={{ color: C.dim, fontSize: '9px' }}>
            {prog.max_level ? (prog.xp + ' XP (MAX)') : ((prog.xp || 0) + ' / ' + (prog.next_level_xp || 0) + ' XP')}
          </span>
          <StatusChip
            label={prog.specialization_name || 'No specialization'}
            tone={prog.specialization ? 'good' : 'neutral'}
            icon="id-badge" />
        </div>
        <div style={{ marginBottom: '6px' }}>
          <ProgressMeter
            value={prog.xp || 0}
            max={Math.max(prog.next_level_xp || 1, prog.xp || 0, 1)}
            tone="good"
            label={prog.max_level ? (prog.xp + ' XP (MAX)') : ((prog.xp || 0) + ' / ' + (prog.next_level_xp || 0) + ' XP')} />
        </div>
        <div>
          <StatusChip
            label={locked ? 'Specialization locked until next round' : 'Specialization change available before research starts'}
            tone={locked ? 'warn' : 'neutral'}
            icon={locked ? 'lock' : 'lock-open'} />
          <SectionNote style={{ marginTop: '4px', marginBottom: 0 }}>
            {locked
              ? 'You have started research activity this round, locking your specialization until the next round.'
              : 'Choose a specialization before starting research. It locks once you begin research activity this round.'}
          </SectionNote>
        </div>
        {(prog.rank_perks || []).length > 0 ? (
          <div style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px', marginTop: '6px' }}>
            <SectionSubHeader>Rank Perks</SectionSubHeader>
            {prog.rank_perks.map((perk) => (
              <div key={perk.level} className="ru-row ru-row--tight" style={{ marginBottom: '2px' }}>
                <StatusChip label={'L' + perk.level + ' ' + perk.name} tone={perk.active ? 'good' : 'neutral'} size="tiny" />
                <span style={{ color: perk.active ? C.text : C.faint, fontSize: '9px' }}>
                  {perk.perk}
                </span>
              </div>
            ))}
          </div>
        ) : null}
      </ResearchPanel>
      <ResearchPanel title="Specializations" subtitle="Research bonuses apply to procedures based on their category.">
        {options.length === 0 ? (
          <EmptyState compact icon="id-badge" title="No specializations available" />
        ) : (
          <div>
            {options.map((opt) => {
              const selected = opt.id === prog.specialization;
              return (
                <div
                  key={opt.id}
                  style={{
                    display: 'inline-block',
                    verticalAlign: 'top',
                    width: '48%',
                    boxSizing: 'border-box',
                    marginRight: '1.5%',
                    marginBottom: '6px',
                    border: '1px solid ' + (selected ? C.green : C.border),
                    background: selected ? 'rgba(79,221,79,0.06)' : C.inset,
                    padding: '7px 8px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                    <span style={{ color: selected ? C.green : C.amber, fontWeight: 'bold', fontSize: '11px' }}>
                      {opt.name}
                    </span>
                    {selected && <StatusChip label="ACTIVE" tone="good" icon="check" />}
                  </div>
                  <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.4', marginBottom: '4px' }}>
                    {opt.description}
                  </div>
                  <div style={{ color: C.text, fontSize: '9px', borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '4px', marginBottom: '5px' }}>
                    <span style={{ color: C.faint }}>BONUS: </span>{opt.bonus_text}
                  </div>
                  <Button
                    icon={selected ? 'check' : 'check-circle'}
                    content={selected ? 'Selected' : 'Select Specialization'}
                    selected={selected}
                    disabled={selected || locked}
                    onClick={() => act('PRG_select_specialization', { specialization: opt.id })} />
                </div>
              );
            })}
          </div>
        )}
      </ResearchPanel>
    </div>
  );
};
