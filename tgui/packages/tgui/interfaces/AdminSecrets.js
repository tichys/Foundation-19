import { useBackend } from '../backend';
import { Box, Button, Section } from '../components';
import { Window } from '../layouts';

export const AdminSecrets = (props, context) => {
  const { act, data } = useBackend(context);
  const {
    categories = [],
    active_name,
    active_desc,
    items = [],
  } = data;

  return (
    <Window width={560} height={520} resizable>
      <Window.Content scrollable>
        <Section title="Admin Secrets">
          <Box color="label" mb={1}>
            The first rule of adminbuse is: you don't talk about the adminbuse.
          </Box>
          {categories.map((category) => (
            <Button
              key={category.ref}
              content={category.name}
              selected={category.name === active_name}
              onClick={() => act('category', { ref: category.ref })}
              mr={0.5}
              mb={0.5}
            />
          ))}
        </Section>
        {active_name ? (
          <Section title={active_name}>
            {active_desc ? (
              <Box color="label" mb={1}>
                {active_desc}
              </Box>
            ) : null}
            {items.length === 0 ? (
              <Box color="label">No available commands.</Box>
            ) : (
              items.map((item) => (
                <Box key={item.ref} mb={0.5}>
                  <Button
                    content={item.name}
                    onClick={() => act('execute', { ref: item.ref })}
                  />
                </Box>
              ))
            )}
          </Section>
        ) : null}
      </Window.Content>
    </Window>
  );
};
