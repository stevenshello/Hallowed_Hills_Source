const root = document.getElementById('killfeed');
let maxEntries = 8;

function addEntry(data = {}) {
  const killer = String(data.killer || 'Unknown');
  const victim = String(data.victim || 'Unknown');
  const weapon = String(data.weapon || 'weapon');
  const talentTag = String(data.talentTag || 'global.kill_feed');
  const hasTalent = Boolean(data.hasTalent);

  const tag = hasTalent ? `[${talentTag}]` : '[KILL]';
  const row = document.createElement('div');
  row.className = 'entry';
  row.innerHTML = `<span class="tag">${tag}</span><span class="killer"></span> <span class="weapon">eliminated</span> <span class="victim"></span> <span class="weapon">(${weapon})</span>`;
  row.querySelector('.killer').textContent = killer;
  row.querySelector('.victim').textContent = victim;

  root.appendChild(row);
  while (root.children.length > maxEntries) root.removeChild(root.firstChild);
}

window.addEventListener('message', (event) => {
  const msg = event.data || {};
  if (msg.action === 'setMax') maxEntries = Number((msg.data || {}).max) || 8;
  if (msg.action === 'add') addEntry(msg.data || {});
});