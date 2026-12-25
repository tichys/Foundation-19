import { useBackend, useLocalState } from '../../backend';
import { Button } from '../../components';
import {
  ActionButton,
  EmptyState,
  FilterChips,
  PageHeader,
  ProgressMeter,
  RequirementChip,
  ResearchPanel,
  SearchInput,
  SectionNote,
  SectionSubHeader,
  SplitLayout,
  StatusChip,
} from './components';
import { C, categoryColor, clamp } from './theme';

const WEB_CARD_W = 118;
const WEB_CARD_H = 54;
const MIN_ZOOM = 0.4;
const MAX_ZOOM = 2.0;
const DEFAULT_ZOOM = 0.75;

const CATEGORIES = ['All', 'Containment', 'Medical', 'Engineering', 'Cognitive', 'Analytical', 'Insight'];

const nodeFill = (node) => {
  switch (node.state) {
    case 'unlocked':
      return 'rgba(20,80,20,0.85)';
    case 'available':
      return 'rgba(90,70,10,0.85)';
    case 'hidden_insight':
      return 'rgba(40,40,55,0.9)';
    default:
      return 'rgba(30,30,34,0.85)';
  }
};

const nodeStroke = (node) => {
  switch (node.state) {
    case 'unlocked':
      return '#4db84d';
    case 'available':
      return '#d4a017';
    case 'hidden_insight':
      return '#666680';
    default:
      return '#3a3a42';
  }
};

const nodeStateLabel = (node) => {
  switch (node.state) {
    case 'unlocked':
      return 'UNLOCKED';
    case 'available':
      return 'AVAILABLE';
    case 'hidden_insight':
      return 'UNDISCOVERED';
    default:
      return 'BLOCKED';
  }
};

const nodeTypeLabel = (node) => {
  if (node.node_type === 'insight') {
    return 'Insight node';
  }
  if (node.node_type === 'countermeasure') {
    return 'Countermeasure node';
  }
  return 'Capability node';
};

export const ResearchWebPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const director = data.director || {};
  const statePrefix = props.statePrefix || 'lab';
  const canManage = !!props.canManage;
  const nodes = director.tech_nodes;
  const [subtab, setSubtab] = useLocalState(context, statePrefix + '.web_subtab', 'web');
  const [selectedId, setSelectedId] = useLocalState(context, statePrefix + '.web_selected', '');

  if (!nodes) {
    return (
      <ResearchPanel title="Research Web">
        <EmptyState
          icon="sitemap"
          title="Research systems offline"
          description="The site research director is not available this round." />
      </ResearchPanel>
    );
  }

  const pool = director.pool || 0;
  const unlockedCount = nodes.filter((node) => node.unlocked).length;
  const discoverable = nodes.filter((node) => node.node_type === 'insight'
    && node.insight_discovered
    && !node.unlocked).length;

  const sections = [
    { id: 'web', label: 'Research Web', icon: 'sitemap' },
    { id: 'discoveries', label: 'Discovery Tracker', icon: 'lightbulb', badge: discoverable },
    { id: 'catalog', label: 'Catalog & Deconstruction', icon: 'box-open' },
  ];

  return (
    <div>
      <PageHeader
        title="Research Web"
        subtitle={unlockedCount + ' of ' + nodes.length + ' nodes researched - ' + pool + ' site points available'}
        actions={
          <span className="ru-row ru-row--tight" style={{ display: 'inline-block' }}>
            <StatusChip label={'POOL ' + pool} tone="warn" icon="coins" />
            <StatusChip label={unlockedCount + ' / ' + nodes.length + ' UNLOCKED'} tone="info" icon="sitemap" />
            {discoverable > 0 && (
              <StatusChip label={discoverable + ' READY'} tone="warn" icon="lightbulb" />
            )}
          </span>
        } />
      <div className="ru-row ru-row--tight" style={{ marginBottom: '8px' }}>
        {sections.map((section) => (
          <Button
            key={section.id}
            icon={section.icon}
            content={section.badge ? section.label + ' (' + section.badge + ')' : section.label}
            selected={subtab === section.id}
            onClick={() => setSubtab(section.id)} />
        ))}
      </div>
      {subtab === 'web' && (
        <WebGraph
          nodes={nodes}
          pool={pool}
          canManage={canManage}
          statePrefix={statePrefix}
          selectedId={selectedId}
          setSelectedId={setSelectedId} />
      )}
      {subtab === 'discoveries' && (
        <DiscoveryTrackerPanel
          nodes={nodes}
          pool={pool}
          canManage={canManage}
          onInspect={(id) => {
            setSelectedId(id);
            setSubtab('web');
          }}
          onUnlock={(id) => act('PRG_unlock_node', { node_id: id })} />
      )}
      {subtab === 'catalog' && (
        <CatalogPanel
          catalog={director.catalog || []}
          pool={pool}
          canManage={canManage}
          onFabricate={(type) => act('PRG_fabricate_catalog', { type })}
          onDeconstruct={() => act('PRG_deconstruct_item')} />
      )}
    </div>
  );
};

