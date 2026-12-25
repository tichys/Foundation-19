import { useBackend, useLocalState } from '../../backend';
import { Button, Icon } from '../../components';
import {
  ActionButton,
  DataRow,
  EmptyState,
  FilterChips,
  PageHeader,
  ProgressMeter,
  RequirementChip,
  ResearchPanel,
  ScrollBox,
  SearchInput,
  SectionNote,
  StatusChip,
} from './components';
import { C, classificationTone, riskTone, statusTone, toneColor } from './theme';

const sortAnomalies = (list) => list.slice().sort((a, b) => {
  const na = Number(a.designation);
  const nb = Number(b.designation);
  if (!isNaN(na) && !isNaN(nb) && na !== nb) {
    return na - nb;
  }
  return String(a.designation || '').localeCompare(String(b.designation || ''));
});

export const AnomaliesPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const statePrefix = props.statePrefix || 'lab';
  const scpList = Array.isArray(data.scp_list) ? data.scp_list : [];
  const selected = data.selected_scp || '';
  const [search, setSearch] = useLocalState(context, statePrefix + '.anom_search', '');
  const [statusFilter, setStatusFilter] = useLocalState(context, statePrefix + '.anom_status', 'all');

  const counts = {
    all: scpList.length,
    contained: scpList.filter((scp) => scp.containment_status === 'Contained').length,
    breached: scpList.filter((scp) => scp.containment_status === 'Breached').length,
  };
  const filters = [
    { id: 'all', label: 'All', count: counts.all },
    { id: 'contained', label: 'Contained', count: counts.contained },
    { id: 'breached', label: 'Breached', count: counts.breached },
  ];

  const filtered = sortAnomalies(scpList).filter((scp) => {
    if (statusFilter === 'contained' && scp.containment_status !== 'Contained') {
      return false;
    }
    if (statusFilter === 'breached' && scp.containment_status !== 'Breached') {
      return false;
    }
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    const haystack = [scp.designation, scp.name, scp.classification].join(' ').toLowerCase();
    return haystack.indexOf(needle) >= 0;
  });

  const openAnomaly = (designation) => act('PRG_select_scp', { designation });

  return (
    <div>
      <PageHeader
        title="Anomalies"
        subtitle={scpList.length + ' registered anomalies - ' + counts.breached + ' currently breached'}
        actions={
          selected ? (
            <Button
              icon="times"
              content="Clear selection"
              onClick={() => act('PRG_clear_selection')} />
          ) : null
        } />
      <div>
        <div
          style={{
            display: 'inline-block',
            verticalAlign: 'top',
            width: '262px',
            boxSizing: 'border-box',
            paddingRight: '8px',
          }}>
          <ResearchPanel
            title="Site Anomalies"
            subtitle={filtered.length + ' shown / ' + scpList.length + ' registered'}>
            <div style={{ marginBottom: '5px' }}>
              <SearchInput
                value={search}
                onChange={setSearch}
                placeholder="Search designation or name..."
                width="100%" />
            </div>
            <div style={{ marginBottom: '6px' }}>
              <FilterChips options={filters} value={statusFilter} onChange={setStatusFilter} />
            </div>
            {scpList.length === 0 ? (
              <EmptyState compact icon="flask" title="No anomalies registered" />
            ) : filtered.length === 0 ? (
              <EmptyState compact icon="search" title="No matching anomalies" />
            ) : (
              <ScrollBox className="ru-scrollbox--anomalies">
                {filtered.map((scp) => {
                  const isSelected = scp.designation === selected;
                  return (
                    <div
                      key={scp.designation}
                      onClick={() => openAnomaly(scp.designation)}
                      style={{
                        border: '1px solid ' + (isSelected ? C.amber : C.border),
                        borderLeft: '3px solid ' + (scp.containment_status === 'Breached' ? C.red : isSelected ? C.amber : C.border),
                        background: isSelected ? 'rgba(212,160,23,0.1)' : scp.containment_status === 'Breached' ? 'rgba(224,80,80,0.05)' : C.inset,
                        padding: '5px 6px',
                        marginBottom: '4px',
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
                        <StatusChip label={scp.classification || 'Unknown'} tone={classificationTone(scp.classification)} size="tiny" />
                        <StatusChip label={scp.containment_status || 'Unknown'} tone={statusTone(scp.containment_status)} size="tiny" />
                        <span style={{ color: C.faint, fontSize: '8px' }}>
                          Tier {scp.research_level || 0}
                        </span>
                      </div>
                    </div>
                  );
                })}
              </ScrollBox>
            )}
          </ResearchPanel>
        </div>
        <div
          style={{
            display: 'inline-block',
            verticalAlign: 'top',
            width: 'calc(100% - 270px)',
            boxSizing: 'border-box',
          }}>
          {data.scp_detail ? (
            <AnomalyDetail
              statePrefix={statePrefix}
              canManage={!!props.canManage}
              selected={selected} />
          ) : (
            <ResearchPanel title="Anomaly Dossier">
              <EmptyState
                icon="file-alt"
                title="No anomaly selected"
                description="Select an anomaly from the list to open its dossier, run procedures, review codex intel, manage Class-D requests and verify containment." />
            </ResearchPanel>
          )}
        </div>
      </div>
    </div>
  );
};

const AnomalyDetail = (props, context) => {
  const { act, data } = useBackend(context);
  const { statePrefix, canManage, selected } = props;
  const detail = data.scp_detail;
  const tierNames = data.tier_names || ['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'];
  const level = detail.research_level || 0;
  const tierName = tierNames[level] || ('Tier ' + level);
  const nextThreshold = detail.next_threshold || 0;
  const activeExperiments = Array.isArray(data.active_experiments) ? data.active_experiments : [];
  const [detailTab, setDetailTab] = useLocalState(context, statePrefix + '.anom_tab', 'procedures');

  const tabs = [
    { id: 'procedures', label: 'Procedures', icon: 'flask', badge: activeExperiments.length || null },
    { id: 'intel', label: 'Data & Codex', icon: 'book-medical' },
    { id: 'containment', label: 'Containment & Requests', icon: 'shield-alt' },
  ];

  return (
    <div>
      <ResearchPanel
        title={'SCP-' + detail.designation}
        subtitle={detail.name}
        actions={
          <span className="ru-row ru-row--tight" style={{ display: 'inline-block' }}>
            <StatusChip label={detail.classification || 'Unknown'} tone={classificationTone(detail.classification)} />
            <StatusChip label={detail.containment_status || 'Unknown'} tone={statusTone(detail.containment_status)} />
            <Button
              size="small"
              icon="times"
              content="Clear"
              onClick={() => act('PRG_clear_selection')} />
          </span>
        }>
        <div className="ru-row ru-row--top" style={{ marginBottom: '4px' }}>
          <div style={{ width: '32%', boxSizing: 'border-box' }}>
            <div style={{ color: C.faint, fontSize: '8px', letterSpacing: '0.08em', marginBottom: '2px' }}>RESEARCH TIER</div>
            <div style={{ color: C.amber, fontWeight: 'bold', fontSize: '11px', marginBottom: '3px' }}>{tierName}</div>
            <ProgressMeter
              value={detail.research_points || 0}
              max={nextThreshold || Math.max(detail.research_points || 0, 1)}
              tone="info"
              label={(detail.research_points || 0) + ' / ' + (nextThreshold || 'MAX') + ' pts'} />
          </div>
          <div style={{ width: '32%', boxSizing: 'border-box' }}>
            <div style={{ color: C.faint, fontSize: '8px', letterSpacing: '0.08em', marginBottom: '2px' }}>NEXT TIER</div>
            <div style={{ color: C.text, fontWeight: 'bold', fontSize: '11px', marginBottom: '3px' }}>
              {level < 5 ? (tierNames[level + 1] || ('Tier ' + (level + 1))) : 'MAXIMUM TIER'}
            </div>
            <SectionNote style={{ marginBottom: 0 }}>
              {level < 5
                ? ((Math.max(0, nextThreshold - (detail.research_points || 0))) + ' pts remaining')
                : 'All research tiers complete.'}
            </SectionNote>
          </div>
          <div style={{ width: '30%', boxSizing: 'border-box' }}>
            <div style={{ color: C.faint, fontSize: '8px', letterSpacing: '0.08em', marginBottom: '2px' }}>CONTAINMENT RATING</div>
            <div style={{ color: C.text, fontWeight: 'bold', fontSize: '11px' }}>{detail.containment_rating || 'Unknown'}</div>
            <div style={{ color: C.dim, fontSize: '9px' }}>
              Breached {detail.times_breached || 0} time(s)
            </div>
          </div>
        </div>
        <div className="ru-row ru-row--tight" style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '6px' }}>
          {tabs.map((tab) => (
            <Button
              key={tab.id}
              icon={tab.icon}
              content={tab.badge ? tab.label + ' (' + tab.badge + ')' : tab.label}
              selected={detailTab === tab.id}
              onClick={() => setDetailTab(tab.id)} />
          ))}
        </div>
      </ResearchPanel>
      {detailTab === 'procedures' && (
        <ProceduresTab canManage={canManage} selected={selected} />
      )}
      {detailTab === 'intel' && <IntelTab />}
      {detailTab === 'containment' && (
        <ContainmentTab canManage={canManage} selected={selected} />
      )}
    </div>
  );
};

const ProceduresTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { canManage, selected } = props;
  const tierNames = data.tier_names || ['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'];
  const level = (data.scp_detail && data.scp_detail.research_level) || 0;
  const experiments = Array.isArray(data.experiments) ? data.experiments : [];
  const activeRuns = Array.isArray(data.active_experiments) ? data.active_experiments : [];
  const readyCount = experiments.filter((exp) => exp.can_start).length;

  return (
    <div>
      {activeRuns.length > 0 && (
        <ResearchPanel
          title="Active Procedures"
          subtitle={activeRuns.length + ' procedure(s) running on this anomaly'}>
          {activeRuns.map((run) => (
            <div
              key={run.id}
              style={{
                border: '1px solid ' + C.border,
                borderLeft: '3px solid ' + C.blue,
                background: C.inset,
                padding: '6px 7px',
                marginBottom: '5px',
              }}>
              <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '11px' }}>
                  {run.name}
                </span>
                <StatusChip label={'Stage ' + run.step + '/' + run.steps} tone="info" icon="clock" />
                <span style={{ color: C.dim, fontSize: '9px' }}>{run.researcher || 'Unknown'}</span>
                {canManage && (
                  <ActionButton
                    content="Abort"
                    icon="times"
                    color="bad"
                    onClick={() => act('PRG_abort_experiment', { designation: selected })} />
                )}
              </div>
              <ProgressMeter value={run.progress || 0} max={100} tone="info" showPercent />
            </div>
          ))}
        </ResearchPanel>
      )}
      <ResearchPanel
        title="Available Procedures"
        subtitle={readyCount + ' ready / ' + experiments.length + ' available'}
        actions={<StatusChip label={'TIER ' + tierNames[level].toUpperCase()} tone="info" />}>
        <SectionNote>
          Timed procedures. Stay with the anomaly while a procedure runs. Some require a Class-D subject, an anomalous
          object scanner in hand, or another anomaly nearby. Completed procedures earn SCP research points and can unlock codex intel.
        </SectionNote>
        {experiments.length === 0 ? (
          <EmptyState icon="flask" title="No procedures available" description="No research procedures are defined for this anomaly." />
        ) : (
          <div>
            {experiments.map((exp) => {
              const reqIndex = tierNames.findIndex(
                (name) => String(name).toLowerCase() === String(exp.required_tier || '').toLowerCase()
              );
              const tierMet = reqIndex >= 0 ? level >= reqIndex : true;
              const reasons = Array.isArray(exp.reasons) ? exp.reasons : [];
              let disabledReason = null;
              if (!exp.can_start) {
                disabledReason = reasons.length ? reasons.join(' ') : 'Requirements are not met.';
              } else if (!canManage) {
                disabledReason = 'Requires Level 3 science clearance.';
              }
              return (
                <div
                  key={exp.id}
                  style={{
                    border: '1px solid ' + C.border,
                    borderLeft: '3px solid ' + (exp.can_start ? toneColor('good') : C.border),
                    background: C.inset,
                    padding: '7px 8px',
                    marginBottom: '6px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                    <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '12px' }}>
                      {exp.name}
                    </span>
                    <StatusChip label={exp.risk + ' risk'} tone={riskTone(exp.risk)} icon="exclamation-triangle" />
                    <StatusChip label={'+' + exp.points + ' PTS'} tone="warn" icon="coins" />
                    <StatusChip label={exp.duration + 's'} tone="neutral" icon="clock" />
                    <StatusChip label={exp.required_tier} tone={tierMet ? 'info' : 'bad'} icon="layer-group" />
                  </div>
                  <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.4', marginBottom: '4px' }}>
                    {exp.description}
                  </div>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
                    <RequirementChip label={exp.required_tier + ' tier'} met={tierMet} icon="layer-group" />
                    {exp.subject_required ? (
                      <RequirementChip
                        label={exp.subject_ready ? 'Class-D subject ready' : 'Class-D subject required'}
                        met={!!exp.subject_ready}
                        icon="user" />
                    ) : null}
                    {exp.requires_scanner ? (
                      <RequirementChip
                        label={exp.scanner_ready ? 'Scanner in hand' : 'Anomaly scanner required'}
                        met={!!exp.scanner_ready}
                        icon="ruler" />
                    ) : null}
                    {exp.requires_second_scp ? (
                      <RequirementChip
                        label={exp.second_scp_ready ? 'Second anomaly nearby' : 'Second anomaly required nearby'}
                        met={!!exp.second_scp_ready}
                        icon="exchange-alt" />
                    ) : null}
                  </div>
                  {reasons.length > 0 && (
                    <div style={{ marginBottom: '4px' }}>
                      {reasons.map((reason, index) => (
                        <div key={index} style={{ color: C.red, fontSize: '9px', lineHeight: '1.4' }}>
                          <Icon name="times" size={0.7} style={{ marginRight: '3px' }} />
                          {reason}
                        </div>
                      ))}
                    </div>
                  )}
                  <ActionButton
                    icon="flask"
                    content="Start Procedure"
                    color={exp.can_start ? 'good' : undefined}
                    disabled={!exp.can_start || !canManage}
                    disabledReason={disabledReason}
                    onClick={() => act('PRG_start_experiment', { experiment_id: exp.id })} />
                </div>
              );
            })}
          </div>
        )}
      </ResearchPanel>
    </div>
  );
};

