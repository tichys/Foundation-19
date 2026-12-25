import { useLocalState } from '../../backend';
import { Button, Icon, NoticeBox } from '../../components';
import {
  EmptyState,
  MetricCard,
  ProgressMeter,
  ResearchPanel,
  ScrollBox,
  SearchInput,
  StatusChip,
} from './components';
import { C, classificationTone, statusTone, tagTone, toneColor } from './theme';

export const StatusChipList = (props) => {
  const { items = [] } = props;
  return (
    <div className="ru-row ru-row--tight">
      {items.map((item, index) => (
        <StatusChip key={index} label={item.label} tone={item.tone} icon={item.icon} />
      ))}
    </div>
  );
};

export const BreachBanner = (props) => {
  const { breaches = [], total = 0, onOpen } = props;
  if (!breaches.length) {
    return null;
  }
  return (
    <NoticeBox danger style={{ marginBottom: '8px' }}>
      <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
        <Icon name="exclamation-triangle" />
        <b>ACTIVE BREACHES: {breaches.length}</b>
        <span style={{ opacity: 0.8 }}>TOTAL THIS ROUND: {total}</span>
      </div>
      <div className="ru-row ru-row--tight">
        {breaches.map((breach) => (
          <Button
            key={breach.designation}
            size="small"
            icon="arrow-right"
            content={'SCP-' + breach.designation + ' (' + (breach.classification || 'Unknown') + ')'}
            onClick={() => onOpen && onOpen(breach.designation)} />
        ))}
      </div>
    </NoticeBox>
  );
};

export const MetricStrip = (props) => {
  const { director } = props;
  const d = director || {};
  const safety = d.safety_rating || 0;
  const safetyTone = safety > 75 ? 'good' : safety > 50 ? 'warn' : 'bad';
  return (
    <div style={{ marginBottom: '2px' }}>
      <MetricCard label="Site Pool" value={d.pool || 0} tone="warn" icon="coins" />
      <MetricCard label="Total Earned" value={d.total_earned || 0} tone="info" icon="chart-line" />
      <MetricCard label="Safety Rating" value={safety + '%'} tone={safetyTone} icon="shield-alt" />
      <MetricCard label="Research Mult" value={'+' + (d.research_multiplier || 0) + '%'} tone="info" icon="microscope" />
      <MetricCard label="Sanity Resist" value={(d.sanity_resist || 0) + '%'} tone="violet" icon="brain" />
      <MetricCard label="Containment Floor" value={(d.containment_floor || 0) + '%'} tone="orange" icon="lock" />
    </div>
  );
};

export const BuffStrip = (props) => {
  const { buffs = [] } = props;
  if (!buffs.length) {
    return null;
  }
  return (
    <ResearchPanel title="Active Project Buffs" style={{ marginBottom: '8px' }}>
      <div className="ru-row ru-row--tight">
        {buffs.map((buff) => (
          <span
            key={buff.id}
            style={{
              display: 'inline-block',
              verticalAlign: 'middle',
              border: '1px solid ' + toneColor('good'),
              background: 'rgba(79,221,79,0.08)',
              color: C.green,
              padding: '2px 6px',
              fontSize: '9px',
            }}>
            {buff.display || (buff.name + ': +' + buff.amount + ' ' + buff.stat + ' (' + buff.seconds_left + 's left)')}
          </span>
        ))}
      </div>
    </ResearchPanel>
  );
};

const STEP_META = {
  breach: { tone: 'bad', icon: 'exclamation-triangle' },
  cross_interaction: { tone: 'warn', icon: 'exchange-alt' },
  experiment: { tone: 'info', icon: 'flask' },
  experiment_active: { tone: 'info', icon: 'clock' },
  test: { tone: 'neutral', icon: 'flask' },
  dclass: { tone: 'warn', icon: 'user-plus' },
  observation: { tone: 'good', icon: 'eye' },
  insight: { tone: 'violet', icon: 'lightbulb' },
  tech: { tone: 'info', icon: 'sitemap' },
};

const STEP_PRIORITY = {
  breach: 0,
  cross_interaction: 1,
  dclass: 2,
  experiment: 3,
  experiment_active: 4,
  test: 5,
  insight: 6,
  tech: 7,
  observation: 8,
};

