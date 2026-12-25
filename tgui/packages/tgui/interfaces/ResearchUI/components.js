import { Component, createRef } from 'inferno';
import { addScrollableNode, removeScrollableNode } from '../../events';
import { Button, Icon, Input, NoticeBox, ProgressBar } from '../../components';
import { C, clamp, toneBg, toneBarColor, toneColor } from './theme';

export class ScrollBox extends Component {
  constructor(props) {
    super(props);
    this.scrollRef = createRef();
  }

  componentDidMount() {
    if (this.scrollRef.current) {
      addScrollableNode(this.scrollRef.current);
    }
  }

  componentWillUnmount() {
    if (this.scrollRef.current) {
      removeScrollableNode(this.scrollRef.current);
    }
  }

  render() {
    const { className, style, children } = this.props;
    const classes = className ? 'ru-scrollbox ' + className : 'ru-scrollbox';
    return (
      <div
        ref={this.scrollRef}
        tabIndex={0}
        className={classes}
        style={style}>
        {children}
      </div>
    );
  }
}

export const ResearchOffline = () => (
  <NoticeBox danger>
    RESEARCH SYSTEMS OFFLINE
  </NoticeBox>
);

export const ResearchPanel = (props) => {
  const { title, subtitle, actions, children, style, bodyStyle, noPadding } = props;
  return (
    <div
      style={{
        background: C.panel,
        border: '1px solid ' + C.border,
        marginBottom: '10px',
        ...style,
      }}>
      {(title || actions) && (
        <div
          style={{
            padding: '6px 9px',
            boxSizing: 'border-box',
            borderBottom: '1px solid ' + C.border,
            background: 'rgba(255,255,255,0.015)',
          }}>
          <div style={{ display: 'table', width: '100%' }}>
            <div style={{ display: 'table-cell', verticalAlign: 'middle' }}>
              {title && (
                <div
                  style={{
                    color: C.amber,
                    letterSpacing: '0.1em',
                    fontWeight: 'bold',
                    textTransform: 'uppercase',
                    fontSize: '11px',
                  }}>
                  {title}
                </div>
              )}
              {subtitle && (
                <div style={{ color: C.dim, fontSize: '10px', marginTop: '2px' }}>
                  {subtitle}
                </div>
              )}
            </div>
            {actions && (
              <div style={{ display: 'table-cell', verticalAlign: 'middle', textAlign: 'right', whiteSpace: 'nowrap' }}>
                {actions}
              </div>
            )}
          </div>
        </div>
      )}
      <div style={{ padding: noPadding ? 0 : '8px 9px', ...bodyStyle }}>
        {children}
      </div>
    </div>
  );
};

export const PageHeader = (props) => {
  const { title, subtitle, actions } = props;
  return (
    <div style={{ marginBottom: '10px' }}>
      <div style={{ display: 'table', width: '100%' }}>
        <div style={{ display: 'table-cell', verticalAlign: 'top' }}>
          <div style={{ color: C.textStrong, fontWeight: 'bold', fontSize: '15px', letterSpacing: '0.08em' }}>
            {title}
          </div>
          {subtitle && (
            <div style={{ color: C.dim, fontSize: '10px', marginTop: '2px' }}>
              {subtitle}
            </div>
          )}
        </div>
        {actions && (
          <div style={{ display: 'table-cell', verticalAlign: 'middle', textAlign: 'right', whiteSpace: 'nowrap' }}>
            {actions}
          </div>
        )}
      </div>
    </div>
  );
};

export const SplitLayout = (props) => {
  const { main, side, mainWidth = '66%', sideWidth = '32%' } = props;
  return (
    <div>
      <div
        style={{
          display: 'inline-block',
          verticalAlign: 'top',
          width: mainWidth,
          boxSizing: 'border-box',
          paddingRight: '8px',
        }}>
        {main}
      </div>
      <div
        style={{
          display: 'inline-block',
          verticalAlign: 'top',
          width: sideWidth,
          boxSizing: 'border-box',
        }}>
        {side}
      </div>
    </div>
  );
};

