const app = document.getElementById('app');

let links = {
  discord: '',
  rules: '',
  report: ''
};

function postNui(eventName, data = {}) {
  return fetch(`https://${GetParentResourceName()}/${eventName}`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json; charset=UTF-8',
    },
    body: JSON.stringify(data)
  }).catch(() => {});
}

function setText(id, value) {
  const el = document.getElementById(id);
  if (el) el.textContent = value ?? '';
}

function openExternal(url) {
  if (!url) return;

  try {
    if (typeof window.invokeNative === 'function') {
      window.invokeNative('openUrl', url);
    } else {
      window.open(url, '_blank');
    }
  } catch (e) {
    console.log('Could not open external URL:', e);
  }
}

function hydrate(data = {}) {
  const player = data.player || {};
  const stats = data.stats || {};

  links = data.links || links;

  setText('terminalName', data.terminalName || 'Hallowed Hills City Network');
  setText('subtitle', data.subtitle || 'Emergency / Civilian Session Terminal');
  setText('playerIdTop', `ID ${player.id ?? 0}`);
  setText('onlineTop', `${stats.online ?? 0} Players`);

  setText('playerName', player.name || 'Citizen');
  setText('playerSmall', `${player.job || 'Civilian'} access confirmed. Session connected to ${data.serverName || 'Hallowed Hills'} RP.`);

  setText('statName', player.name || 'Citizen');
  setText('statJob', player.job || 'Civilian');
  setText('statCash', player.cash || '$0');
  setText('statBank', player.bank || '$0');
}

function openMenu(data) {
  hydrate(data);
  app.classList.remove('hidden');
}

function closeMenu() {
  app.classList.add('hidden');
}

function handleAction(action, urlKey) {
  if (!action) return;

  if (urlKey && links[urlKey]) {
    openExternal(links[urlKey]);
  }

  postNui('action', { action });
}

document.addEventListener('click', (event) => {
  const button = event.target.closest('[data-action]');
  if (!button) return;

  handleAction(button.dataset.action, button.dataset.urlKey);
});

document.addEventListener('keydown', (event) => {
  if (event.key === 'Escape') {
    postNui('close');
  }
});

function updateStats(data = {}) {
  if (typeof data.online !== 'undefined') {
    setText('onlineTop', `${data.online ?? 0} Players`);
  }
}

window.addEventListener('message', (event) => {
  const message = event.data || {};

  if (message.action === 'open') {
    openMenu(message.data || {});
  }

  if (message.action === 'close') {
    closeMenu();
  }

  if (message.action === 'updateStats') {
    updateStats(message.data || {});
  }
});
