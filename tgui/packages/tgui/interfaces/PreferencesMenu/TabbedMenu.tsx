import { ComponentProps, PropsWithChildren, ReactNode, useRef } from 'react';
import { CollapsibleSection } from 'tgui/interfaces/common/CollapsibleSection';
import { Box, Button, Flex, Stack } from 'tgui-core/components';

type TabbedMenuProps = {
  categoryEntries: [string, ReactNode][];
  categoryScales: Record<string, string>;
  contentProps?: ComponentProps<typeof Flex>;
};

export function TabbedMenu(props: TabbedMenuProps & PropsWithChildren) {
  const sectionRef = useRef<HTMLDivElement>(null);
  const categoryRefs = useRef<Record<string, HTMLDivElement | null>>({});

  return (
    <Stack vertical fill>
      {props.children && (
        <Stack.Item position="relative">{props.children}</Stack.Item>
      )}
      {props.categoryEntries?.length > 1 && (
        <Stack.Item>
          <Stack fill px={5}>
            {props.categoryEntries.map(([category]) => (
              <Stack.Item key={category} grow basis="content">
                <Button
                  align="center"
                  fontSize="1.2em"
                  fluid
                  onClick={() => {
                    const offsetTop = categoryRefs.current[category]?.offsetTop;
                    if (offsetTop === undefined) {
                      return;
                    }

                    const currentSection = sectionRef.current;
                    if (!currentSection) {
                      return;
                    }

                    currentSection.scrollTop = offsetTop;
                  }}
                >
                  {category}
                </Button>
              </Stack.Item>
            ))}
          </Stack>
        </Stack.Item>
      )}

      <Stack.Item
        grow
        ref={sectionRef}
        position="relative"
        overflowY="scroll"
        {...props.contentProps}
      >
        <Flex direction="row" px={2} wrap="wrap">
          {props.categoryEntries.map(([category, children]) => (
            <Flex.Item
              grow
              basis={props.categoryScales[category] || '45%'}
              minWidth={'500px'}
              px={1}
              py={2}
              key={category}
              ref={(element: HTMLDivElement | null) => {
                categoryRefs.current[category] = element;
              }}
            >
              <CollapsibleSection
                minWidth="200px"
                fill
                title={
                  <Box inline fontSize={1.3}>
                    {category}
                  </Box>
                }
                sectionKey={category}
              >
                {children}
              </CollapsibleSection>
            </Flex.Item>
          ))}
        </Flex>
      </Stack.Item>
    </Stack>
  );
}
