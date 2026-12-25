import { Component } from 'inferno';
import { useBackend } from '../backend';
import {
  Box,
  Button,
  Dropdown,
  Flex,
  Input,
  LabeledList,
  NumberInput,
  Section,
  Tabs,
  Tooltip,
} from '../components';
import { Window } from '../layouts';

type CustomFieldData = {
  key: string;
  label: string;
  type?: string;
  value: number | string | boolean | string[];
  min?: number;
  max?: number;
  step?: number;
  max_length?: number;
  options?: any[];
};

type FoundationEventData = {
  id: string;
  name: string;
  description: string;
  lane: string;
  weight: number;
  enabled: boolean;
  one_shot: boolean;
  customizable: boolean;
  custom_fields: CustomFieldData[];
  eligible: boolean;
  active: boolean;
  remaining: number;
};

type LaneData = {
  name: string;
  label: string;
  enabled: boolean;
  automatic: boolean;
  startTime: number;
  delayLow: number;
  delayHigh: number;
  nextEvent: number;
  nextIn: number;
  cycleCount: number;
  eventList: FoundationEventData[];
};

type QueuedEventData = {
  queueID: number;
  category: string;
  name: string;
  time: number;
};

type ActiveEventData = {
  id: string;
  name: string;
  lane: string;
  remaining: number;
};

type LegacyEventData = {
  ref: string;
  name: string;
  weight: number;
  enabled: boolean;
  one_shot: boolean;
};

type LegacyContainerData = {
  severity: number;
  label: string;
  enabled: boolean;
  delayModifier: number;
  nextIn: number;
  nextEvent: string | null;
  eventList: LegacyEventData[];
};

type DirectorData = {
  enabled: boolean;
  tierForced: boolean;
  intensityTier: number;
  tierLabel: string;
  difficultyLabel: string;
  score: number;
  breachContribution: number;
  casualtyContribution: number;
  securityContribution: number;
  timeContribution: number;
  graceRemaining: number;
  nextEventIn: number;
  eventCooldown: number;
  eventOptions: string[];
  lastEventAgo: number;
};

type CrewDepartmentData = {
  name: string;
  activity: number;
  activeCount: number;
  count: number;
};

type CrewRegionData = {
  name: string;
  activity: number;
};

type CrewMetricsData = {
  playerActivity: number;
  ghostActivity: number;
  antags: number;
  departments: CrewDepartmentData[];
  regions: CrewRegionData[];
};

type Data = {
  eventsEnabled: boolean;
  announce: boolean;
  timeLock: boolean;
  minPopulation: number;
  aliveAntagonistThreshold: number;
  deadPlayersThreshold: number;
  latejoinAntagBase: number;
  latejoinAntagWant: number;
  latejoinAntagUrgent: number;
  overwhelmingSecThreshold: number;
  overwhelmingSecMultiplier: number;
  latejoinAntagChance: number;
  overwhelmingSecurity: boolean;
  morale: number;
  feedbackPacing: boolean;
  scpLowpopOverride: boolean;
  scpPopulation: number;
  scpLowpopThreshold: number;
  scpLowpopSuppressed: boolean;
  roundStart: number;
  now: number;
  counts: {
    total: number;
    alive: number;
    dead: number;
    antags: number;
    security: number;
    deadPercent: number;
    antagPercent: number;
    securityPercent: number;
  };
  storyTeller: {
    name: string;
    description: string;
  };
  crewMetrics: CrewMetricsData | null;
  director: DirectorData | null;
  eventData: LaneData[];
  queuedEvents: QueuedEventData[];
  activeEvents: ActiveEventData[];
  legacyEnabled: boolean;
  legacyContainers: LegacyContainerData[];
};

export class EventController extends Component {
  constructor() {
    super();
    this.state = {
      tab: 'major',
      legacyTab: 1,
    };
  }

