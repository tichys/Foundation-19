import { useBackend, useLocalState } from '../backend';
import { Button, Section, Box, Flex, ProgressBar, Tabs, LabeledList, NoticeBox } from '../components';
import { NtosWindow } from '../layouts';

export const SCPDatabase = (props, context) => {
  const { act, data } = useBackend(context);
  const { tab, PC_device_theme } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={700} height={600}>
      <NtosWindow.Content scrollable>
        <SCPDatabaseContent />
      </NtosWindow.Content>
    </NtosWindow>
  );
};

const SCPDatabaseContent = (props, context) => {
  const { act, data } = useBackend(context);
  const tab = typeof data.tab === 'string' ? data.tab : 'overview';

  return (
    <Box>
      <Tabs>
        <Tabs.Tab
          selected={tab === 'overview'}
          onClick={() => act('PRG_switch_tab', { tab: 'overview' })}>
          Overview
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'detail'}
          onClick={() => act('PRG_switch_tab', { tab: 'detail' })}>
          SCP Detail
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'breaches'}
          onClick={() => act('PRG_switch_tab', { tab: 'breaches' })}>
          Breach Log
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'tests'}
          onClick={() => act('PRG_switch_tab', { tab: 'tests' })}>
          Test Log
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'tree'}
          onClick={() => act('PRG_switch_tab', { tab: 'tree' })}>
          Research Web
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'projects'}
          onClick={() => act('PRG_switch_tab', { tab: 'projects' })}>
          Projects
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'teams'}
          onClick={() => act('PRG_switch_tab', { tab: 'teams' })}>
          Teams
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'safety'}
          onClick={() => act('PRG_switch_tab', { tab: 'safety' })}>
          Safety
        </Tabs.Tab>
        <Tabs.Tab
          selected={tab === 'interactions'}
          onClick={() => act('PRG_switch_tab', { tab: 'interactions' })}>
          Interactions
        </Tabs.Tab>
      </Tabs>
      {tab === 'overview' && <OverviewTab />}
      {tab === 'detail' && <DetailTab />}
      {tab === 'breaches' && <BreachLogTab />}
      {tab === 'tests' && <TestLogTab />}
      {tab === 'tree' && <ResearchWebTab />}
      {tab === 'projects' && <ProjectsTab />}
      {tab === 'teams' && <TeamsTab />}
      {tab === 'safety' && <SafetyTab />}
      {tab === 'interactions' && <InteractionsTab />}
    </Box>
  );
};

const ResearchOffline = () => (
  <NoticeBox danger>
    Research systems offline.
  </NoticeBox>
);

const tagColor = (tag) => {
  switch (tag) {
    case 'POINTS': return 'good';
    case 'TECH': return 'blue';
    case 'BONUS': return 'good';
    case 'PROJECT': return 'average';
    case 'TEAM': return 'label';
    case 'SAFETY': return 'bad';
    default: return 'label';
  }
};

// ---------------------------------------------------------------------------
// Research Web — SVG layered graph + detail sidebar.
// Server sends per-node layout coords (x/y), computed state (unlocked /
// available / blocked / hidden_insight), and missing prerequisite names.
// Card geometry must match the server defines (118x54, 150/64 spacing).
// ---------------------------------------------------------------------------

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
    case 'Insight': return '#c0c080';
    default: return '#808080';
  }
};

const ResearchWebTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { director } = data;
  const [selectedId, setSelectedId] = useLocalState(context, 'web_selected', '');
  const [categoryFilter, setCategoryFilter] = useLocalState(context, 'web_filter', 'All');

  if (!director || !director.tech_nodes) {
    return <ResearchOffline />;
  }

  const {
    pool = 0,
    research_multiplier = 0,
    sanity_resist = 0,
    containment_floor = 0,
    tech_nodes = [],
    catalog = [],
  } = director;

  const selected = tech_nodes.find((n) => n.id === selectedId);
  const categories = ['All', 'Containment', 'Medical', 'Engineering', 'Cognitive', 'Analytical', 'Insight'];

  // Graph extent for the SVG viewport.
  let maxX = 400;
  let maxY = 400;
  tech_nodes.forEach((n) => {
    if (n.x + WEB_CARD_W > maxX) maxX = n.x + WEB_CARD_W + 20;
    if (n.y + WEB_CARD_H > maxY) maxY = n.y + WEB_CARD_H + 20;
  });

  // Node id -> node map for edge resolution.
  const nodeById = {};
  tech_nodes.forEach((n) => { nodeById[n.id] = n; });

  // Highlight chain: when a blocked node is selected, mark all nodes on its
  // cheapest missing-prereq path.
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
      <Section title="Site Research Status">
        <LabeledList>
          <LabeledList.Item label="Site Pool">{pool}</LabeledList.Item>
          <LabeledList.Item label="Research Mult.">+{research_multiplier}%</LabeledList.Item>
          <LabeledList.Item label="Sanity Resist">{sanity_resist}%</LabeledList.Item>
          <LabeledList.Item label="Containment Floor">{containment_floor}%</LabeledList.Item>
        </LabeledList>
      </Section>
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
      <Flex>
        <Flex.Item grow>
          <Section title="Research Web" fill>
            <Box overflowX="auto" overflowY="auto" maxHeight={420}>
              <svg
                width={maxX}
                height={maxY}
                style={{ display: 'block' }}>
                {/* edges first, under cards */}
                {tech_nodes.map((n) =>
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
                {/* node cards */}
                {tech_nodes.filter(nodeMatchesFilter).map((n) => {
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
                        fill={n.state === 'hidden_insight' ? '#8888a0' : '#e0e0e0'}
                        fontSize={n.state === 'hidden_insight' ? 9 : 10}
                        fontWeight="bold"
                        fontFamily="Consolas, monospace">
                        {n.name.length > 17 ? n.name.slice(0, 16) + '…' : n.name}
                      </text>
                      <text
                        x={n.x + 10}
                        y={n.y + 34}
                        fill={n.state === 'available' ? '#d4a017' : '#909098'}
                        fontSize={9}
                        fontFamily="Consolas, monospace">
                        {n.state === 'hidden_insight'
                          ? '??? pts'
                          : `${n.cost} pts`}
                      </text>
                      {n.state === 'unlocked' && (
                        <text x={n.x + 10} y={n.y + 46} fill="#4db84d" fontSize={8} fontFamily="Consolas, monospace">
                          UNLOCKED
                        </text>
                      )}
                      {n.state === 'available' && (
                        <text x={n.x + 10} y={n.y + 46} fill="#d4a017" fontSize={8} fontFamily="Consolas, monospace">
                          AVAILABLE
                        </text>
                      )}
                      {n.state === 'blocked' && (
                        <text x={n.x + 10} y={n.y + 46} fill="#707078" fontSize={8} fontFamily="Consolas, monospace">
                          BLOCKED
                        </text>
                      )}
                      {n.state === 'hidden_insight' && (
                        <text x={n.x + 10} y={n.y + 46} fill="#8888a0" fontSize={8} fontFamily="Consolas, monospace">
                          UNDISCOVERED
                        </text>
                      )}
                    </g>
                  );
                })}
              </svg>
            </Box>
          </Section>
        </Flex.Item>
        <Flex.Item width="240px" ml={1}>
          <Section title={selected ? selected.name : 'Select a node'} fill>
            {!selected && (
              <Box color="label">
                Click a node in the web to inspect it.
                <br /><br />
                Green = unlocked. Amber = purchasable now. Grey = prerequisites missing. A card marked UNDISCOVERED becomes visible once field work reveals the phenomenon behind it.
              </Box>
            )}
            {selected && (
              <Box>
                <Box mb={1}>
                  <Box color={categoryColor(selected.category)} bold>
                    {selected.category}
                  </Box>
                  <Box color="label">
                    {selected.node_type === 'insight' ? 'Insight node'
                      : selected.node_type === 'countermeasure' ? 'Countermeasure node'
                      : 'Capability node'}
                  </Box>
                </Box>
                <Box mb={1}>{selected.description}</Box>
                {(selected.prerequisite_branches || []).length > 0 && (
                  <Box mb={1}>
                    <Box bold color="label" mb={0.5}>Prerequisites (any path):</Box>
                    {(selected.missing_prereqs || []).length === 0 ? (
                      <Box color="good">All satisfied.</Box>
                    ) : (
                      (selected.missing_prereqs || []).map((m, i) => (
                        <Box key={i} color="bad">✗ {m.name}</Box>
                      ))
                    )}
                  </Box>
                )}
                {selected.points_shortfall > 0 && (
                  <Box color="bad" mb={1}>Pool shortfall: {selected.points_shortfall} pts</Box>
                )}
                {selected.cm_block && (
                  <Box color="bad" mb={1}>
                    Requires SCP-{selected.cm_block.scp} research at Tier {selected.cm_block.tier} (currently {selected.cm_block.current}).
                  </Box>
                )}
                {selected.insight_hint && selected.node_type === 'insight' && (
                  <Box color="average" mb={1}>
                    <b>How to discover:</b> {selected.insight_hint}
                  </Box>
                )}
                <Box bold mb={1}>Cost: {selected.cost} pts (pool: {pool})</Box>
                <Button
                  fluid
                  icon="unlock"
                  content={selected.unlocked ? 'Unlocked' : 'Unlock'}
                  disabled={selected.unlocked || selected.state !== 'available'}
                  selected={selected.state === 'available'}
                  onClick={() => act('PRG_unlock_node', { node_id: selected.id })} />
                {(catalog || []).filter((item) => item.node_id === selected.id || selected.unlocked).length > 0 && (
                  <Box mt={1}>
                    <Box bold color="label" mb={0.5}>Catalog unlocks:</Box>
                    {catalog.map((item, i) => (
                      <Box key={i}>
                        {item.name}
                        <Button
                          ml={1}
                          icon="print"
                          content="Fabricate"
                          onClick={() => act('PRG_fabricate_catalog', { type: item.type })} />
                      </Box>
                    ))}
                  </Box>
                )}
              </Box>
            )}
          </Section>
        </Flex.Item>
      </Flex>
    </Box>
  );
};

const ProjectsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { director } = data;

  if (!director || !director.tech_nodes) {
    return <ResearchOffline />;
  }

  const projects = director.projects || [];

  const statusColor = (status) => {
    switch (status) {
      case 'proposed': return 'average';
      case 'active': return 'good';
      case 'completed': return 'blue';
      case 'revoked': return 'bad';
      default: return 'label';
    }
  };

  return (
    <Box>
      <Box mb={1}>
        <Button
          icon="plus"
          content="File New Project"
          color="good"
          onClick={() => act('PRG_create_project', {})} />
      </Box>
      {projects.length === 0 ? (
        <Box color="label">No research projects on file.</Box>
      ) : (
        projects.map((project) => (
          <Box key={project.id} mb={1} p={1} style={{ border: '1px solid #444' }}>
            <Flex>
              <Flex.Item grow={1} bold>{project.title}</Flex.Item>
              <Flex.Item color={statusColor(project.status)} bold>
                {String(project.status).toUpperCase()}
              </Flex.Item>
            </Flex>
            <Box color="label" mt={1}>{project.description || 'No description.'}</Box>
            <LabeledList>
              <LabeledList.Item label="Targets">
                {(project.scp_targets && project.scp_targets.length)
                  ? project.scp_targets.map((designation) => `SCP-${designation}`).join(', ')
                  : 'Any SCP'}
              </LabeledList.Item>
              <LabeledList.Item label="Proposed By">
                {project.proposed_by || 'Unknown'}
              </LabeledList.Item>
              {project.approved_by ? (
                <LabeledList.Item label="Approved By">
                  {project.approved_by}
                </LabeledList.Item>
              ) : null}
              <LabeledList.Item label="Progress">
                <ProgressBar
                  value={project.contributed_points}
                  minValue={0}
                  maxValue={Math.max(project.required_points || 0, 1)}
                  color="blue">
                  {project.contributed_points} / {project.required_points}
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Contributors">
                {(project.contributors && project.contributors.length)
                  ? project.contributors.join(', ')
                  : 'None yet'}
              </LabeledList.Item>
            </LabeledList>
            <Box mt={1}>
              {/* Join/leave: open to ALL researchers on open projects */}
              {(project.status === 'proposed' || project.status === 'active') ? (
                (project.contributors_raw || []).includes(data.user_ckey || data.ckey) ? (
                  <Button
                    icon="sign-out"
                    content="Leave Project"
                    onClick={() => act('PRG_leave_project', { project_id: String(project.id) })} />
                ) : (
                  <Button
                    icon="sign-in"
                    content="Join Project"
                    color="good"
                    onClick={() => act('PRG_join_project', { project_id: String(project.id) })} />
                )
              ) : null}
              {project.status === 'proposed' ? (
                <Box>
                  <Button
                    icon="check"
                    content="Approve"
                    color="good"
                    onClick={() => act('PRG_approve_project', { project_id: String(project.id) })} />
                  <Button
                    icon="ban"
                    content="Revoke"
                    color="bad"
                    ml={1}
                    onClick={() => act('PRG_revoke_project', { project_id: String(project.id) })} />
                </Box>
              ) : null}
              {project.status === 'active' ? (
                <Button
                  icon="ban"
                  content="Revoke"
                  color="bad"
                  onClick={() => act('PRG_revoke_project', { project_id: String(project.id) })} />
              ) : null}
            </Box>
          </Box>
        ))
      )}
    </Box>
  );
};

const TeamsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { director } = data;

  if (!director || !director.tech_nodes) {
    return <ResearchOffline />;
  }

  const teams = director.teams || [];
  const currentCkey = data.user_ckey || data.ckey || null;

  return (
    <Box>
      <Box mb={1}>
        <Button
          icon="users"
          content="Form New Team"
          color="good"
          onClick={() => act('PRG_create_team', {})} />
      </Box>
      {teams.length === 0 ? (
        <Box color="label">No research teams formed.</Box>
      ) : (
        teams.map((team) => {
          const members = team.members || [];
          const membersRaw = team.members_raw || [];
          const joinRequests = team.join_requests || [];
          const isMember = currentCkey ? membersRaw.includes(currentCkey) : false;
          const isLeader = currentCkey && team.leader_ckey === currentCkey;
          return (
            <Box key={team.id} mb={1} p={1} style={{ border: '1px solid #444' }}>
              <Flex>
                <Flex.Item grow={1} bold>{team.name}</Flex.Item>
                <Flex.Item color="label">{team.id}</Flex.Item>
              </Flex>
              <LabeledList>
                <LabeledList.Item label="Leader">
                  {team.leader || 'Unassigned'}
                </LabeledList.Item>
                <LabeledList.Item label={`Members (${members.length})`}>
                  {members.length ? members.join(', ') : 'None'}
                </LabeledList.Item>
              </LabeledList>
              {joinRequests.length > 0 ? (
                <Box mt={1}>
                  <Box bold color="label" mb={0.5}>Join Requests</Box>
                  {joinRequests.map((name, idx) => (
                    <Flex key={name} mb={0.5} align="center">
                      <Flex.Item grow={1}>{name}</Flex.Item>
                      <Flex.Item>
                        <Button
                          icon="check"
                          content="Approve"
                          color="good"
                          onClick={() => act('PRG_approve_join', { team_id: team.id, ckey: (team.join_requests_raw || [])[idx] })} />
                        <Button
                          icon="times"
                          content="Deny"
                          color="bad"
                          ml={0.5}
                          onClick={() => act('PRG_deny_join', { team_id: team.id, ckey: (team.join_requests_raw || [])[idx] })} />
                      </Flex.Item>
                    </Flex>
                  ))}
                </Box>
              ) : null}
              {isLeader && (
                <Box mt={1}>
                  <Button
                    icon="user-plus"
                    content="Invite Member"
                    onClick={() => act('PRG_invite_member', { team_id: team.id })} />
                </Box>
              )}
              {isLeader && membersRaw.length > 1 && (
                <Box mt={1}>
                  <Box bold color="label" mb={0.5}>Members</Box>
                  {membersRaw.map((mckey, idx) => (
                    mckey === team.leader_ckey ? (
                      <Flex key={mckey} mb={0.5} align="center">
                        <Flex.Item grow={1}>{members[idx] || mckey}</Flex.Item>
                        <Flex.Item color="amber">(LEADER)</Flex.Item>
                      </Flex>
                    ) : (
                      <Flex key={mckey} mb={0.5} align="center">
                        <Flex.Item grow={1}>{members[idx] || mckey}</Flex.Item>
                        <Flex.Item>
                          <Button
                            icon="times"
                            content="Kick"
                            color="bad"
                            onClick={() => act('PRG_kick_member', { team_id: team.id, ckey: mckey })} />
                        </Flex.Item>
                      </Flex>
                    )
                  ))}
                </Box>
              )}
              {!isMember ? (
                <Box mt={1}>
                  <Button
                    icon="user-plus"
                    content="Request Join"
                    onClick={() => act('PRG_request_join', { team_id: team.id })} />
                </Box>
              ) : null}
            </Box>
          );
        })
      )}
    </Box>
  );
};

const SafetyTab = (props, context) => {
  const { data } = useBackend(context);
  const { director } = data;

  if (!director || !director.tech_nodes) {
    return <ResearchOffline />;
  }

  const {
    safety_rating = 0,
    achievements = [],
    research_log = [],
  } = director;
  const safetyColor = safety_rating > 75 ? 'good' : safety_rating > 50 ? 'average' : 'bad';
  const recentLog = research_log.slice(-40);

  return (
    <Box>
      <Section title="Safety Rating">
        <LabeledList>
          <LabeledList.Item label="Rating">
            <Box color={safetyColor} bold>{safety_rating}%</Box>
          </LabeledList.Item>
          <LabeledList.Item label="Protocol Status">
            <Box color={safetyColor}>
              {safety_rating > 75
                ? 'Nominal — protocols observed.'
                : safety_rating > 50
                  ? 'Caution — protocol violations logged.'
                  : 'Critical — containment protocols compromised.'}
            </Box>
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title="Achievements">
        {achievements.length === 0 ? (
          <Box color="label">No achievements recorded.</Box>
        ) : (
          <LabeledList>
            {achievements.map((achievement, i) => (
              <LabeledList.Item key={i} label={achievement.name}>
                {achievement.type} — {achievement.by} — {achievement.time}
              </LabeledList.Item>
            ))}
          </LabeledList>
        )}
      </Section>
      <Section title="Research Log">
        {recentLog.length === 0 ? (
          <Box color="label">No research activity logged.</Box>
        ) : (
          recentLog.map((entry, i) => (
            <Box key={i} mb={0.5}>
              <Box inline bold color={tagColor(entry.tag)}>[{entry.tag}]</Box>
              <Box inline ml={1}>{entry.text}</Box>
              <Box inline ml={1} color="label">{entry.time}</Box>
            </Box>
          ))
        )}
      </Section>
    </Box>
  );
};

