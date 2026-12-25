import { useBackend, useLocalState } from '../../backend';
import { Button, Dropdown } from '../../components';
import {
  EmptyState,
  FilterChips,
  ProgressMeter,
  ResearchPanel,
  SectionNote,
  StatusChip,
} from './components';
import { C, statusTone } from './theme';

export const ProjectsPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const statePrefix = props.statePrefix || 'lab';
  const canManage = !!props.canManage;
  const director = data.director || {};
  const projects = director.projects || [];
  const templates = director.project_templates || [];
  const teams = director.teams || [];
  const scpList = data.scp_list || [];
  const cmDesignations = data.countermeasure_designations || [];
  const currentCkey = data.user_ckey || data.ckey || null;
  const selectedScp = data.selected_scp || '';

  const [statusFilter, setStatusFilter] = useLocalState(context, statePrefix + '.project_status', 'all');
  const [teamChoice, setTeamChoice] = useLocalState(context, statePrefix + '.project_team', '');
  const [targetChoice, setTargetChoice] = useLocalState(context, statePrefix + '.project_target', '');

  const myTeams = teams.filter((team) => (team.members_raw || []).indexOf(currentCkey) >= 0);
  const activeCount = projects.filter((project) => project.status === 'active').length;
  const openCount = projects.filter((project) => project.status === 'proposed' || project.status === 'active').length;
  const activeCap = director.project_active_cap || 3;
  const openCap = director.project_open_cap || 6;
  const openCapReached = openCount >= openCap;
  const activeCapReached = activeCount >= activeCap;
  const targetScp = targetChoice === ''
    ? selectedScp
    : (targetChoice === '__none__' ? '' : targetChoice);
  const targetOptions = [
    {
      value: '',
      displayText: selectedScp
        ? 'Selected anomaly (SCP-' + selectedScp + ')'
        : 'Selected anomaly (none)',
    },
    { value: '__none__', displayText: 'No target anomaly' },
  ].concat(scpList.map((scp) => ({
    value: scp.designation,
    displayText: 'SCP-' + scp.designation + ' - ' + (scp.name || 'Unknown'),
  })));
  const targetDisplay = targetScp
    ? 'SCP-' + targetScp + (selectedScp === targetScp ? ' (selected)' : '')
    : 'No target anomaly';

  const counts = { all: projects.length };
  ['proposed', 'active', 'completed', 'revoked'].forEach((status) => {
    counts[status] = projects.filter((p) => p.status === status).length;
  });
  const filters = [
    { id: 'all', label: 'All', count: counts.all },
    { id: 'proposed', label: 'Proposed', count: counts.proposed },
    { id: 'active', label: 'Active', count: counts.active },
    { id: 'completed', label: 'Completed', count: counts.completed },
    { id: 'revoked', label: 'Revoked', count: counts.revoked },
  ];
  const sortedProjects = projects
    .filter((project) => statusFilter === 'all' || project.status === statusFilter)
    .slice()
    .sort((a, b) => {
      const order = { proposed: 0, active: 1, completed: 2, revoked: 3 };
      const oa = order[a.status] !== undefined ? order[a.status] : 4;
      const ob = order[b.status] !== undefined ? order[b.status] : 4;
      return oa - ob;
    });

  const launchTemplate = (template) => {
    act('PRG_create_project_template', {
      template_id: template.id,
      team_id: teamChoice || null,
      designation: targetScp || null,
    });
  };

  return (
    <div>
      <ResearchPanel
        title="Project Templates"
        subtitle="Launch a templated project; completion pays the listed reward and credits contributors automatically."
        actions={
          <span title={openCapReached ? 'Open project limit reached (' + openCount + '/' + openCap + '). Complete or revoke a project first.' : undefined}>
            <Button
              icon="plus"
              content="File Custom Project"
              color="good"
              disabled={openCapReached}
              onClick={() => act('PRG_create_project', { team_id: teamChoice || null })} />
          </span>
        }>
        <div className="ru-row" style={{ marginBottom: '7px' }}>
          <span style={{ color: C.faint, fontSize: '9px', letterSpacing: '0.08em' }}>TARGET</span>
          <Dropdown
            width="260px"
            selected={targetChoice}
            displayText={targetDisplay}
            options={targetOptions}
            onSelected={(value) => setTargetChoice(value)} />
          <span style={{ color: C.faint, fontSize: '9px', letterSpacing: '0.08em' }}>TEAM</span>
          {myTeams.length > 0 ? (
            <FilterChips
              options={[{ id: '', label: 'Auto' }].concat(myTeams.map((team) => ({ id: team.id, label: team.name })))}
              value={teamChoice}
              onChange={setTeamChoice} />
          ) : (
            <span style={{ color: C.dim, fontSize: '9px' }}>Auto (no teams)</span>
          )}
        </div>
        <SectionNote>
          Custom projects target the selected anomaly (SCP-{selectedScp || '-'}). Pick a target above for targeted templates, or use templates that apply to any anomaly.
        </SectionNote>
        <div className="ru-row ru-row--tight" style={{ marginBottom: '7px' }}>
          <StatusChip label={'ACTIVE ' + activeCount + '/' + activeCap} tone={activeCapReached ? 'warn' : 'neutral'} icon="clipboard-list" />
          <StatusChip label={'OPEN ' + openCount + '/' + openCap} tone={openCapReached ? 'warn' : 'neutral'} icon="folder-open" />
          <span style={{ color: C.faint, fontSize: '9px' }}>
            Open = proposed + active. Overlapping anomaly targets are blocked.
          </span>
        </div>
        {templates.length === 0 ? (
          <EmptyState compact icon="rocket" title="No project templates available" />
        ) : (
          <div>
            {templates.map((template) => {
              const needsTarget = !!template.requires_target;
              const needsCm = !!template.reward_unlock_cm_node;
              const hasValidTarget = targetScp && cmDesignations.indexOf(targetScp) >= 0;
              const blockedReason = (needsCm && !(targetScp && hasValidTarget))
                ? 'Select an anomaly with a countermeasure program first.'
                : (needsTarget && !targetScp)
                  ? (template.target_hint || 'Select a target anomaly first.')
                  : null;
              const capReason = openCapReached
                ? 'Open project limit reached (' + openCount + '/' + openCap + '). Complete or revoke a project first.'
                : (canManage && activeCapReached
                  ? 'Active project limit reached (' + activeCount + '/' + activeCap + '). Revoke or complete an active project first.'
                  : null);
              const finalBlockedReason = blockedReason || capReason;
              const disabled = !!finalBlockedReason;
              return (
                <div
                  key={template.id}
                  style={{
                    display: 'inline-block',
                    verticalAlign: 'top',
                    width: '48.5%',
                    boxSizing: 'border-box',
                    marginRight: '1.5%',
                    marginBottom: '6px',
                    border: '1px solid ' + C.border,
                    background: C.inset,
                    padding: '7px 8px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                    <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '11px' }}>
                      {template.title}
                    </span>
                    <StatusChip label={template.focus || 'Research'} tone="info" />
                    <StatusChip label={template.required_points + ' pts'} tone="warn" />
                  </div>
                  <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.4', marginBottom: '4px' }}>
                    {template.description}
                  </div>
                  <div style={{ color: C.green, fontSize: '9px', marginBottom: '3px' }}>
                    <span style={{ color: C.faint }}>REWARD: </span>{template.reward_text}
                  </div>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
                    {needsTarget && <StatusChip label="Requires target anomaly" tone="warn" />}
                    {needsCm && <StatusChip label="Countermeasure anomaly target" tone="violet" />}
                    {targetScp && (needsTarget || needsCm) && (
                      <StatusChip label={'Target: SCP-' + targetScp} tone="neutral" />
                    )}
                  </div>
                  {finalBlockedReason && (
                    <div style={{ color: C.red, fontSize: '9px', marginBottom: '4px' }}>
                      {finalBlockedReason}
                    </div>
                  )}
                  <div style={{ marginTop: '5px' }}>
                    <span title={finalBlockedReason || undefined}>
                      <Button
                        icon={canManage ? 'rocket' : 'file-signature'}
                        content={canManage ? 'Launch & Approve' : 'File for Approval'}
                        color="good"
                        disabled={disabled}
                        onClick={() => launchTemplate(template)} />
                    </span>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </ResearchPanel>

      <ResearchPanel
        title="Research Projects"
        subtitle={sortedProjects.length + ' shown / ' + projects.length + ' total - '
          + (director.project_active_count || 0) + '/' + (director.project_active_cap || 3) + ' active - '
          + (director.project_open_count || 0) + '/' + (director.project_open_cap || 5) + ' open'}
        actions={<FilterChips options={filters} value={statusFilter} onChange={setStatusFilter} />}>
        {projects.length === 0 ? (
          <EmptyState
            icon="clipboard-list"
            title="No research projects on file"
            description="Launch a project template or file a custom project to begin earning contributor credit." />
        ) : sortedProjects.length === 0 ? (
          <EmptyState compact icon="search" title="No projects match this filter" />
        ) : (
          <div>
            {sortedProjects.map((project) => {
              const isContributor = currentCkey && (project.contributors_raw || []).indexOf(currentCkey) >= 0;
              const openProject = project.status === 'proposed' || project.status === 'active';
              return (
                <div
                  key={project.id}
                  style={{
                    border: '1px solid ' + C.border,
                    borderLeft: '3px solid ' + (project.status === 'active' ? C.green : project.status === 'proposed' ? C.amber : project.status === 'revoked' ? C.red : C.blue),
                    background: C.inset,
                    padding: '7px 8px',
                    marginBottom: '6px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                    <StatusChip label={'#' + project.id} tone="neutral" />
                    <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '12px' }}>
                      {project.title}
                    </span>
                    <StatusChip label={project.status} tone={statusTone(project.status)} />
                    {project.focus && <StatusChip label={project.focus} tone="info" />}
                  </div>
                  <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.4', marginBottom: '4px' }}>
                    {project.description || 'No description.'}
                  </div>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '5px' }}>
                    {(project.scp_targets && project.scp_targets.length > 0) ? project.scp_targets.map((designation) => (
                      <StatusChip key={designation} label={'SCP-' + designation} tone="neutral" />
                    )) : <StatusChip label="Any SCP" tone="neutral" />}
                    {project.team_name && <StatusChip label={'Team: ' + project.team_name + ' (+10% XP)'} tone="good" icon="users" />}
                    {isContributor && <StatusChip label="Contributing" tone="good" icon="check" />}
                  </div>
                  <div style={{ marginBottom: '4px' }}>
                    <ProgressMeter
                      value={project.contributed_points || 0}
                      max={Math.max(project.required_points || 0, 1)}
                      tone="info"
                      label={(project.contributed_points || 0) + ' / ' + (project.required_points || 0) + ' pts'} />
                  </div>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
                    {[25, 50, 75].map((milestone) => {
                      const reached = project.status === 'completed'
                        || (project.milestones_reached || []).indexOf(milestone) >= 0;
                      return (
                        <StatusChip
                          key={milestone}
                          label={milestone + '% milestone'}
                          tone={reached ? 'good' : 'neutral'}
                          size="tiny"
                          icon={reached ? 'check' : 'circle'} />
                      );
                    })}
                  </div>
                  <div style={{ color: C.green, fontSize: '9px', marginBottom: '4px' }}>
                    <span style={{ color: C.faint }}>REWARD: </span>{project.reward_text}
                  </div>
                  <div className="ru-row ru-row--loose" style={{ color: C.dim, fontSize: '9px', marginBottom: '4px' }}>
                    <span>Proposed by: <span style={{ color: C.text }}>{project.proposed_by || 'Unknown'}</span></span>
                    {project.approved_by && <span>Approved by: <span style={{ color: C.text }}>{project.approved_by}</span></span>}
                    <span>Contributors: <span style={{ color: C.text }}>{(project.contributors && project.contributors.length) ? project.contributors.join(', ') : 'None yet'}</span></span>
                  </div>
                  {(project.contributor_credit || []).length > 0 && (
                    <div style={{ color: C.dim, fontSize: '9px', marginBottom: '4px' }}>
                      <span style={{ color: C.faint }}>CONTRIBUTION: </span>
                      {project.contributor_credit.map((credit) => credit.name + ' (' + credit.points + ' pts)').join(', ')}
                    </div>
                  )}
                  <div className="ru-row ru-row--tight" style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px' }}>
                    {openProject && (
                      isContributor ? (
                        <Button
                          compact
                          icon="sign-out"
                          content="Leave Project"
                          onClick={() => act('PRG_leave_project', { project_id: String(project.id) })} />
                      ) : (
                        <Button
                          compact
                          icon="sign-in"
                          content="Join Project"
                          color="good"
                          onClick={() => act('PRG_join_project', { project_id: String(project.id) })} />
                      )
                    )}
                    {canManage && project.status === 'proposed' && (
                      <span title={activeCapReached ? 'Active project limit reached (' + activeCount + '/' + activeCap + '). Revoke or complete an active project first.' : undefined}>
                        <Button
                          compact
                          icon="check"
                          content="Approve"
                          color="good"
                          disabled={activeCapReached}
                          onClick={() => act('PRG_approve_project', { project_id: String(project.id) })} />
                      </span>
                    )}
                    {canManage && openProject && (
                      <Button
                        compact
                        icon="ban"
                        content="Revoke"
                        color="bad"
                        onClick={() => act('PRG_revoke_project', { project_id: String(project.id) })} />
                    )}
                    {!canManage && project.status === 'proposed' && (
                      <span style={{ color: C.faint, fontSize: '9px' }}>Awaiting manager approval (Level 3 science clearance).</span>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </ResearchPanel>
    </div>
  );
};
