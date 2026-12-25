import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

type MarkerData = {
  name: string;
  x: number;
  y: number;
  color: string;
  self?: boolean;
};

type LevelData = {
  z: number;
  label: string;
};

type ObserverMapData = {
  z: number;
  map_image: string | null;
  levels: LevelData[];
  markers: MarkerData[];
  self_x?: number;
  self_y?: number;
  self_z?: number;
};

export const ObserverMap = (props, context) => {
  const { act, data } = useBackend<ObserverMapData>(context);
  const levels = Array.isArray(data.levels) ? data.levels : [];
  const markers = Array.isArray(data.markers) ? data.markers : [];
  return (
    <Window theme="scp_terminal" title="Station Map" width={640} height={720}>
      <Window.Content scrollable>
        <Section title={'Station Map - Deck ' + data.z}>
          <Box mb={1}>
            {levels.map((level) => (
              <Button
                key={level.z}
                selected={data.z === level.z}
                onClick={() => act('set_z', { z: level.z })}>
                {level.label}
              </Button>
            ))}
            <Button ml={1} onClick={() => act('refresh')}>
              Refresh
            </Button>
          </Box>
          {data.map_image ? (
            <Box style={{ position: 'relative', width: '100%' }}>
              <img
                src={'data:image/png;base64,' + data.map_image}
                style={{
                  width: '100%',
                  display: 'block',
                  imageRendering: 'pixelated',
                }}
              />
              {data.self_x !== undefined && data.self_z === data.z ? (
                <Box
                  title="You"
                  style={{
                    position: 'absolute',
                    left: data.self_x + '%',
                    top: data.self_y + '%',
                    width: '8px',
                    height: '8px',
                    marginLeft: '-4px',
                    marginTop: '-4px',
                    background: '#ffff00',
                    border: '1px solid #000000',
                    borderRadius: '50%',
                  }}
                />
              ) : null}
              {markers.map((marker, index) => (
                <Box
                  key={index}
                  title={marker.name}
                  style={{
                    position: 'absolute',
                    left: marker.x + '%',
                    top: marker.y + '%',
                    width: '8px',
                    height: '8px',
                    marginLeft: '-4px',
                    marginTop: '-4px',
                    background: marker.color,
                    border: '1px solid #000000',
                    borderRadius: '50%',
                  }}
                />
              ))}
            </Box>
          ) : (
            <Box style={{ color: '#6a6a70' }}>
              No map data available for this deck.
            </Box>
          )}
          {markers.length > 0 ? (
            <Box mt={1} style={{ color: '#b0b0b0', fontSize: '11px' }}>
              Markers: {markers.map((marker) => marker.name).join(', ')}
            </Box>
          ) : null}
        </Section>
      </Window.Content>
    </Window>
  );
};
