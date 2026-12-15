import { useBackend, useLocalState } from '../backend';
import { Box, Button, LabeledList, NoticeBox, ProgressBar, Tabs } from '../components';
import { Window } from '../layouts';

const C = {
  bg: '#0a0a0c',
  panel: '#111114',
  border: '#2a2a30',
  amber: '#c2960e',
  text: '#c8c8c8',
  dim: '#7a7a80',
  mono: 'Consolas, monospace',
};

const tagColor = (tag) => {
  switch (tag) {
    case 'POINTS': return '#44ff44';
    case 'TECH': return '#4a9eff';
    case 'BONUS': return '#44ff44';
    case 'PROJECT': return C.amber;
    case 'TEAM': return C.text;
    case 'SAFETY': return '#cc2222';
    default: return C.dim;
  }
};

const Panel = (props) => {
  const { title, children } = props;

  return (
    <Box
      style={{
        background: C.panel,
        border: '1px solid ' + C.border,
        padding: '8px',
        marginBottom: '8px',
      }}>
      <Box
        style={{
          color: C.amber,
          letterSpacing: '0.1em',
          fontWeight: 'bold',
          marginBottom: '6px',
        }}>
        {title}
      </Box>
      {children}
    </Box>
  );
};

const ResearchOffline = () => (
  <NoticeBox danger>
    Research systems offline.
  </NoticeBox>
);

export const ResearchLab = (props, context) => {
  const { data } = useBackend(context);
  const [tab, setTab] = useLocalState(context, 'tab', 'tree');
  const director = data.director || {};

  return (
    <Window theme="scp_terminal" width={760} height={680}>
      <Window.Content scrollable>
        <Box
          style={{
            background: C.bg,
            minHeight: '100%',
            padding: '10px',
            fontFamily: C.mono,
            color: C.text,
          }}>
          <Box
            style={{
              borderBottom: '2px solid ' + C.border,
              paddingBottom: '6px',
              marginBottom: '10px',
            }}>
            <Box
              style={{
                color: C.amber,
                letterSpacing: '0.15em',
                fontWeight: 'bold',
                fontSize: '14px',
              }}>
              RESEARCH LABORATORY
            </Box>
            <Box style={{ color: C.dim, fontSize: '9px', letterSpacing: '0.1em' }}>
              SCP FOUNDATION SITE RESEARCH NETWORK
            </Box>
          </Box>
          <Panel title="SITE RESEARCH STATUS">
            <LabeledList>
              <LabeledList.Item label="SITE POOL">
                <Box style={{ color: C.amber }}>{director.pool || 0}</Box>
              </LabeledList.Item>
              <LabeledList.Item label="TOTAL EARNED">
                {director.total_earned || 0}
              </LabeledList.Item>
              <LabeledList.Item label="SAFETY RATING">
                {director.safety_rating || 0}%
              </LabeledList.Item>
              <LabeledList.Item label="RESEARCH MULTIPLIER">
                +{director.research_multiplier || 0}%
              </LabeledList.Item>
              <LabeledList.Item label="SANITY RESISTANCE">
                {director.sanity_resist || 0}%
              </LabeledList.Item>
              <LabeledList.Item label="CONTAINMENT FLOOR">
                {director.containment_floor || 0}%
              </LabeledList.Item>
            </LabeledList>
          </Panel>
          <Tabs>
            <Tabs.Tab selected={tab === 'tree'} onClick={() => setTab('tree')}>
              TREE
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 'projects'} onClick={() => setTab('projects')}>
              PROJECTS
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 'teams'} onClick={() => setTab('teams')}>
              TEAMS
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 'log'} onClick={() => setTab('log')}>
              LOG
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 'scps'} onClick={() => setTab('scps')}>
              SCPs
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 'progress'} onClick={() => setTab('progress')}>
              PROGRESSION
            </Tabs.Tab>
          </Tabs>
          <Box mt={1}>
            {tab === 'tree' && <TreeTab />}
            {tab === 'projects' && <ProjectsTab />}
            {tab === 'teams' && <TeamsTab />}
            {tab === 'log' && <LogTab />}
            {tab === 'scps' && <ScpsTab />}
            {tab === 'progress' && <ProgressionTab />}
          </Box>
        </Box>
      </Window.Content>
    </Window>
  );
};

const WEB_CARD_W = 118;
const WEB_CARD_H = 54;