  render() {
    const { act, data } = useBackend<Data>(this.context);
    const { tab, legacyTab } = this.state as any;
    const eventData = Array.isArray(data.eventData) ? data.eventData : [];
    const queuedEvents = Array.isArray(data.queuedEvents)
      ? data.queuedEvents
      : [];
    const activeEvents = Array.isArray(data.activeEvents)
      ? data.activeEvents
      : [];
    const legacyContainers = Array.isArray(data.legacyContainers)
      ? data.legacyContainers
      : [];
    const selectedLane =
      eventData.find((lane) => lane.name === tab) || eventData[0];
    const laneEvents =
      selectedLane && Array.isArray(selectedLane.eventList)
        ? selectedLane.eventList
        : [];
    const selectedLegacy =
      legacyContainers.find((item) => item.severity === legacyTab) ||
      legacyContainers[0];

    return (
      <Window width={760} height={760} resizable title="Event Controller">
        <Window.Content scrollable>
          <Section title="Storyteller Event Controller">
            <Flex align="center" wrap="wrap">
              <Flex.Item mr={1}>
                <Button.Checkbox
                  checked={data.eventsEnabled}
                  tooltip="Toggle automatic lane scheduling"
                  onClick={() =>
                    act('set_value', {
                      name: 'eventsEnabled',
                      value: !data.eventsEnabled,
                    })
                  }>
                  Automatic Events
                </Button.Checkbox>
              </Flex.Item>
              <Flex.Item mr={1}>
                <Button.Checkbox
                  checked={data.announce}
                  tooltip="Toggle announcements from foundation events"
                  onClick={() =>
                    act('set_value', {
                      name: 'announce',
                      value: !data.announce,
                    })
                  }>
                  Announce Events
                </Button.Checkbox>
              </Flex.Item>
              <Flex.Item mr={1}>
                <Button.Checkbox
                  checked={data.timeLock}
                  tooltip="Pause automatic lane timers without disabling manual events"
                  onClick={() =>
                    act('set_value', {
                      name: 'timeLock',
                      value: !data.timeLock,
                    })
                  }>
                  Pause Auto Timers
                </Button.Checkbox>
              </Flex.Item>
              <Flex.Item mr={1}>
                <Button.Checkbox
                  checked={data.feedbackPacing}
                  tooltip="Shorten lane timers when deaths or breaches occur"
                  onClick={() =>
                    act('set_value', {
                      name: 'feedbackPacing',
                      value: !data.feedbackPacing,
                    })
                  }>
                  Feedback Pacing
                </Button.Checkbox>
              </Flex.Item>
              <Flex.Item mr={1}>
                <Button
                  icon="book"
                  content="Storyteller"
                  onClick={() => act('storyteller')}
                />
              </Flex.Item>
              <Flex.Item>
                <Button
                  icon="sync"
                  content="Refresh"
                  onClick={() => act('refresh')}
                />
              </Flex.Item>
            </Flex>
            <LabeledList mt={1}>
              <LabeledList.Item label="Storyteller">
                {data.storyTeller?.name || 'Unknown'}
              </LabeledList.Item>
              <LabeledList.Item label="Description">
                {data.storyTeller?.description || ''}
              </LabeledList.Item>
              <LabeledList.Item label="Players">
                {data.counts?.alive || 0} alive / {data.counts?.total || 0}{' '}
                total, {data.counts?.dead || 0} dead (
                {data.counts?.deadPercent || 0}%), {data.counts?.antags || 0}{' '}
                antags ({data.counts?.antagPercent || 0}%),{' '}
                {data.counts?.security || 0} security (
                {data.counts?.securityPercent || 0}%)
              </LabeledList.Item>
              <LabeledList.Item label="Morale">
                {data.morale || 0}
              </LabeledList.Item>
              <LabeledList.Item label="SCP Low-Pop">
                {data.scpLowpopOverride
                  ? 'OVERRIDE ACTIVE - SCP AI and breaches forced on'
                  : data.scpLowpopSuppressed
                    ? `SUPPRESSED (${data.scpPopulation || 0}/${data.scpLowpopThreshold || 0} joined players)`
                    : `ACTIVE (${data.scpPopulation || 0}/${data.scpLowpopThreshold || 0} joined players)`}
              </LabeledList.Item>
              <LabeledList.Item label="Latejoin Antag Roll">
                {data.latejoinAntagChance || 0}% chance (urgent / want /
                base)
              </LabeledList.Item>
              <LabeledList.Item label="Overwhelming Security">
                {data.overwhelmingSecurity ? 'YES' : 'No'}
              </LabeledList.Item>
              <LabeledList.Item label="Minimum Population">
                <NumberInput
                  value={data.minPopulation}
                  minValue={0}
                  maxValue={100}
                  step={1}
                  stepPixelSize={4}
                  width="50px"
                  onChange={(e, value) =>
                    act('set_value', { name: 'minPopulation', value })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Dead Player Threshold">
                <NumberInput
                  value={data.deadPlayersThreshold}
                  minValue={0}
                  maxValue={1}
                  step={0.01}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', { name: 'deadPlayersThreshold', value })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Alive Antagonist Threshold">
                <NumberInput
                  value={data.aliveAntagonistThreshold}
                  minValue={0}
                  maxValue={1}
                  step={0.01}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', {
                      name: 'aliveAntagonistThreshold',
                      value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Latejoin Antag Base">
                <NumberInput
                  value={data.latejoinAntagBase}
                  minValue={0}
                  maxValue={100}
                  step={1}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', { name: 'latejoinAntagBase', value })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Latejoin Antag Want">
                <NumberInput
                  value={data.latejoinAntagWant}
                  minValue={0}
                  maxValue={100}
                  step={1}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', { name: 'latejoinAntagWant', value })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Latejoin Antag Urgent">
                <NumberInput
                  value={data.latejoinAntagUrgent}
                  minValue={0}
                  maxValue={100}
                  step={1}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', {
                      name: 'latejoinAntagUrgent',
                      value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Overwhelming Sec Population">
                <NumberInput
                  value={data.overwhelmingSecThreshold}
                  minValue={0}
                  maxValue={200}
                  step={1}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', {
                      name: 'overwhelmingSecThreshold',
                      value,
                    })
                  }
                />
              </LabeledList.Item>
              <LabeledList.Item label="Overwhelming Sec Multiplier">
                <NumberInput
                  value={data.overwhelmingSecMultiplier}
                  minValue={0}
                  maxValue={10}
                  step={0.1}
                  stepPixelSize={4}
                  width="55px"
                  onChange={(e, value) =>
                    act('set_value', {
                      name: 'overwhelmingSecMultiplier',
                      value,
                    })
                  }
                />
              </LabeledList.Item>
            </LabeledList>
          </Section>