const WebGraph = (props, context) => {
  const { act } = useBackend(context);
  const {
    nodes,
    pool,
    canManage,
    statePrefix,
    selectedId,
    setSelectedId,
  } = props;
  const [search, setSearch] = useLocalState(context, statePrefix + '.web_search', '');
  const [categoryFilter, setCategoryFilter] = useLocalState(context, statePrefix + '.web_category', 'All');
  const [zoom, setZoom] = useLocalState(context, statePrefix + '.web_zoom', DEFAULT_ZOOM);
  const [pan, setPan] = useLocalState(context, statePrefix + '.web_pan', { x: 0, y: 0 });
  const [drag, setDrag] = useLocalState(context, statePrefix + '.web_drag', null);
  const [suppressClick, setSuppressClick] = useLocalState(context, statePrefix + '.web_suppress', false);

  let maxX = 400;
  let maxY = 300;
  nodes.forEach((node) => {
    if (node.x + WEB_CARD_W + 20 > maxX) {
      maxX = node.x + WEB_CARD_W + 20;
    }
    if (node.y + WEB_CARD_H + 20 > maxY) {
      maxY = node.y + WEB_CARD_H + 20;
    }
  });

  const nodeById = {};
  nodes.forEach((node) => {
    nodeById[node.id] = node;
  });

  const selected = nodes.find((node) => node.id === selectedId);

  const matches = (node) => {
    if (categoryFilter !== 'All' && node.category !== categoryFilter && node.state !== 'hidden_insight') {
      return false;
    }
    if (!search) {
      return true;
    }
    const needle = search.toLowerCase();
    const haystack = [node.name, node.description, node.id, node.category, node.node_type]
      .map((value) => String(value || ''))
      .join(' ')
      .toLowerCase();
    return haystack.indexOf(needle) >= 0;
  };

  const highlightIds = {};
  if (selected && selected.state !== 'unlocked') {
    highlightIds[selected.id] = true;
    (selected.missing_prereq_ids || []).forEach((id) => {
      highlightIds[id] = true;
    });
  }

  const handleWheel = (e) => {
    e.preventDefault();
    const factor = e.deltaY < 0 ? 1.15 : 0.87;
    const next = clamp(zoom * factor, MIN_ZOOM, MAX_ZOOM);
    if (next === zoom) {
      return;
    }
    const rect = e.currentTarget.getBoundingClientRect();
    const cx = e.clientX - rect.left;
    const cy = e.clientY - rect.top;
    setPan({
      x: cx - (cx - pan.x) * (next / zoom),
      y: cy - (cy - pan.y) * (next / zoom),
    });
    setZoom(next);
  };

  const handleMouseDown = (e) => {
    if (e.button !== 0) {
      return;
    }
    setSuppressClick(false);
    setDrag({ sx: e.clientX, sy: e.clientY, ox: pan.x, oy: pan.y, moved: false });
    e.preventDefault();
  };

  const handleMouseMove = (e) => {
    if (!drag) {
      return;
    }
    const dx = e.clientX - drag.sx;
    const dy = e.clientY - drag.sy;
    const moved = drag.moved || Math.abs(dx) > 3 || Math.abs(dy) > 3;
    if (moved && !drag.moved) {
      setDrag({ ...drag, moved: true });
    }
    if (moved) {
      setPan({ x: drag.ox + dx, y: drag.oy + dy });
    }
  };

  const handleMouseUp = () => {
    if (!drag) {
      return;
    }
    if (drag.moved) {
      setSuppressClick(true);
    }
    setDrag(null);
  };

  const handleNodeClick = (id) => {
    if (suppressClick) {
      setSuppressClick(false);
      return;
    }
    setSelectedId(selectedId === id ? '' : id);
  };

  const resetView = () => {
    setZoom(DEFAULT_ZOOM);
    setPan({ x: 0, y: 0 });
  };

  const stepZoom = (factor) => {
    setZoom(clamp(zoom * factor, MIN_ZOOM, MAX_ZOOM));
  };

  return (
    <div>
      <ResearchPanel
        title="Technology Web"
        subtitle="Unlocked nodes grant site-wide bonuses, catalog unlocks and countermeasure programs."
        actions={
          <span className="ru-row ru-row--tight" style={{ display: 'inline-block' }}>
            <Button size="small" icon="search-minus" onClick={() => stepZoom(0.87)} />
            <span style={{ color: C.dim, fontSize: '9px', verticalAlign: 'middle' }}>
              {Math.round(zoom * 100)}%
            </span>
            <Button size="small" icon="search-plus" onClick={() => stepZoom(1.15)} />
            <Button size="small" icon="undo" content="Reset view" onClick={resetView} />
          </span>
        }>
        <div className="ru-row" style={{ marginBottom: '7px' }}>
          <SearchInput
            value={search}
            onChange={setSearch}
            placeholder="Search nodes..."
            width="190px" />
          <FilterChips
            options={CATEGORIES}
            value={categoryFilter}
            onChange={setCategoryFilter} />
        </div>
        <SplitLayout
          mainWidth="66%"
          sideWidth="32%"
          main={
            <div>
              <div
                onWheel={handleWheel}
                onMouseDown={handleMouseDown}
                onMouseMove={handleMouseMove}
                onMouseUp={handleMouseUp}
                onMouseLeave={handleMouseUp}
                style={{
                  position: 'relative',
                  width: '100%',
                  height: '440px',
                  border: '1px solid ' + C.border,
                  background: C.bg,
                  overflow: 'hidden',
                  cursor: drag ? 'grabbing' : 'grab',
                  userSelect: 'none',
                }}>
                <div
                  style={{
                    position: 'absolute',
                    left: 0,
                    top: 0,
                    width: maxX + 'px',
                    height: maxY + 'px',
                    transform: 'translate(' + pan.x + 'px, ' + pan.y + 'px) scale(' + zoom + ')',
                    transformOrigin: '0 0',
                  }}>
                  <svg width={maxX} height={maxY} style={{ display: 'block' }}>
                    {nodes.map((node) =>
                      (node.prerequisite_branches || []).map((branch, bi) =>
                        branch.map((pid, pi) => {
                          const prereq = nodeById[pid];
                          if (!prereq || !matches(node) || !matches(prereq)) {
                            return null;
                          }
                          const x1 = prereq.x + WEB_CARD_W;
                          const y1 = prereq.y + WEB_CARD_H / 2;
                          const x2 = node.x;
                          const y2 = node.y + WEB_CARD_H / 2;
                          const active = prereq.unlocked && node.unlocked;
                          const highlighted = !!selected && (
                            node.id === selected.id
                            || (highlightIds[node.id] && (highlightIds[prereq.id] || prereq.unlocked))
                          );
                          const stroke = active ? '#4db84d' : (highlighted ? '#d4a017' : '#333340');
                          const mx = (x1 + x2) / 2;
                          return (
                            <path
                              key={'edge-' + node.id + '-' + bi + '-' + pi}
                              d={'M ' + x1 + ' ' + y1 + ' C ' + mx + ' ' + y1 + ', ' + mx + ' ' + y2 + ', ' + x2 + ' ' + y2}
                              stroke={stroke}
                              strokeWidth={highlighted ? 2 : 1}
                              fill="none"
                              opacity={highlighted ? 0.95 : 0.5} />
                          );
                        })
                      )
                    )}
                    {nodes.filter(matches).map((node) => {
                      const isSelected = node.id === selectedId;
                      const highlighted = highlightIds[node.id];
                      const label = node.state === 'hidden_insight'
                        ? '??? pts'
                        : node.cost + ' pts';
                      const stateColor = node.state === 'unlocked'
                        ? '#4db84d'
                        : node.state === 'available'
                          ? '#d4a017'
                          : node.state === 'hidden_insight'
                            ? '#8888a0'
                            : '#707078';
                      return (
                        <g
                          key={node.id}
                          onClick={() => handleNodeClick(node.id)}
                          style={{ cursor: 'pointer' }}>
                          <title>{node.state === 'hidden_insight' ? 'Unresearched phenomenon' : node.name}</title>
                          <rect
                            x={node.x}
                            y={node.y}
                            width={WEB_CARD_W}
                            height={WEB_CARD_H}
                            rx={4}
                            fill={nodeFill(node)}
                            stroke={isSelected ? '#ffffff' : highlighted ? '#d4a017' : nodeStroke(node)}
                            strokeWidth={isSelected ? 2.5 : highlighted ? 2 : 1} />
                          <rect
                            x={node.x}
                            y={node.y}
                            width={4}
                            height={WEB_CARD_H}
                            fill={categoryColor(node.category)} />
                          <text
                            x={node.x + 10}
                            y={node.y + 18}
                            fill={node.state === 'hidden_insight' ? '#8888a0' : C.textStrong}
                            fontSize={node.state === 'hidden_insight' ? 9 : 10}
                            fontWeight="bold"
                            fontFamily="Consolas, monospace">
                            {node.name.length > 17 ? node.name.slice(0, 16) + '...' : node.name}
                          </text>
                          <text
                            x={node.x + 10}
                            y={node.y + 34}
                            fill={node.state === 'available' ? '#d4a017' : C.dim}
                            fontSize={9}
                            fontFamily="Consolas, monospace">
                            {label}
                          </text>
                          <text
                            x={node.x + 10}
                            y={node.y + 46}
                            fill={stateColor}
                            fontSize={8}
                            fontFamily="Consolas, monospace">
                            {nodeStateLabel(node)}
                          </text>
                        </g>
                      );
                    })}
                  </svg>
                </div>
              </div>
              <div className="ru-row ru-row--tight" style={{ marginTop: '5px' }}>
                <StatusChip label="Unlocked" tone="good" />
                <StatusChip label="Available" tone="warn" />
                <StatusChip label="Blocked" tone="neutral" />
                <StatusChip label="Undiscovered" tone="violet" />
                {selected && selected.state === 'available' && canManage && (
                  <Button
                    size="small"
                    icon="unlock"
                    color="good"
                    content={'Unlock selected (' + selected.cost + ' pts)'}
                    onClick={() => act('PRG_unlock_node', { node_id: selected.id })} />
                )}
              </div>
              <SectionNote style={{ marginTop: '5px', marginBottom: 0 }}>
                Scroll to zoom, drag to pan, click a node to inspect it. Colored left edges mark research categories.
              </SectionNote>
            </div>
          }
          side={
            <NodeInspector
              selected={selected}
              nodeById={nodeById}
              pool={pool}
              canManage={canManage}
              onUnlock={() => selected && act('PRG_unlock_node', { node_id: selected.id })} />
          } />
      </ResearchPanel>
    </div>
  );
};

