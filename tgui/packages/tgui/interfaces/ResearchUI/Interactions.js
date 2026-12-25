import { useBackend, useLocalState } from '../../backend';
import {
  EmptyState,
  FilterChips,
  ResearchPanel,
  ScrollBox,
  SearchInput,
  StatusChip,
} from './components';
import { C } from './theme';

export const InteractionsPanel = (props, context) => {
  const { data } = useBackend(context);
  const statePrefix = props.statePrefix || 'lab';
  const interactions = Array.isArray(data.interactions) ? data.interactions : [];
  const discoveredCount = data.discovered_count || 0;
  const totalCount = data.total_count || 0;
  const unknownCount = Math.max(0, totalCount - discoveredCount);
  const [search, setSearch] = useLocalState(context, statePrefix + '.interactions_search', '');
  const [filter, setFilter] = useLocalState(context, statePrefix + '.interactions_filter', 'all');

  const filtered = interactions.filter((I) => {
    if (filter === 'discovered' && !I.discovered) {
      return false;
    }
    if (filter === 'unknown' && I.discovered) {
      return false;
    }
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    if (String(I.id || '').toLowerCase().indexOf(needle) >= 0) {
      return true;
    }
    if (!I.discovered) {
      return false;
    }
    const haystack = [I.name, I.description, I.scp1, I.scp2, I.discovered_by]
      .map((v) => String(v || ''))
      .join(' ')
      .toLowerCase();
    return haystack.indexOf(needle) >= 0;
  });

  return (
    <ResearchPanel
      title="Cross-Anomaly Interaction Registry"
      subtitle={discoveredCount + ' discovered / ' + totalCount + ' total'}>
      <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.45', marginBottom: '7px' }}>
        Raise research on both anomalies to the required tiers, then scan them or run a Cross-Anomaly Trial to discover undocumented pairings.
      </div>
      <div className="ru-row" style={{ marginBottom: '7px' }}>
        <SearchInput
          value={search}
          onChange={setSearch}
          placeholder="Search interactions..."
          width="220px" />
        <FilterChips
          options={[
            { id: 'all', label: 'All', count: interactions.length },
            { id: 'discovered', label: 'Discovered', count: discoveredCount },
            { id: 'unknown', label: 'Unknown', count: unknownCount },
          ]}
          value={filter}
          onChange={setFilter} />
      </div>
      {interactions.length === 0 ? (
        <EmptyState
          icon="exchange-alt"
          title="No interactions registered"
          description="Cross-anomaly interactions will appear here once the subsystem is initialized." />
      ) : filtered.length === 0 ? (
        <EmptyState compact icon="search" title="No matching interactions" description="Adjust the search or filter to see other records." />
      ) : (
        <ScrollBox className="ru-scrollbox--interactions">
          {filtered.map((I) => (
            <div
              key={I.id}
              style={{
                border: '1px solid ' + C.border,
                borderLeft: '3px solid ' + (I.discovered ? C.green : C.red),
                background: I.discovered ? C.inset : 'rgba(224,80,80,0.035)',
                padding: '6px 7px',
                marginBottom: '5px',
              }}>
              <div className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
                <StatusChip
                  label={I.discovered ? 'DISCOVERED' : 'UNKNOWN'}
                  tone={I.discovered ? 'good' : 'bad'}
                  icon={I.discovered ? 'check' : 'question'} />
                <span style={{ color: I.discovered ? C.textStrong : C.dim, fontWeight: 'bold', fontSize: '11px' }}>
                  {I.name}
                </span>
                {I.discovered ? (
                  <span>
                    <StatusChip label={'SCP-' + I.scp1} tone="neutral" />
                    <span style={{ color: C.faint, fontSize: '9px', margin: '0 3px' }}>x</span>
                    <StatusChip label={'SCP-' + I.scp2} tone="neutral" />
                  </span>
                ) : null}
                <StatusChip label={'Tier ' + I.tier} tone={I.tier >= 4 ? 'bad' : I.tier === 3 ? 'warn' : 'neutral'} />
              </div>
              {I.discovered ? (
                <>
                  <div style={{ color: C.text, fontSize: '10px', lineHeight: '1.4' }}>{I.description}</div>
                  <div className="ru-row ru-row--loose" style={{ color: C.dim, fontSize: '9px', marginTop: '4px' }}>
                    <span>Triggers: {I.trigger_count}</span>
                    <span>Required research: L{I.req1}/L{I.req2}</span>
                    {I.discovered_by ? <span>Found by: {I.discovered_by}</span> : null}
                  </div>
                </>
              ) : (
                <div style={{ color: C.dim, fontSize: '9px', lineHeight: '1.4' }}>
                  Undocumented interaction. Raise research on both anomalies to discover.
                  <span style={{ color: C.faint }}> Required: L{I.req1}/L{I.req2}</span>
                </div>
              )}
            </div>
          ))}
        </ScrollBox>
      )}
    </ResearchPanel>
  );
};
