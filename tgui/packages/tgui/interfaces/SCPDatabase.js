import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';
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
import { BreachLogPanel, SafetyPanel, TestLogPanel } from './ResearchUI/Activity';
import { AnomaliesPanel } from './ResearchUI/Anomalies';
import { ResearchWebPanel } from './ResearchUI/ResearchWeb';
import { ProjectsPanel } from './ResearchUI/Projects';
import { TeamsPanel } from './ResearchUI/Teams';
import { InteractionsPanel } from './ResearchUI/Interactions';
import { C } from './ResearchUI/theme';

const TAB_IDS = ['overview', 'detail', 'tree', 'projects', 'teams', 'safety', 'interactions', 'breaches', 'tests'];

export const SCPDatabase = (props, context) => {
  const { act, data } = useBackend(context);
  const { PC_device_theme } = data;
  const tab = typeof data.tab === 'string' && TAB_IDS.indexOf(data.tab) >= 0
    ? data.tab
    : 'overview';
  const director = data.director || {};
  const canManage = !!data.can_manage;
  const isAdmin = !!data.is_admin;
  const activeBreaches = Array.isArray(data.active_breaches) ? data.active_breaches : [];
  const activeRuns = Array.isArray(data.active_experiments_all) ? data.active_experiments_all : [];
  const projects = director.projects || [];
  const proposedProjects = projects.filter((project) => project.status === 'proposed').length;

  const switchTab = (next) => act('PRG_switch_tab', { tab: next });

  const groups = [
    {
      label: 'Archive',
      items: [
        {
          id: 'overview',
          label: 'Overview',
          icon: 'chart-pie',
          description: 'Site summary and priorities',
          badge: activeRuns.length ? { count: activeRuns.length, tone: 'info', title: 'Active procedures' } : null,
        },
        {
          id: 'detail',
          label: 'SCP Detail',
          icon: 'file-alt',
          description: 'Anomaly dossiers and procedures',
          badge: activeBreaches.length ? { count: activeBreaches.length, tone: 'bad', title: 'Active breaches' } : null,
        },
        {
          id: 'tree',
          label: 'Research Web',
          icon: 'sitemap',
          description: 'Technology web, discoveries and catalog',
        },
      ],
    },
    {
      label: 'Research',
      items: [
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
        {
          id: 'interactions',
          label: 'Interactions',
          icon: 'exchange-alt',
          description: 'Cross-anomaly interaction registry',
        },
      ],
    },
    {
      label: 'Records',
      items: [
        {
          id: 'safety',
          label: 'Safety',
          icon: 'shield-alt',
          description: 'Safety rating, achievements and activity log',
        },
        {
          id: 'breaches',
          label: 'Breach Log',
          icon: 'exclamation-triangle',
          description: 'Breach records this round',
        },
        {
          id: 'tests',
          label: 'Test Log',
          icon: 'flask',
          description: 'Logged tests and procedures',
        },
      ],
    },
  ];

  return (
    <NtosWindow resizable theme={PC_device_theme} width={920} height={700}>
      <NtosWindow.Content>
        <ResearchShell
          groups={groups}
          active={tab}
          onSelect={switchTab}
          title="SCP Database"
          subtitle="Site Research & Anomaly Archive"
          director={director}
          footer={
            <div>
              <div style={{ color: C.text, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                {data.user_ckey || 'UNKNOWN'}
              </div>
              <div style={{ color: canManage ? C.green : C.dim, fontSize: '8px', marginTop: '2px' }}>
                {canManage ? 'LVL3 - FULL CONTROL' : 'READ-ONLY ACCESS'}
              </div>
              <div style={{ color: C.faint, fontSize: '8px', marginTop: '2px' }}>
                NODE: {String(tab).toUpperCase()}
              </div>
            </div>
          }>
          {tab === 'overview' && (
            <DatabaseOverview canManage={canManage} switchTab={switchTab} />
          )}
          {tab === 'detail' && (
            <AnomaliesPanel
              statePrefix="scpdb"
              canManage={canManage}
              isAdmin={isAdmin} />
          )}
          {tab === 'tree' && (
            <ResearchWebPanel statePrefix="scpdb" canManage={canManage} />
          )}
          {tab === 'projects' && (
            <ProjectsPanel statePrefix="scpdb" canManage={canManage} />
          )}
          {tab === 'teams' && <TeamsPanel canManage={canManage} />}
          {tab === 'safety' && <SafetyPanel />}
          {tab === 'interactions' && <InteractionsPanel statePrefix="scpdb" />}
          {tab === 'breaches' && (
            <BreachLogPanel
              entries={Array.isArray(data.breach_log) ? data.breach_log : []}
              statePrefix="scpdb" />
          )}
          {tab === 'tests' && (
            <TestLogPanel
              entries={Array.isArray(data.test_log) ? data.test_log : []}
              statePrefix="scpdb" />
          )}
        </ResearchShell>
      </NtosWindow.Content>
    </NtosWindow>
  );
};

const DatabaseOverview = (props, context) => {
  const { act, data } = useBackend(context);
  const { canManage, switchTab } = props;
  const director = data.director || {};
  const scpList = Array.isArray(data.scp_list) ? data.scp_list : [];
  const tierNames = data.tier_names || ['None', 'Preliminary', 'Basic', 'Advanced', 'Expert', 'Full'];
  const steps = Array.isArray(data.next_steps) ? data.next_steps : [];
  const runs = Array.isArray(data.active_experiments_all) ? data.active_experiments_all : [];
  const projects = director.projects || [];
  const log = director.research_log || [];

  const openAnomaly = (designation) => {
    if (!designation) {
      return;
    }
    act('PRG_select_scp', { designation });
  };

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
            <NextStepsPanel steps={steps} onOpen={openAnomaly} stateKey="scpdb" />
            <RunningProceduresPanel
              runs={runs}
              canManage={canManage}
              onOpen={openAnomaly}
              onAbort={(run) => act('PRG_abort_experiment', { designation: run.designation })} />
            <ProjectSummaryPanel
              projects={projects}
              onViewAll={() => switchTab('projects')} />
            <RecentActivityPanel
              log={log}
              onViewAll={() => switchTab('safety')} />
          </div>
        }
        side={
          <div>
            <DClassRequestsPanel
              requests={data.dclass_requests || []}
              onSelect={openAnomaly} />
            <DiscoverySummaryPanel
              nodes={director.tech_nodes || []}
              onOpen={() => switchTab('tree')} />
            <ContainmentStatusPanel
              scpList={scpList}
              tierNames={tierNames}
              onSelect={openAnomaly}
              statePrefix="scpdb" />
          </div>
        } />
    </div>
  );
};