          <Section title="Crew Metrics">
            {data.crewMetrics ? (
              <Box>
                <LabeledList>
                  <LabeledList.Item label="Living Activity">
                    {Number(data.crewMetrics.playerActivity || 0).toFixed(1)}
                  </LabeledList.Item>
                  <LabeledList.Item label="Ghost Activity">
                    {Number(data.crewMetrics.ghostActivity || 0).toFixed(1)}
                  </LabeledList.Item>
                  <LabeledList.Item label="Active Antagonists">
                    {Number(data.crewMetrics.antags || 0)}
                  </LabeledList.Item>
                </LabeledList>
                <Box mt={1}>
                  <b>Departments</b>
                </Box>
                {Array.isArray(data.crewMetrics.departments) &&
                data.crewMetrics.departments.length ? (
                  data.crewMetrics.departments.map((dept) => (
                    <Box key={dept.name} ml={1}>
                      {dept.name}: activity{' '}
                      {Number(dept.activity || 0).toFixed(1)}, active{' '}
                      {Number(dept.activeCount || 0)}/
                      {Number(dept.count || 0)}
                    </Box>
                  ))
                ) : (
                  <Box color="label" ml={1}>
                    No department data.
                  </Box>
                )}
                <Box mt={1}>
                  <b>Regions</b>
                </Box>
                {Array.isArray(data.crewMetrics.regions) &&
                data.crewMetrics.regions.length ? (
                  data.crewMetrics.regions.map((region) => (
                    <Box key={region.name} ml={1}>
                      {region.name}: activity{' '}
                      {Number(region.activity || 0).toFixed(1)}
                    </Box>
                  ))
                ) : (
                  <Box color="label" ml={1}>
                    No region data.
                  </Box>
                )}
              </Box>
            ) : (
              <Box color="label">Crew metrics unavailable.</Box>
            )}
          </Section>

