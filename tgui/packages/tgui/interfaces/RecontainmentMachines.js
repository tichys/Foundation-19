import { useBackend } from '../backend';
import { Box, Button, LabeledList, ProgressBar, Section } from '../components';
import { Window } from '../layouts';

// Shared frame for all simple recontainment devices.
const RecontainmentWindow = (props, context) => {
  const { act, data } = useBackend(context);
  const { title, subtitle, children, active, time_left, status_label, status, hide_actions } = props;

  return (
    <Window theme="scp_terminal" width={420} height={480}>
      <Window.Content scrollable>
        <Box style={{ background: '#0a0a0c', minHeight: '100%', padding: '10px', fontFamily: '"Consolas", monospace', color: '#c8c8c8' }}>
          <Box style={{ borderBottom: '2px solid #6b0000', paddingBottom: '6px', marginBottom: '10px' }}>
            <Box style={{ color: '#d4a017', letterSpacing: '0.15em', fontWeight: 'bold' }}>{title}</Box>
            <Box style={{ color: '#6a6a70', fontSize: '9px' }}>{subtitle}</Box>
          </Box>
          <Section title="Device Status">
            <LabeledList>
              <LabeledList.Item label="Cycle">
                {active ? (
                  <ProgressBar value={1 - time_left / 60} minValue={0} maxValue={1} color="good">
                    RUNNING — {time_left}s remaining
                  </ProgressBar>
                ) : (
                  <Box color="#6a6a70">Standby</Box>
                )}
              </LabeledList.Item>
              <LabeledList.Item label={status_label || 'Target Status'}>
                <Box color={status === 'contained' ? '#44ff44' : status === 'breached' ? '#cc2222' : '#d4a017'}>
                  {status ? String(status).toUpperCase() : 'UNKNOWN'}
                </Box>
              </LabeledList.Item>
            </LabeledList>
            {!active && !hide_actions ? (
              <Box mt={2}>
                <Button icon="play" content="Activate Cycle" color="good" onClick={() => act('activate')} />
              </Box>
            ) : null}
          </Section>
          {children}
        </Box>
      </Window.Content>
    </Window>
  );
};

export const ScpFemurBreaker = (props, context) => {
  const { act, data } = useBackend(context);
  const { occupied, victim_name, victim_health, scp106_status } = data;
  return (
    <RecontainmentWindow
      title="SCP-106 FEMUR BREAKER"
      subtitle="RECONTAINMENT PROTOCOL 106-A"
      active={data.active}
      time_left={data.time_left || 0}
      status={scp106_status}
    >
      <Section title="Subject Bay">
        {occupied ? (
          <LabeledList>
            <LabeledList.Item label="Subject">{victim_name}</LabeledList.Item>
            <LabeledList.Item label="Vitals">
              <ProgressBar value={victim_health} minValue={0} maxValue={100}
                ranges={{ good: [60, 100], average: [30, 60], bad: [0, 30] }}>
                {victim_health}%
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Controls">
              <Button icon="sign-out-alt" content="Release Subject" onClick={() => act('exit')} />
            </LabeledList.Item>
          </LabeledList>
        ) : (
          <Box>
            <Box style={{ color: '#6a6a70' }} mb={1}>No subject. A human subject is required to operate the lure.</Box>
            <Button icon="sign-in-alt" content="Enter Device" color="bad" onClick={() => act('enter')} />
          </Box>
        )}
      </Section>
      {occupied && !data.active ? (
        <Section title="Lure Protocol">
          <Button icon="warning" content="ACTIVATE FEMUR BREAKER" color="bad" onClick={() => act('activate')} />
          <Box style={{ color: '#6a6a70', fontSize: '10px', mt: 1 }}>
            WARNING: Subject will sustain severe injury. SCP-106 will be drawn to this device.
          </Box>
        </Section>
      ) : null}
    </RecontainmentWindow>
  );
};