export const StatusChip = (props) => {
  const { label, tone = 'neutral', icon, size = 'small', style } = props;
  const color = toneColor(tone);
  return (
    <span
      style={{
        display: 'inline-block',
        verticalAlign: 'middle',
        padding: size === 'tiny' ? '1px 5px' : '2px 7px',
        border: '1px solid ' + color,
        background: toneBg(tone),
        color: color,
        fontSize: size === 'tiny' ? '8px' : '9px',
        fontWeight: 'bold',
        letterSpacing: '0.06em',
        textTransform: 'uppercase',
        lineHeight: '1.4',
        whiteSpace: 'nowrap',
        ...style,
      }}>
      {icon && <Icon name={icon} size={0.7} style={{ marginRight: '3px' }} />}
      {label}
    </span>
  );
};

export const MetricCard = (props) => {
  const { label, value, sublabel, tone = 'info', icon } = props;
  const color = toneColor(tone);
  return (
    <div
      style={{
        display: 'inline-block',
        verticalAlign: 'top',
        width: '116px',
        boxSizing: 'border-box',
        marginRight: '6px',
        marginBottom: '6px',
        background: C.panelAlt,
        border: '1px solid ' + C.border,
        padding: '7px 9px',
      }}>
      <div
        style={{
          color: C.faint,
          fontSize: '8px',
          letterSpacing: '0.1em',
          textTransform: 'uppercase',
          fontWeight: 'bold',
          whiteSpace: 'nowrap',
        }}>
        {icon && <Icon name={icon} size={0.7} style={{ color: color, marginRight: '3px' }} />}
        {label}
      </div>
      <div style={{ color: color, fontSize: '15px', fontWeight: 'bold', marginTop: '2px' }}>
        {value}
      </div>
      {sublabel && (
        <div style={{ color: C.dim, fontSize: '9px', marginTop: '1px' }}>
          {sublabel}
        </div>
      )}
    </div>
  );
};

export const ProgressMeter = (props) => {
  const { value = 0, max = 1, label, tone = 'warn', showPercent, style } = props;
  const safeMax = Math.max(1, Number(max) || 1);
  const safeValue = clamp(Number(value) || 0, 0, safeMax);
  const pct = Math.round((safeValue / safeMax) * 100);
  return (
    <div style={{ width: '100%', ...style }}>
      <ProgressBar
        value={safeValue}
        minValue={0}
        maxValue={safeMax}
        color={toneBarColor(tone)}>
        {label !== undefined && label !== null
          ? label
          : (showPercent ? pct + '%' : undefined)}
      </ProgressBar>
    </div>
  );
};

export const Badge = (props) => {
  const { count, tone = 'neutral', title } = props;
  if (!count) {
    return null;
  }
  const color = toneColor(tone);
  return (
    <span
      title={title}
      style={{
        display: 'inline-block',
        verticalAlign: 'middle',
        minWidth: '16px',
        height: '16px',
        padding: '0 4px',
        boxSizing: 'border-box',
        border: '1px solid ' + color,
        background: toneBg(tone),
        color: color,
        fontSize: '9px',
        fontWeight: 'bold',
        lineHeight: '14px',
        textAlign: 'center',
      }}>
      {count}
    </span>
  );
};

export const RequirementChip = (props) => {
  const { label, met = false, icon } = props;
  const tone = met ? 'good' : 'bad';
  const color = toneColor(tone);
  return (
    <span
      style={{
        display: 'inline-block',
        verticalAlign: 'middle',
        padding: '1px 5px',
        marginRight: '3px',
        marginBottom: '3px',
        border: '1px solid ' + color,
        background: toneBg(tone),
        color: color,
        fontSize: '9px',
      }}>
      <Icon name={icon || (met ? 'check' : 'times')} size={0.65} style={{ marginRight: '2px' }} />
      {label}
    </span>
  );
};

export const EmptyState = (props) => {
  const { icon = 'info-circle', title, description, action, compact } = props;
  return (
    <div
      style={{
        textAlign: 'center',
        padding: compact ? '10px 8px' : '22px 14px',
        color: C.dim,
      }}>
      <div style={{ marginBottom: '6px' }}>
        <Icon name={icon} size={compact ? 1.2 : 1.8} style={{ color: C.faint }} />
      </div>
      <div style={{ color: C.text, fontSize: compact ? '10px' : '12px', fontWeight: 'bold', letterSpacing: '0.05em' }}>
        {title || 'Nothing here'}
      </div>
      {description && (
        <div style={{ color: C.dim, fontSize: '10px', marginTop: '4px' }}>
          {description}
        </div>
      )}
      {action && <div style={{ marginTop: '8px' }}>{action}</div>}
    </div>
  );
};