const webNodeFill = (node) => {
  switch (node.state) {
    case 'unlocked': return 'rgba(20,80,20,0.85)';
    case 'available': return 'rgba(90,70,10,0.85)';
    case 'hidden_insight': return 'rgba(40,40,55,0.9)';
    default: return 'rgba(30,30,34,0.85)';
  }
};

const webNodeStroke = (node) => {
  switch (node.state) {
    case 'unlocked': return '#4db84d';
    case 'available': return '#d4a017';
    case 'hidden_insight': return '#666680';
    default: return '#3a3a42';
  }
};

const categoryColor = (category) => {
  switch (category) {
    case 'Containment': return '#c06060';
    case 'Medical': return '#60b0c0';
    case 'Engineering': return '#c0a050';
    case 'Cognitive': return '#a070c0';
    case 'Analytical': return '#60a0c8';
    default: return '#c0c080';
  }
};

const TreeTab = (props, context) => {
  const { act, data } = useBackend(context);
  const director = data.director || {};
  const nodes = director.tech_nodes || [];
  const [selectedId, setSelectedId] = useLocalState(context, 'lab_web_selected', '');
  const [categoryFilter, setCategoryFilter] = useLocalState(context, 'lab_web_filter', 'All');

  if (!director.tech_nodes) {
    return <ResearchOffline />;
  }

  const pool = director.pool || 0;
  const catalog = director.catalog || [];
  const selected = nodes.find((n) => n.id === selectedId);
  const categories = ['All', 'Containment', 'Medical', 'Engineering', 'Cognitive', 'Analytical', 'Insight'];

  let maxX = 400;
  let maxY = 400;
  nodes.forEach((n) => {
    if (n.x + WEB_CARD_W > maxX) maxX = n.x + WEB_CARD_W + 20;
    if (n.y + WEB_CARD_H > maxY) maxY = n.y + WEB_CARD_H + 20;
  });

  const nodeById = {};
  nodes.forEach((n) => { nodeById[n.id] = n; });

  const highlightIds = {};
  if (selected && selected.state !== 'unlocked') {
    highlightIds[selected.id] = true;
    (selected.missing_prereqs || []).forEach((m) => {
      highlightIds[m.id] = true;
    });
  }

  const nodeMatchesFilter = (n) =>
    categoryFilter === 'All' || n.category === categoryFilter || n.state === 'hidden_insight';

  return (
    <Box>
      <Box mb={1}>
        {categories.map((cat) => (
          <Button
            key={cat}
            selected={categoryFilter === cat}
            content={cat}
            mb={0.5}
            onClick={() => setCategoryFilter(cat)} />
        ))}
      </Box>
      <Box
        overflowX="auto"
        overflowY="auto"
        maxHeight={460}
        style={{ border: '1px solid ' + C.border, background: C.bg }}>
        <svg width={maxX} height={maxY} style={{ display: 'block' }}>
          {nodes.map((n) =>
            (n.prerequisite_branches || []).map((branch, bi) =>
              branch.map((pid, pi) => {
                const p = nodeById[pid];
                if (!p || !nodeMatchesFilter(n) || !nodeMatchesFilter(p)) {
                  return null;
                }
                const x1 = p.x + WEB_CARD_W;
                const y1 = p.y + WEB_CARD_H / 2;
                const x2 = n.x;
                const y2 = n.y + WEB_CARD_H / 2;
                const active = p.unlocked && n.unlocked;
                const highlighted = selectedId === n.id || (selected && highlightIds[n.id] && p.unlocked);
                const stroke = active ? '#4db84d' : (highlighted ? '#d4a017' : '#333340');
                const mx = (x1 + x2) / 2;
                return (
                  <path
                    key={`edge-${n.id}-${bi}-${pi}`}
                    d={`M ${x1} ${y1} C ${mx} ${y1}, ${mx} ${y2}, ${x2} ${y2}`}
                    stroke={stroke}
                    strokeWidth={highlighted ? 2 : 1}
                    fill="none"
                    opacity={highlighted ? 0.95 : 0.5} />
                );
              })
            )
          )}
          {nodes.filter(nodeMatchesFilter).map((n) => {
            const isSel = n.id === selectedId;
            const highlighted = highlightIds[n.id];
            return (
              <g
                key={n.id}
                onClick={() => setSelectedId(isSel ? '' : n.id)}
                style={{ cursor: 'pointer' }}>
                <rect
                  x={n.x}
                  y={n.y}
                  width={WEB_CARD_W}
                  height={WEB_CARD_H}
                  rx={4}
                  fill={webNodeFill(n)}
                  stroke={isSel ? '#ffffff' : highlighted ? '#d4a017' : webNodeStroke(n)}
                  strokeWidth={isSel ? 2.5 : highlighted ? 2 : 1} />
                <rect
                  x={n.x}
                  y={n.y}
                  width={4}
                  height={WEB_CARD_H}
                  fill={categoryColor(n.category)} />
                <text
                  x={n.x + 10}
                  y={n.y + 18}
                  fill={n.state === 'hidden_insight' ? '#8888a0' : C.text}
                  fontSize={n.state === 'hidden_insight' ? 9 : 10}
                  fontWeight="bold"
                  fontFamily="Consolas, monospace">
                  {n.name.length > 17 ? n.name.slice(0, 16) + '…' : n.name}
                </text>
                <text
                  x={n.x + 10}
                  y={n.y + 34}
                  fill={n.state === 'available' ? '#d4a017' : C.dim}
                  fontSize={9}
                  fontFamily="Consolas, monospace">
                  {n.state === 'hidden_insight' ? '??? pts' : `${n.cost} pts`}
                </text>
                <text
                  x={n.x + 10}
                  y={n.y + 46}
                  fill={n.state === 'unlocked' ? '#4db84d' : n.state === 'available' ? '#d4a017' : C.dim}
                  fontSize={8}
                  fontFamily="Consolas, monospace">
                  {n.state === 'unlocked' ? 'UNLOCKED'
                    : n.state === 'available' ? 'AVAILABLE'
                    : n.state === 'hidden_insight' ? 'UNDISCOVERED'
                    : 'BLOCKED'}
                </text>
              </g>
            );
          })}
        </svg>
      </Box>
      <Panel title="NODE DETAIL">
        {!selected && (
          <Box style={{ color: C.dim }}>
            Click a node in the web to inspect it. Green = unlocked, amber = purchasable now, grey = blocked, UNDISCOVERED = field work required.
          </Box>
        )}
        {selected && (
          <Box>
            <Box style={{ color: categoryColor(selected.category), fontWeight: 'bold' }} mb={0.5}>
              {selected.category} — {selected.node_type === 'insight' ? 'INSIGHT' : selected.node_type === 'countermeasure' ? 'COUNTERMEASURE' : 'CAPABILITY'}
            </Box>
            <Box mb={1} style={{ color: C.text }}>{selected.description}</Box>
            {(selected.prerequisite_branches || []).length > 0 && (
              <Box mb={1}>
                <Box style={{ color: C.amber, marginBottom: '2px' }}>PREREQUISITES (ANY PATH):</Box>
                {(selected.missing_prereqs || []).length === 0 ? (
                  <Box style={{ color: '#44ff44' }}>All satisfied.</Box>
                ) : (
                  (selected.missing_prereqs || []).map((m, i) => (
                    <Box key={i} style={{ color: '#cc4444' }}>MISSING: {m.name}</Box>
                  ))
                )}
              </Box>
            )}
            {selected.points_shortfall > 0 && (
              <Box style={{ color: '#cc4444' }} mb={1}>POOL SHORTFALL: {selected.points_shortfall} pts</Box>
            )}
            {selected.cm_block && (
              <Box style={{ color: '#cc4444' }} mb={1}>
                REQUIRES SCP-{selected.cm_block.scp} RESEARCH TIER {selected.cm_block.tier} (CURRENT: {selected.cm_block.current})
              </Box>
            )}
            {selected.insight_hint && selected.node_type === 'insight' && (
              <Box style={{ color: C.amber }} mb={1}>
                HOW TO DISCOVER: {selected.insight_hint}
              </Box>
            )}
            <Box mb={1} style={{ color: C.text }}>COST: {selected.cost} pts (POOL: {pool})</Box>
            <Button
              icon="unlock"
              content={selected.unlocked ? 'Unlocked' : 'Unlock'}
              disabled={selected.unlocked || selected.state !== 'available'}
              selected={selected.state === 'available'}
              onClick={() => act('PRG_unlock_node', { node_id: selected.id })} />
          </Box>
        )}
      </Panel>
      <Panel title="RESEARCH CATALOG">
        {catalog.length === 0 ? (
          <Box style={{ color: C.dim }}>No catalog items unlocked.</Box>
        ) : (
          catalog.map((item, i) => (
            <Box key={i} mb={0.5}>
              <Button
                icon="print"
                content="Fabricate"
                mr={0.5}
                onClick={() => act('PRG_fabricate_catalog', { type: item.type })} />
              <Box inline style={{ color: C.text }}>{item.name}</Box>
            </Box>
          ))
        )}
      </Panel>
    </Box>
  );
};

const ProjectsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const director = data.director || {};
  const currentCkey = data.user_ckey || data.ckey || null;

  if (!director.tech_nodes) {
    return <ResearchOffline />;
  }

  const projects = director.projects || [];

  const statusColor = (status) => {
    switch (status) {
      case 'proposed': return C.amber;
      case 'active': return '#44ff44';
      case 'completed': return '#4a9eff';
      case 'revoked': return '#cc2222';
      default: return C.dim;
    }
  };

  return (
    <Box>
      <Box mb={1}>
        <Button
          icon="plus"
          content="File New Project"
          color="good"
          mr={0.5}
          onClick={() => act('PRG_create_project', {})} />
      </Box>
      {projects.length === 0 ? (
        <Box style={{ color: C.dim }}>No research projects on file.</Box>
      ) : (
        projects.map((project) => (
          <Panel key={project.id} title={'PROJECT #' + project.id}>
            <Box style={{ color: C.text, fontWeight: 'bold' }}>{project.title}</Box>
            <Box
              style={{
                color: statusColor(project.status),
                fontSize: '10px',
                letterSpacing: '0.1em',
              }}>
              {String(project.status).toUpperCase()}
            </Box>
            <Box style={{ color: C.dim, fontSize: '10px', marginTop: '4px' }}>
              {project.description || 'No description.'}
            </Box>
            <LabeledList>
              <LabeledList.Item label="TARGETS">
                {(project.scp_targets && project.scp_targets.length)
                  ? project.scp_targets.map((designation) => `SCP-${designation}`).join(', ')
                  : 'Any SCP'}
              </LabeledList.Item>
              <LabeledList.Item label="PROPOSED BY">
                {project.proposed_by || 'Unknown'}
              </LabeledList.Item>
              {project.approved_by ? (
                <LabeledList.Item label="APPROVED BY">
                  {project.approved_by}
                </LabeledList.Item>
              ) : null}
              <LabeledList.Item label="PROGRESS">
                <ProgressBar
                  value={project.contributed_points}
                  minValue={0}
                  maxValue={Math.max(project.required_points || 0, 1)}
                  color="blue">
                  {project.contributed_points} / {project.required_points}
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="CONTRIBUTORS">
                {(project.contributors && project.contributors.length)
                  ? project.contributors.join(', ')
                  : 'None yet'}
              </LabeledList.Item>
            </LabeledList>
            <Box mt={1}>
              {/* Join/leave: open to ALL researchers on open projects */}
              {(project.status === 'proposed' || project.status === 'active') ? (
                (project.contributors_raw || []).includes(currentCkey) ? (
                  <Button
                    icon="sign-out"
                    content="Leave Project"
                    mr={0.5}
                    onClick={() => act('PRG_leave_project', { project_id: String(project.id) })} />
                ) : (
                  <Button
                    icon="sign-in"
                    content="Join Project"
                    color="good"
                    mr={0.5}
                    onClick={() => act('PRG_join_project', { project_id: String(project.id) })} />
                )
              ) : null}
              {project.status === 'proposed' ? (
                <Box>
                  <Button
                    icon="check"
                    content="Approve"
                    color="good"
                    mr={0.5}
                    onClick={() => act('PRG_approve_project', { project_id: String(project.id) })} />
                  <Button
                    icon="ban"
                    content="Revoke"
                    color="bad"
                    mr={0.5}
                    onClick={() => act('PRG_revoke_project', { project_id: String(project.id) })} />
                </Box>
              ) : null}
              {project.status === 'active' ? (
                <Button
                  icon="ban"
                  content="Revoke"
                  color="bad"
                  mr={0.5}
                  onClick={() => act('PRG_revoke_project', { project_id: String(project.id) })} />
              ) : null}
            </Box>
          </Panel>
        ))
      )}
    </Box>
  );
};

const TeamsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const director = data.director || {};

  if (!director.tech_nodes) {
    return <ResearchOffline />;
  }

          const teams = director.teams || [];
          const currentCkey = data.user_ckey || data.ckey || null;
          const isLeader = (team) => currentCkey && team.leader_ckey === currentCkey;

  return (
    <Box>
      <Box mb={1}>
        <Button
          icon="users"
          content="Form New Team"
          color="good"
          mr={0.5}
          onClick={() => act('PRG_create_team', {})} />
      </Box>
      {teams.length === 0 ? (
        <Box style={{ color: C.dim }}>No research teams formed.</Box>
      ) : (
        teams.map((team) => {
          const members = team.members || [];
          const membersRaw = team.members_raw || [];
          const joinRequests = team.join_requests || [];
          const isMember = currentCkey ? membersRaw.includes(currentCkey) : false;
          return (
            <Panel key={team.id} title={'TEAM ' + team.id}>
              <Box style={{ color: C.text, fontWeight: 'bold' }}>{team.name}</Box>
              <Box style={{ color: C.dim, fontSize: '10px' }}>
                LEADER: {team.leader || 'UNASSIGNED'}
              </Box>
              <Box style={{ color: C.dim, fontSize: '10px' }}>
                MEMBERS ({members.length}): {members.length ? members.join(', ') : 'NONE'}
              </Box>
              {joinRequests.length > 0 ? (
                <Box mt={1}>
                  <Box style={{ color: C.amber, fontSize: '10px', letterSpacing: '0.1em' }}>
                    JOIN REQUESTS
                  </Box>
                  {joinRequests.map((name, idx) => (
                    <Box key={name} mb={0.5}>
                      <Box inline style={{ color: C.text, marginRight: '4px' }}>{name}</Box>
                      <Button
                        icon="check"
                        content="Approve"
                        color="good"
                        mr={0.5}
                        onClick={() => act('PRG_approve_join', { team_id: team.id, ckey: (team.join_requests_raw || [])[idx] })} />
                      <Button
                        icon="times"
                        content="Deny"
                        color="bad"
                        mr={0.5}
                        onClick={() => act('PRG_deny_join', { team_id: team.id, ckey: (team.join_requests_raw || [])[idx] })} />
                    </Box>
                  ))}
                </Box>
              ) : null}
              {isLeader(team) && (
                <Box mt={1}>
                  <Button
                    icon="user-plus"
                    content="Invite Member"
                    mr={0.5}
                    onClick={() => act('PRG_invite_member', { team_id: team.id })} />
                </Box>
              )}
              {isLeader(team) && membersRaw.length > 1 && (
                <Box mt={1}>
                  <Box style={{ color: C.amber, fontSize: '10px', letterSpacing: '0.1em' }}>
                    MEMBERS
                  </Box>
                  {membersRaw.map((mckey, idx) => (
                    mckey === team.leader_ckey ? (
                      <Box key={mckey} mb={0.5}>
                        <Box inline style={{ color: C.text, marginRight: '4px' }}>{members[idx] || mckey}</Box>
                        <Box inline style={{ color: C.amber, fontSize: '10px' }}>(LEADER)</Box>
                      </Box>
                    ) : (
                      <Box key={mckey} mb={0.5}>
                        <Box inline style={{ color: C.text, marginRight: '4px' }}>{members[idx] || mckey}</Box>
                        <Button
                          icon="times"
                          content="Kick"
                          color="bad"
                          onClick={() => act('PRG_kick_member', { team_id: team.id, ckey: mckey })} />
                      </Box>
                    )
                  ))}
                </Box>
              )}
              {!isMember ? (
                <Box mt={1}>
                  <Button
                    icon="user-plus"
                    content="Request Join"
                    mr={0.5}
                    onClick={() => act('PRG_request_join', { team_id: team.id })} />
                </Box>
              ) : null}
            </Panel>
          );
        })
      )}
    </Box>
  );
};

