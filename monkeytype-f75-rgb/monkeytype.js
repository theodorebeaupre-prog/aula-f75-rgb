(() => {
  const host = document.createElement('div');
  const ui = host.attachShadow({ mode: 'closed' });
  ui.innerHTML = `
    <style>
      :host {position:fixed;bottom:16px;right:16px;z-index:1000}
      button {font:600 13px system-ui;color:#eaf5ff;background:#172b45;
        border:1px solid #4e85c5;border-radius:8px;padding:9px 12px;cursor:pointer}
      button:focus-visible {outline:2px solid #80bfff;outline-offset:3px}
      button:disabled {opacity:.65;cursor:wait}
      output {display:block;color:#eaf5ff;background:#172b45;font:13px system-ui;
        padding:8px;max-width:260px;margin-top:5px;border-radius:6px}
      output:empty {display:none}
    </style>
    <button type="button" aria-pressed="false">Connecter le F75 RGB</button>
    <output aria-live="polite"></output>
  `;
  document.body.append(host);
  const button = ui.querySelector('button');
  const status = ui.querySelector('output');
  const hid = navigator.hid;
  let session;

  function nextCharacter() {
    if (document.hidden || !document.hasFocus()) return null;
    const word = document.querySelector('#words .word.active');
    const input = document.getElementById('wordsInput');
    if (!word?.getClientRects().length || !input || document.activeElement !== input) return null;
    const letters = [...word.querySelectorAll(':scope > letter:not(.invisible)')];
    const letter = letters.find(item =>
      item.dataset.uiState === 'untyped' ||
      (!item.dataset.uiState && !item.matches('.correct, .incorrect, .extra, .dead')));
    if (!letter) return letters.length ? ' ' : null;
    if (letter.matches('.nlChar, [data-ui-variant="newline"]')) return '\n';
    if (letter.matches('.tabChar, [data-ui-variant="tab"]')) return '\t';
    const arrow = letter.querySelector('i');
    if (arrow) {
      const arrows = { left: '←', right: '→', up: '↑', down: '↓' };
      return Object.keys(arrows).map(direction =>
        arrow.classList.contains(`fa-arrow-${direction}`) ? arrows[direction] : null).find(Boolean) ?? null;
    }
    return letter.textContent;
  }

  const wait = () => new Promise(resolve => setTimeout(resolve, 50));

  async function render(current) {
    while (!current.stopped) {
      const char = nextCharacter();
      if (char !== null) {
        if (!current.inDirectMode) {
          current.inDirectMode = true;
          await F75.toggle(current.device, true);
        }
        if (!current.stopped) {
          await current.device.sendFeatureReport(6, F75.frameFor(char));
        }
      } else if (current.inDirectMode) {
        await F75.toggle(current.device, false);
        current.inDirectMode = false;
      }
      await wait();
    }
  }

  async function close(current) {
    if (current.inDirectMode && current.device.opened) await F75.toggle(current.device, false);
    if (current.device.opened) await current.device.close();
  }

  async function start() {
    const devices = await hid.requestDevice({ filters: [{ vendorId: 0x258a, productId: 0x010c }] });
    if (devices.length === 0) return;
    const device = devices.find(item => F75.supportsRGB(item.collections));
    if (!device) throw new Error('Interface RGB absente. Vérifie le mode USB filaire.');
    await device.open();

    const current = { device, stopped: false, inDirectMode: false };
    session = current;
    button.textContent = 'F75 RGB connecté · arrêter';
    button.setAttribute('aria-pressed', 'true');
    status.textContent = 'Clique dans le test pour éclairer la prochaine touche.';
    current.done = render(current)
      .catch(() => { status.textContent = 'Connexion RGB interrompue. Reconnecte le F75.'; })
      .finally(async () => {
        try {
          await close(current);
        } finally {
          session = undefined;
          button.textContent = 'Connecter le F75 RGB';
          button.setAttribute('aria-pressed', 'false');
        }
      })
      .catch(() => { status.textContent = 'Le F75 s’est déconnecté.'; });
  }

  button.addEventListener('click', async () => {
    button.disabled = true;
    status.textContent = '';
    try {
      if (session) {
        session.stopped = true;
        await session.done;
      } else if (hid) {
        await start();
      } else {
        status.textContent = 'WebHID est indisponible. Ouvre Monkeytype dans Chrome.';
      }
    } catch (error) {
      status.textContent = error instanceof Error ? error.message : 'Connexion au F75 impossible.';
    } finally {
      button.disabled = false;
    }
  });

  hid?.addEventListener('disconnect', event => {
    if (session?.device === event.device) {
      session.stopped = true;
      status.textContent = 'Le F75 s’est déconnecté.';
    }
  });
  window.addEventListener('pagehide', () => {
    if (session) session.stopped = true;
  });
})();