export const Toolbar = (props) => {
  const { children, style } = props;
  return (
    <div className="ru-row" style={{ marginBottom: '8px', ...style }}>
      {children}
    </div>
  );
};

export const SearchInput = (props) => {
  const { value, onChange, placeholder, width = '200px' } = props;
  return (
    <div
      style={{
        display: 'inline-block',
        verticalAlign: 'middle',
        width: width,
        maxWidth: '100%',
      }}>
      <div style={{ display: 'table', width: '100%' }}>
        <div style={{ display: 'table-cell', width: '18px', verticalAlign: 'middle', textAlign: 'center' }}>
          <Icon name="search" size={0.8} style={{ color: C.faint }} />
        </div>
        <div style={{ display: 'table-cell', verticalAlign: 'middle' }}>
          <Input
            fluid
            value={value}
            placeholder={placeholder || 'Search...'}
            onInput={(e, v) => onChange(v)} />
        </div>
      </div>
    </div>
  );
};

export const FilterChips = (props) => {
  const { options = [], value, onChange, style } = props;
  return (
    <div className="ru-row ru-row--tight" style={{ ...style }}>
      {options.map((option) => {
        const item = typeof option === 'string' ? { id: option, label: option } : option;
        const selected = value === item.id;
        return (
          <Button
            key={item.id}
            selected={selected}
            content={item.count !== undefined ? item.label + ' (' + item.count + ')' : item.label}
            onClick={() => onChange(item.id)} />
        );
      })}
    </div>
  );
};

export const ActionButton = (props) => {
  const {
    content,
    icon,
    color,
    disabled,
    disabledReason,
    onClick,
    title,
    mr,
    ml,
    mt,
    mb,
    fluid,
    selected,
  } = props;
  const wrapperStyle = {
    display: fluid ? 'block' : 'inline-block',
    width: fluid ? '100%' : undefined,
    verticalAlign: 'middle',
    marginRight: mr,
    marginLeft: ml,
    marginTop: mt,
    marginBottom: mb,
  };
  if (disabled && disabledReason) {
    return (
      <span title={disabledReason} style={wrapperStyle}>
        <Button
          icon={icon}
          color={color}
          content={content}
          disabled
          fluid={fluid}
          selected={selected}
          onClick={onClick} />
      </span>
    );
  }
  return (
    <span title={title || disabledReason} style={wrapperStyle}>
      <Button
        icon={icon}
        color={color}
        content={content}
        disabled={disabled}
        fluid={fluid}
        selected={selected}
        onClick={onClick} />
    </span>
  );
};

export const DataRow = (props) => {
  const { label, children, style } = props;
  return (
    <div
      style={{
        padding: '3px 0',
        borderBottom: '1px solid rgba(255,255,255,0.04)',
        ...style,
      }}>
      <div style={{ display: 'table', width: '100%' }}>
        <div
          style={{
            display: 'table-cell',
            width: '112px',
            verticalAlign: 'top',
            color: C.faint,
            fontSize: '8px',
            letterSpacing: '0.08em',
            textTransform: 'uppercase',
            fontWeight: 'bold',
            paddingRight: '8px',
          }}>
          {label}
        </div>
        <div style={{ display: 'table-cell', verticalAlign: 'top', color: C.text, fontSize: '11px' }}>
          {children}
        </div>
      </div>
    </div>
  );
};

export const SectionNote = (props) => {
  const { children, style } = props;
  return (
    <div style={{ color: C.dim, fontSize: '10px', lineHeight: '1.45', marginBottom: '6px', ...style }}>
      {children}
    </div>
  );
};

export const SectionSubHeader = (props) => {
  const { children, color = C.amber, style } = props;
  return (
    <div
      style={{
        color: color,
        fontSize: '9px',
        fontWeight: 'bold',
        letterSpacing: '0.1em',
        textTransform: 'uppercase',
        marginBottom: '4px',
        marginTop: '2px',
        ...style,
      }}>
      {children}
    </div>
  );
};
