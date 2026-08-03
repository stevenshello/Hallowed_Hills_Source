const root = document.getElementById('tutorial');
const brand = document.getElementById('brand');
const subtitle = document.getElementById('subtitle');
const stepText = document.getElementById('stepText');
const progressText = document.getElementById('progressText');
const progressFill = document.getElementById('progressFill');
const title = document.getElementById('title');
const text = document.getElementById('text');
const hint = document.getElementById('hint');
const keys = document.getElementById('keys');

function escapeHtml(value) {
    return String(value ?? '')
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#039;');
}

function renderKeys(items) {
    keys.innerHTML = '';

    for (const item of items || []) {
        const pill = document.createElement('div');
        pill.className = 'key-pill';
        pill.innerHTML = `
            <kbd>${escapeHtml(item.key)}</kbd>
            <span class="key-label">${escapeHtml(item.label)}</span>
        `;
        keys.appendChild(pill);
    }
}

function setVisible(visible) {
    root.classList.toggle('hidden', !visible);
}

window.addEventListener('message', (event) => {
    const data = event.data || {};

    if (data.primaryColor) {
        document.documentElement.style.setProperty('--primary', data.primaryColor);
    }

    if (data.action === 'show') {
        setVisible(true);
        return;
    }

    if (data.action === 'hide') {
        setVisible(false);
        return;
    }

    if (data.action === 'update') {
        setVisible(data.visible !== false);
        brand.textContent = data.brand || 'Hallowed Hills';
        subtitle.textContent = data.subtitle || 'Solo Play Tutorial';
        stepText.textContent = `Step ${data.stage || 1} / ${data.total || 1}`;
        progressText.textContent = data.progressText || '';
        progressFill.style.width = `${Math.min(100, Math.max(0, ((data.stage || 1) / (data.total || 1)) * 100))}%`;
        title.textContent = data.title || 'Tutorial';
        text.textContent = data.text || '';
        hint.textContent = data.hint || '';
        renderKeys(data.keys || []);
    }
});
