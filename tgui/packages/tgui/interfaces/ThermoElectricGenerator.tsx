import { useBackend } from '../backend';
import { Box, Section, LabeledList } from '../components';
import { Window } from '../layouts';

type CirculatorData = {
  temperature: number;
  pressure: number;
};

type TegData = {
  last_power_output: number;
  powernet: boolean;
  cold_data: CirculatorData;
  hot_data: CirculatorData;
};

export const ThermoElectricGenerator = (props, context) => {
  const { data } = useBackend<TegData>(context);
  const {
    last_power_output = 0,
    powernet = false,
    cold_data = { temperature: 0, pressure: 0 },
    hot_data = { temperature: 0, pressure: 0 },
  } = data;

  return (
    <Window width={420} height={320}>
      <Window.Content>
        <Section title="Thermoelectric Generator">
          {!powernet && (
            <Box color="bad">Unable to connect to the power network.</Box>
          )}
          <LabeledList>
            <LabeledList.Item label="Output">
              {last_power_output} W
            </LabeledList.Item>
            <LabeledList.Item label="Hot Loop">
              {hot_data.temperature} K / {hot_data.pressure} kPa
            </LabeledList.Item>
            <LabeledList.Item label="Cold Loop">
              {cold_data.temperature} K / {cold_data.pressure} kPa
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
