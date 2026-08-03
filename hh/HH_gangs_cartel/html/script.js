const appEl = document.getElementById('app');
const overlayEl = document.getElementById('overlay');
const summaryEl = document.getElementById('summary');
const tabsEl = document.getElementById('tabs');
const contentEl = document.getElementById('content');
const footerEl = document.getElementById('footer');
const headerSubEl = document.getElementById('headerSub');
const closeButtonEl = document.getElementById('closeButton');

const PERMISSION_KEYS = [
  'invite',
  'set_freq',
  'set_ranks',
  'manage_storage',
  'start_mission',
  'capture_zone'
];

const TASK_DEFS = [
  { key: 'members', label: 'Recruit members', target: 5 },
  { key: 'cash', label: 'Gang bank deposits', target: 50000 },
  { key: 'zone_income', label: 'Zone income total', target: 50000 }
];

const state = {
  gang: null,
  invites: [],
  activeTab: 'overview',
  mode: 'enhanced'
};

function nui(action, payload) {
  return fetch(`https://${GetParentResourceName()}/${action}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(payload || {})
  }).catch(() => null);
}

function escapeHtml(value) {
  return String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function fmtMoney(value) {
  const num = Number(value || 0);
  return `$${num.toLocaleString()}`;
}

function fmtDateTime(value) {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return String(value);
  return date.toLocaleString();
}

function showConfirmDialog({ title, message, confirmText = 'Confirm', cancelText = 'Cancel', danger = false, onConfirm }) {
  const existing = document.querySelector('.confirm-layer');
  if (existing) existing.remove();

  const layer = document.createElement('div');
  layer.className = 'confirm-layer';
  layer.innerHTML = `
    <div class="confirm-dialog" role="dialog" aria-modal="true">
      <h3>${escapeHtml(title)}</h3>
      <p>${escapeHtml(message)}</p>
      <div class="confirm-actions">
        <button class="btn" type="button" data-confirm-cancel>${escapeHtml(cancelText)}</button>
        <button class="btn ${danger ? 'warn' : 'primary'}" type="button" data-confirm-ok>${escapeHtml(confirmText)}</button>
      </div>
    </div>
  `;

  const close = () => layer.remove();
  layer.addEventListener('click', (event) => {
    if (event.target === layer) close();
  });

  layer.querySelector('[data-confirm-cancel]')?.addEventListener('click', close);
  layer.querySelector('[data-confirm-ok]')?.addEventListener('click', () => {
    close();
    if (typeof onConfirm === 'function') onConfirm();
  });

  appEl.appendChild(layer);
}

function toSafeId(value) {
  return String(value ?? '').replace(/[^a-zA-Z0-9_-]/g, '_');
}

function rankEntries() {
  const ranks = state.gang?.ranks || {};

  // If Lua encoded ranks as a JSON array, JS indexes start at 0.
  // Convert back to the server's 1-based rank ids.
  if (Array.isArray(ranks)) {
    return ranks
      .map((v, idx) => ({ id: Number(idx) + 1, ...(v || {}) }))
      .filter((r) => Number.isFinite(r.id))
      .sort((a, b) => a.id - b.id);
  }

  return Object.entries(ranks)
    .map(([k, v]) => ({ id: Number(k), ...(v || {}) }))
    .filter((r) => Number.isFinite(r.id))
    .sort((a, b) => a.id - b.id);
}

function rankName(rankId) {
  const rank = rankEntries().find((r) => r.id === Number(rankId));
  return rank?.name || `Rank ${rankId}`;
}

function playerRank() {
  return Number(state.gang?.playerRank || 999);
}

function playerPerms() {
  const myRank = rankEntries().find((r) => r.id === playerRank());
  return myRank?.perms || {};
}

function can(permission) {
  if (!state.gang) return false;
  if (playerRank() === 1) return true;
  return playerPerms()[permission] === true;
}

function canManageMember(memberRank) {
  const me = playerRank();
  const target = Number(memberRank);
  if (me === 1) return target !== 1;
  if (!can('set_ranks')) return false;
  return me < target;
}

function ownerName() {
  const members = Object.entries(state.gang?.members || {}).map(([citizenid, member]) => ({ citizenid, ...member }));
  const owner = members.find((m) => Number(m.rank) === 1);
  return owner?.name || 'Unknown';
}

function show(open) {
  appEl.classList.toggle('hidden', !open);
  overlayEl.classList.toggle('hidden', !open);
}

function closeApp() {
  show(false);
  nui('close', {});
}

function openApp(gang, invites, mode) {
  state.gang = gang || null;
  state.invites = invites || [];
  state.mode = mode || 'enhanced';
  state.activeTab = state.gang ? 'overview' : 'create';
  show(true);
  render();
}

function setTab(tabId) {
  state.activeTab = tabId;
  render();
}

function renderSummary() {
  if (!state.gang) {
    summaryEl.innerHTML = '';
    return;
  }

  const progression = state.gang.progression || {};
  const level = Math.max(1, Number(progression.level || 1));
  const totalXp = Math.max(0, Number(progression.xp || 0));
  const baseXp = Math.max(1, Number(progression.levelBaseXp || 100));
  const stepXp = Math.max(0, Number(progression.levelStepXp || 50));
  const computedTotalBeforeLevel = ((level - 1) * (2 * baseXp + ((level - 2) * stepXp))) / 2;
  const xpIntoLevelRaw = progression.xpIntoLevel ?? (totalXp - computedTotalBeforeLevel);
  const xpIntoLevel = Math.max(0, Number(xpIntoLevelRaw || 0));
  const nextReqRaw = progression.nextLevelRequirement ?? progression.nextLevelXp;
  const computedNextReq = baseXp + ((level - 1) * stepXp);
  const nextLevelRequirement = Math.max(1, Number(nextReqRaw || 0) > 0 ? Number(nextReqRaw) : Number(computedNextReq));
  const points = Number(progression.pointsAvailable || 0);

  const totalMembers = Object.keys(state.gang.members || {}).length;
  const tasksCompleteForOfficial = TASK_DEFS.every((task) => progressForTask(task.key) >= task.target);
  const isOfficial = Boolean(state.gang.official) || tasksCompleteForOfficial;
  const officialBadge = isOfficial
    ? '<span class="badge ok">Official</span>'
    : '<span class="badge warn">Unofficial</span>';

  summaryEl.innerHTML = `
    <div class="summary-card">
      <div class="summary-label">Gang</div>
      <div class="summary-value">${escapeHtml(state.gang.label)}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Owner</div>
      <div class="summary-value">${escapeHtml(ownerName())}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Members</div>
      <div class="summary-value">${totalMembers}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Status</div>
      <div class="summary-value">${officialBadge}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Gang Level</div>
      <div class="summary-value">${level}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Gang XP</div>
      <div class="summary-value">${xpIntoLevel.toLocaleString()} / ${nextLevelRequirement.toLocaleString()}</div>
    </div>
    <div class="summary-card">
      <div class="summary-label">Gang Points</div>
      <div class="summary-value">${points.toLocaleString()}</div>
    </div>
  `;
}

function renderTabs() {
  if (!state.gang) {
    tabsEl.innerHTML = '';
    return;
  }

  const baseTabs = [
    { id: 'overview', label: 'Overview' },
    { id: 'members', label: 'Members' },
    { id: 'tasks', label: 'Tasks' },
    { id: 'bank', label: 'Bank' },
    { id: 'activity', label: 'Activity' },
    { id: 'ranks', label: 'Ranks' }
  ];

  const tabs = state.mode === 'basic_overview' ? [baseTabs[0]] : baseTabs;
  if (!tabs.some((t) => t.id === state.activeTab)) {
    state.activeTab = tabs[0].id;
  }

  tabsEl.innerHTML = tabs
    .map((t) => `<button class="tab-btn ${state.activeTab === t.id ? 'active' : ''}" data-tab="${t.id}">${t.label}</button>`)
    .join('');

  tabsEl.querySelectorAll('[data-tab]').forEach((btn) => {
    btn.addEventListener('click', () => setTab(btn.dataset.tab));
  });
}

function renderCreateView() {
  headerSubEl.textContent = 'Create your gang or accept an invite.';

  const inviteRows = (state.invites || []).map((invite) => `
    <div class="section">
      <h3>${escapeHtml(invite.label)}</h3>
      <div class="row">
        <button class="btn primary" data-accept-invite="${escapeHtml(invite.id)}">Accept Invite</button>
      </div>
    </div>
  `).join('');

  contentEl.innerHTML = `
    <div class="section">
      <h3>Create Gang</h3>
      <div class="small">Cost: $75,000. Name must be 3-30 characters.</div>
      <div class="row">
        <input id="createGangLabel" type="text" maxlength="30" placeholder="Gang name" />
        <button id="createGangBtn" class="btn primary">Create</button>
      </div>
    </div>
    ${inviteRows || '<div class="section"><h3>Invites</h3><div class="small">No invites pending.</div></div>'}
  `;

  const createBtn = document.getElementById('createGangBtn');
  const labelInput = document.getElementById('createGangLabel');
  if (createBtn && labelInput) {
    createBtn.addEventListener('click', () => {
      const label = labelInput.value.trim();
      if (label.length < 3 || label.length > 30) {
        alert('Gang name must be between 3 and 30 characters.');
        return;
      }
      nui('createGang', { label });
    });
  }

  contentEl.querySelectorAll('[data-accept-invite]').forEach((btn) => {
    btn.addEventListener('click', () => {
      nui('acceptInvite', { gangId: Number(btn.dataset.acceptInvite) });
    });
  });

  footerEl.innerHTML = `<div class="small">Use /gang to reopen this app.</div><button class="btn" id="closeFooterBtn">Close</button>`;
  document.getElementById('closeFooterBtn')?.addEventListener('click', closeApp);
}

function renderOverviewTab() {
  const canSetFreq = can('set_freq');
  const canInvite = can('invite');

  return `
    <div class="section">
      <h3>Gang Details</h3>
      <div class="grid-2">
        <div><div class="small">Gang Name</div><div>${escapeHtml(state.gang.label)}</div></div>
        <div><div class="small">Your Rank</div><div>${escapeHtml(rankName(playerRank()))}</div></div>
        <div><div class="small">Frequency</div><div>${Number(state.gang.freq || 0)}</div></div>
        <div><div class="small">Bank</div><div>${fmtMoney(state.gang.bank || state.gang.cash || 0)}</div></div>
      </div>
    </div>

    <div class="section">
      <h3>Gang Frequency</h3>
      <div class="row">
        <input id="freqInput" type="number" min="100" max="999" value="${Number(state.gang.freq || 100)}" ${canSetFreq ? '' : 'disabled'} />
        <button class="btn primary" id="setFreqBtn" ${canSetFreq ? '' : 'disabled'}>Update Frequency</button>
      </div>
      ${canSetFreq ? '' : '<div class="small">Your rank cannot edit frequency.</div>'}
    </div>

    <div class="section">
      <h3>Invite Members</h3>
      <div class="grid-2">
        <div>
          <div class="small">Invite by Server ID</div>
          <div class="row">
            <input id="inviteIdInput" type="number" min="1" placeholder="Server ID" ${canInvite ? '' : 'disabled'} />
            <button class="btn" id="inviteByIdBtn" ${canInvite ? '' : 'disabled'}>Invite</button>
          </div>
        </div>
        <div>
          <div class="small">Invite by Character Name</div>
          <div class="row">
            <input id="inviteNameInput" type="text" placeholder="Firstname Lastname" ${canInvite ? '' : 'disabled'} />
            <button class="btn" id="inviteByNameBtn" ${canInvite ? '' : 'disabled'}>Invite</button>
          </div>
        </div>
      </div>
      ${canInvite ? '' : '<div class="small">Your rank cannot send invites.</div>'}
    </div>

    ${state.mode === 'basic_overview' ? `
      <div class="section">
        <h3>Management Mode</h3>
        <div class="row">
          <button class="btn primary" id="switchEnhancedBtn">Open Full Management</button>
        </div>
      </div>
    ` : ''}
  `;
}

function renderMembersTab() {
  const members = Object.entries(state.gang.members || {})
    .map(([citizenid, member]) => ({ citizenid, ...member }))
    .sort((a, b) => Number(a.rank) - Number(b.rank));

  const rankOptions = rankEntries();

  const cards = members.map((member) => {
    const editable = canManageMember(member.rank);
    const options = rankOptions
      .map((r) => `<option value="${r.id}" ${Number(member.rank) === r.id ? 'selected' : ''}>${escapeHtml(r.name)}</option>`)
      .join('');
    const selectId = `rank_select_${toSafeId(member.citizenid)}`;

    return `
      <div class="member-card">
        <div class="member-meta">
          <div class="member-name">${escapeHtml(member.name || member.citizenid)}</div>
          <div class="member-sub">Citizen ID: ${escapeHtml(member.citizenid)}</div>
          <div class="member-sub">Current Rank: ${escapeHtml(rankName(member.rank))}</div>
          <div class="member-sub">Status: ${member.online ? 'Online' : 'Offline'}</div>
        </div>
        <div class="member-actions">
          <select id="${selectId}" data-rank-target="${escapeHtml(member.citizenid)}" ${editable ? '' : 'disabled'}>${options}</select>
          <div class="inline-actions">
            <button class="btn" data-promote="${escapeHtml(member.citizenid)}" ${editable ? '' : 'disabled'}>Promote</button>
            <button class="btn" data-demote="${escapeHtml(member.citizenid)}" ${editable ? '' : 'disabled'}>Demote</button>
          </div>
          <div class="inline-actions">
            <button class="btn primary" data-save-rank="${escapeHtml(member.citizenid)}" ${editable ? '' : 'disabled'}>Save Rank</button>
            <button class="btn warn" data-kick-member="${escapeHtml(member.citizenid)}" ${editable ? '' : 'disabled'}>Kick</button>
          </div>
        </div>
      </div>
    `;
  }).join('');

  return `
    <div class="section">
      <h3>Member Management</h3>
      <div class="small">Promote, demote, and remove members. You can only manage lower ranks.</div>
      <div style="margin-top:10px;">${cards || '<div class="small">No members found.</div>'}</div>
    </div>
  `;
}

function progressForTask(taskKey) {
  const tasks = state.gang.tasks || {};
  if (taskKey === 'members') {
    return Object.keys(state.gang.members || {}).length;
  }
  if (taskKey === 'cash') {
    return Number(state.gang.bank || state.gang.cash || 0);
  }
  const raw = tasks[taskKey];
  if (typeof raw === 'number') return raw;
  if (raw && typeof raw.current === 'number') return raw.current;
  return Number(raw || 0);
}

function renderTasksTab() {
  const items = TASK_DEFS.map((task) => {
    const current = progressForTask(task.key);
    const pct = Math.max(0, Math.min(100, Math.floor((current / task.target) * 100)));
    return `
      <div class="task-item">
        <div class="task-head">
          <span>${escapeHtml(task.label)}</span>
          <span>${current.toLocaleString()} / ${task.target.toLocaleString()} (${pct}%)</span>
        </div>
        <div class="task-bar"><div class="task-fill" style="width:${pct}%"></div></div>
      </div>
    `;
  }).join('');

  return `
    <div class="section">
      <h3>Gang Tasks</h3>
      <div class="small">Complete all tasks to become an official gang.</div>
      <div style="margin-top:10px;">${items}</div>
    </div>
  `;
}

function renderQuestLogTab() {
  const progression = state.gang.progression || {};
  const questLog = state.gang.questLog || {};
  const level = Math.max(1, Number(progression.level || 1));
  const totalXp = Math.max(0, Number(progression.xp || 0));
  const baseXp = Math.max(1, Number(progression.levelBaseXp || 100));
  const stepXp = Math.max(0, Number(progression.levelStepXp || 50));
  const computedTotalBeforeLevel = ((level - 1) * (2 * baseXp + ((level - 2) * stepXp))) / 2;
  const xpIntoLevelRaw = progression.xpIntoLevel ?? (totalXp - computedTotalBeforeLevel);
  const xpIntoLevel = Math.max(0, Number(xpIntoLevelRaw || 0));
  const nextReqRaw = progression.nextLevelRequirement ?? progression.nextLevelXp;
  const computedNextReq = baseXp + ((level - 1) * stepXp);
  const nextLevelRequirement = Math.max(1, Number(nextReqRaw || 0) > 0 ? Number(nextReqRaw) : Number(computedNextReq));
  const sections = ['daily', 'weekly', 'monthly'];

  const cards = sections.map((period) => {
    const entries = Array.isArray(questLog[period]) ? questLog[period] : [];
    const rows = entries.map((q) => {
      const progress = Number(q.progress || 0);
      const target = Math.max(1, Number(q.target || 1));
      const pct = Math.max(0, Math.min(100, Math.floor((progress / target) * 100)));
      return `
        <div class="task-item">
          <div class="task-head">
            <span>${escapeHtml(q.label || q.id || 'Quest')}</span>
            <span>${progress.toLocaleString()} / ${target.toLocaleString()} (${pct}%)</span>
          </div>
          <div class="task-bar"><div class="task-fill" style="width:${pct}%"></div></div>
          <div class="small">Rewards: +${Number(q.xpReward || 0)} XP, ${fmtMoney(Number(q.moneyReward || 0))} to player bank ${q.completed ? '(Completed)' : ''}</div>
        </div>
      `;
    }).join('');

    return `
      <div class="section">
        <h3>${period.charAt(0).toUpperCase() + period.slice(1)} Quests</h3>
        ${rows || '<div class="small">No quests assigned for this period.</div>'}
      </div>
    `;
  }).join('');

  return `
    <div class="section">
      <h3>Gang Progression</h3>
      <div class="small">
        Level ${level} |
        XP ${xpIntoLevel.toLocaleString()} / ${nextLevelRequirement.toLocaleString()} |
        Points Available ${Number(progression.pointsAvailable || 0).toLocaleString()}
      </div>
    </div>
    ${cards}
  `;
}

function renderBankTab() {
  const canWithdraw = can('manage_storage');
  return `
    <div class="section">
      <h3>Bank Management</h3>
      <div class="small">Current Balance: <strong>${fmtMoney(state.gang.bank || state.gang.cash || 0)}</strong></div>

      <div class="grid-2" style="margin-top:10px;">
        <div>
          <div class="small">Deposit</div>
          <div class="row">
            <input id="depositInput" type="number" min="1" placeholder="Amount" />
            <button class="btn primary" id="depositBtn">Deposit</button>
          </div>
        </div>
        <div>
          <div class="small">Withdraw</div>
          <div class="row">
            <input id="withdrawInput" type="number" min="1" placeholder="Amount" ${canWithdraw ? '' : 'disabled'} />
            <button class="btn" id="withdrawBtn" ${canWithdraw ? '' : 'disabled'}>Withdraw</button>
          </div>
          ${canWithdraw ? '' : '<div class="small">Your rank cannot withdraw.</div>'}
        </div>
      </div>
    </div>
  `;
}

function renderActivityTab() {
  const logs = Array.isArray(state.gang?.log) ? state.gang.log : [];
  const rows = logs.map((entry) => {
    const text = typeof entry === 'string' ? entry : (entry.entry || entry.text || '');
    const createdAt = typeof entry === 'object' ? (entry.created_at || entry.createdAt || entry.time) : '';
    return `
      <div class="activity-row">
        <div class="activity-dot"></div>
        <div class="activity-main">
          <div class="activity-text">${escapeHtml(text || 'Activity recorded')}</div>
          ${createdAt ? `<div class="activity-time">${escapeHtml(fmtDateTime(createdAt))}</div>` : ''}
        </div>
      </div>
    `;
  }).join('');

  return `
    <div class="section">
      <h3>Gang Activity</h3>
      <div class="activity-list">
        ${rows || '<div class="small">No activity logged yet.</div>'}
      </div>
    </div>
  `;
}

function renderRanksTab() {
  const rows = rankEntries().map((rank) => {
    const cells = PERMISSION_KEYS.map((permKey) => {
      const checked = rank.perms && rank.perms[permKey] === true;
      const editable = can('set_ranks') && !(playerRank() > 1 && rank.id === 1);
      return `
        <td class="permission-cell">
          <input type="checkbox" data-perm-rank="${rank.id}" data-perm-key="${permKey}" ${checked ? 'checked' : ''} ${editable ? '' : 'disabled'} />
        </td>
      `;
    }).join('');

    return `<tr><td>${escapeHtml(rank.name || `Rank ${rank.id}`)}</td>${cells}</tr>`;
  }).join('');

  return `
    <div class="section">
      <h3>Rank Permissions</h3>
      <div class="small">Set what each rank can do (invite, frequency, rank edits, storage, mission, capture).</div>
      ${can('set_ranks') ? '' : '<div class="small" style="margin-top:6px;">Your rank cannot edit permissions.</div>'}

      <div style="margin-top:10px; overflow:auto;">
        <table class="permission-grid">
          <thead>
            <tr>
              <th>Rank</th>
              ${PERMISSION_KEYS.map((k) => `<th>${k}</th>`).join('')}
            </tr>
          </thead>
          <tbody>${rows}</tbody>
        </table>
      </div>
    </div>
  `;
}

function renderGangView() {
  headerSubEl.textContent = 'Compact gang controls with members, tasks, finance, and rank permissions.';

  let html = '';
  if (state.activeTab === 'overview') html = renderOverviewTab();
  if (state.activeTab === 'members') html = renderMembersTab();
  if (state.activeTab === 'tasks') html = renderTasksTab();
  if (state.activeTab === 'bank') html = renderBankTab();
  if (state.activeTab === 'activity') html = renderActivityTab();
  if (state.activeTab === 'ranks') html = renderRanksTab();

  contentEl.innerHTML = html;

  document.getElementById('setFreqBtn')?.addEventListener('click', () => {
    const freq = Number(document.getElementById('freqInput')?.value || 0);
    if (freq < 100 || freq > 999) {
      alert('Frequency must be between 100 and 999.');
      return;
    }
    nui('setFreq', { freq });
  });

  document.getElementById('inviteByIdBtn')?.addEventListener('click', () => {
    const target = Number(document.getElementById('inviteIdInput')?.value || 0);
    if (!target || target < 1) {
      alert('Enter a valid server ID.');
      return;
    }
    nui('invite', { target });
  });

  document.getElementById('inviteByNameBtn')?.addEventListener('click', () => {
    const name = (document.getElementById('inviteNameInput')?.value || '').trim();
    if (name.length < 2) {
      alert('Enter a character name.');
      return;
    }
    nui('inviteByName', { name });
  });

  document.getElementById('switchEnhancedBtn')?.addEventListener('click', () => {
    nui('switchMode', { mode: 'enhanced' });
  });

  document.getElementById('depositBtn')?.addEventListener('click', () => {
    const amount = Number(document.getElementById('depositInput')?.value || 0);
    if (amount <= 0) {
      alert('Enter a valid deposit amount.');
      return;
    }
    nui('deposit', { amount });
  });

  document.getElementById('withdrawBtn')?.addEventListener('click', () => {
    const amount = Number(document.getElementById('withdrawInput')?.value || 0);
    const balance = Number(state.gang.bank || state.gang.cash || 0);
    if (amount <= 0) {
      alert('Enter a valid withdraw amount.');
      return;
    }
    if (amount > balance) {
      alert('Withdraw amount is larger than gang balance.');
      return;
    }
    nui('withdraw', { amount });
  });

  contentEl.querySelectorAll('[data-promote]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const citizenid = btn.dataset.promote;
      const sel = document.getElementById(`rank_select_${toSafeId(citizenid)}`);
      if (!sel) return;
      const next = Math.max(1, Number(sel.value) - 1);
      sel.value = String(next);
    });
  });

  contentEl.querySelectorAll('[data-demote]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const citizenid = btn.dataset.demote;
      const sel = document.getElementById(`rank_select_${toSafeId(citizenid)}`);
      if (!sel) return;
      const maxRank = Math.max(...rankEntries().map((r) => r.id), 4);
      const next = Math.min(maxRank, Number(sel.value) + 1);
      sel.value = String(next);
    });
  });

  contentEl.querySelectorAll('[data-save-rank]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const citizenid = btn.dataset.saveRank;
      const sel = document.getElementById(`rank_select_${toSafeId(citizenid)}`);
      if (!sel) return;
      const rank = Number(sel.value);
      nui('setMemberRankByCitizenId', { citizenid, rank });
    });
  });

  contentEl.querySelectorAll('[data-kick-member]').forEach((btn) => {
    btn.addEventListener('click', () => {
      const citizenid = btn.dataset.kickMember;
      if (!confirm(`Kick ${citizenid} from the gang?`)) return;
      nui('kickMember', { target: citizenid });
    });
  });

  contentEl.querySelectorAll('[data-perm-rank]').forEach((box) => {
    box.addEventListener('change', () => {
      const rankId = Number(box.dataset.permRank);
      const key = box.dataset.permKey;
      const value = box.checked === true;
      nui('setPermission', { rankId, key, value });
    });
  });

  footerEl.innerHTML = `
    <div class="small">Commands: /gang and /gangui</div>
    <div class="row" style="margin:0;">
      <button class="btn" id="refreshBtn">Refresh</button>
      <button class="btn" id="closeFooterBtn">Close</button>
      <button class="btn warn" id="leaveGangBtn">Leave Gang</button>
    </div>
  `;

  document.getElementById('refreshBtn')?.addEventListener('click', () => nui('getGangData', {}));
  document.getElementById('closeFooterBtn')?.addEventListener('click', closeApp);
  document.getElementById('leaveGangBtn')?.addEventListener('click', () => {
    showConfirmDialog({
      title: 'Leave Gang',
      message: 'Are you sure you want to leave this gang?',
      confirmText: 'Leave Gang',
      danger: true,
      onConfirm: () => nui('leaveGang', {})
    });
  });
}

function render() {
  renderSummary();
  renderTabs();

  if (!state.gang) {
    renderCreateView();
    return;
  }

  renderGangView();
}

window.addEventListener('message', (event) => {
  const data = event.data || {};

  if (data.type === 'open') {
    openApp(data.gang, data.invites, data.mode);
    return;
  }

  if (data.type === 'close') {
    closeApp();
    return;
  }

  if (data.type === 'updateGang') {
    state.gang = data.gang || null;
    render();
    return;
  }

  if (data.type === 'updateInvites') {
    state.invites = data.invites || [];
    render();
    return;
  }

  if (data.type === 'switchToEnhanced') {
    state.mode = 'enhanced';
    state.activeTab = 'overview';
    render();
  }
});

closeButtonEl?.addEventListener('click', closeApp);
overlayEl?.addEventListener('click', closeApp);