const LogTab = (props, context) => {
  const { data } = useBackend(context);
  const director = data.director || {};
  const researchLog = director.research_log || [];
  const achievements = director.achievements || [];
  const recentLog = researchLog.slice(-40);

  return (
    <Box>
      <Panel title="RESEARCH LOG">
        {recentLog.length === 0 ? (
          <Box style={{ color: C.dim }}>No research activity logged.</Box>
        ) : (
          recentLog.map((entry, i) => (
            <Box key={i} mb={0.5} style={{ fontSize: '10px' }}>
              <Box inline style={{ color: tagColor(entry.tag), fontWeight: 'bold' }}>
                [{entry.tag}]
              </Box>
              <Box inline style={{ color: C.text, marginLeft: '4px' }}>{entry.text}</Box>
              <Box inline style={{ color: C.dim, marginLeft: '4px' }}>{entry.time}</Box>
            </Box>
          ))
        )}
      </Panel>
      <Panel title="ACHIEVEMENTS">
        {achievements.length === 0 ? (
          <Box style={{ color: C.dim }}>No achievements recorded.</Box>
        ) : (
          achievements.map((achievement, i) => (
            <Box key={i} mb={0.5} style={{ fontSize: '10px' }}>
              <Box inline style={{ color: C.amber }}>{achievement.name}</Box>
              <Box inline style={{ color: C.dim, marginLeft: '4px' }}>
                {achievement.type} — {achievement.by} — {achievement.time}
              </Box>
            </Box>
          ))
        )}
      </Panel>
    </Box>
  );
};

