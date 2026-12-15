/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

import { Button, Section, Stack } from 'tgui/components';
import { Pane } from 'tgui/layouts';
import { NowPlayingWidget, useAudio } from './audio';
import { chatRenderer } from './chat/renderer';
import { ChatPanel, ChatTabs } from './chat';
import { useGame } from './game';
import { Notifications } from './Notifications';
import { PingIndicator } from './ping';
import { ReconnectButton } from './reconnect';
import { SettingsPanel, useSettings } from './settings';

// Applies the chat-style dependent document look + renderer behavior.
// The chat style itself is scoped in styles/main.scss via the wrapper
// class rendered by the panel body below. The stat panel / window skin
// follows via setClientTheme (called from the settings middleware).
export const applyChatStyle = (chatStyle, theme) => {
  const style = chatStyle === 'old' ? 'old' : 'new';
  const light = theme === 'light';
  // Body background + font for the panel document. Light theme uses the
  // pale SCP surface; dark styles keep their terminal palette.
  const bg = light ? '#f2f1ee' : style === 'new' ? '#0a0a0c' : '#202020';
  document.body.style.backgroundColor = bg;
  document.documentElement.style.backgroundColor = bg;
  if (style === 'new') {
    document.body.style.fontFamily = "'Consolas', 'Courier New', monospace";
    document.documentElement.style.fontFamily =
      "'Consolas', 'Courier New', monospace";
  } else {
    document.body.style.removeProperty('font-family');
    document.documentElement.style.removeProperty('font-family');
  }
  // Goonchat-style growth of repeated combat/localchat messages
  chatRenderer.fontGrowth = style === 'new';
};

export const Panel = (props, context) => {
  // IE8-10: Needs special treatment due to missing Flex support
  if (Byond.IS_LTE_IE10) {
    return <HoboPanel />;
  }
  const audio = useAudio(context);
  const settings = useSettings(context);
  const game = useGame(context);
  const chatStyle = settings.chatStyle === 'old' ? 'old' : 'new';
  applyChatStyle(chatStyle, settings.theme);
  if (process.env.NODE_ENV !== 'production') {
    const { useDebug, KitchenSink } = require('tgui/debug');
    const debug = useDebug(context);
    if (debug.kitchenSink) {
      return <KitchenSink panel />;
    }
  }
  return (
    <Pane theme={settings.theme} className={'chat-style-' + chatStyle}>
      <Stack fill vertical>
          <Stack.Item>
            <Section fitted>
              <Stack mr={1} align="center">
                <Stack.Item grow overflowX="auto">
                  <ChatTabs />
                </Stack.Item>
                <Stack.Item>
                  <PingIndicator />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    color="grey"
                    selected={audio.visible}
                    icon="music"
                    tooltip="Music player"
                    tooltipPosition="bottom-start"
                    onClick={() => audio.toggle()}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon={settings.visible ? 'times' : 'cog'}
                    selected={settings.visible}
                    tooltip={
                      settings.visible ? 'Close settings' : 'Open settings'
                    }
                    tooltipPosition="bottom-start"
                    onClick={() => settings.toggle()}
                  />
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          {audio.visible && (
            <Stack.Item>
              <Section>
                <NowPlayingWidget />
              </Section>
            </Stack.Item>
          )}
          {settings.visible && (
            <Stack.Item>
              <SettingsPanel />
            </Stack.Item>
          )}
          <Stack.Item grow>
            <Section fill fitted position="relative">
              <Pane.Content scrollable>
                <ChatPanel lineHeight={settings.lineHeight} />
              </Pane.Content>
              <Notifications>
                {game.connectionLostAt && (
                  <Notifications.Item rightSlot={<ReconnectButton />}>
                    You are either AFK, experiencing lag or the connection has
                    closed.
                  </Notifications.Item>
                )}
                {game.roundRestartedAt && (
                  <Notifications.Item>
                    The connection has been closed because the server is
                    restarting. Please wait while you automatically reconnect.
                  </Notifications.Item>
                )}
              </Notifications>
            </Section>
          </Stack.Item>
        </Stack>
        {chatStyle === 'new' && settings.theme !== 'light' && (
          <>
            <div className="ChatTerminal__scanlines" />
            <div className="ChatTerminal__vignette" />
          </>
        )}
    </Pane>
  );
};

const HoboPanel = (props, context) => {
  const settings = useSettings(context);
  const chatStyle = settings.chatStyle === 'old' ? 'old' : 'new';
  applyChatStyle(chatStyle, settings.theme);
  return (
    <Pane theme={settings.theme} className={'chat-style-' + chatStyle}>
      <Pane.Content scrollable>
        <Button
          style={{
            position: 'fixed',
            top: '1em',
            right: '2em',
            'z-index': 1000,
          }}
          selected={settings.visible}
          onClick={() => settings.toggle()}>
          Settings
        </Button>
        {(settings.visible && <SettingsPanel />) || (
          <ChatPanel lineHeight={settings.lineHeight} />
        )}
      </Pane.Content>
    </Pane>
  );
};