export const ScpCureStation = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-049 CURE STATION"
      subtitle="RECONTAINMENT PROTOCOL 049-A"
      active={data.active}
      time_left={data.time_left || 0}
      status={data.scp049_status}
    >
      <Section title="Broadcast">
        <Box style={{ color: '#6a6a70' }}>
          Broadcasts a corrupted-cure signal across the local network. SCP-049 will be drawn to this station for 'treatment'.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpSuppression = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-457 SUPPRESSION SYSTEM"
      subtitle="FUEL STARVATION PROTOCOL 457-A"
      active={data.active}
      time_left={data.time_left || 0}
      status={data.scp457_status}
    >
      <Section title="Suppression">
        <Box style={{ color: '#6a6a70' }}>
          Floods the local sector with fuel-starved atmosphere. SCP-457 will contract and follow the suppression gradient back to this unit.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpDampener = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-939 SOUND DAMPENER"
      subtitle="ACOUSTIC LURE PROTOCOL 939-A"
      active={data.active}
      time_left={data.time_left || 0}
      status={data.scp939_status}
    >
      <Section title="Acoustic Lure">
        <Box style={{ color: '#6a6a70' }}>
          Simulates pack vocalizations. SCP-939 instances will follow the call back to this pen.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpIncinerator = (props, context) => {
  const { act, data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-008 DECONTAMINATION INCINERATOR"
      subtitle="BIOHAZARD PROTOCOL 008-C"
      active={data.active}
      time_left={data.time_left || 0}
      status="n/a"
    >
      <Section title="Burn Cycle">
        <Box style={{ color: '#6a6a70' }} mb={1}>
          High-heat interior cycle. Destroys infected remains and biohazards placed inside.
        </Box>
        {!data.active ? <Button icon="fire" content="Ignite Burners" color="bad" onClick={() => act('activate')} /> : null}
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpSpeaker = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-1507 HANDLER LURE"
      subtitle="POI-1507 VOICE LURE PROTOCOL 1507-A"
      active={data.active}
      time_left={data.time_left || 0}
      status="n/a"
    >
      <Section title="Handler Call">
        <Box style={{ color: '#6a6a70' }}>
          Recorded handler voice broadcast. Draws instances back toward their enclosure.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpBearCrate = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-1048 CONTAINMENT CRATE"
      subtitle="ATTRACTANT LURE PROTOCOL 1048-A"
      active={data.active}
      time_left={data.time_left || 0}
      status={data.scp1048_status}
    >
      <Section title="Attractant Lure">
        <Box style={{ color: '#6a6a70' }}>
          A reinforced toy crate lined with an attractant. SCP-1048 is drawn to it and sealed for containment.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const ScpSterilizer = (props, context) => {
  const { data } = useBackend(context);
  return (
    <RecontainmentWindow
      title="SCP-610 STERILIZATION ARRAY"
      subtitle="HIGH-HEAT PURGE PROTOCOL 610-S"
      active={data.active}
      time_left={data.time_left || 0}
      status="n/a"
    >
      <Section title="Sterilization Field">
        <Box style={{ color: '#6a6a70' }}>
          Burns flesh creep and structures in a radius and starves any SCP-610 core. Cores in range: {data.cores_in_range || 0}.
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const Scp017Chamber = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    light_level = 0,
    target_light = 0,
    emergency_lights = 0,
    containment_integrity = 100,
    breach_risk = 0,
    scp017_status = 'unknown',
  } = data;
  return (
    <Window theme="scp_terminal" width={460} height={520}>
      <Window.Content scrollable>
        <Box style={{ background: '#0a0a0c', minHeight: '100%', padding: '10px', fontFamily: '"Consolas", monospace', color: '#c8c8c8' }}>
          <Box style={{ borderBottom: '2px solid #6b0000', paddingBottom: '6px', marginBottom: '10px' }}>
            <Box style={{ color: '#d4a017', letterSpacing: '0.15em', fontWeight: 'bold' }}>SCP-017 LIGHT CONTAINMENT CHAMBER</Box>
            <Box style={{ color: '#6a6a70', fontSize: '9px' }}>SHADOW CONTAINMENT PROTOCOL 017-A</Box>
          </Box>
          <Section title="Chamber Status">
            <LabeledList>
              <LabeledList.Item label="Light Level">{light_level} / 10</LabeledList.Item>
              <LabeledList.Item label="Target Light">{target_light} / 10</LabeledList.Item>
              <LabeledList.Item label="Emergency Lights">{emergency_lights ? 'ON' : 'OFF'}</LabeledList.Item>
              <LabeledList.Item label="Containment Integrity">
                <ProgressBar value={containment_integrity} minValue={0} maxValue={100} ranges={{ good: [60, 100], average: [30, 60], bad: [0, 30] }}>
                  {Math.round(containment_integrity)}%
                </ProgressBar>
              </LabeledList.Item>
              <LabeledList.Item label="Breach Risk">{breach_risk}%</LabeledList.Item>
              <LabeledList.Item label="SCP-017">{String(scp017_status || 'unknown').toUpperCase()}</LabeledList.Item>
            </LabeledList>
          </Section>
          <Section title="Light Controls">
            <Box>
              {[0, 2, 4, 6, 8, 10].map((level) => (
                <Button
                  key={level}
                  content={'SET ' + level}
                  selected={target_light === level}
                  onClick={() => act('set_light', { level })}
                />
              ))}
            </Box>
            <Box mt={1}>
              <Button
                icon="lightbulb"
                content={emergency_lights ? 'DISABLE EMERGENCY LIGHTS' : 'ENABLE EMERGENCY LIGHTS'}
                color={emergency_lights ? 'bad' : 'default'}
                onClick={() => act('toggle_emergency')}
              />
            </Box>
            <Box mt={1} style={{ color: '#6a6a70', fontSize: '10px' }}>
              Maintain total darkness (0) to keep SCP-017 contained. Light above 2 raises breach risk; emergency lighting adds +15% risk.
            </Box>
          </Section>
        </Box>
      </Window.Content>
    </Window>
  );
};

export const ScpRemoteShutoff = (props, context) => {
  const { act, data } = useBackend(context);
  const { cooldown = 0, last_result = 'Standby.', tv_found = false, tv_active = false } = data;
  return (
    <RecontainmentWindow
      title="SCP-263 REMOTE SHUTOFF"
      subtitle="BROADCAST TERMINATION PROTOCOL 263-A"
      active={false}
      time_left={0}
      hide_actions
      status={tv_found ? (tv_active ? 'broadcasting' : 'contained') : 'unknown'}
      status_label="SCP-263 Status"
    >
      <Section title="Transmitter">
        <Box style={{ color: '#6a6a70' }} mb={1}>
          Sends a directed shutoff signal to terminate SCP-263's anomalous game show broadcast.
        </Box>
        <Button
          icon="power-off"
          content={cooldown > 0 ? `RECHARGING (${cooldown}s)` : 'TRANSMIT SHUTOFF'}
          color="bad"
          disabled={cooldown > 0 || !tv_found || !tv_active}
          onClick={() => act('activate')}
        />
        <Box mt={1} style={{ color: '#6a6a70', fontSize: '10px' }}>{last_result}</Box>
      </Section>
    </RecontainmentWindow>
  );
};

export const Scp076Sealing = (props, context) => {
  const { act, data } = useBackend(context);
  const { sarcophagus_found = false, scp_state = 'unknown', respawn_count = 0, last_result = 'Standby.' } = data;
  const sealable = sarcophagus_found && (scp_state === 'dormant' || scp_state === 'deceased');
  return (
    <RecontainmentWindow
      title="SCP-076 SEALING CONTROL"
      subtitle="SARCOPHAGUS SEALING PROTOCOL 076-A"
      active={false}
      time_left={0}
      hide_actions
      status={scp_state}
      status_label="SCP-076-2 State"
    >
      <Section title="SCP-076-1 Sarcophagus">
        <LabeledList>
          <LabeledList.Item label="Sarcophagus">{sarcophagus_found ? 'Detected' : 'Not found in range'}</LabeledList.Item>
          <LabeledList.Item label="SCP-076-2 State">{String(scp_state || 'unknown').toUpperCase()}</LabeledList.Item>
          <LabeledList.Item label="Respawns">{respawn_count}</LabeledList.Item>
        </LabeledList>
        <Box mt={1}>
          <Button
            icon="lock"
            content="FORCE SEAL SARCOPHAGUS"
            color="bad"
            disabled={!sealable}
            onClick={() => act('activate')}
          />
        </Box>
        <Box mt={1} style={{ color: '#6a6a70', fontSize: '10px' }}>
          Sealing is only possible while SCP-076-2 is dormant or deceased. {last_result}
        </Box>
      </Section>
    </RecontainmentWindow>
  );
};
