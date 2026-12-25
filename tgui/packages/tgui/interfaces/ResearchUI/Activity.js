import { useBackend, useLocalState } from '../../backend';
import { Button, Icon } from '../../components';
import {
  EmptyState,
  FilterChips,
  ResearchPanel,
  ScrollBox,
  SearchInput,
  SectionNote,
  StatusChip,
} from './components';
import { C, statusTone, tagTone } from './theme';

const ALL_TAGS = ['ALL', 'POINTS', 'TECH', 'BONUS', 'PROJECT', 'TEAM', 'INSIGHT', 'SAFETY', 'EXPERIMENT', 'OBJECTIVE', 'DECAY'];

export const ActivityFeed = (props, context) => {
  const { entries = [], statePrefix = 'lab', title = 'Research Log' } = props;
  const [tagFilter, setTagFilter] = useLocalState(context, statePrefix + '.activity_tag', 'ALL');
  const presentTags = entries.reduce((acc, entry) => {
    if (entry && entry.tag && acc.indexOf(entry.tag) < 0) {
      acc.push(entry.tag);
    }
    return acc;
  }, []);
  const filters = ['ALL'].concat(ALL_TAGS.slice(1).filter((tag) => presentTags.indexOf(tag) >= 0));
  const filtered = entries.filter((entry) => tagFilter === 'ALL' || (entry && entry.tag === tagFilter));
  const ordered = filtered.slice().reverse();
  return (
    <ResearchPanel
      title={title}
      subtitle={filtered.length + ' entr' + (filtered.length === 1 ? 'y' : 'ies')}
      actions={<FilterChips options={filters} value={tagFilter} onChange={setTagFilter} />}>
      {ordered.length === 0 ? (
        <EmptyState
          compact
          icon="history"
          title="No research activity logged"
          description="Research actions, procedures, projects, teams and safety events will appear here." />
      ) : (
        <ScrollBox className="ru-scrollbox--feed">
          {ordered.map((entry, index) => (
            <div
              key={index}
              className="ru-trow ru-trow--top"
              style={{
                borderBottom: '1px solid rgba(255,255,255,0.04)',
                padding: '4px 0',
                fontSize: '10px',
              }}>
              <div style={{ width: '88px', whiteSpace: 'nowrap' }}>
                <StatusChip label={entry.tag || 'LOG'} tone={tagTone(entry.tag)} size="tiny" />
              </div>
              <div style={{ color: C.text, lineHeight: '1.4', paddingRight: '6px' }}>
                {entry.text}
              </div>
              <div style={{ width: '54px', color: C.faint, fontSize: '8px', textAlign: 'right', whiteSpace: 'nowrap' }}>
                {entry.time}
              </div>
            </div>
          ))}
        </ScrollBox>
      )}
    </ResearchPanel>
  );
};

export const AchievementsPanel = (props) => {
  const { achievements = [] } = props;
  return (
    <ResearchPanel title="Achievements" subtitle={achievements.length + ' recorded'}>
      {achievements.length === 0 ? (
        <EmptyState
          compact
          icon="trophy"
          title="No achievements recorded"
          description="Milestones completed this round will be logged here." />
      ) : (
        <div>
          {achievements.map((achievement, index) => (
            <div
              key={index}
              className="ru-trow"
              style={{
                padding: '4px 6px',
                marginBottom: '4px',
                border: '1px solid ' + C.border,
                background: C.inset,
                fontSize: '10px',
              }}>
              <div style={{ width: '20px', textAlign: 'center' }}>
                <Icon name="trophy" size={0.8} style={{ color: C.amber }} />
              </div>
              <div>
                <span style={{ color: C.amber, fontWeight: 'bold' }}>{achievement.name}</span>
                <span style={{ color: C.dim, marginLeft: '5px' }}>
                  {achievement.type} - {achievement.by}
                </span>
              </div>
              <div style={{ width: '64px', color: C.faint, fontSize: '9px', textAlign: 'right', whiteSpace: 'nowrap' }}>
                {achievement.time}
              </div>
            </div>
          ))}
        </div>
      )}
    </ResearchPanel>
  );
};

export const ResearchActivityTab = (props, context) => {
  const { data } = useBackend(context);
  const director = data.director || {};
  return (
    <div>
      <ActivityFeed
        entries={director.research_log || []}
        statePrefix="lab"
        title="Research Activity Log" />
      <AchievementsPanel achievements={director.achievements || []} />
    </div>
  );
};