const NodeInspector = (props) => {
  const { selected, nodeById, pool, canManage, onUnlock } = props;
  if (!selected) {
    return (
      <ResearchPanel title="Node Inspector">
        <EmptyState
          compact
          icon="hand-pointer"
          title="Select a node"
          description="Click a node in the web to inspect its prerequisites, cost and effects." />
      </ResearchPanel>
    );
  }

  const branches = selected.prerequisite_branches || [];
  const missingNames = selected.missing_prereqs || [];
  const shortfall = selected.points_shortfall || 0;
  let disabledReason = null;
  if (!selected.unlocked && selected.state !== 'available') {
    disabledReason = selected.state === 'hidden_insight'
      ? 'Field work is required to discover this phenomenon first.'
      : (selected.cm_block
        ? 'Requires SCP-' + selected.cm_block.scp + ' research tier.'
        : (shortfall > 0 ? 'Not enough site research points.' : 'Prerequisites are not satisfied.'));
  } else if (!canManage) {
    disabledReason = 'Requires Level 3 science clearance.';
  }

  return (
    <ResearchPanel
      title="Node Inspector"
      subtitle={selected.name}
      actions={<StatusChip label={nodeStateLabel(selected)} tone={selected.state === 'unlocked' ? 'good' : selected.state === 'available' ? 'warn' : selected.state === 'hidden_insight' ? 'violet' : 'neutral'} />}>
      <div className="ru-row ru-row--tight" style={{ marginBottom: '5px' }}>
        <StatusChip label={selected.category || 'Unknown'} tone="neutral" />
        <StatusChip label={nodeTypeLabel(selected)} tone="info" />
        {selected.decayed && !selected.unlocked ? <StatusChip label="Degraded" tone="bad" icon="exclamation-triangle" /> : null}
      </div>
      <div style={{ color: C.text, fontSize: '10px', lineHeight: '1.45', marginBottom: '6px' }}>
        {selected.description}
      </div>
      {Array.isArray(selected.effects) && selected.effects.length > 0 ? (
        <div style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px', marginBottom: '6px' }}>
          <SectionSubHeader>Effects</SectionSubHeader>
          {selected.effects.map((line, index) => (
            <div key={index} style={{ color: C.text, fontSize: '9px', lineHeight: '1.45' }}>
              - {line}
            </div>
          ))}
        </div>
      ) : null}
      {selected.node_type === 'insight' && (
        <div style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px', marginBottom: '6px' }}>
          <SectionSubHeader color={C.violet}>Discovery</SectionSubHeader>
          <div style={{ marginBottom: '4px' }}>
            <ProgressMeter
              value={selected.progress_current || 0}
              max={Math.max(selected.progress_target || 1, 1)}
              tone="violet"
              label={(selected.progress_current || 0) + ' / ' + (selected.progress_target || 1)} />
          </div>
          {selected.insight_hint && (
            <SectionNote style={{ marginBottom: 0 }}>
              <span style={{ color: C.faint }}>HOW TO DISCOVER: </span>
              {selected.insight_hint}
            </SectionNote>
          )}
        </div>
      )}
      {selected.decayed && !selected.unlocked ? (
        <div style={{ color: C.red, fontSize: '9px', marginBottom: '6px' }}>
          Degraded by site instability - re-purchase is available at reduced cost.
        </div>
      ) : null}
      {branches.length > 0 && (
        <div style={{ borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px', marginBottom: '6px' }}>
          <SectionSubHeader>Prerequisites (any path)</SectionSubHeader>
          {branches.map((branch, bi) => (
            <div key={bi} className="ru-row ru-row--tight" style={{ marginBottom: '3px' }}>
              <span style={{ color: C.faint, fontSize: '8px' }}>PATH {bi + 1}</span>
              {branch.map((pid) => {
                const prereq = nodeById[pid];
                return (
                  <RequirementChip
                    key={pid}
                    label={prereq ? prereq.name : pid}
                    met={!!(prereq && prereq.unlocked)} />
                );
              })}
            </div>
          ))}
          {missingNames.length > 0 && (
            <SectionNote style={{ marginTop: '3px', marginBottom: 0 }}>
              Missing: <span style={{ color: C.red }}>{missingNames.join(', ')}</span>
            </SectionNote>
          )}
        </div>
      )}
      {shortfall > 0 && (
        <div style={{ color: C.red, fontSize: '9px', marginBottom: '4px' }}>
          Pool shortfall: {shortfall} pts
        </div>
      )}
      {selected.cm_block && (
        <div style={{ color: C.red, fontSize: '9px', marginBottom: '4px' }}>
          Requires SCP-{selected.cm_block.scp} research tier {selected.cm_block.tier} (currently {selected.cm_block.current}).
        </div>
      )}
      <div className="ru-row ru-row--tight" style={{ marginBottom: '6px', borderTop: '1px solid rgba(255,255,255,0.05)', paddingTop: '5px' }}>
        <StatusChip label={'COST ' + selected.cost + ' PTS'} tone={pool >= selected.cost ? 'warn' : 'bad'} icon="coins" />
        <span style={{ color: C.dim, fontSize: '9px' }}>Pool: {pool}</span>
      </div>
      <ActionButton
        fluid
        icon={selected.unlocked ? 'check' : 'unlock'}
        content={selected.unlocked ? 'Unlocked' : 'Unlock Node'}
        color={selected.state === 'available' ? 'good' : undefined}
        selected={selected.state === 'available'}
        disabled={selected.unlocked || selected.state !== 'available' || !canManage}
        disabledReason={selected.unlocked ? null : disabledReason}
        onClick={onUnlock} />
      {selected.unlocked && selected.unlocked_by ? (
        <SectionNote style={{ marginTop: '5px', marginBottom: 0 }}>
          Researched by <span style={{ color: C.text }}>{selected.unlocked_by}</span>.
        </SectionNote>
      ) : null}
    </ResearchPanel>
  );
};

const DiscoveryTrackerPanel = (props) => {
  const { nodes, pool, canManage, onInspect, onUnlock } = props;
  const insights = nodes.filter((node) => node.node_type === 'insight');
  const discovered = insights.filter((node) => node.insight_discovered).length;
  return (
    <ResearchPanel
      title="Discovery Tracker"
      subtitle={discovered + ' of ' + insights.length + ' insight phenomena discovered'}
      actions={<StatusChip label={'POOL ' + pool} tone="warn" icon="coins" />}>
      <SectionNote>
        Insight nodes are not purchased directly. Perform field work - procedures, cross-anomaly trials, verification scans,
        item deconstruction and containment events - to uncover the phenomenon, then research it like any other node.
      </SectionNote>
      {insights.length === 0 ? (
        <EmptyState compact icon="lightbulb" title="No insight phenomena tracked" />
      ) : (
        <div>
          {insights.map((node) => {
            const ready = !!(node.insight_discovered && !node.unlocked);
            const discoverTone = node.unlocked ? 'good' : ready ? 'warn' : 'violet';
            const discoverLabel = node.unlocked ? 'RESEARCHED' : ready ? 'READY TO RESEARCH' : 'UNDISCOVERED';
            return (
              <div
                key={node.id}
                style={{
                  display: 'inline-block',
                  verticalAlign: 'top',
                  width: '48.5%',
                  boxSizing: 'border-box',
                  marginRight: '1.5%',
                  marginBottom: '6px',
                  border: '1px solid ' + (node.unlocked ? C.greenDim : ready ? C.amberDim : C.border),
                  background: C.inset,
                  padding: '7px 8px',
                }}>
                <div className="ru-row ru-row--tight" style={{ marginBottom: '4px' }}>
                  <span style={{ color: node.unlocked ? C.green : ready ? C.amber : C.dim, fontWeight: 'bold', fontSize: '11px' }}>
                    {node.insight_discovered ? node.name : 'UNRESEARCHED PHENOMENON'}
                  </span>
                  <StatusChip label={discoverLabel} tone={discoverTone} />
                </div>
                <div style={{ marginBottom: '4px' }}>
                  <ProgressMeter
                    value={node.progress_current || 0}
                    max={Math.max(node.progress_target || 1, 1)}
                    tone={ready ? 'warn' : 'violet'}
                    label={(node.progress_current || 0) + ' / ' + (node.progress_target || 1)} />
                </div>
                {node.insight_hint && (
                  <div style={{ color: C.dim, fontSize: '9px', lineHeight: '1.4', marginBottom: '5px' }}>
                    {node.insight_hint}
                  </div>
                )}
                <div className="ru-row ru-row--tight">
                  <Button size="small" icon="search" content="Inspect" onClick={() => onInspect(node.id)} />
                  {ready && (
                    <ActionButton
                      content={'Unlock (' + node.cost + ' pts)'}
                      icon="unlock"
                      color="good"
                      disabled={!canManage || pool < node.cost}
                      disabledReason={!canManage ? 'Requires Level 3 science clearance.' : (pool < node.cost ? 'Not enough site research points.' : null)}
                      onClick={() => onUnlock(node.id)} />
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

const CatalogPanel = (props) => {
  const { catalog, pool, canManage, onFabricate, onDeconstruct } = props;
  const typeLabel = (type) => {
    const parts = String(type || '').split('/');
    return parts[parts.length - 1] || type;
  };
  return (
    <div>
      <ResearchPanel
        title="Research Catalog"
        subtitle={catalog.length + ' item(s) unlocked for fabrication'}
        actions={<StatusChip label={canManage ? 'FABRICATION READY' : 'READ ONLY'} tone={canManage ? 'good' : 'neutral'} icon="print" />}>
        <SectionNote>
          Catalog items are unlocked by capability nodes in the Research Web. Fabricated items are placed on the console.
        </SectionNote>
        {catalog.length === 0 ? (
          <EmptyState
            icon="box-open"
            title="No catalog items unlocked"
            description="Unlock capability nodes in the Research Web to add equipment to the fabrication catalog." />
        ) : (
          <div>
            {catalog.map((item, index) => (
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
                <div style={{ display: 'table', width: '100%' }}>
                  <div style={{ display: 'table-cell', verticalAlign: 'middle', paddingRight: '5px' }}>
                    <div style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '11px' }}>{item.name}</div>
                    <div style={{ color: C.faint, fontSize: '8px', marginTop: '1px' }}>{typeLabel(item.type)}</div>
                    <div style={{ color: (item.cooldown_left || 0) > 0 ? C.amber : C.dim, fontSize: '8px', marginTop: '1px' }}>
                      {(item.cost || 0)} pts{item.cooldown_left > 0 ? ' - recharging ' + item.cooldown_left + 's' : ''}
                    </div>
                  </div>
                  <div style={{ display: 'table-cell', width: '96px', textAlign: 'right', verticalAlign: 'middle' }}>
                    <ActionButton
                      content="Fabricate"
                      icon="print"
                      color="good"
                      disabled={!canManage || (item.cooldown_left || 0) > 0 || (pool || 0) < (item.cost || 0)}
                      disabledReason={!canManage
                        ? 'Requires Level 3 science clearance.'
                        : ((item.cooldown_left || 0) > 0
                          ? 'Fabricator recharging: ' + item.cooldown_left + 's remaining.'
                          : ((pool || 0) < (item.cost || 0) ? 'Not enough site research points.' : null))}
                      onClick={() => onFabricate(item.type)} />
                  </div>
                </div>
              </div>
            ))}
          </div>
        )}
      </ResearchPanel>
      <ResearchPanel
        title="Item Deconstruction"
        subtitle="Feed anomalous items into the array for spectra and insight progress">
        <SectionNote>
          Hold an anomalous item in your active hand and feed it into the deconstruction array. Deconstruction yields
          30 research points to the linked anomaly, logs spectrometry data and counts toward Research Web insight discoveries.
        </SectionNote>
        <ActionButton
          icon="recycle"
          content="Deconstruct Held Item"
          color="good"
          disabled={!canManage}
          disabledReason={!canManage ? 'Requires Level 3 science clearance.' : null}
          onClick={onDeconstruct} />
      </ResearchPanel>
    </div>
  );
};