const IntelTab = (props, context) => {
  const { data } = useBackend(context);
  const codexEntry = data.codex_entry;
  const codexProgress = data.codex_progress;
  const traits = Array.isArray(data.personality_traits) ? data.personality_traits : [];
  const knownCodes = Array.isArray(data.known_codes) ? data.known_codes : [];

  const codexState = codexEntry ? (codexEntry.unlock_state || 0) : 0;
  const codexText = (minState) => (codexState >= minState ? C.text : C.dim);

  return (
    <div>
      <ResearchPanel
        title="Personal Codex Entry"
        subtitle="Your personal dossier record for this anomaly"
        actions={codexProgress ? (
          <StatusChip
            label={'ARCHIVE ' + (codexProgress.unlocked || 0) + '/' + (codexProgress.total || 0)}
            tone="info"
            icon="book" />
        ) : null}>
        {!codexEntry ? (
          <EmptyState compact icon="book" title="No codex entry" description="No codex entry exists for this designation." />
        ) : (
          <div>
            <DataRow label="Anomaly">
              <span style={{ color: codexText(1), fontWeight: 'bold' }}>{codexEntry.name}</span>
            </DataRow>
            <DataRow label="Class">
              <span style={{ color: codexText(1) }}>{codexEntry.classification}</span>
            </DataRow>
            <DataRow label="Threat">
              <span style={{ color: codexText(1) }}>{codexEntry.threat_level}</span>
            </DataRow>
            <DataRow label="Summary">
              <span style={{ color: codexText(2) }}>{codexEntry.description}</span>
            </DataRow>
            <DataRow label="Containment">
              <span style={{ color: codexText(3) }}>{codexEntry.containment_procedures}</span>
            </DataRow>
            <DataRow label="Lore">
              <span style={{ color: codexText(3) }}>{codexEntry.lore}</span>
            </DataRow>
            {codexProgress && (
              <div style={{ marginTop: '6px', marginBottom: '5px' }}>
                <ProgressMeter
                  value={codexProgress.unlocked || 0}
                  max={Math.max(codexProgress.total || 1, 1)}
                  tone="info"
                  label={(codexProgress.unlocked || 0) + ' / ' + (codexProgress.total || 0) + ' entries unlocked'} />
              </div>
            )}
            {codexEntry.next_unlock && (
              <SectionNote style={{ marginBottom: 0 }}>
                <span style={{ color: C.faint }}>NEXT UNLOCK: </span>
                {codexEntry.next_unlock}
              </SectionNote>
            )}
          </div>
        )}
      </ResearchPanel>
      <ResearchPanel
        title="Behavioral Traits"
        subtitle={traits.length + ' trait(s) assigned this round'}>
        {traits.length === 0 ? (
          <EmptyState compact icon="brain" title="No behavioral traits assigned" description="No behavioral traits are active on this anomaly this round." />
        ) : (
          <div>
            {traits.map((trait, index) => {
              const known = trait.state === 3;
              const suspected = trait.state === 2;
              const label = known ? trait.name : suspected ? trait.name + ' (?)' : trait.state === 1 ? '?????' : trait.name;
              const stateLabel = known ? 'CONFIRMED' : suspected ? 'SUSPECTED' : 'UNKNOWN';
              const stateTone = known ? 'good' : suspected ? 'warn' : 'neutral';
              return (
                <div
                  key={index}
                  style={{
                    display: 'inline-block',
                    verticalAlign: 'top',
                    width: '48.5%',
                    boxSizing: 'border-box',
                    marginRight: '1.5%',
                    marginBottom: '5px',
                    border: '1px solid ' + C.border,
                    background: C.inset,
                    padding: '6px 7px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                    <span style={{ color: known ? C.textStrong : suspected ? C.amber : C.dim, fontWeight: 'bold', fontSize: '11px' }}>
                      {label}
                    </span>
                    <StatusChip label={stateLabel} tone={stateTone} />
                  </div>
                  <div style={{ color: known ? C.text : C.dim, fontSize: '10px', lineHeight: '1.4' }}>
                    {trait.description}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </ResearchPanel>
      {knownCodes.length > 0 && (
        <ResearchPanel
          title="Known Combinations"
          subtitle="Codes identified via dimensional research (SCP-216)">
          <SectionNote>
            Resonant codes always yield contents. Identified codes are shared with your personal codex.
          </SectionNote>
          <div className="ru-row ru-row--tight">
            {knownCodes.map((code, index) => (
              <StatusChip key={index} label={(index + 1) + ': ' + code} tone="violet" />
            ))}
          </div>
        </ResearchPanel>
      )}
    </div>
  );
};

const ContainmentTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { canManage, selected } = props;
  const tierNames = data.tier_names || ['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'];
  const zone = data.zone_data;
  const canVerify = !!data.can_verify;
  const cooldown = data.verify_cooldown_remaining || 0;
  const history = Array.isArray(data.containment_history) ? data.containment_history.slice().reverse() : [];
  const openRequest = data.open_request;
  const arrived = !!data.dclass_arrived;
  const breached = (data.scp_detail && data.scp_detail.containment_status) === 'Breached';
  const countermeasure = data.countermeasure;

  const requestDisabledReason = !canManage
    ? 'Requires Level 3 science clearance.'
    : (breached ? 'Cannot request subjects while this anomaly is breached.' : null);

  let countermeasureLockReason = null;
  if (countermeasure && !countermeasure.unlocked) {
    if ((countermeasure.current_tier || 0) < (countermeasure.required_tier || 0)) {
      countermeasureLockReason = 'Raise SCP-' + selected + ' research to '
        + (tierNames[countermeasure.required_tier] || ('tier ' + countermeasure.required_tier)) + ' tier first.';
    } else if (countermeasure.node_id && !countermeasure.node_unlocked) {
      countermeasureLockReason = 'Unlock the associated countermeasure node in the Research Web.';
    } else {
      countermeasureLockReason = 'Countermeasure locked.';
    }
  }

  return (
    <div>
      <ResearchPanel
        title="Containment Verification"
        subtitle="Scan the anomaly's containment zone for integrity and power state"
        actions={zone ? (
          <StatusChip
            label={zone.has_power ? 'ZONE POWER ONLINE' : 'ZONE POWER OFFLINE'}
            tone={zone.has_power ? 'good' : 'bad'}
            icon="bolt" />
        ) : null}>
        {zone ? (
          <div>
            <DataRow label="Zone">{zone.area_name || 'Unknown'}</DataRow>
            <DataRow label="Power">
              <span style={{ color: zone.has_power ? C.green : C.red }}>{zone.has_power ? 'ONLINE' : 'OFFLINE'}</span>
            </DataRow>
            <DataRow label="Integrity">
              <div style={{ maxWidth: '300px' }}>
                <ProgressMeter
                  value={zone.integrity || 0}
                  max={100}
                  tone={(zone.integrity || 0) >= 70 ? 'good' : (zone.integrity || 0) >= 40 ? 'warn' : 'bad'}
                  showPercent />
              </div>
            </DataRow>
            {zone.status && (
              <DataRow label="Status">
                <span style={{ color: statusTone(zone.status) === 'bad' ? C.red : C.text }}>{zone.status}</span>
              </DataRow>
            )}
            <div className="ru-row ru-row--tight" style={{ marginTop: '6px' }}>
              <ActionButton
                icon="search-plus"
                content="Run Verification Scan"
                color={canVerify && canManage ? 'good' : undefined}
                disabled={!canManage || !canVerify}
                disabledReason={!canManage
                  ? 'Requires Level 3 science clearance.'
                  : (!canVerify ? 'Scanner recharging: ' + cooldown + 's remaining.' : null)}
                onClick={() => act('PRG_verify_containment')} />
              {!canVerify && (
                <StatusChip label={'SCANNER RECHARGING ' + cooldown + 's'} tone="warn" icon="clock" />
              )}
            </div>
            <SectionNote style={{ marginTop: '5px', marginBottom: 0 }}>
              A confirmed scan in zone awards research points and validates the registered containment state.
            </SectionNote>
          </div>
        ) : (
          <EmptyState compact icon="shield-alt" title="No containment zone registered" description="No containment zone is linked to this anomaly." />
        )}
      </ResearchPanel>
      <ResearchPanel
        title="D-Class Request"
        subtitle="Request a Class-D subject for procedures that require one">
        {openRequest ? (
          <div>
            <div className="ru-row ru-row--tight" style={{ marginBottom: '5px' }}>
              <StatusChip label={'REQUEST #' + openRequest.id} tone="neutral" icon="hashtag" />
              <StatusChip label={openRequest.status} tone={statusTone(openRequest.status)} icon={arrived ? 'check' : 'clock'} />
              <StatusChip label={(openRequest.risk || 'high') + ' risk'} tone={openRequest.risk === 'extreme' ? 'bad' : 'warn'} />
            </div>
            <DataRow label="Requested by">{openRequest.requested_by || 'Unknown'}</DataRow>
            <DataRow label="Location">{openRequest.location || 'Unknown'}</DataRow>
            <DataRow label="Time left">{openRequest.minutes_left || 0}m</DataRow>
            {arrived && (
              <div style={{ marginTop: '4px' }}>
                <StatusChip label="Subject ready - procedures may begin" tone="good" icon="user-check" />
              </div>
            )}
            <div style={{ marginTop: '6px' }}>
              <ActionButton
                icon="times"
                content="Cancel Request"
                color="bad"
                disabled={!canManage}
                disabledReason={!canManage ? 'Requires Level 3 science clearance.' : null}
                onClick={() => act('PRG_cancel_dclass')} />
            </div>
          </div>
        ) : (
          <div>
            <SectionNote>
              File a request for security to escort a Class-D subject to this chamber. Procedures that require a subject
              can only start once the subject arrives. High risk requests escort faster; extreme risk requests are for
              dangerous anomalies.
            </SectionNote>
            <div className="ru-row ru-row--tight">
              <ActionButton
                icon="user-plus"
                content="Request D-Class (High Risk)"
                color="average"
                disabled={!!requestDisabledReason}
                disabledReason={requestDisabledReason}
                onClick={() => act('PRG_request_dclass', { risk: 'high' })} />
              <ActionButton
                icon="user-shield"
                content="Request D-Class (Extreme Risk)"
                color="bad"
                disabled={!!requestDisabledReason}
                disabledReason={requestDisabledReason}
                onClick={() => act('PRG_request_dclass', { risk: 'extreme' })} />
            </div>
          </div>
        )}
      </ResearchPanel>
      <ResearchPanel
        title="Countermeasures"
        subtitle="Research-derived containment equipment">
        {countermeasure ? (
          <div>
            <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
              <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '12px' }}>
                {countermeasure.name}
              </span>
              <StatusChip
                label={countermeasure.unlocked ? 'UNLOCKED' : 'LOCKED'}
                tone={countermeasure.unlocked ? 'good' : 'warn'}
                icon={countermeasure.unlocked ? 'check' : 'lock'} />
            </div>
            <DataRow label="Required tier">
              {tierNames[countermeasure.required_tier] || ('Tier ' + countermeasure.required_tier)}
            </DataRow>
            <DataRow label="Current tier">
              {tierNames[countermeasure.current_tier] || ('Tier ' + countermeasure.current_tier)}
            </DataRow>
            {countermeasureLockReason && (
              <div style={{ color: C.amber, fontSize: '9px', marginTop: '4px' }}>
                {countermeasureLockReason}
              </div>
            )}
            <DataRow label="Fabrication">
              <span style={{ color: (countermeasure.cooldown_left || 0) > 0 ? C.amber : C.text }}>
                {countermeasure.cost || 0} site points
                {(countermeasure.cooldown_left || 0) > 0 ? ' - recharging ' + countermeasure.cooldown_left + 's' : ''}
              </span>
            </DataRow>
            <div style={{ marginTop: '6px' }}>
              <ActionButton
                icon="print"
                content="Fabricate Countermeasure"
                color={countermeasure.unlocked ? 'good' : undefined}
                disabled={!canManage || !countermeasure.unlocked || (countermeasure.cooldown_left || 0) > 0 || ((countermeasure.pool || 0) < (countermeasure.cost || 0))}
                disabledReason={!canManage
                  ? 'Requires Level 3 science clearance.'
                  : (countermeasureLockReason
                    || ((countermeasure.cooldown_left || 0) > 0
                      ? 'Fabricator recharging: ' + countermeasure.cooldown_left + 's remaining.'
                      : ((countermeasure.pool || 0) < (countermeasure.cost || 0) ? 'Not enough site research points.' : null)))}
                onClick={() => act('PRG_fabricate_countermeasure')} />
            </div>
          </div>
        ) : (
          <EmptyState compact icon="shield-alt" title="No countermeasure program" description="No countermeasure program exists for this anomaly." />
        )}
      </ResearchPanel>
      {history.length > 0 && (
        <ResearchPanel
          title="Containment History"
          subtitle={history.length + ' status change(s) this round'}>
          {history.map((entry, index) => (
            <div
              key={index}
              className="ru-trow"
              style={{
                padding: '3px 0',
                borderBottom: '1px solid rgba(255,255,255,0.04)',
              }}>
              <div>
                <StatusChip
                  label={entry.status || 'Unknown'}
                  tone={statusTone(entry.status)}
                  size="tiny"
                  icon={entry.status === 'Breached' ? 'exclamation-triangle' : 'check'} />
              </div>
              <div style={{ width: '64px', color: C.dim, fontSize: '9px', textAlign: 'right' }}>
                {entry.time}
              </div>
            </div>
          ))}
        </ResearchPanel>
      )}
    </div>
  );
};