const OverviewTab = (props, context) => {
  const { act, data } = useBackend(context);
  const scp_list = Array.isArray(data.scp_list) ? data.scp_list : [];
  const active_breaches = Array.isArray(data.active_breaches) ? data.active_breaches : [];
  const dclass_requests = Array.isArray(data.dclass_requests) ? data.dclass_requests : [];
  const total_breaches = data.total_breaches || 0;

  const statusColor = (status) => {
    switch (status) {
      case 'Contained': return 'good';
      case 'Breached': return 'bad';
      case 'Unknown': return 'average';
      default: return 'average';
    }
  };

  return (
    <Box>
      {active_breaches.length > 0 && (
        <NoticeBox danger>
          ACTIVE BREACHES: {active_breaches.length} | Total This Round: {total_breaches}
        </NoticeBox>
      )}
      <Section title="SCP Containment Status">
        {scp_list.map((scp) => (
          <Flex key={scp.designation} mb={1} align="center">
            <Flex.Item grow={1}>
              <Button
                fluid
                color={statusColor(scp.containment_status)}
                onClick={() => act('PRG_select_scp', { designation: scp.designation })}>
                SCP-{scp.designation} ({scp.classification}) - {scp.containment_status}
              </Button>
            </Flex.Item>
            <Flex.Item ml={1} width="120px">
              <ProgressBar
                value={scp.research_level}
                minValue={0}
                maxValue={5}
                color="blue">
                {['None', 'Prelim', 'Basic', 'Advanced', 'Expert', 'Full'][scp.research_level]}
              </ProgressBar>
            </Flex.Item>
          </Flex>
        ))}
      </Section>
      <Section title="Open D-Class Requests">
        {dclass_requests.length === 0 ? (
          <Box color="average">No open requests.</Box>
        ) : (
          <LabeledList>
            {dclass_requests.map((request) => (
              <LabeledList.Item
                key={request.id}
                label={`#${request.id} SCP-${request.designation}`}>
                {request.status} — {request.risk} risk — {request.location} — {request.minutes_left}m left
              </LabeledList.Item>
            ))}
          </LabeledList>
        )}
      </Section>
    </Box>
  );
};

