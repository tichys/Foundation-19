import { useBackend, useLocalState } from '../backend';
import { Window } from '../layouts';
import { ResearchShell } from './ResearchUI/shell';
import { SplitLayout } from './ResearchUI/components';
import {
  BreachBanner,
  BuffStrip,
  ContainmentStatusPanel,
  DClassRequestsPanel,
  DiscoverySummaryPanel,
  MetricStrip,
  NextStepsPanel,
  ProjectSummaryPanel,
  RecentActivityPanel,
  RunningProceduresPanel,
} from './ResearchUI/Overview';
import { AnomaliesPanel } from './ResearchUI/Anomalies';
import { ResearchWebPanel } from './ResearchUI/ResearchWeb';
import { ProjectsPanel } from './ResearchUI/Projects';
import { TeamsPanel } from './ResearchUI/Teams';
import { ProgressionTab } from './ResearchUI/Progression';
import { InteractionsPanel } from './ResearchUI/Interactions';
import { ResearchActivityTab } from './ResearchUI/Activity';
import { C } from './ResearchUI/theme';

export const ResearchLab = (props, context) => {
  const { act, data } = useBackend(context);
  const [tab, setTab] = useLocalState(context, 'lab_tab', 'overview');
  const director = data.director || {};
  const canManage = !!data.can_manage;
  const activeBreaches = Array.isArray(data.active_breaches) ? data.active_breaches : [];
  const activeRuns = Array.isArray(data.active_experiments_all) ? data.active_experiments_all : [];
  const projects = director.projects || [];
  const proposedProjects = projects.filter((project) => project.status === 'proposed').length;

  const openAnomaly = (designation) => {
    if (!designation) {
      return;
    }
    act('PRG_select_scp', { designation });
    setTab('anomalies');
  };

  const groups = [
    {
      label: 'Research',
      items: [
        {
          id: 'overview',
          label: 'Overview',
          icon: 'chart-pie',
          description: 'Site status, priorities and live activity',
          badge: activeRuns.length ? { count: activeRuns.length, tone: 'info', title: 'Active procedures' } : null,
        },
        {
          id: 'anomalies',
          label: 'Anomalies',
          icon: 'flask',
          description: 'Anomaly dossiers, procedures, codex and containment',
          badge: activeBreaches.length ? { count: activeBreaches.length, tone: 'bad', title: 'Active breaches' } : null,
        },
        {
          id: 'web',
          label: 'Research Web',
          icon: 'sitemap',
          description: 'Technology web, discoveries and fabrication catalog',
        },
        {
          id: 'projects',
          label: 'Projects',
          icon: 'clipboard-list',
          description: 'Research projects and templates',
          badge: proposedProjects ? { count: proposedProjects, tone: 'warn', title: 'Projects awaiting approval' } : null,
        },
        {
          id: 'teams',
          label: 'Teams',
          icon: 'users',
          description: 'Research teams and membership',
        },
      ],
    },
    {
      label: 'Researcher',
      items: [
        {
          id: 'researcher',
          label: 'Researcher',
          icon: 'user-circle',
          description: 'Your rank, experience and specialization',
        },
        {
          id: 'interactions',
          label: 'Interactions',
          icon: 'exchange-alt',
          description: 'Cross-anomaly interaction registry',
        },
        {
          id: 'activity',
          label: 'Activity',
          icon: 'history',
          description: 'Research log and achievements',
        },
      ],
    },
  ];

  return (
    <Window theme="scp_terminal" width={980} height={720}>
      <Window.Content>
        <ResearchShell
          groups={groups}
          active={tab}
          onSelect={setTab}
          title="Research Laboratory"
          subtitle="SCP Foundation Site Research Network"
          director={director}
          progression={data.progression}
          footer={
            <div>
              <div style={{ color: C.text, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                {data.user_ckey || 'UNKNOWN'}
              </div>
              <div style={{ color: canManage ? C.green : C.dim, fontSize: '8px', marginTop: '2px' }}>
                {canManage ? 'LVL3 - FULL CONTROL' : 'READ-ONLY ACCESS'}
              </div>
            </div>
          }>
          {tab === 'overview' && (
            <LabOverview
              canManage={canManage}
              openAnomaly={openAnomaly}
              goTo={setTab} />
          )}
          {tab === 'anomalies' && (
            <AnomaliesPanel
              statePrefix="lab"
              canManage={canManage}
              isAdmin={!!data.is_admin} />
          )}
          {tab === 'web' && (
            <ResearchWebPanel
              statePrefix="lab"
              canManage={canManage} />
          )}
          {tab === 'projects' && (
            <ProjectsPanel
              statePrefix="lab"
              canManage={canManage} />
          )}
          {tab === 'teams' && (
            <TeamsPanel canManage={canManage} />
          )}
          {tab === 'researcher' && <ProgressionTab />}
          {tab === 'interactions' && <InteractionsPanel statePrefix="lab" />}
          {tab === 'activity' && <ResearchActivityTab />}
        </ResearchShell>
      </Window.Content>
    </Window>
  );
};

const LabOverview = (props, context) => {
  const { act, data } = useBackend(context);
  const { canManage, openAnomaly, goTo } = props;
  const director = data.director || {};
  const scpList = Array.isArray(data.scp_list) ? data.scp_list : [];
  const tierNames = data.tier_names || ['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'];
  const steps = Array.isArray(data.next_steps) ? data.next_steps : [];
  const runs = Array.isArray(data.active_experiments_all) ? data.active_experiments_all : [];
  const projects = director.projects || [];
  const log = director.research_log || [];

  return (
    <div>
      <BreachBanner
        breaches={data.active_breaches || []}
        total={data.total_breaches || 0}
        onOpen={openAnomaly} />
      <MetricStrip director={director} />
      <BuffStrip buffs={director.active_buffs || []} />
      <SplitLayout
        mainWidth="64%"
        sideWidth="33%"
        main={
          <div>
            <NextStepsPanel steps={steps} onOpen={openAnomaly} stateKey="lab" />
            <RunningProceduresPanel
              runs={runs}
              canManage={canManage}
              onOpen={openAnomaly}
              onAbort={(run) => act('PRG_abort_experiment', { designation: run.designation })} />
            <ProjectSummaryPanel
              projects={projects}
              onViewAll={() => goTo('projects')} />
            <RecentActivityPanel
              log={log}
              onViewAll={() => goTo('activity')} />
          </div>
        }
        side={
          <div>
            <DClassRequestsPanel
              requests={data.dclass_requests || []}
              onSelect={openAnomaly} />
            <DiscoverySummaryPanel
              nodes={director.tech_nodes || []}
              onOpen={() => goTo('web')} />
            <ContainmentStatusPanel
              scpList={scpList}
              tierNames={tierNames}
              onSelect={openAnomaly}
              statePrefix="lab" />
          </div>
        } />
    </div>
  );
};
