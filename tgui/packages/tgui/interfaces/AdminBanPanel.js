import { useBackend, useLocalState } from '../backend';
import { Box, Button, Dropdown, Input, Section } from '../components';
import { Window } from '../layouts';

const BAN_TYPES = [
  { value: 1, name: 'PERMABAN' },
  { value: 2, name: 'TEMPBAN' },
  { value: 3, name: 'JOB PERMABAN' },
  { value: 4, name: 'JOB TEMPBAN' },
];

export const AdminBanPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    filter_ckey,
    filter_admin,
    filter_ip,
    filter_cid,
    filter_bantype,
    filter_match,
    jobs = [],
    bans = [],
  } = data;

  const [addType, setAddType] = useLocalState(context, 'banAddType', 1);
  const [addCkey, setAddCkey] = useLocalState(context, 'banAddCkey', '');
  const [addIp, setAddIp] = useLocalState(context, 'banAddIp', '');
  const [addCid, setAddCid] = useLocalState(context, 'banAddCid', '');
  const [addDuration, setAddDuration] =
    useLocalState(context, 'banAddDuration', '');
  const [addJob, setAddJob] = useLocalState(context, 'banAddJob', '');
  const [addReason, setAddReason] = useLocalState(context, 'banAddReason', '');

  const [fCkey, setFCkey] = useLocalState(context, 'banFCkey', filter_ckey || '');
  const [fAdmin, setFAdmin] = useLocalState(context, 'banFAdmin', filter_admin || '');
  const [fIp, setFIp] = useLocalState(context, 'banFIp', filter_ip || '');
  const [fCid, setFCid] = useLocalState(context, 'banFCid', filter_cid || '');
  const [fType, setFType] = useLocalState(context, 'banFType', filter_bantype || 0);
  const [fMatch, setFMatch] = useLocalState(context, 'banFMatch', !!filter_match);

  return (
    <Window width={900} height={700} resizable>
      <Window.Content scrollable>
        <Section title="Add custom ban">
          <Box mb={0.5}>
            {BAN_TYPES.map((t) => (
              <Button
                key={t.value}
                content={t.name}
                selected={t.value === addType}
                mr={0.5}
                mb={0.5}
                onClick={() => setAddType(t.value)}
              />
            ))}
          </Box>
          <Box mb={0.5}>
            <Input
              placeholder="Ckey"
              value={addCkey}
              onInput={(e, v) => setAddCkey(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Input
              placeholder="IP (optional)"
              value={addIp}
              onInput={(e, v) => setAddIp(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Input
              placeholder="CID (optional)"
              value={addCid}
              onInput={(e, v) => setAddCid(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Input
              placeholder="Duration in minutes (temp bans)"
              value={addDuration}
              onInput={(e, v) => setAddDuration(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Dropdown
              width="100%"
              selected={addJob}
              displayText={addJob || 'Job (for job bans)'}
              options={[{ value: '', displayText: '--' }].concat(
                jobs.map((j) => ({ value: j, displayText: j })),
              )}
              onSelected={(v) => setAddJob(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Input
              fluid
              placeholder="Reason"
              value={addReason}
              onInput={(e, v) => setAddReason(v)}
            />
          </Box>
          <Button
            color="bad"
            content="Add ban"
            onClick={() =>
              act('add', {
                bantype: addType,
                ckey: addCkey,
                ip: addIp,
                cid: addCid,
                duration: addDuration,
                job: addJob,
                reason: addReason,
              })
            }
          />
        </Section>
        <Section title="Search (last 100 bans)">
          <Box mb={0.5}>
            <Input
              placeholder="Ckey"
              value={fCkey}
              onInput={(e, v) => setFCkey(v)}
            />{' '}
            <Input
              placeholder="Admin ckey"
              value={fAdmin}
              onInput={(e, v) => setFAdmin(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Input
              placeholder="IP"
              value={fIp}
              onInput={(e, v) => setFIp(v)}
            />{' '}
            <Input
              placeholder="CID"
              value={fCid}
              onInput={(e, v) => setFCid(v)}
            />
          </Box>
          <Box mb={0.5}>
            <Button
              content="Any type"
              selected={!fType}
              mr={0.5}
              mb={0.5}
              onClick={() => setFType(0)}
            />
            {BAN_TYPES.map((t) => (
              <Button
                key={t.value}
                content={t.name}
                selected={t.value === fType}
                mr={0.5}
                mb={0.5}
                onClick={() => setFType(t.value)}
              />
            ))}
          </Box>
          <Box mb={0.5}>
            <Button
              content="Match prefixes"
              icon={fMatch ? 'check' : 'minus'}
              selected={fMatch}
              mr={0.5}
              onClick={() => setFMatch(!fMatch)}
            />
            <Button
              icon="search"
              content="Search"
              onClick={() =>
                act('search', {
                  ckey: fCkey,
                  admin: fAdmin,
                  ip: fIp,
                  cid: fCid,
                  bantype: fType,
                  match: fMatch ? 1 : 0,
                })
              }
            />
          </Box>
        </Section>
        <Section title="Bans">
          {bans.length === 0 ? (
            <Box color="label">No bans found.</Box>
          ) : (
            bans.map((ban) => (
              <Box
                key={ban.id}
                mb={1}
                style={{
                  borderTop: '1px solid rgba(255,255,255,0.1)',
                  paddingTop: '4px',
                }}
              >
                <Box>
                  <b>{ban.bantype}</b>
                  {ban.job ? ' (' + ban.job + ')' : ''} - {ban.ckey}
                </Box>
                <Box color="label">
                  Applied {ban.bantime} by {ban.ackey}
                </Box>
                {ban.timelimit ? (
                  <Box color="label">
                    Duration: {ban.timelimit}; expires {ban.expiration}
                  </Box>
                ) : null}
                <Box color="label">
                  IP: {ban.ip} | CID: {ban.cid}
                </Box>
                <Box>Reason: {ban.reason}</Box>
                {ban.edits ? (
                  <Box color="label" fontSize="11px">
                    {ban.edits}
                  </Box>
                ) : null}
                {ban.unbanned ? (
                  <Box color="good">
                    Unbanned by {ban.unbanckey} on {ban.unbantime}
                  </Box>
                ) : null}
                {ban.auto ? (
                  <Box color="label">Expired at {ban.expiration}</Box>
                ) : null}
                <Box mt={0.5}>
                  {ban.can_unban ? (
                    <Button
                      color="good"
                      content="Unban"
                      mr={0.5}
                      onClick={() => act('unban', { id: ban.id })}
                    />
                  ) : null}
                  <Button
                    content="Edit reason"
                    mr={0.5}
                    onClick={() => act('edit', { id: ban.id, param: 'reason' })}
                  />
                  {ban.bantype === 'TEMPBAN' || ban.bantype === 'JOB_TEMPBAN' ? (
                    <Button
                      content="Edit duration"
                      onClick={() =>
                        act('edit', { id: ban.id, param: 'duration' })
                      }
                    />
                  ) : null}
                </Box>
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
