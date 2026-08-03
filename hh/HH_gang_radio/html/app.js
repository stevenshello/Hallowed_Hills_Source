const panel = document.getElementById('radioPanel');
const channel = document.getElementById('radioChannel');
const count = document.getElementById('radioCount');
const members = document.getElementById('radioMembers');

function setRoster(data) {
  const payload = data || {};
  const list = Array.isArray(payload.members) ? payload.members : [];

  if (!payload.active || !payload.channel) {
    panel.classList.add('hidden');
    members.innerHTML = '';
    count.textContent = '0';
    return;
  }

  channel.textContent = `Channel ${payload.channel}`;
  count.textContent = String(list.length);
  members.innerHTML = '';

  list.forEach((member) => {
    const row = document.createElement('div');
    row.className = `radio-member${member && member.talking ? ' talking' : ''}`;

    const dot = document.createElement('span');
    dot.className = 'radio-dot';

    const name = document.createElement('span');
    name.textContent = member && member.name ? member.name : 'Unknown';

    row.appendChild(dot);
    row.appendChild(name);
    members.appendChild(row);
  });

  panel.classList.remove('hidden');
}

window.addEventListener('message', (event) => {
  const message = event.data || {};
  if (message.action !== 'gangRadioRoster') return;
  setRoster(message.data);
});
