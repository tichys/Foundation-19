import { useBackend } from '../../backend';
import { Button } from '../../components';
import {
  EmptyState,
  ResearchPanel,
  SectionNote,
  StatusChip,
} from './components';
import { C } from './theme';

export const TeamsPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const director = data.director || {};
  const teams = director.teams || [];
  const currentCkey = data.user_ckey || data.ckey || null;
  const canManage = !!props.canManage;
  const isAdmin = !!data.is_admin;

  return (
    <div>
      <ResearchPanel
        title="Research Teams"
        subtitle={teams.length + ' team(s) formed'}
        actions={
          <span title={!canManage ? 'Requires Level 3 science clearance.' : undefined}>
            <Button
              icon="users"
              content="Form New Team"
              color="good"
              disabled={!canManage}
              onClick={() => act('PRG_create_team', {})} />
          </span>
        }>
        <SectionNote style={{ marginBottom: '7px' }}>
          Team projects automatically add members as contributors and grant +10% project XP to team members. The team leader manages membership and join requests.
        </SectionNote>
        {teams.length === 0 ? (
          <EmptyState
            icon="users"
            title="No research teams formed"
            description="Form a team to collaborate on projects and earn bonus project XP." />
        ) : (
          <div>
            {teams.map((team) => {
              const members = team.members || [];
              const membersRaw = team.members_raw || [];
              const joinRequests = team.join_requests || [];
              const joinRequestsRaw = team.join_requests_raw || [];
              const isMember = currentCkey ? membersRaw.indexOf(currentCkey) >= 0 : false;
              const isLeader = currentCkey && team.leader_ckey === currentCkey;
              const canManageTeam = isLeader || isAdmin;
              const requestPending = currentCkey && joinRequestsRaw.indexOf(currentCkey) >= 0;
              return (
                <div
                  key={team.id}
                  style={{
                    display: 'inline-block',
                    verticalAlign: 'top',
                    width: '48.5%',
                    boxSizing: 'border-box',
                    marginRight: '1.5%',
                    marginBottom: '7px',
                    border: '1px solid ' + (isLeader ? C.amber : isMember ? C.green : C.border),
                    background: isMember ? 'rgba(79,221,79,0.035)' : C.inset,
                    padding: '7px 8px',
                  }}>
                  <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
                    <span style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '12px' }}>
                      {team.name}
                    </span>
                    <StatusChip label={team.id} tone="neutral" />
                    {isLeader && <StatusChip label="Leader" tone="warn" icon="star" />}
                    {isMember && !isLeader && <StatusChip label="Member" tone="good" icon="check" />}
                    {!isMember && requestPending && <StatusChip label="Request pending" tone="warn" icon="clock" />}
                  </div>
                  <div style={{ color: C.dim, fontSize: '10px', marginBottom: '4px' }}>
                    <span style={{ color: C.faint }}>LEADER: </span>
                    <span style={{ color: C.text }}>{team.leader || 'UNASSIGNED'}</span>
                  </div>
                  <div style={{ marginBottom: '5px' }}>
                    <div style={{ color: C.faint, fontSize: '8px', letterSpacing: '0.08em', marginBottom: '2px' }}>
                      MEMBERS ({members.length})
                    </div>
                    <div className="ru-row ru-row--tight">
                      {members.length === 0 ? (
                        <span style={{ color: C.dim, fontSize: '9px' }}>NONE</span>
                      ) : members.map((name, index) => (
                        <span
                          key={index}
                          style={{
                            display: 'inline-block',
                            verticalAlign: 'middle',
                            border: '1px solid ' + C.border,
                            padding: '1px 5px',
                            color: membersRaw[index] === team.leader_ckey ? C.amber : C.text,
                            fontSize: '9px',
                          }}>
                          {name}
                          {canManageTeam && membersRaw[index] !== team.leader_ckey && (
                            <span style={{ marginLeft: '4px' }}>
                              <Button
                                size="tiny"
                                icon="times"
                                color="bad"
                                content="Kick"
                                onClick={() => act('PRG_kick_member', { team_id: team.id, ckey: membersRaw[index] })} />
                            </span>
                          )}
                        </span>
                      ))}
                    </div>
                  </div>
                  {canManageTeam && joinRequests.length > 0 && (
                    <div style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px', marginBottom: '5px' }}>
                      <div style={{ color: C.amber, fontSize: '8px', letterSpacing: '0.08em', marginBottom: '3px' }}>
                        JOIN REQUESTS ({joinRequests.length})
                      </div>
                      {joinRequests.map((name, index) => (
                        <div key={index} className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                          <span style={{ color: C.text, fontSize: '10px' }}>{name}</span>
                          <Button
                            size="small"
                            icon="check"
                            color="good"
                            content="Approve"
                            onClick={() => act('PRG_approve_join', { team_id: team.id, ckey: joinRequestsRaw[index] })} />
                          <Button
                            size="small"
                            icon="times"
                            color="bad"
                            content="Deny"
                            onClick={() => act('PRG_deny_join', { team_id: team.id, ckey: joinRequestsRaw[index] })} />
                        </div>
                      ))}
                    </div>
                  )}
                  {!canManageTeam && joinRequests.length > 0 && (
                    <div style={{ color: C.dim, fontSize: '9px', marginBottom: '5px' }}>
                      {joinRequests.length} pending join request(s) awaiting the team leader.
                    </div>
                  )}
                  <div className="ru-row ru-row--tight" style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px' }}>
                    {canManageTeam && (
                      <Button
                        size="small"
                        icon="user-plus"
                        content="Invite Member"
                        onClick={() => act('PRG_invite_member', { team_id: team.id })} />
                    )}
                    {!isMember && !requestPending && (
                      <Button
                        size="small"
                        icon="user-plus"
                        content="Request Join"
                        onClick={() => act('PRG_request_join', { team_id: team.id })} />
                    )}
                    {!isMember && requestPending && (
                      <StatusChip label="Awaiting leader response" tone="warn" icon="clock" />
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