export const NextStepsPanel = (props, context) => {
  const { steps = [], onOpen, stateKey = 'overview' } = props;
  const [showAll, setShowAll] = useLocalState(context, stateKey + '.next_all', false);
  const sortedSteps = steps
    .map((step, index) => ({ step, index }))
    .sort((a, b) => {
      const pa = STEP_PRIORITY[a.step.kind] !== undefined ? STEP_PRIORITY[a.step.kind] : 9;
      const pb = STEP_PRIORITY[b.step.kind] !== undefined ? STEP_PRIORITY[b.step.kind] : 9;
      if (pa !== pb) {
        return pa - pb;
      }
      return a.index - b.index;
    })
    .map((entry) => entry.step);
  const visible = showAll ? sortedSteps : sortedSteps.slice(0, 6);
  return (
    <ResearchPanel
      title="Next Steps"
      subtitle="Recommended research actions for the current site state."
      actions={steps.length > 6 ? (
        <Button
          content={showAll ? 'Show less' : 'Show all (' + steps.length + ')'}
          icon={showAll ? 'chevron-up' : 'chevron-down'}
          onClick={() => setShowAll(!showAll)} />
      ) : null}>
      {steps.length === 0 ? (
        <EmptyState
          compact
          icon="check-circle"
          title="No immediate actions"
          description="No ready procedures, open requests, or available research nodes right now." />
      ) : (
        <div>
          {visible.map((step, index) => {
            const meta = STEP_META[step.kind] || { tone: 'neutral', icon: 'info-circle' };
            const hasTarget = !!step.designation;
            return (
              <div
                key={index}
                className="ru-trow"
                style={{
                  borderBottom: '1px solid rgba(255,255,255,0.04)',
                  padding: '4px 0',
                }}>
                <div style={{ width: '18px', textAlign: 'center' }}>
                  <Icon name={meta.icon} size={0.8} style={{ color: toneColor(meta.tone) }} />
                </div>
                <div style={{ color: C.text, fontSize: '10px', lineHeight: '1.35', paddingRight: '6px' }}>
                  {step.text}
                </div>
                <div style={{ width: '156px', textAlign: 'right', whiteSpace: 'nowrap' }}>
                  {hasTarget && (
                    <StatusChip label={'SCP-' + step.designation} tone="neutral" style={{ marginRight: '4px' }} />
                  )}
                  {hasTarget && onOpen && (
                    <Button
                      size="small"
                      icon="arrow-right"
                      content="Open"
                      onClick={() => onOpen(step.designation)} />
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </ResearchPanel>
  );
};

export const RunningProceduresPanel = (props) => {
  const { runs = [], canManage, onOpen, onAbort } = props;
  if (!runs.length) {
    return null;
  }
  return (
    <ResearchPanel title="Active Procedures" subtitle={runs.length + ' procedure(s) currently running.'}>
      {runs.map((run, index) => (
        <div
          key={(run.designation || '') + '-' + (run.id || index)}
          style={{
            border: '1px solid ' + C.border,
            background: C.inset,
            padding: '6px 7px',
            marginBottom: '5px',
          }}>
          <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
            <StatusChip label={'SCP-' + (run.designation || '?')} tone="neutral" />
            <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '11px' }}>
              {run.name}
            </span>
            <span style={{ color: C.dim, fontSize: '9px' }}>
              stage {run.step}/{run.steps} - {run.researcher || 'Unknown'}
            </span>
            {run.designation && onOpen && (
              <Button size="small" icon="arrow-right" content="Open" onClick={() => onOpen(run.designation)} />
            )}
            {canManage && onAbort && (
              <Button
                size="small"
                icon="times"
                color="bad"
                content="Abort"
                onClick={() => onAbort(run)} />
            )}
          </div>
          <ProgressMeter value={run.progress || 0} max={100} tone="info" showPercent />
        </div>
      ))}
    </ResearchPanel>
  );
};

export const ProjectSummaryPanel = (props) => {
  const { projects = [], onViewAll } = props;
  const open = projects.filter((p) => p.status === 'proposed' || p.status === 'active');
  if (!open.length) {
    return null;
  }
  return (
    <ResearchPanel
      title="Active Research Projects"
      subtitle={open.length + ' project(s) open for contribution.'}
      actions={<Button size="small" icon="arrow-right" content="View all" onClick={onViewAll} />}>
      {open.slice(0, 4).map((project) => (
        <div
          key={project.id}
          style={{
            marginBottom: '5px',
            padding: '6px 7px',
            border: '1px solid ' + C.border,
            background: C.inset,
          }}>
          <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
            <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '11px' }}>
              {project.title}
            </span>
            <StatusChip label={project.status} tone={statusTone(project.status)} />
            <span style={{ color: C.dim, fontSize: '9px' }}>
              {project.contributed_points}/{project.required_points} pts
            </span>
          </div>
          <ProgressMeter
            value={project.contributed_points || 0}
            max={Math.max(project.required_points || 0, 1)}
            tone="info"
            label={(project.contributed_points || 0) + ' / ' + (project.required_points || 0)} />
        </div>
      ))}
    </ResearchPanel>
  );
};

export const RecentActivityPanel = (props) => {
  const { log = [], onViewAll, limit = 5 } = props;
  const recent = log.slice(-limit).reverse();
  if (!recent.length) {
    return (
      <ResearchPanel title="Recent Activity">
        <EmptyState compact icon="history" title="No activity logged" description="Research actions, projects, teams and safety events will appear here." />
      </ResearchPanel>
    );
  }
  return (
    <ResearchPanel
      title="Recent Activity"
      actions={<Button size="small" icon="arrow-right" content="View all" onClick={onViewAll} />}>
      {recent.map((entry, index) => (
        <div
          key={index}
          className="ru-trow"
          style={{
            borderBottom: '1px solid rgba(255,255,255,0.04)',
            padding: '3px 0',
            fontSize: '10px',
          }}>
          <div style={{ width: '88px', whiteSpace: 'nowrap' }}>
            <StatusChip label={entry.tag} tone={tagTone(entry.tag)} size="tiny" />
          </div>
          <div style={{ color: C.text, paddingRight: '6px' }}>{entry.text}</div>
          <div style={{ width: '52px', color: C.faint, fontSize: '8px', textAlign: 'right', whiteSpace: 'nowrap' }}>
            {entry.time}
          </div>
        </div>
      ))}
    </ResearchPanel>
  );
};

export const ContainmentStatusPanel = (props, context) => {
  const { scpList = [], tierNames = [], onSelect } = props;
  const [search, setSearch] = useLocalState(context, (props.statePrefix || 'scpdb') + '.overview_scp_search', '');
  const filtered = scpList.filter((scp) => {
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    return String(scp.designation || '').toLowerCase().indexOf(needle) >= 0
      || String(scp.name || '').toLowerCase().indexOf(needle) >= 0;
  });
  return (
    <ResearchPanel
      title="SCP Containment Status"
      subtitle={scpList.length + ' registered anomalies'}
      actions={<span style={{ color: C.dim, fontSize: '9px' }}>Click to open dossier</span>}>
      <div style={{ marginBottom: '5px' }}>
        <SearchInput
          value={search}
          onChange={setSearch}
          placeholder="Filter anomalies..."
          width="100%" />
      </div>
      {scpList.length === 0 ? (
        <EmptyState compact icon="flask" title="No anomalies registered" />
      ) : (
        <ScrollBox className="ru-scrollbox--scp">
          {filtered.map((scp) => (
            <div
              key={scp.designation}
              onClick={() => onSelect && onSelect(scp.designation)}
              style={{
                padding: '4px 5px',
                marginBottom: '3px',
                border: '1px solid ' + C.border,
                background: scp.containment_status === 'Breached' ? 'rgba(224,80,80,0.06)' : C.inset,
                cursor: 'pointer',
              }}>
              <div className="ru-trow">
                <div style={{ width: '82px', color: C.amber, fontWeight: 'bold', fontSize: '11px', whiteSpace: 'nowrap' }}>
                  SCP-{scp.designation}
                </div>
                <div style={{ color: C.text, fontSize: '10px', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                  {scp.name}
                </div>
              </div>
              <div className="ru-row ru-row--tight" style={{ marginTop: '2px' }}>
                <StatusChip label={scp.classification} tone={classificationTone(scp.classification)} size="tiny" />
                <StatusChip label={scp.containment_status} tone={statusTone(scp.containment_status)} size="tiny" />
                <span style={{ display: 'inline-block', verticalAlign: 'middle', width: '112px' }}>
                  <ProgressMeter
                    value={scp.research_level || 0}
                    max={5}
                    tone="info"
                    label={tierNames[scp.research_level] || ('Tier ' + (scp.research_level || 0))} />
                </span>
              </div>
            </div>
          ))}
          {filtered.length === 0 && (
            <EmptyState compact icon="search" title="No matching anomalies" />
          )}
        </ScrollBox>
      )}
    </ResearchPanel>
  );
};

export const DClassRequestsPanel = (props) => {
  const { requests = [], onSelect } = props;
  if (!requests.length) {
    return (
      <ResearchPanel title="Open D-Class Requests">
        <EmptyState compact icon="user-plus" title="No open requests" description="D-Class requests filed from an anomaly dossier will appear here." />
      </ResearchPanel>
    );
  }
  return (
    <ResearchPanel title="Open D-Class Requests" subtitle={requests.length + ' request(s) awaiting security'}>
      {requests.map((request) => (
        <div
          key={request.id}
          onClick={() => onSelect && onSelect(request.designation)}
          className="ru-row ru-row--tight"
          style={{
            padding: '4px 5px',
            marginBottom: '3px',
            border: '1px solid ' + C.border,
            background: C.inset,
            cursor: 'pointer',
          }}>
          <span style={{ color: C.amber, fontWeight: 'bold', fontSize: '10px' }}>#{request.id}</span>
          <span style={{ color: C.amber, fontSize: '10px' }}>SCP-{request.designation}</span>
          <StatusChip label={request.status} tone={statusChipTone(request.status)} size="tiny" />
          <StatusChip label={request.risk + ' risk'} tone={request.risk === 'extreme' ? 'bad' : 'warn'} size="tiny" />
          <span style={{ color: C.dim, fontSize: '9px' }}>{request.location}</span>
          <span style={{ color: C.amber, fontSize: '9px' }}>{request.minutes_left}m left</span>
        </div>
      ))}
    </ResearchPanel>
  );
};

export const DiscoverySummaryPanel = (props) => {
  const { nodes = [], onOpen } = props;
  const insights = nodes.filter((node) => node.node_type === 'insight');
  const ready = insights.filter((node) => node.insight_discovered && !node.unlocked);
  const unknown = insights.filter((node) => !node.insight_discovered);
  return (
    <ResearchPanel
      title="Discovery Tracker"
      subtitle={insights.length + ' insight node(s) tracked'}
      actions={<Button size="small" icon="arrow-right" content="Open Research Web" onClick={onOpen} />}>
      {insights.length === 0 ? (
        <EmptyState compact icon="lightbulb" title="No insights tracked" />
      ) : (
        <div>
          <div className="ru-row ru-row--tight" style={{ marginBottom: '5px' }}>
            <StatusChip label={ready.length + ' READY'} tone={ready.length ? 'warn' : 'neutral'} icon="lightbulb" />
            <StatusChip label={unknown.length + ' UNDISCOVERED'} tone={unknown.length ? 'violet' : 'neutral'} icon="eye-slash" />
          </div>
          {ready.slice(0, 3).map((node) => (
            <div key={node.id} style={{ color: C.amber, fontSize: '10px', padding: '2px 0' }}>
              <Icon name="lightbulb" size={0.75} style={{ marginRight: '4px' }} /> {node.name}
            </div>
          ))}
          {unknown.slice(0, 2).map((node) => (
            <div key={node.id} style={{ color: C.dim, fontSize: '9px', padding: '2px 0' }}>
              <Icon name="circle-notch" size={0.7} style={{ marginRight: '4px' }} /> {node.name} - {node.progress_current || 0}/{node.progress_target || 1}
            </div>
          ))}
        </div>
      )}
    </ResearchPanel>
  );
};

function statusChipTone(status) {
  const text = String(status || '').toLowerCase();
  if (text === 'subject ready') {
    return 'good';
  }
  if (text === 'awaiting escort') {
    return 'warn';
  }
  return 'neutral';
}