const ProgressionTab = (props, context) => {
  const { act, data } = useBackend(context);
  const prog = data.progression || {};
  const options = prog.spec_options || [];

  if (!data.progression) {
    return <ResearchOffline />;
  }

  return (
    <Box>
      <Panel title="RESEARCHER RECORD">
        <LabeledList>
          <LabeledList.Item label="RANK">{prog.rank || 'Research Assistant'}</LabeledList.Item>
          <LabeledList.Item label="LEVEL">{prog.level || 1}</LabeledList.Item>
          <LabeledList.Item label="EXPERIENCE">
            <ProgressBar
              value={prog.xp || 0}
              minValue={0}
              maxValue={Math.max(prog.next_level_xp || 1, prog.xp || 0, 1)}
              color="good">
              {prog.max_level ? `${prog.xp} XP (MAX)` : `${prog.xp} / ${prog.next_level_xp} XP`}
            </ProgressBar>
          </LabeledList.Item>
          <LabeledList.Item label="TESTS RUN">{prog.tests_completed || 0}</LabeledList.Item>
          <LabeledList.Item label="POINTS CONTRIBUTED">{prog.points_contributed || 0}</LabeledList.Item>
          <LabeledList.Item label="FIRST CONTACTS">{prog.first_contacts || 0}</LabeledList.Item>
          <LabeledList.Item label="DISCOVERIES">{prog.discoveries || 0}</LabeledList.Item>
          <LabeledList.Item label="SPECIALIZATION">
            <Box style={{ color: C.amber }}>{prog.specialization_name || 'Unassigned'}</Box>
          </LabeledList.Item>
        </LabeledList>
      </Panel>
      <Panel title="SPECIALIZATIONS">
        {options.length === 0 ? (
          <Box style={{ color: C.dim }}>No specializations available.</Box>
        ) : (
          options.map((opt) => {
            const selected = opt.id === prog.specialization;
            return (
              <Box key={opt.id} mb={1}>
                <Box style={{ color: selected ? '#44ff44' : C.amber, fontWeight: 'bold' }}>
                  {opt.name}
                </Box>
                <Box style={{ color: C.dim, fontSize: '10px' }}>{opt.description}</Box>
                <Box style={{ color: C.text, fontSize: '10px', marginTop: '2px' }}>
                  BONUS: {opt.bonus_text}
                </Box>
                <Button
                  icon="check"
                  content={selected ? 'Selected' : 'Select'}
                  selected={selected}
                  disabled={selected}
                  mt={0.5}
                  onClick={() => act('PRG_select_specialization', { specialization: opt.id })} />
              </Box>
            );
          })
        )}
      </Panel>
    </Box>
  );
};

const ScpsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const scpList = data.scp_list || [];
  const detail = data.scp_detail;
  const selected = data.selected_scp;
  const can_test = data.can_test;
  const test_cooldown_remaining = data.test_cooldown_remaining || 0;
  const open_request = data.open_request;

  return (
    <Box>
      {detail ? (
        <Panel title={'SCP-' + detail.designation + ' :: ' + detail.name}>
          <LabeledList>
            <LabeledList.Item label="CLASSIFICATION">
              {detail.classification}
            </LabeledList.Item>
            <LabeledList.Item label="CONTAINMENT">
              <Box
                style={{
                  color: detail.containment_status === 'Breached'
                    ? '#cc2222'
                    : detail.containment_status === 'Contained'
                      ? '#44ff44'
                      : C.amber,
                }}>
                {detail.containment_status}
              </Box>
            </LabeledList.Item>
            <LabeledList.Item label="RATING">
              {detail.containment_rating}
            </LabeledList.Item>
            <LabeledList.Item label="TIMES BREACHED">
              {detail.times_breached}
            </LabeledList.Item>
            {detail.research_points !== undefined ? (
              <LabeledList.Item label="RESEARCH POINTS">
                <ProgressBar
                  value={detail.research_points}
                  minValue={0}
                  maxValue={detail.next_threshold || detail.research_points || 1}
                  color="blue">
                  {detail.research_points} / {detail.next_threshold || 'MAX'}
                </ProgressBar>
              </LabeledList.Item>
            ) : null}
          </LabeledList>
          <Box mt={1}>
            <Button
              icon="times"
              content="Clear"
              mr={0.5}
              onClick={() => act('PRG_clear_selection')} />
          </Box>
        </Panel>
      ) : null}
      {detail && (
        <Panel title="LOG TEST">
          {can_test ? (
            <Box>
              <Button
                icon="eye"
                content="Observation"
                mr={0.5}
                onClick={() => act('PRG_log_test', { test_type: 'observation', risk: 'low' })} />
              <Button
                icon="hand-paper"
                content="Interaction"
                mr={0.5}
                onClick={() => act('PRG_log_test', { test_type: 'interaction', risk: 'medium' })} />
              <Button
                icon="user"
                content="D-Class Test"
                color="warning"
                disabled={!open_request || open_request.status !== 'Subject ready'}
                mr={0.5}
                onClick={() => act('PRG_log_test', { test_type: 'dclass', risk: 'high' })} />
              <Button
                icon="flask"
                content="Cross-Test"
                color="danger"
                onClick={() => act('PRG_log_test', { test_type: 'crosstest', risk: 'extreme' })} />
            </Box>
          ) : (
            <Box style={{ color: C.amber }}>
              TEST COOLDOWN ACTIVE: {test_cooldown_remaining}s REMAINING
            </Box>
          )}
        </Panel>
      )}
      {detail && (
        <Panel title="D-CLASS REQUEST">
          {open_request ? (
            <Box>
              <Box style={{ color: C.text }} mb={0.5}>
                REQUEST #{open_request.id}: {open_request.status} — {open_request.risk} RISK — {open_request.minutes_left}m LEFT
              </Box>
              <Button
                icon="times"
                content="Cancel Request"
                color="danger"
                onClick={() => act('PRG_cancel_dclass')} />
            </Box>
          ) : (
            <Box>
              <Box style={{ color: C.dim }} mb={0.5}>
                FILE A REQUEST FOR SECURITY TO ESCORT A CLASS-D SUBJECT TO THIS CHAMBER.
              </Box>
              <Button
                icon="user-plus"
                content="Request D-Class (High Risk)"
                color="warning"
                mr={0.5}
                onClick={() => act('PRG_request_dclass', { risk: 'high' })} />
              <Button
                icon="user-shield"
                content="Request D-Class (Extreme Risk)"
                color="danger"
                onClick={() => act('PRG_request_dclass', { risk: 'extreme' })} />
            </Box>
          )}
        </Panel>
      )}
      <Panel title="SITE ANOMALIES">
        {scpList.length === 0 ? (
          <Box style={{ color: C.dim }}>No anomalies registered.</Box>
        ) : (
          scpList.map((scp) => (
            <Box key={scp.designation} mb={0.5}>
              <Button
                selected={selected === scp.designation}
                color={scp.containment_status === 'Breached'
                  ? 'bad'
                  : scp.containment_status === 'Contained'
                    ? 'good'
                    : undefined}
                mr={0.5}
                onClick={() => act('PRG_select_scp', { designation: scp.designation })}>
                SCP-{scp.designation}
              </Button>
              <Box inline style={{ color: C.text }}>
                {scp.name} ({scp.classification}) — {scp.containment_status} — Lv {scp.research_level}
              </Box>
            </Box>
          ))
        )}
      </Panel>
    </Box>
  );
};
