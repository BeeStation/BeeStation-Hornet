/**
 * @file
 * @copyright 2020 Aleksej Komarov
 * @license MIT
 */

// Themes
import './styles/main.scss';
import './styles/themes/abductor.scss';
import './styles/themes/admin.scss';
import './styles/themes/cardboard.scss';
import './styles/themes/cardtable.scss';
import './styles/themes/clockwork.scss';
import './styles/themes/computer.scss';
import './styles/themes/elevator.scss';
import './styles/themes/hackerman.scss';
import './styles/themes/login.scss';
import './styles/themes/malfunction.scss';
import './styles/themes/narsie.scss';
import './styles/themes/neutral.scss';
import './styles/themes/ntos.scss';
import './styles/themes/wizard.scss';
import './styles/themes-ntos/ntos-colors.scss';
import './styles/themes-ntos/default.scss';
import './styles/themes-ntos/dark.scss';
import './styles/themes-ntos/light.scss';
import './styles/themes-ntos/red.scss';
import './styles/themes-ntos/orange.scss';
import './styles/themes-ntos/yellow.scss';
import './styles/themes-ntos/olive.scss';
import './styles/themes-ntos/green.scss';
import './styles/themes-ntos/teal.scss';
import './styles/themes-ntos/blue.scss';
import './styles/themes-ntos/violet.scss';
import './styles/themes-ntos/purple.scss';
import './styles/themes-ntos/pink.scss';
import './styles/themes-ntos/brown.scss';
import './styles/themes-ntos/grey.scss';
import './styles/themes-ntos/clown-pink.scss';
import './styles/themes-ntos/clown-yellow.scss';
import './styles/themes-ntos/hackerman.scss';
import './styles/themes/generic.scss';
import './styles/themes/generic-yellow.scss';
import './styles/themes/paper.scss';
import './styles/themes/retro.scss';
import './styles/themes/spooky.scss';
import './styles/themes/syndicate.scss';
import './styles/themes/thinktronic-classic.scss';
import './styles/themes/plant_menu.scss';

import { perf } from 'common/perf';
import { setupGlobalEvents } from 'tgui-core/events';
import { captureExternalLinks } from 'tgui-core/links';
import { setupHotReloading } from 'tgui-dev-server/link/client.cjs';

import { App } from './App';
import { setGlobalStore } from './backend';
import { setupHotKeys } from './hotkeys';
import { render } from './renderer';
import { configureStore } from './store';

perf.mark('inception', window.performance?.timeOrigin);
perf.mark('init');

const store = configureStore();

function setupApp() {
  // Delay setup
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', setupApp);
    return;
  }

  setGlobalStore(store);

  setupGlobalEvents();
  setupHotKeys();
  captureExternalLinks();

  store.subscribe(() => render(<App />));

  // Dispatch incoming messages as store actions
  Byond.subscribe((type, payload) => store.dispatch({ type, payload }));

  // Enable hot module reloading
  if (module.hot) {
    setupHotReloading();
    module.hot.accept(['./debug', './layouts', './routes', './App'], () => {
      render(<App />);
    });
  }
}

setupApp();
