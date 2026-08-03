let blips = {};
let locales = {};
let publicConfig = {};
let categories = [];
let presets = [];
let editingId = null;
let searchText = '';
let pendingDeleteId = null;

const $ = (id) => document.getElementById(id);

function nui(event, data = {}) {
    return fetch(`https://${GetParentResourceName()}/${event}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    }).then((res) => res.json()).catch(() => ({ ok: false, error: 'NUI callback failed.' }));
}

function showUI() {
    $('ui-container').classList.remove('hidden');
}

function hideUI() {
    $('ui-container').classList.add('hidden');
}

function notice(message, type = 'info') {
    const el = document.createElement('div');
    el.className = `toast ${type}`;
    el.textContent = message;
    document.body.appendChild(el);
    setTimeout(() => el.classList.add('leaving'), 2400);
    setTimeout(() => el.remove(), 2900);
}

function escapeHtml(value) {
    return String(value).replace(/[&<>'"]/g, (char) => ({
        '&': '&amp;', '<': '&lt;', '>': '&gt;', "'": '&#39;', '"': '&quot;'
    }[char]));
}

function asEntries() {
    return Object.entries(blips || {}).filter(([, blip]) => {
        if (!searchText) return true;
        const haystack = `${blip.name || ''} ${blip.category || ''} ${blip.sprite || ''} ${blip.color || ''}`.toLowerCase();
        return haystack.includes(searchText.toLowerCase());
    }).sort((a, b) => String(a[1].name || '').localeCompare(String(b[1].name || '')));
}

function setupCategories() {
    const select = $('blipCategory');
    select.innerHTML = '';
    categories = Array.isArray(categories) && categories.length ? categories : [
        { id: 'general', name: 'General', icon: '◆' },
        { id: 'other', name: 'Other', icon: '?' }
    ];

    for (const category of categories) {
        const option = document.createElement('option');
        option.value = category.id;
        option.textContent = `${category.icon || '◆'} ${category.name}`;
        select.appendChild(option);
    }

    $('categoryGroup').style.display = publicConfig.EnableCategories === false ? 'none' : 'block';
}

function setupPresets() {
    const wrap = $('presetButtons');
    wrap.innerHTML = '';
    presets = Array.isArray(presets) && presets.length ? presets : [
        { label: 'Custom', sprite: 1, color: 5, category: 'general' }
    ];

    presets.forEach((preset) => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'preset-btn';
        btn.innerHTML = `<strong>${escapeHtml(preset.label || 'Preset')}</strong><small>S${preset.sprite || 1} / C${preset.color ?? 5}</small>`;
        btn.addEventListener('click', () => applyPreset(preset));
        wrap.appendChild(btn);
    });
}

function applyPreset(preset) {
    $('blipSprite').value = preset.sprite || publicConfig.DefaultSprite || 1;
    $('blipColor').value = preset.color ?? publicConfig.DefaultColor ?? 5;
    $('blipSize').value = preset.size || publicConfig.DefaultSize || 0.85;
    if (preset.category && [...$('blipCategory').options].some(o => o.value === preset.category)) {
        $('blipCategory').value = preset.category;
    }
    if (!$('blipName').value.trim() && preset.label) $('blipName').value = preset.label;
    notice(`Preset loaded: ${preset.label || 'Custom'}`, 'info');
}

function renderList() {
    const list = $('blipsList');
    const entries = asEntries();
    $('blipsTitle').textContent = `Map Blips (${entries.length})`;
    list.innerHTML = '';

    if (!entries.length) {
        list.innerHTML = `<div class="empty">No blips found. Use <strong>Put Blip Here</strong> or <strong>Use Map Waypoint</strong> to create one.</div>`;
        return;
    }

    const grouped = {};
    for (const category of categories) grouped[category.id] = [];
    grouped.other = grouped.other || [];

    for (const [id, blip] of entries) {
        const categoryId = blip.category || publicConfig.DefaultCategory || 'general';
        if (!grouped[categoryId]) grouped.other.push([id, blip]);
        else grouped[categoryId].push([id, blip]);
    }

    if (publicConfig.EnableCategories === false) {
        for (const [id, blip] of entries) list.appendChild(createBlipCard(id, blip));
        return;
    }

    for (const category of categories) {
        const items = grouped[category.id] || [];
        if (!items.length) continue;
        const section = document.createElement('section');
        section.className = 'category-section';
        section.innerHTML = `<div class="category-title"><span>${category.icon || '◆'}</span><strong>${category.name}</strong><small>${items.length}</small></div>`;
        for (const [id, blip] of items) section.appendChild(createBlipCard(id, blip));
        list.appendChild(section);
    }
}

function createBlipCard(id, blip) {
    const coords = blip.coords ? `${Number(blip.coords.x).toFixed(2)}, ${Number(blip.coords.y).toFixed(2)}, ${Number(blip.coords.z).toFixed(2)}` : 'No coords';
    const card = document.createElement('article');
    card.className = 'blip-card';
    card.innerHTML = `
        <div class="sprite-pill">${blip.sprite || '?'}</div>
        <div class="blip-main">
            <h3>${escapeHtml(blip.name || 'Unnamed Blip')}</h3>
            <p>${escapeHtml(coords)}</p>
            <div class="chips">
                <span>Color ${blip.color ?? '-'}</span>
                <span>Size ${blip.size ?? '-'}</span>
                <span>${escapeHtml(blip.display || 'both')}</span>
                <span>${blip.visible === 'admins' ? 'Admins' : 'All'}</span>
            </div>
        </div>
        <div class="card-actions">
            <button class="secondary small" data-action="teleport">TP</button>
            <button class="secondary small" data-action="edit">Edit</button>
            <button class="danger-btn small" data-action="delete">Delete</button>
        </div>
    `;

    card.querySelector('[data-action="edit"]').addEventListener('click', () => editBlip(id));
    card.querySelector('[data-action="delete"]').addEventListener('click', () => deleteBlip(id));
    card.querySelector('[data-action="teleport"]').addEventListener('click', () => teleportBlip(id));
    return card;
}

function parseCoords() {
    const raw = $('blipCoords').value.trim();
    const parts = raw.split(',').map(part => Number(part.trim()));
    if (parts.length < 3 || parts.some(Number.isNaN)) return null;
    return { x: parts[0], y: parts[1], z: parts[2] };
}

function setCoords(coords, sourceLabel) {
    if (!coords || coords.ok === false) {
        notice((coords && coords.error) || 'Could not read coordinates.', 'error');
        return false;
    }
    $('blipCoords').value = `${Number(coords.x).toFixed(2)}, ${Number(coords.y).toFixed(2)}, ${Number(coords.z).toFixed(2)}`;
    if (!$('blipName').value.trim()) $('blipName').value = sourceLabel || 'New Blip';
    notice(`Coordinates set: ${sourceLabel || 'location'}`, 'success');
    return true;
}

function getFormData(allowMissingName = false) {
    const coords = parseCoords();
    if (!coords) {
        notice('Coordinates need to be x, y, z. Use Put Blip Here or Waypoint.', 'error');
        return null;
    }

    const name = $('blipName').value.trim();
    if (!name && !allowMissingName) {
        notice('Give the blip a name first.', 'error');
        return null;
    }

    const data = {
        name: name || 'Preview Blip',
        sprite: Number($('blipSprite').value || publicConfig.DefaultSprite || 1),
        color: Number($('blipColor').value || publicConfig.DefaultColor || 5),
        size: Number($('blipSize').value || publicConfig.DefaultSize || 0.85),
        coords,
        display: $('blipDisplay').value,
        visible: $('blipVisible').value,
        category: $('blipCategory').value || publicConfig.DefaultCategory || 'general',
        alwaysShowOnMinimap: $('blipAlwaysShowMinimap').checked,
        shortRange: !$('blipAlwaysShowMinimap').checked
    };

    const miniDistance = Number($('blipMinimapDistance').value);
    const pauseDistance = Number($('blipPauseDistance').value);
    if (miniDistance > 0) data.minimapDistance = miniDistance;
    if (pauseDistance > 0) data.pauseDistance = pauseDistance;
    if (editingId) data.id = editingId;

    return data;
}

function clearForm() {
    editingId = null;
    $('editingId').value = '';
    $('editorTitle').textContent = 'Create Blip';
    $('saveBlip').textContent = 'Save Blip To Map';
    $('blipName').value = '';
    $('blipSprite').value = publicConfig.DefaultSprite || 1;
    $('blipColor').value = publicConfig.DefaultColor ?? 5;
    $('blipSize').value = publicConfig.DefaultSize || 0.85;
    $('blipCoords').value = '';
    $('blipDisplay').value = 'both';
    $('blipVisible').value = 'all';
    $('blipAlwaysShowMinimap').checked = true;
    $('blipMinimapDistance').value = '';
    $('blipPauseDistance').value = '';
    if ($('blipCategory').options.length) $('blipCategory').value = publicConfig.DefaultCategory || 'general';
    nui('clearPreview');
}

function editBlip(id) {
    const blip = blips[id];
    if (!blip) return;
    editingId = id;
    $('editingId').value = id;
    $('editorTitle').textContent = `Editing #${id}`;
    $('saveBlip').textContent = 'Update Blip On Map';
    $('blipName').value = blip.name || '';
    $('blipSprite').value = blip.sprite || publicConfig.DefaultSprite || 1;
    $('blipColor').value = blip.color ?? publicConfig.DefaultColor ?? 5;
    $('blipSize').value = blip.size || publicConfig.DefaultSize || 0.85;
    $('blipCoords').value = blip.coords ? `${blip.coords.x}, ${blip.coords.y}, ${blip.coords.z}` : '';
    $('blipDisplay').value = blip.display || 'both';
    $('blipVisible').value = blip.visible || 'all';
    $('blipAlwaysShowMinimap').checked = Boolean(blip.alwaysShowOnMinimap || blip.shortRange === false);
    $('blipMinimapDistance').value = blip.minimapDistance || '';
    $('blipPauseDistance').value = blip.pauseDistance || '';
    if (blip.category && [...$('blipCategory').options].some(o => o.value === blip.category)) $('blipCategory').value = blip.category;
    notice('Loaded blip into editor.', 'info');
}

function deleteBlip(id) {
    const blip = blips[id];
    const name = blip && blip.name ? blip.name : id;
    pendingDeleteId = id;
    $('deleteMessage').textContent = `Delete blip "${name}"?`;
    $('deleteModal').classList.remove('hidden');
}

function closeDeleteModal() {
    pendingDeleteId = null;
    $('deleteModal').classList.add('hidden');
}

function confirmDeleteBlip() {
    const id = pendingDeleteId;
    if (!id) return closeDeleteModal();
    nui('deleteBlip', id);
    if (editingId === id) clearForm();
    closeDeleteModal();
}

function teleportBlip(id) {
    nui('teleportToBlip', { id }).then((res) => {
        if (res && res.ok) notice('Teleported.', 'success');
        else notice((res && res.error) || 'Teleport failed.', 'error');
    });
}

function placeHere() {
    nui('getCurrentCoords').then((coords) => {
        if (setCoords(coords, 'Current Location')) {
            $('blipName').focus();
        }
    });
}

function placeWaypoint() {
    nui('getWaypointCoords').then((coords) => {
        if (setCoords(coords, 'Map Waypoint')) {
            $('blipName').focus();
        }
    });
}

function previewCurrent() {
    const data = getFormData(true);
    if (!data) return;
    nui('previewBlip', data).then((res) => {
        if (res && res.ok) notice('Preview blip placed. Save it if it looks right.', 'success');
        else notice((res && res.error) || 'Preview failed.', 'error');
    });
}

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'open') {
        blips = data.blips || {};
        locales = data.locales || {};
        publicConfig = data.config || {};
        categories = data.categories || publicConfig.Categories || [];
        presets = data.presets || publicConfig.Presets || [];
        $('brandName').textContent = publicConfig.BrandName || 'Hallowed Hills';
        setupCategories();
        setupPresets();
        clearForm();
        renderList();
        showUI();
    }

    if (data.action === 'updateBlips') {
        blips = data.blips || {};
        renderList();
    }

    if (data.action === 'notice') {
        notice(data.message || 'Done.', data.type || 'info');
    }

    if (data.action === 'close') hideUI();
});

