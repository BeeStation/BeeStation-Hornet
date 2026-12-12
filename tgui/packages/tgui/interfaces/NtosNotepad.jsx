import { useState } from 'react';
import { Floating } from 'tgui-core/components';

import { useBackend } from '../backend';
import { BufferedTextArea, Button, Section, Stack } from '../components';
import { NtosWindow } from '../layouts';

export const NtosNotepad = (props) => {
  const { act, data } = useBackend();
  const { note, has_paper, has_printer } = data;
  const [menuKey, setMenuKey] = useState(0);
  const closeMenu = () => setMenuKey(menuKey + 1);

  return (
    <NtosWindow width={400} height={600}>
      <NtosWindow.Content>
        <Section
          title={'Notes'}
          buttons={
            <Floating
              key={menuKey}
              placement="bottom-start"
              content={
                (
                  <div className="options_modal">
                    <Stack vertical>
                      <Button.Input
                        fluid
                        content="Save as Log"
                        defaultValue="new_log"
                        onCommit={(e, value) => {
                          act('PRG_savelog', { log_name: value });
                          closeMenu();
                        }}
                      />
                      {!!has_paper && (
                        <Button
                          fluid
                          content="Show Scanned Paper"
                          onClick={() => {
                            act('ShowPaper');
                            closeMenu();
                          }}
                        />
                      )}
                      {!!has_printer && (
                        <Button
                          fluid
                          content="Print Note"
                          onClick={(e, note) => {
                            act('PrintNote', { print: note });
                            closeMenu();
                          }}
                        />
                      )}
                    </Stack>
                  </div>
                ) || null
              }
            >
              <div style={{ display: 'inline-block' }}>
                <Button icon="cog" content="File Options" ml={0.5} />
              </div>
            </Floating>
          }
          fill
          fitted
        >
          <BufferedTextArea
            fluid
            style={{ height: '100%' }}
            backgroundColor="black"
            textColor="white"
            value={note}
            updateValue={(value) => act('UpdateNote', { newnote: value })}
          />
        </Section>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
