import { Icon, Section, Stack } from '../../components';
import { Badge, StatusChip } from './components';
import { C } from './theme';

export const NavRail = (props) => {
  const { groups, active, onSelect, footer } = props;
  return (
    <div>
      <div style={{ padding: '8px 9px 6px', borderBottom: '1px solid ' + C.border }}>
        <div
          style={{
            color: C.amber,
            fontWeight: 'bold',
            fontSize: '10px',
            letterSpacing: '0.14em',
            textTransform: 'uppercase',
          }}>
          Research Network
        </div>
        <div style={{ color: C.faint, fontSize: '8px', letterSpacing: '0.08em', marginTop: '2px' }}>
          SCP FOUNDATION SITE TERMINAL
        </div>
      </div>
      <div style={{ padding: '6px 6px' }}>
        {groups.map((group) => (
          <div key={group.label} style={{ marginBottom: '8px' }}>
            <div
              style={{
                color: C.faint,
                fontSize: '8px',
                letterSpacing: '0.12em',
                fontWeight: 'bold',
                padding: '2px 4px 3px',
                textTransform: 'uppercase',
              }}>
              {group.label}
            </div>
            {group.items.map((item) => {
              const selected = active === item.id;
              return (
                <div
                  key={item.id}
                  title={item.description}
                  onClick={() => onSelect(item.id)}
                  style={{
                    position: 'relative',
                    padding: '5px 24px 5px 6px',
                    marginBottom: '2px',
                    cursor: 'pointer',
                    borderLeft: '2px solid ' + (selected ? C.amber : 'transparent'),
                    background: selected ? 'rgba(212,160,23,0.12)' : 'transparent',
                    color: selected ? C.textStrong : C.dim,
                    fontSize: '11px',
                    lineHeight: '16px',
                    userSelect: 'none',
                  }}>
                  <span
                    style={{
                      display: 'inline-block',
                      width: '17px',
                      color: selected ? C.amber : C.faint,
                      verticalAlign: 'middle',
                    }}>
                    {item.icon ? <Icon name={item.icon} size={0.8} /> : null}
                  </span>
                  <span style={{ display: 'inline-block', verticalAlign: 'middle' }}>
                    {item.label}
                  </span>
                  {item.badge ? (
                    <span style={{ position: 'absolute', right: '5px', top: '5px' }}>
                      <Badge count={item.badge.count} tone={item.badge.tone} title={item.badge.title} />
                    </span>
                  ) : null}
                </div>
              );
            })}
          </div>
        ))}
      </div>
      <div
        style={{
          borderTop: '1px solid ' + C.border,
          padding: '7px 8px',
          fontSize: '9px',
          color: C.dim,
          background: C.inset,
        }}>
        {footer}
      </div>
    </div>
  );
};

export const ContextBar = (props) => {
  const { title, subtitle, director, progression, right } = props;
  const d = director || {};
  const buffs = d.active_buffs || [];
  const safetyTone = (d.safety_rating || 0) > 75 ? 'good' : (d.safety_rating || 0) > 50 ? 'warn' : 'bad';
  return (
    <div
      style={{
        padding: '6px 10px',
        borderBottom: '1px solid ' + C.border,
        background: C.panel,
        overflow: 'hidden',
      }}>
      <div style={{ display: 'table', width: '100%' }}>
        <div style={{ display: 'table-cell', verticalAlign: 'middle' }}>
          <div
            style={{
              color: C.textStrong,
              fontWeight: 'bold',
              fontSize: '13px',
              letterSpacing: '0.08em',
              textTransform: 'uppercase',
              whiteSpace: 'nowrap',
            }}>
            {title}
          </div>
          {subtitle ? (
            <div style={{ color: C.dim, fontSize: '9px', letterSpacing: '0.05em', marginTop: '1px', whiteSpace: 'nowrap' }}>
              {subtitle}
            </div>
          ) : null}
        </div>
        <div style={{ display: 'table-cell', verticalAlign: 'middle', textAlign: 'right', whiteSpace: 'nowrap' }}>
          <span className="ru-row ru-row--tight" style={{ display: 'inline-block' }}>
            {director ? (
              <>
                <StatusChip label={'POOL ' + (d.pool || 0)} tone="warn" icon="coins" />
                <StatusChip label={'SAFETY ' + (d.safety_rating || 0) + '%'} tone={safetyTone} icon="shield-alt" />
                <StatusChip label={'MULT +' + (d.research_multiplier || 0) + '%'} tone="info" />
                {buffs.length > 0 ? (
                  <span title={buffs.map((b) => b.display || b.name).join('\n')}>
                    <StatusChip label={'BUFFS ' + buffs.length} tone="good" icon="bolt" />
                  </span>
                ) : null}
              </>
            ) : null}
            {progression ? (
              <StatusChip
                label={(progression.rank || 'Research Assistant').toUpperCase() + ' L' + (progression.level || 1)}
                tone="neutral"
                icon="user-circle" />
            ) : null}
            {right}
          </span>
        </div>
      </div>
    </div>
  );
};

export const ResearchShell = (props) => {
  const {
    groups,
    active,
    onSelect,
    title,
    subtitle,
    director,
    progression,
    footer,
    contextRight,
    children,
  } = props;
  return (
    <div
      style={{
        height: '100%',
        width: '100%',
        overflow: 'hidden',
        boxSizing: 'border-box',
        background: C.bg,
        color: C.text,
        fontFamily: C.mono,
        fontSize: '11px',
      }}>
      <Stack fill className="ru-shell-stack">
        <Stack.Item style={{ width: '178px', flex: '0 0 178px' }}>
          <Section fill fitted scrollable className="ru-sidebar" tabIndex={0}>
            <NavRail
              groups={groups}
              active={active}
              onSelect={onSelect}
              footer={footer} />
          </Section>
        </Stack.Item>
        <Stack.Item grow style={{ minWidth: 0 }}>
          <Stack fill vertical className="ru-main-col">
            <Stack.Item>
              <ContextBar
                title={title}
                subtitle={subtitle}
                director={director}
                progression={progression}
                right={contextRight} />
            </Stack.Item>
            <Stack.Item grow>
              <Section fill scrollable fitted className="ru-main-scroll" tabIndex={0}>
                <div className="ru-content-pad">
                  {children}
                </div>
              </Section>
            </Stack.Item>
          </Stack>
        </Stack.Item>
      </Stack>
    </div>
  );
};
