import { useEffect, useRef } from 'react';
import { Box } from 'tgui-core/components';
import { addScrollableNode, removeScrollableNode } from 'tgui-core/events';

export const ScrollableBox = (props) => {
  const { children, ...rest } = props;
  const node = useRef(null);
  useEffect(() => {
    const self = node.current;
    if (self) {
      addScrollableNode(self);
    }
    return () => {
      if (self) {
        removeScrollableNode(self);
      }
    };
  }, []);

  return (
    <Box ref={node} {...rest}>
      {children}
    </Box>
  );
};
