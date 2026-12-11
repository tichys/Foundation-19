import { useBackend } from '../backend';
import { Box, Button, Icon, LabeledList, Section, Table } from '../components';
import { Window } from '../layouts';

const coordsToVec = (coords) => coords.split(',').map(parseFloat);

const vecSubtract = (a, b) => [a[0] - b[0], a[1] - b[1]];

const vecLength = (v) => Math.sqrt(v[0] * v[0] + v[1] * v[1]);

export const Gps = (props, context) => {
  const { act, data } = useBackend(context);
  const { currentArea, currentCoords, globalmode, power, tag, updating } = data;
  const signals = (data.signals || [])
    .map((signal, index) => {
      // BYOND caps get_dist at 127, so derive a true distance client-side.
      let dist;
      if (signal.dist !== undefined && signal.dist !== null && currentCoords) {
        dist = Math.round(
          vecLength(
            vecSubtract(coordsToVec(currentCoords), coordsToVec(signal.coords)),
          ),
        );
      }
      return { ...signal, dist, index };
    })
    .sort((a, b) => {
      if ((a.dist === undefined) !== (b.dist === undefined)) {
        return a.dist === undefined ? 1 : -1;
      }
      return (a.entrytag || '').localeCompare(b.entrytag || '');
    });

  return (
    <Window title="Global Positioning System" width={470} height={700}>
      <Window.Content scrollable>
        <Section
          title="Control"
          buttons={
            <Button
              icon="power-off"
              content={power ? 'On' : 'Off'}
              selected={power}
              onClick={() => act('power')}
            />
          }>
          <LabeledList>
            <LabeledList.Item label="Tag">
              <Button
                icon="pencil-alt"
                content={tag}
                onClick={() => act('rename')}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Scan Mode">
              <Button
                icon={updating ? 'unlock' : 'lock'}
                content={updating ? 'AUTO' : 'MANUAL'}
                color={!updating && 'bad'}
                onClick={() => act('updating')}
              />
            </LabeledList.Item>
            <LabeledList.Item label="Range">
              <Button
                icon="sync"
                content={globalmode ? 'MAXIMUM' : 'LOCAL'}
                selected={!globalmode}
                onClick={() => act('globalmode')}
              />
            </LabeledList.Item>
          </LabeledList>
        </Section>
        {!!power && (
          <>
            <Section title="Current Location">
              <Box fontSize="18px">
                {currentArea} ({currentCoords})
              </Box>
            </Section>
            <Section title="Detected Signals">
              <Table>
                <Table.Row header>
                  <Table.Cell>Name</Table.Cell>
                  <Table.Cell collapsing>Direction</Table.Cell>
                  <Table.Cell collapsing>Coordinates</Table.Cell>
                </Table.Row>
                {signals.map((signal) => (
                  <Table.Row
                    key={signal.entrytag + signal.coords + signal.index}
                    className="candystripe">
                    <Table.Cell bold color="label">
                      {signal.entrytag}
                    </Table.Cell>
                    <Table.Cell collapsing>
                      {signal.degrees !== undefined && (
                        <Icon
                          mr={1}
                          size={1.2}
                          name="arrow-up"
                          rotation={signal.degrees}
                        />
                      )}
                      {signal.dist !== undefined && signal.dist + 'm'}
                    </Table.Cell>
                    <Table.Cell collapsing>{signal.coords}</Table.Cell>
                  </Table.Row>
                ))}
              </Table>
            </Section>
          </>
        )}
      </Window.Content>
    </Window>
  );
};