          <Section title="Intensity Director">
            {data.director ? (
              <Box>
                <Flex align="center" wrap="wrap" mb={1}>
                  <Flex.Item mr={1}>
                    <Button.Checkbox
                      checked={data.director.enabled}
                      tooltip="Toggle intensity director automatic ticking"
                      onClick={() => act('director_toggle')}>
                      Enabled
                    </Button.Checkbox>
                  </Flex.Item>
                  <Flex.Item mr={1}>
                    <Button
                      icon="fire"
                      color="red"
                      content="Force Tier Event"
                      onClick={() => act('director_force_event')}
                    />
                  </Flex.Item>
                  <Flex.Item mr={1}>
                    <Button
                      icon="random"
                      content="Random Tier Event"
                      onClick={() => act('director_random_event')}
                    />
                  </Flex.Item>
              <Flex.Item mr={1}>
                <Button.Checkbox
                  checked={data.scpLowpopOverride}
                  tooltip="Bypass low-pop SCP inactivity: unpossessed SCP AI and autonomous breaches ignore population, minimum-player and threat-cap gates for this round"
                  onClick={() =>
                    act('set_value', {
                      name: 'scpLowpopOverride',
                      value: !data.scpLowpopOverride,
                    })
                  }>
                  Override SCP Low-Pop Lock
                </Button.Checkbox>
              </Flex.Item>
              <Flex.Item>
                <Button
                  icon="book"
                  content="Storyteller"
                  onClick={() => act('storyteller')}
                />
              </Flex.Item>
                </Flex>
                <LabeledList>
                  <LabeledList.Item label="Tier">
                    {data.director.tierLabel} ({data.director.score}/100)
                    {data.director.tierForced ? ' [FORCED]' : ''}
                  </LabeledList.Item>
                  <LabeledList.Item label="Difficulty">
                    {data.director.difficultyLabel}
                  </LabeledList.Item>
                  <LabeledList.Item label="Contributions">
                    Breach {data.director.breachContribution}, Casualty{' '}
                    {data.director.casualtyContribution}, Security{' '}
                    {data.director.securityContribution}, Time{' '}
                    {data.director.timeContribution}
                  </LabeledList.Item>
                  <LabeledList.Item label="Calm Grace">
                    {data.director.graceRemaining > 0
                      ? `${Number(data.director.graceRemaining).toFixed(1)} min remaining`
                      : 'Complete'}
                  </LabeledList.Item>
                  <LabeledList.Item label="Tier Schedule">
                    Next in{' '}
                    {Number(data.director.nextEventIn || 0).toFixed(1)} min;
                    options: {(data.director.eventOptions || []).join(', ') || 'none'}
                  </LabeledList.Item>
                </LabeledList>
              </Box>
            ) : (
              <Box color="label">Intensity director unavailable.</Box>
            )}
          </Section>

          <Section title={'Active Events (' + activeEvents.length + ')'}>
            {activeEvents.length === 0 ? (
              <Box color="label">No active foundation events.</Box>
            ) : (
              activeEvents.map((event) => (
                <Box key={event.id} mb={0.5}>
                  <Box inline bold>
                    {event.name}
                  </Box>
                  <Box inline ml={1} color="label">
                    [{event.lane}]
                  </Box>
                  <Box inline ml={1} color="good">
                    {Number(event.remaining || 0).toFixed(1)}m remaining
                  </Box>
                </Box>
              ))
            )}
          </Section>

          <Section title={'Scheduled Events (' + queuedEvents.length + ')'}>
            {queuedEvents.length === 0 ? (
              <Box color="label">None</Box>
            ) : (
              queuedEvents.map((entry) => (
                <Box key={entry.queueID} mb={0.5}>
                  <Flex align="center">
                    <Flex.Item grow={1}>
                      {entry.name}{' '}
                      <Box inline color="label">
                        [{entry.category}]
                      </Box>
                    </Flex.Item>
                    <Flex.Item mr={1}>
                      in {Number(entry.time || 0).toFixed(1)} min
                    </Flex.Item>
                    <Flex.Item>
                      <Button
                        icon="delete-left"
                        color="bad"
                        tooltip="Unschedule"
                        onClick={() =>
                          act('unschedule_event', {
                            queueID: entry.queueID,
                          })
                        }
                      />
                    </Flex.Item>
                  </Flex>
                </Box>
              ))
            )}
          </Section>

