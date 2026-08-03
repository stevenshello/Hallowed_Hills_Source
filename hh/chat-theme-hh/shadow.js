(function() {
var Filters = {}

var svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
svg.setAttribute('style', 'display:block;width:0px;height:0px');
var defs = document.createElementNS('http://www.w3.org/2000/svg', 'defs');

var blurFilter = document.createElementNS('http://www.w3.org/2000/svg', 'filter');
blurFilter.setAttribute('id', 'svgBlurFilter');
var feGaussianFilter = document.createElementNS('http://www.w3.org/2000/svg', 'feGaussianBlur');
feGaussianFilter.setAttribute('stdDeviation', '0 0');
blurFilter.appendChild(feGaussianFilter);
defs.appendChild(blurFilter);
Filters._svgBlurFilter = feGaussianFilter;

var dropShadowFilter = document.createElementNS('http://www.w3.org/2000/svg', 'filter');
dropShadowFilter.setAttribute('id', 'svgDropShadowFilter');
feGaussianFilter = document.createElementNS('http://www.w3.org/2000/svg', 'feGaussianBlur');
feGaussianFilter.setAttribute('in', 'SourceAlpha');
feGaussianFilter.setAttribute('stdDeviation', '3');
dropShadowFilter.appendChild(feGaussianFilter);
Filters._svgDropshadowFilterBlur = feGaussianFilter;

var feOffset = document.createElementNS('http://www.w3.org/2000/svg', 'feOffset');
feOffset.setAttribute('dx', '0');
feOffset.setAttribute('dy', '0');
feOffset.setAttribute('result', 'offsetblur');
dropShadowFilter.appendChild(feOffset);
Filters._svgDropshadowFilterOffset = feOffset;

var feFlood = document.createElementNS('http://www.w3.org/2000/svg', 'feFlood');
feFlood.setAttribute('flood-color', 'rgba(0,0,0,1)');
dropShadowFilter.appendChild(feFlood);
Filters._svgDropshadowFilterFlood = feFlood;

var feComposite = document.createElementNS('http://www.w3.org/2000/svg', 'feComposite');
feComposite.setAttribute('in2', 'offsetblur');
feComposite.setAttribute('operator', 'in');
dropShadowFilter.appendChild(feComposite);
feComposite = document.createElementNS('http://www.w3.org/2000/svg', 'feComposite');
feComposite.setAttribute('in2', 'SourceAlpha');
feComposite.setAttribute('operator', 'out');
feComposite.setAttribute('result', 'outer');
dropShadowFilter.appendChild(feComposite);

var feMerge = document.createElementNS('http://www.w3.org/2000/svg', 'feMerge');
var feMergeNode = document.createElementNS('http://www.w3.org/2000/svg', 'feMergeNode');
feMerge.appendChild(feMergeNode);
feMergeNode = document.createElementNS('http://www.w3.org/2000/svg', 'feMergeNode');
feMerge.appendChild(feMergeNode);
Filters._svgDropshadowMergeNode = feMergeNode;
dropShadowFilter.appendChild(feMerge);
defs.appendChild(dropShadowFilter);
svg.appendChild(defs);
document.documentElement.appendChild(svg);

const blurScale = 1;
const scale = (document.body.clientWidth / 1280);

Filters._svgDropshadowFilterBlur.setAttribute('stdDeviation', 1 * blurScale + ' ' + 1 * blurScale);
Filters._svgDropshadowFilterOffset.setAttribute('dx', String(Math.cos(45 * Math.PI / 180) * 1 * scale));
Filters._svgDropshadowFilterOffset.setAttribute('dy', String(Math.sin(45 * Math.PI / 180) * 1 * scale));
Filters._svgDropshadowFilterFlood.setAttribute('flood-color', 'rgba(0, 0, 0, 1)');
Filters._svgDropshadowMergeNode.setAttribute('in', 'SourceGraphic');

function initPositionUI() {
  const chatWindow = document.querySelector('.chat-window');
  const chatInput = document.querySelector('.chat-input');
  if (!chatWindow || !chatInput) return;

  const KEY = 'hh_chat_theme_pos_v1';
  const BTN_KEY = 'hh_chat_theme_pos_btn_visible_v1';
  const defaults = { x: 2.2, y: 0, z: 100 };

  const toggle = document.createElement('button');
  toggle.className = 'hh-pos-toggle';
  toggle.textContent = 'Position';

  const fakeCursor = document.createElement('div');
  fakeCursor.className = 'hh-fake-cursor';

  const panel = document.createElement('div');
  panel.className = 'hh-pos-panel hidden';
  panel.innerHTML = '' +
    '<div class="hh-pos-row"><label>X</label><input id="hh_pos_x" type="range" min="0" max="30" step="0.1"><span id="hh_pos_x_v"></span></div>' +
    '<div class="hh-pos-row"><label>Y</label><input id="hh_pos_y" type="range" min="-20" max="60" step="0.1"><span id="hh_pos_y_v"></span></div>' +
    '<div class="hh-pos-row"><label>Z</label><input id="hh_pos_z" type="range" min="80" max="130" step="1"><span id="hh_pos_z_v"></span></div>' +
    '<div class="hh-pos-actions"><button id="hh_pos_reset" type="button">Reset</button><button id="hh_pos_save" type="button">Save</button></div>';

  document.body.appendChild(panel);
  document.body.appendChild(toggle);
  document.body.appendChild(fakeCursor);

  const sx = panel.querySelector('#hh_pos_x');
  const sy = panel.querySelector('#hh_pos_y');
  const sz = panel.querySelector('#hh_pos_z');
  const vx = panel.querySelector('#hh_pos_x_v');
  const vy = panel.querySelector('#hh_pos_y_v');
  const vz = panel.querySelector('#hh_pos_z_v');
  const save = panel.querySelector('#hh_pos_save');
  const reset = panel.querySelector('#hh_pos_reset');

  function load() {
    try {
      const parsed = JSON.parse(localStorage.getItem(KEY) || '{}');
      return {
        x: Number.isFinite(parsed.x) ? parsed.x : defaults.x,
        y: Number.isFinite(parsed.y) ? parsed.y : defaults.y,
        z: Number.isFinite(parsed.z) ? parsed.z : defaults.z
      };
    } catch (_) {
      return { x: defaults.x, y: defaults.y, z: defaults.z };
    }
  }

  function loadButtonVisible() {
    try {
      const raw = localStorage.getItem(BTN_KEY);
      if (raw === null) return true;
      return raw === '1';
    } catch (_) {
      return true;
    }
  }

  function saveButtonVisible(state) {
    try {
      localStorage.setItem(BTN_KEY, state ? '1' : '0');
    } catch (_) {}
  }

  function setButtonVisible(state) {
    toggle.style.display = state ? '' : 'none';
    if (!state) panel.classList.add('hidden');
    saveButtonVisible(state);
  }

  function apply(v) {
    chatWindow.style.left = v.x + 'vh';
    chatInput.style.left = v.x + 'vh';

    chatWindow.style.bottom = (16.0 + v.y) + 'vh';
    chatInput.style.bottom = (2.2 + v.y) + 'vh';

    chatWindow.style.transform = 'scale(' + (v.z / 100) + ')';
    chatWindow.style.transformOrigin = 'bottom left';
    chatInput.style.transform = 'scale(' + (v.z / 100) + ')';
    chatInput.style.transformOrigin = 'bottom left';

    vx.textContent = v.x.toFixed(1);
    vy.textContent = v.y.toFixed(1);
    vz.textContent = v.z.toFixed(0) + '%';
  }

  function current() {
    return { x: parseFloat(sx.value), y: parseFloat(sy.value), z: parseFloat(sz.value) };
  }

  function sync(v) {
    sx.value = v.x;
    sy.value = v.y;
    sz.value = v.z;
    apply(v);
  }

  let state = load();
  sync(state);
  setButtonVisible(loadButtonVisible());

  sx.addEventListener('input', () => apply(current()));
  sy.addEventListener('input', () => apply(current()));
  sz.addEventListener('input', () => apply(current()));

  save.addEventListener('click', () => {
    state = current();
    localStorage.setItem(KEY, JSON.stringify(state));
    apply(state);
  });

  reset.addEventListener('click', () => {
    state = { x: defaults.x, y: defaults.y, z: defaults.z };
    localStorage.setItem(KEY, JSON.stringify(state));
    sync(state);
  });

  toggle.addEventListener('click', () => {
    panel.classList.toggle('hidden');
    fakeCursor.style.display = panel.classList.contains('hidden') ? 'none' : 'block';
  });

  window.__hhChatPosUI = {
    open: () => { panel.classList.remove('hidden'); fakeCursor.style.display = 'block'; },
    close: () => { panel.classList.add('hidden'); fakeCursor.style.display = 'none'; },
    toggle: () => {
      panel.classList.toggle('hidden');
      fakeCursor.style.display = panel.classList.contains('hidden') ? 'none' : 'block';
    },
    buttonShow: () => setButtonVisible(true),
    buttonHide: () => setButtonVisible(false),
    buttonToggle: () => setButtonVisible(toggle.style.display === 'none')
  };

  document.addEventListener('mousemove', (ev) => {
    if (fakeCursor.style.display === 'none') return;
    fakeCursor.style.transform = `translate(${ev.clientX}px, ${ev.clientY}px)`;
  });
}

const waitForChat = setInterval(() => {
  if (document.querySelector('.chat-window') && document.querySelector('.chat-input')) {
    clearInterval(waitForChat);
    initPositionUI();
  }
}, 250);

function ensureTypingFocus() {
  let lastVisible = false;

  setInterval(() => {
    const inputWrap = document.querySelector('.chat-input');
    const textarea = document.querySelector('.chat-input textarea');
    if (!inputWrap || !textarea) return;

    const visible = !!(inputWrap.offsetParent !== null && getComputedStyle(inputWrap).display !== 'none');

    if (visible && (!lastVisible || document.activeElement !== textarea)) {
      textarea.focus();
      const len = textarea.value.length;
      try { textarea.setSelectionRange(len, len); } catch (_) {}
    }

    lastVisible = visible;
  }, 120);
}

ensureTypingFocus();

document.addEventListener('keydown', (e) => {
  if (!e) return;
  const key = (e.key || '').toLowerCase();
  if (key !== 't') return;

  setTimeout(() => {
    const textarea = document.querySelector('.chat-input textarea');
    if (!textarea) return;
    textarea.focus();
    const len = textarea.value.length;
    try { textarea.setSelectionRange(len, len); } catch (_) {}
  }, 80);
});

// ESC always hides the slider panel.
document.addEventListener('keydown', (e) => {
  if (!e || e.key !== 'Escape') return;
  const ui = window.__hhChatPosUI;
  if (ui) ui.close();
});

// Chat command handler for position UI:
// /chatpos       -> toggle panel
// /chatpos show  -> show panel
// /chatpos hide  -> hide panel
document.addEventListener('keydown', (e) => {
  if (!e || e.key !== 'Enter') return;

  const textarea = document.querySelector('.chat-input textarea');
  if (!textarea) return;

  const raw = (textarea.value || '').trim().toLowerCase();
  if (!raw.startsWith('/chatpos')) return;

  const parts = raw.split(/\s+/);
  const action = parts[1] || 'toggle';
  const ui = window.__hhChatPosUI;
  if (!ui) return;

  if (action === 'show' || action === 'open') ui.open();
  else if (action === 'hide' || action === 'close') ui.close();
  else ui.toggle();
});

// Chat command handler for showing/hiding the Position button:
// /chatposbtn          -> toggle button
// /chatposbtn show     -> show button
// /chatposbtn hide     -> hide button
document.addEventListener('keydown', (e) => {
  if (!e || e.key !== 'Enter') return;

  const textarea = document.querySelector('.chat-input textarea');
  if (!textarea) return;

  const raw = (textarea.value || '').trim().toLowerCase();
  if (!raw.startsWith('/chatposbtn')) return;

  e.preventDefault();
  e.stopPropagation();

  const parts = raw.split(/\s+/);
  const action = parts[1] || 'toggle';
  const ui = window.__hhChatPosUI;
  if (!ui) return;

  if (action === 'show' || action === 'open' || action === 'on') ui.buttonShow();
  else if (action === 'hide' || action === 'close' || action === 'off') ui.buttonHide();
  else ui.buttonToggle();

  textarea.value = '';
});

})();
