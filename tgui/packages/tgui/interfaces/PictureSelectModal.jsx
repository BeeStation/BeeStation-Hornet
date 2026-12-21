import { Button, Icon, Image, Section } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

export const PictureSelectModal = (_) => {
  const { data, act } = useBackend();
  const { title, pictures = [], button_text } = data;
  return (
    <Window theme="generic-yellow" title={title} width={400} height={500}>
      <Window.Content scrollable>
        {pictures.map((picture) => (
          <Section
            title={
              <>
                <Icon name="camera" /> {picture.name}
              </>
            }
            key={picture.ref}
            buttons={
              <Button
                content={button_text}
                color="green"
                onClick={() => act('submit', { entry: picture.ref })}
              />
            }
            style={{ overflow: 'auto' }}
          >
            <Image
              fixBlur={false}
              mt={1}
              src={picture.path}
              style={{ float: 'left', margin: '0.5em', marginTop: '0' }}
            />
            <span style={{ display: 'inline-block' }}>{picture.desc}</span>
          </Section>
        ))}
      </Window.Content>
    </Window>
  );
};