          <Tabs>
            {eventData.map((lane) => (
              <Tabs.Tab
                key={lane.name}
                selected={selectedLane?.name === lane.name}
                onClick={() => this.setState({ tab: lane.name })}>
                {lane.label} ({lane.eventList?.length || 0})
              </Tabs.Tab>
            ))}
          </Tabs>

          {selectedLane ? (
            <Section
              title={
                <Flex align="center">
                  <Flex.Item>
                    <Button.Checkbox
                      checked={selectedLane.enabled}
                      tooltip="Toggle this event lane"
                      onClick={() =>
                        act('set_lane_value', {
                          lane: selectedLane.name,
                          name: 'enabled',
                          value: !selectedLane.enabled,
                        })
                      }
                    />
                  </Flex.Item>
                  <Flex.Item ml={1}>{selectedLane.label} Events</Flex.Item>
                </Flex>
              }>
              {selectedLane.automatic ? (
                <Box mb={1}>
                  <Box inline mr={2}>
                    Next in{' '}
                    <Box inline bold>
                      {Number(selectedLane.nextIn || 0).toFixed(1)} min
                    </Box>
                  </Box>
                  <Box inline mr={2}>
                    Next at round minute:
                    <NumberInput
                      value={Number(selectedLane.nextEvent || 0)}
                      minValue={0}
                      maxValue={600}
                      step={1}
                      stepPixelSize={4}
                      width="55px"
                      onChange={(e, value) =>
                        act('set_lane_value', {
                          lane: selectedLane.name,
                          name: 'next',
                          value,
                        })
                      }
                    />
                  </Box>
                  <Box inline mr={2}>
                    Start:
                    <NumberInput
                      value={Number(selectedLane.startTime || 0)}
                      minValue={0}
                      maxValue={240}
                      step={1}
                      stepPixelSize={4}
                      width="55px"
                      onChange={(e, value) =>
                        act('set_lane_value', {
                          lane: selectedLane.name,
                          name: 'start',
                          value,
                        })
                      }
                    />
                  </Box>
                  <Box inline>
                    Every:
                    <NumberInput
                      value={Number(selectedLane.delayLow || 0)}
                      minValue={1}
                      maxValue={240}
                      step={1}
                      stepPixelSize={4}
                      width="55px"
                      onChange={(e, value) =>
                        act('set_lane_value', {
                          lane: selectedLane.name,
                          name: 'lower',
                          value,
                        })
                      }
                    />
                    -
                    <NumberInput
                      value={Number(selectedLane.delayHigh || 0)}
                      minValue={1}
                      maxValue={240}
                      step={1}
                      stepPixelSize={4}
                      width="55px"
                      onChange={(e, value) =>
                        act('set_lane_value', {
                          lane: selectedLane.name,
                          name: 'upper',
                          value,
                        })
                      }
                    />
                  </Box>
                </Box>
              ) : (
                <Box mb={1} color="label">
                  This lane is manual or round-start only.
                </Box>
              )}

              {laneEvents.length === 0 ? (
                <Box color="label">No events in this lane.</Box>
              ) : (
                laneEvents.map((event) => (
                  <Box
                    key={event.id}
                    mb={1}
                    style={{
                      borderBottom: '1px solid rgba(255,255,255,0.1)',
                      paddingBottom: '4px',
                    }}>
                    <Flex align="center">
                      <Flex.Item>
                        <Button.Checkbox
                          checked={event.enabled}
                          tooltip="Toggle event enablement"
                          onClick={() =>
                            act('toggle_event', { id: event.id })
                          }
                        />
                      </Flex.Item>
                      <Flex.Item ml={1}>
                        <Box
                          inline
                          bold
                          color={
                            event.active
                              ? 'good'
                              : event.eligible
                                ? 'average'
                                : 'label'
                          }>
                          {event.name}
                        </Box>
                        {event.active ? (
                          <Box inline ml={1} color="good">
                            ACTIVE ({Number(event.remaining || 0).toFixed(1)}m)
                          </Box>
                        ) : null}
                        {!event.enabled ? (
                          <Box inline ml={1} color="bad">
                            DISABLED
                          </Box>
                        ) : null}
                        {event.enabled && !event.eligible && !event.active ? (
                          <Box inline ml={1} color="label">
                            INELIGIBLE
                          </Box>
                        ) : null}
                        {event.description ? (
                          <Tooltip content={event.description}>
                            <Box inline ml={1} color="label">
                              [?]
                            </Box>
                          </Tooltip>
                        ) : null}
                      </Flex.Item>
                      <Flex.Item grow={1} />
                      <Flex.Item>
                        <Box inline mr={0.5} color="label">
                          Wt
                        </Box>
                        <NumberInput
                          value={event.weight}
                          minValue={1}
                          maxValue={1000}
                          step={1}
                          stepPixelSize={2}
                          width="48px"
                          onChange={(e, value) =>
                            act('set_event_weight', {
                              id: event.id,
                              value,
                            })
                          }
                        />
                      </Flex.Item>
                      <Flex.Item ml={1}>
                        <Button
                          icon="fire"
                          color="red"
                          tooltip="Trigger event now"
                          onClick={() =>
                            act('trigger_event', { id: event.id })
                          }
                        />
                      </Flex.Item>
                      <Flex.Item ml={0.5}>
                        <Button
                          icon="calendar-plus"
                          tooltip="Schedule event"
                          onClick={() =>
                            act('schedule_event', { id: event.id })
                          }
                        />
                      </Flex.Item>
                    </Flex>
                    {Array.isArray(event.custom_fields) &&
                    event.custom_fields.length > 0 ? (
                      <Box mt={0.5} ml={4}>
                        {event.custom_fields.map((field) => {
                          const fieldType = field.type || 'number';
                          let fieldInput;
                          if (fieldType === 'bool') {
                            fieldInput = (
                              <Button.Checkbox
                                checked={!!field.value}
                                onClick={() =>
                                  act('set_event_custom', {
                                    id: event.id,
                                    key: field.key,
                                    value: field.value ? 0 : 1,
                                  })
                                }
                              />
                            );
                          } else if (fieldType === 'select') {
                            const options = Array.isArray(field.options)
                              ? field.options.map((option) =>
                                  typeof option === 'string'
                                    ? option
                                    : {
                                        displayText:
                                          option.displayText ||
                                          option.label ||
                                          option.value,
                                        value: option.value,
                                      }
                                )
                              : [];
                            fieldInput = (
                              <Dropdown
                                width="130px"
                                selected={
                                  field.value === undefined ||
                                  field.value === null
                                    ? ''
                                    : String(field.value)
                                }
                                options={options}
                                onSelected={(value) =>
                                  act('set_event_custom', {
                                    id: event.id,
                                    key: field.key,
                                    value,
                                  })
                                }
                              />
                            );
                          } else if (
                            fieldType === 'string' ||
                            fieldType === 'list'
                          ) {
                            const displayValue = Array.isArray(field.value)
                              ? field.value.join(', ')
                              : field.value === undefined ||
                                  field.value === null
                                ? ''
                                : String(field.value);
                            fieldInput = (
                              <Input
                                width="130px"
                                value={displayValue}
                                maxLength={field.max_length || 128}
                                onChange={(e, value) =>
                                  act('set_event_custom', {
                                    id: event.id,
                                    key: field.key,
                                    value,
                                  })
                                }
                              />
                            );
                          } else {
                            fieldInput = (
                              <NumberInput
                                value={field.value}
                                minValue={field.min}
                                maxValue={field.max}
                                step={field.step}
                                stepPixelSize={3}
                                width="50px"
                                onChange={(e, value) =>
                                  act('set_event_custom', {
                                    id: event.id,
                                    key: field.key,
                                    value,
                                  })
                                }
                              />
                            );
                          }
                          return (
                            <Box inline mr={1} key={field.key}>
                              <Box inline color="label" mr={0.5}>
                                {field.label}:
                              </Box>
                              {fieldInput}
                            </Box>
                          );
                        })}
                      </Box>
                    ) : null}
                  </Box>
                ))
              )}
            </Section>
          ) : null}