export const SafetyPanel = (props, context) => {
  const { data } = useBackend(context);
  const director = data.director || {};
  const rating = director.safety_rating || 0;
  const tone = rating > 75 ? 'good' : rating > 50 ? 'warn' : 'bad';
  const status = rating > 75
    ? 'Nominal - protocols observed.'
    : rating > 50
      ? 'Caution - protocol violations logged.'
      : 'Critical - containment protocols compromised.';
  return (
    <div>
      <ResearchPanel title="Safety Rating">
        <div className="ru-trow">
          <div style={{ width: '96px', fontSize: '28px', fontWeight: 'bold', color: tone === 'good' ? C.green : tone === 'warn' ? C.amber : C.red }}>
            {rating}%
          </div>
          <div>
            <StatusChip label={status} tone={tone} icon={tone === 'good' ? 'check-circle' : 'exclamation-triangle'} />
            <SectionNote style={{ marginTop: '5px', marginBottom: 0 }}>
              Rating resets to 100 each round. Safe procedures restore it; extreme procedures, safety violations and revoked projects reduce it.
            </SectionNote>
          </div>
        </div>
      </ResearchPanel>
      <AchievementsPanel achievements={director.achievements || []} />
      <ActivityFeed
        entries={director.research_log || []}
        statePrefix="scpdb"
        title="Safety & Activity Log" />
    </div>
  );
};

export const BreachLogPanel = (props, context) => {
  const { entries = [] } = props;
  const statePrefix = props.statePrefix || 'scpdb';
  const [search, setSearch] = useLocalState(context, statePrefix + '.breach_search', '');
  const filtered = entries.slice().reverse().filter((entry) => {
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    return String(entry.designation || '').toLowerCase().indexOf(needle) >= 0
      || String(entry.name || '').toLowerCase().indexOf(needle) >= 0
      || String(entry.area || '').toLowerCase().indexOf(needle) >= 0;
  });
  return (
    <ResearchPanel
      title="Breach Log"
      subtitle={entries.length + ' breach record(s) this round'}
      actions={<SearchInput value={search} onChange={setSearch} placeholder="Filter breach log..." width="180px" />}>
      {filtered.length === 0 ? (
        <EmptyState
          compact
          icon={entries.length ? 'search' : 'check-circle'}
          title={entries.length ? 'No matching breach records' : 'No breaches recorded this round'}
          description={entries.length ? 'Adjust the filter to see other breach records.' : 'Containment holds and no breach events have been logged.'} />
      ) : (
        <ScrollBox className="ru-scrollbox--log">
          {filtered.map((entry, index) => (
            <div
              key={index}
              className="ru-trow"
              style={{
                padding: '5px 6px',
                marginBottom: '4px',
                border: '1px solid ' + C.redDim,
                borderLeft: '3px solid ' + C.red,
                background: C.inset,
                fontSize: '10px',
              }}>
              <div className="ru-row ru-row--tight">
                <StatusChip label={'SCP-' + entry.designation} tone="bad" icon="exclamation-triangle" />
                <span style={{ color: C.textStrong, fontWeight: 'bold' }}>{entry.name}</span>
                <span style={{ color: C.dim }}>({entry.classification})</span>
                <span style={{ color: C.dim }}>Area: {entry.area}</span>
              </div>
              <div style={{ width: '58px', color: C.faint, fontSize: '9px', textAlign: 'right', whiteSpace: 'nowrap' }}>
                {entry.time}
              </div>
            </div>
          ))}
        </ScrollBox>
      )}
    </ResearchPanel>
  );
};

export const TestLogPanel = (props, context) => {
  const { entries = [] } = props;
  const statePrefix = props.statePrefix || 'scpdb';
  const [search, setSearch] = useLocalState(context, statePrefix + '.test_search', '');
  const filtered = entries.slice().reverse().filter((entry) => {
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    return String(entry.designation || '').toLowerCase().indexOf(needle) >= 0
      || String(entry.name || '').toLowerCase().indexOf(needle) >= 0
      || String(entry.tester || '').toLowerCase().indexOf(needle) >= 0
      || String(entry.test_type || '').toLowerCase().indexOf(needle) >= 0;
  });
  return (
    <ResearchPanel
      title="Test Log"
      subtitle={entries.length + ' logged procedure(s) this round'}
      actions={<SearchInput value={search} onChange={setSearch} placeholder="Filter test log..." width="180px" />}>
      {filtered.length === 0 ? (
        <EmptyState
          compact
          icon={entries.length ? 'search' : 'flask'}
          title={entries.length ? 'No matching test records' : 'No tests recorded this round'}
          description={entries.length ? 'Adjust the filter to see other test records.' : 'Completed procedures and logged tests will appear here.'} />
      ) : (
        <ScrollBox className="ru-scrollbox--log">
          {filtered.map((entry, index) => (
            <div
              key={index}
              style={{
                padding: '5px 6px',
                marginBottom: '4px',
                border: '1px solid ' + C.border,
                background: C.inset,
                fontSize: '10px',
              }}>
              <div className="ru-trow">
                <div className="ru-row ru-row--tight">
                  <span style={{ color: C.amber, fontWeight: 'bold' }}>SCP-{entry.designation}</span>
                  <StatusChip label={entry.test_type || 'test'} tone="info" />
                  <span style={{ color: C.dim }}>{entry.tester || 'Unknown'}</span>
                </div>
                <div style={{ width: '58px', color: C.faint, fontSize: '9px', textAlign: 'right', whiteSpace: 'nowrap' }}>
                  {entry.time}
                </div>
              </div>
              <div style={{ color: C.text, marginTop: '3px', lineHeight: '1.35' }}>
                {entry.result}
              </div>
            </div>
          ))}
        </ScrollBox>
      )}
    </ResearchPanel>
  );
};
