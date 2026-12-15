import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { NtosWindow } from '../layouts';

type CameraData = {
  PC_device_theme?: string;
  cameras: { name: string; area: string; ref: string }[];
  camera_count: number;
};

export const SCPCameraProgram = (props, context) => {
  const { act, data } = useBackend<CameraData>(context);
  const { PC_device_theme } = data;
  const { cameras = [], camera_count = 0 } = data;

  return (
    <NtosWindow resizable theme={PC_device_theme} width={560} height={640}>
      <NtosWindow.Content scrollable>
        <Section title={`SCP Containment Cameras (${camera_count})`}>
          {cameras.length === 0 ? (
            <Box color="average">No powered cameras in containment zones.</Box>
          ) : (
            cameras.map((c) => (
              <Box key={c.ref} mb={0.5}>
                <Button icon="video" content="View" mr={0.5} onClick={() => act('view_camera', { ref: c.ref })} />
                <Box inline bold>
                  {c.name}
                </Box>
                <Box inline color="label" ml={1}>
                  {c.area}
                </Box>
              </Box>
            ))
          )}
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