          <Section
            title={
              <Flex align="center">
                <Flex.Item>
                  <Button.Checkbox
                    checked={data.legacyEnabled}
                    tooltip="Toggle all legacy SSevent random events"
                    onClick={() => act('legacy_toggle_global')}>
                    Legacy Random Events
                  </Button.Checkbox>
                </Flex.Item>
                <Flex.Item ml={2} color="label">
                  SSevent legacy containers
                </Flex.Item>
              </Flex>
            }>
            <Tabs>
              {legacyContainers.map((container) => (
                <Tabs.Tab
                  key={container.severity}
                  selected={selectedLegacy?.severity === container.severity}
                  onClick={() =>
                    this.setState({ legacyTab: container.severity })
                  }>
                  {container.label} ({container.eventList?.length || 0})
                </Tabs.Tab>
              ))}
            </Tabs>
            {selectedLegacy ? (
              <Box mt={1}>
                <Flex align="center" wrap="wrap" mb={1}>
                  <Flex.Item mr={1}>
                    <Button.Checkbox
                      checked={selectedLegacy.enabled}
                      onClick={() =>
                        act('legacy_toggle_container', {
                          severity: selectedLegacy.severity,
                        })
                      }>
                      Container Enabled
                    </Button.Checkbox>
                  </Flex.Item>
                  <Flex.Item mr={2}>
                    Next in{' '}
                    <Box inline bold>
                      {Number(selectedLegacy.nextIn || 0).toFixed(1)} min
                    </Box>
                  </Flex.Item>
                  <Flex.Item mr={2}>
                    Next queued: {selectedLegacy.nextEvent || 'Random'}
                  </Flex.Item>
                  <Flex.Item mr={0.5}>
                    <Button
                      icon="minus"
                      tooltip="-5 min"
                      onClick={() =>
                        act('legacy_adjust_next', {
                          severity: selectedLegacy.severity,
                          delta: -5,
                        })
                      }
                    />
                  </Flex.Item>
                  <Flex.Item mr={1}>
                    <Button
                      icon="plus"
                      tooltip="+5 min"
                      onClick={() =>
                        act('legacy_adjust_next', {
                          severity: selectedLegacy.severity,
                          delta: 5,
                        })
                      }
                    />
                  </Flex.Item>
                  <Flex.Item>
                    Delay Modifier:
                    <NumberInput
                      value={selectedLegacy.delayModifier}
                      minValue={0.1}
                      maxValue={10}
                      step={0.1}
                      stepPixelSize={4}
                      width="50px"
                      onChange={(e, value) =>
                        act('legacy_set_delay_modifier', {
                          severity: selectedLegacy.severity,
                          value,
                        })
                      }
                    />
                  </Flex.Item>
                </Flex>
                {(selectedLegacy.eventList || []).map((event) => (
                  <Box key={event.ref} mb={0.5}>
                    <Flex align="center">
                      <Flex.Item>
                        <Button.Checkbox
                          checked={event.enabled}
                          onClick={() =>
                            act('legacy_toggle_event', { ref: event.ref })
                          }
                        />
                      </Flex.Item>
                      <Flex.Item ml={1} grow={1}>
                        {event.name}{' '}
                        <Box inline color="label">
                          (wt {event.weight})
                        </Box>
                        {event.one_shot ? (
                          <Box inline ml={1} color="label">
                            one-shot
                          </Box>
                        ) : null}
                      </Flex.Item>
                      <Flex.Item>
                        <Button
                          icon="fire"
                          color="red"
                          tooltip="Trigger legacy event now"
                          onClick={() =>
                            act('legacy_trigger_event', { ref: event.ref })
                          }
                        />
                      </Flex.Item>
                      <Flex.Item ml={0.5}>
                        <Button
                          icon="calendar-plus"
                          tooltip="Schedule legacy event"
                          onClick={() =>
                            act('schedule_legacy_event', { ref: event.ref })
                          }
                        />
                      </Flex.Item>
                    </Flex>
                  </Box>
                ))}
              </Box>
            ) : null}
          </Section>
        </Window.Content>
      </Window>
    );
  }
}