$('placeHereBtn').addEventListener('click', placeHere);
$('placeWaypointBtn').addEventListener('click', placeWaypoint);
$('previewBtn').addEventListener('click', previewCurrent);
$('getCoords').addEventListener('click', placeHere);
$('getWaypoint').addEventListener('click', placeWaypoint);

$('saveBlip').addEventListener('click', () => {
    const data = getFormData();
    if (!data) return;
    nui('saveBlip', data);
    clearForm();
});

$('clearBtn').addEventListener('click', clearForm);
$('searchBox').addEventListener('input', (event) => {
    searchText = event.target.value;
    renderList();
});
$('closeBtn').addEventListener('click', () => { nui('close'); hideUI(); });
$('helpBtn').addEventListener('click', () => $('helpModal').classList.remove('hidden'));
$('closeHelpBtn').addEventListener('click', () => $('helpModal').classList.add('hidden'));
$('helpModal').addEventListener('click', (event) => {
    if (event.target.id === 'helpModal') $('helpModal').classList.add('hidden');
});
$('closeDeleteBtn').addEventListener('click', closeDeleteModal);
$('cancelDeleteBtn').addEventListener('click', closeDeleteModal);
$('confirmDeleteBtn').addEventListener('click', confirmDeleteBlip);
$('deleteModal').addEventListener('click', (event) => {
    if (event.target.id === 'deleteModal') closeDeleteModal();
});

document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') {
        if (!$('deleteModal').classList.contains('hidden')) closeDeleteModal();
        else if (!$('helpModal').classList.contains('hidden')) $('helpModal').classList.add('hidden');
        else { nui('close'); hideUI(); }
    }
});

hideUI();
