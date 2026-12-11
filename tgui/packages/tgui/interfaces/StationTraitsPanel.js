import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

const TYPE_COLORS = {
  Positive: '#44ff44',
  Neutral: '#d4a017',
  Negative: '#cc2222',
};

export const StationTraitsPanel = (props, context) => {
  const { act, data } = useBackend(context);
  const current = data.current_traits || [];

  return (
    <Window title="Station Traits" width={520} height={600}>
      <Window.Content scrollable>
        <Section title="Active Station Traits">
          {current.length === 0 ? (
            <Box style={{ color: '#6a6a70' }}>
              No station traits are active this round.
            </Box>
          ) : (
            current.map((trait) => (
              <Box
                key={trait.ref}
                mb={1}
                style={{
                  borderBottom: '1px solid #2a2a30',
                  paddingBottom: '4px',
                }}>
                <Box inline bold>
                  {trait.name}
                </Box>
                <Box
                  inline
                  ml={1}
                  style={{
                    color: TYPE_COLORS[trait.type] || '#c8c8c8',
                    fontSize: '10px',
                  }}>
                  ({trait.type})
                </Box>
                {trait.can_revert ? (
                  <Button
                    ml={1}
                    color="bad"
                    content="Revert"
                    onClick={() => act('revert', { ref: trait.ref })}
                  />
                ) : null}
              </Box>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