const DetailTab = (props, context) => {
  const { act, data } = useBackend(context);
  const { scp_detail, can_test, test_cooldown_remaining = 0, zone_data, can_verify, verify_cooldown_remaining = 0, open_request, dclass_requests = [], countermeasure, known_codes, personality_traits = [], codex_entry, codex_progress } = data;
  const experiments = Array.isArray(data.experiments) ? data.experiments : [];
  const active_experiments = Array.isArray(data.active_experiments) ? data.active_experiments : [];

  if (!scp_detail) {
    return (
      <NoticeBox info>
        Select an SCP from the Overview tab to view details.
      </NoticeBox>
    );
  }

  const tierThresholds = [50, 150, 350, 700, 1500];
  const nextThreshold = scp_detail.research_level < 5
    ? tierThresholds[scp_detail.research_level]
    : 0;

  return (
    <Box>
      <Section title={`SCP-${scp_detail.designation} - ${scp_detail.name}`}>
        <LabeledList>
          <LabeledList.Item label="Classification">
            {scp_detail.classification}
          </LabeledList.Item>
          <LabeledList.Item label="Containment Status">
            <Box color={scp_detail.containment_status === 'Breached' ? 'bad' : 'good'}>
              {scp_detail.containment_status}
            </Box>
          </LabeledList.Item>
          <LabeledList.Item label="Containment Rating">
            {scp_detail.containment_rating}
          </LabeledList.Item>
          <LabeledList.Item label="Times Breached">
            {scp_detail.times_breached}
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title="Research Progress">
        <LabeledList>
          <LabeledList.Item label="Current Tier">
            {['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'][scp_detail.research_level]}
          </LabeledList.Item>
          <LabeledList.Item label="Research Points">
            <ProgressBar
              value={scp_detail.research_points}
              minValue={0}
              maxValue={nextThreshold || scp_detail.research_points}
              color="blue">
              {scp_detail.research_points} / {nextThreshold || 'MAX'}
            </ProgressBar>
          </LabeledList.Item>
        </LabeledList>
      </Section>
      <Section title="Log Test" buttons={
        <Button
          icon="times"
          content="Clear Selection"
          onClick={() => act('PRG_clear_selection')} />
      }>
        {can_test ? (
          <Flex wrap={1}>
            <Flex.Item m={1}>
              <Button
                icon="eye"
                content="Observation"
                onClick={() => act('PRG_log_test', { test_type: 'observation', risk: 'low' })} />
            </Flex.Item>
            <Flex.Item m={1}>
              <Button
                icon="hand-paper"
                content="Interaction"
                onClick={() => act('PRG_log_test', { test_type: 'interaction', risk: 'medium' })} />
            </Flex.Item>
            <Flex.Item m={1}>
              <Button
                icon="user"
                content="D-Class Test"
                color="warning"
                disabled={!open_request || open_request.status !== 'Subject ready'}
                onClick={() => act('PRG_log_test', { test_type: 'dclass', risk: 'high' })} />
            </Flex.Item>
            <Flex.Item m={1}>
              <Button
                icon="flask"
                content="Cross-Test"
                color="danger"
                onClick={() => act('PRG_log_test', { test_type: 'crosstest', risk: 'extreme' })} />
            </Flex.Item>
          </Flex>
        ) : (
          <Box color="average">
            Test cooldown active: {test_cooldown_remaining}s remaining
          </Box>
        )}
      </Section>
      <Section title="Experiments">
        {(active_experiments.length > 0) && (
          <Box mb={1}>
            {active_experiments.map((run) => (
              <Box key={run.id} mb={1} p={0.5} style={{ border: '1px solid #444' }}>
                <Flex align="center">
                  <Flex.Item grow={1} bold>
                    {run.name} — stage {run.step}/{run.steps} ({run.researcher})
                  </Flex.Item>
                  <Flex.Item>
                    <Button
                      icon="times"
                      color="bad"
                      content="Abort"
                      onClick={() => act('PRG_abort_experiment')} />
                  </Flex.Item>
                </Flex>
                <ProgressBar value={run.progress} minValue={0} maxValue={100} color="blue">
                  {run.progress}%
                </ProgressBar>
              </Box>
            ))}
          </Box>
        )}
        {experiments.length === 0 ? (
          <Box color="label">No experiments available for this anomaly.</Box>
        ) : (
          experiments.map((exp) => (
            <Box key={exp.id} mb={1} p={0.5} style={{ border: '1px solid #444' }}>
              <Flex align="center">
                <Flex.Item grow={1}>
                  <Box bold>{exp.name}</Box>
                  <Box color="label" fontSize="11px">{exp.description}</Box>
                  <Box color="label" fontSize="10px">
                    {exp.required_tier} tier · {exp.risk} risk · {exp.points} pts · {exp.duration}s
                    {exp.subject_required ? ' · needs a Class-D subject' : ''}
                  </Box>
                  {(!exp.can_start && exp.reasons && exp.reasons.length > 0) && (
                    <Box color="bad" fontSize="10px">{exp.reasons.join(' ')}</Box>
                  )}
                </Flex.Item>
                <Flex.Item ml={1}>
                  <Button
                    icon="flask"
                    content="Start"
                    color="good"
                    disabled={!exp.can_start}
                    onClick={() => act('PRG_start_experiment', { experiment_id: exp.id })} />
                </Flex.Item>
              </Flex>
            </Box>
          ))
        )}
      </Section>
      <Section title="D-Class Request">
        {open_request ? (
          <Box>
            <LabeledList>
              <LabeledList.Item label="Request #{open_request.id}">
                {open_request.status} — {open_request.risk} risk — {open_request.minutes_left}m left
              </LabeledList.Item>
            </LabeledList>
            <Button
              icon="times"
              content="Cancel Request"
              mt={1}
              color="danger"
              onClick={() => act('PRG_cancel_dclass')} />
          </Box>
        ) : (
          <Box>
            <Box color="average" mb={1}>
              File a request for security to escort a Class-D subject to this chamber.
            </Box>
            <Flex wrap={1}>
              <Flex.Item m={1}>
                <Button
                  icon="user-plus"
                  content="Request D-Class (High Risk)"
                  color="warning"
                  onClick={() => act('PRG_request_dclass', { risk: 'high' })} />
              </Flex.Item>
              <Flex.Item m={1}>
                <Button
                  icon="user-shield"
                  content="Request D-Class (Extreme Risk)"
                  color="danger"
                  onClick={() => act('PRG_request_dclass', { risk: 'extreme' })} />
              </Flex.Item>
            </Flex>
          </Box>
        )}
      </Section>
      <Section title="Containment Verification">
        {zone_data ? (
          <Box>
            <LabeledList>
              <LabeledList.Item label="Zone">
                {zone_data.area_name}
              </LabeledList.Item>
              <LabeledList.Item label="Zone Power">
                {zone_data.has_power ? (
                  <Box color="good">ONLINE</Box>
                ) : (
                  <Box color="bad">OFFLINE</Box>
                )}
              </LabeledList.Item>
              <LabeledList.Item label="Integrity">
                <ProgressBar
                  value={zone_data.integrity}
                  minValue={0}
                  maxValue={100}
                  ranges={{
                    good: [70, 100],
                    average: [40, 70],
                    bad: [0, 40],
                  }}>
                  {zone_data.integrity}%
                </ProgressBar>
              </LabeledList.Item>
            </LabeledList>
            {can_verify ? (
              <Button
                icon="check"
                content="Run Verification Scan"
                mt={1}
                color="good"
                onClick={() => act('PRG_verify_containment')} />
            ) : (
              <Box color="average" mt={1}>
                Scanner recharging: {verify_cooldown_remaining}s remaining
              </Box>
            )}
          </Box>
        ) : (
          <Box color="average">No containment zone registered for this anomaly.</Box>
        )}
      </Section>
      <Section title="Countermeasures">
        {countermeasure ? (
          <Box>
            <LabeledList>
              <LabeledList.Item label="Program">
                {countermeasure.name}
              </LabeledList.Item>
              <LabeledList.Item label="Required Tier">
                {['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'][countermeasure.required_tier]}
              </LabeledList.Item>
              <LabeledList.Item label="Status">
                {countermeasure.unlocked ? (
                  <Box color="good">UNLOCKED</Box>
                ) : (
                  <Box color="average">
                    Locked - current tier: {['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'][countermeasure.current_tier]}
                  </Box>
                )}
              </LabeledList.Item>
            </LabeledList>
            {countermeasure.unlocked ? (
              <Button
                icon="print"
                content="Fabricate Countermeasure"
                mt={1}
                color="good"
                onClick={() => act('PRG_fabricate_countermeasure')} />
            ) : null}
          </Box>
        ) : (
          <Box color="average">No countermeasure program exists for this anomaly.</Box>
        )}
      </Section>
      <Section title="Personal Codex Entry">
        {codex_entry ? (
          <Box>
            <LabeledList>
              <LabeledList.Item label="Anomaly">
                <Box style={{ color: codex_entry.unlock_state > 0 ? '#d4a017' : '#6a6a70' }}>{codex_entry.name}</Box>
              </LabeledList.Item>
              <LabeledList.Item label="Class">
                {codex_entry.unlock_state > 0 ? codex_entry.classification : 'UNKNOWN'}
              </LabeledList.Item>
              <LabeledList.Item label="Threat">
                {codex_entry.unlock_state > 0 ? codex_entry.threat_level : 'UNKNOWN'}
              </LabeledList.Item>
              <LabeledList.Item label="Summary">
                <Box style={{ color: codex_entry.unlock_state >= 2 ? '#e8e8e8' : '#6a6a70' }}>{codex_entry.description}</Box>
              </LabeledList.Item>
              <LabeledList.Item label="Containment">
                <Box style={{ color: codex_entry.unlock_state >= 3 ? '#e8e8e8' : '#6a6a70' }}>{codex_entry.containment_procedures}</Box>
              </LabeledList.Item>
              {codex_entry.unlock_state >= 3 ? (
                <LabeledList.Item label="Lore">
                  <Box>{codex_entry.lore}</Box>
                </LabeledList.Item>
              ) : null}
            </LabeledList>
            {codex_progress ? (
              <Box style={{ color: '#6a6a70', marginTop: '6px', fontSize: '10px' }}>
                YOUR ARCHIVE: {codex_progress.unlocked}/{codex_progress.total} entries unlocked
              </Box>
            ) : null}
          </Box>
        ) : (
          <Box color="average">No codex entry exists for this designation.</Box>
        )}
      </Section>
      <Section title="Behavioral Traits">
        {personality_traits.length > 0 ? (
          <LabeledList>
            {personality_traits.map((trait, i) => (
              <LabeledList.Item key={i} label={trait.state === 3 ? trait.name : trait.state === 2 ? trait.name + ' (?)' : trait.state === 1 ? '?????' : trait.name}>
                <Box style={{ color: trait.state === 3 ? '#e8e8e8' : trait.state === 2 ? '#d4a017' : '#6a6a70' }}>
                  {trait.description}
                </Box>
              </LabeledList.Item>
            ))}
          </LabeledList>
        ) : (
          <Box color="average">No behavioral traits assigned to this anomaly this round.</Box>
        )}
      </Section>
      {known_codes && known_codes.length > 0 && (
        <Section title="Known Combinations">
          <Box color="average" mb={1}>
            Codes identified via dimensional research. Resonant codes always yield contents.
          </Box>
          <LabeledList>
            {known_codes.map((code, i) => (
              <LabeledList.Item key={i} label={`#${i + 1}`}>
                {code}
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>
      )}
    </Box>
  );
};

const BreachLogTab = (props, context) => {
  const { data } = useBackend(context);
  const breach_log = Array.isArray(data.breach_log) ? data.breach_log : [];

  return (
    <Section title="Breach Log">
      {breach_log.length === 0 ? (
        <Box color="good">No breaches recorded this round.</Box>
      ) : (
        breach_log.map((entry, i) => (
          <Box key={i} mb={1} pb={1} borderBottom="1px solid #444">
            <Flex>
              <Flex.Item color="bad" bold>
                SCP-{entry.designation} ({entry.classification})
              </Flex.Item>
              <Flex.Item ml={2} color="label">
                {entry.time}
              </Flex.Item>
            </Flex>
            <Box color="label" mt={1}>Area: {entry.area}</Box>
          </Box>
        ))
      )}
    </Section>
  );
};

const TestLogTab = (props, context) => {
  const { data } = useBackend(context);
  const test_log = Array.isArray(data.test_log) ? data.test_log : [];

  return (
    <Section title="Test Log">
      {test_log.length === 0 ? (
        <Box color="label">No tests recorded this round.</Box>
      ) : (
        test_log.map((entry, i) => (
          <Box key={i} mb={1} pb={1} borderBottom="1px solid #444">
            <Flex>
              <Flex.Item bold>
                SCP-{entry.designation}
              </Flex.Item>
              <Flex.Item ml={2} color="label">
                {entry.time}
              </Flex.Item>
            </Flex>
            <Box color="label" mt={1}>
              Type: {entry.test_type} | Tester: {entry.tester} | {entry.result}
            </Box>
          </Box>
        ))
      )}
    </Section>
  );
};

const InteractionsTab = (props, context) => {
  const { act, data } = useBackend(context);
  const interactions = Array.isArray(data.interactions) ? data.interactions : [];
  const discovered_count = data.discovered_count || 0;
  const total_count = data.total_count || 0;

  const tierColor = (tier) => {
    switch (tier) {
      case 5: return 'bad';
      case 4: return 'average';
      case 3: return 'violet';
      default: return 'label';
    }
  };

  return (
    <Section
      title={'CROSS-ANOMALY INTERACTION REGISTRY — ' + discovered_count + '/' + total_count + ' DISCOVERED'}>
      {interactions.length === 0 ? (
        <Box color="label">No cross-anomaly interactions registered.</Box>
      ) : (
        interactions.map((I) => (
          <Box key={I.id} mb={1} p={0.5} style={{ border: '1px solid rgba(255,255,255,0.08)' }}>
            <Box bold>
              <span style={{ color: I.discovered ? '#7ec97e' : '#a04040' }}>
                {I.discovered ? '● DISCOVERED' : '○ UNKNOWN'}
              </span>
              {' '}{I.name} — SCP-{I.scp1} × SCP-{I.scp2}{' '}
              <span style={{ color: '#9a9ab0' }}>(Tier {I.tier})</span>
            </Box>
            {I.discovered ? (
              <>
                <Box mt={0.5} color="label">{I.description}</Box>
                <Box mt={0.5} color="label" fontSize={0.9}>
                  Triggers: {I.trigger_count} | Req. research: L{I.req1}/L{I.req2}
                  {I.discovered_by ? (' | Found by: ' + I.discovered_by) : ''}
                </Box>
              </>
            ) : (
              <Box mt={0.5} color="label" fontSize={0.9}>
                Undocumented interaction. Raise research on both anomalies to discover.
              </Box>
            )}
          </Box>
        ))
      )}
    </Section>
  );
};
