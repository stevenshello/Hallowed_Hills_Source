const app = document.getElementById('app');
const gateScreen = document.getElementById('gateScreen');
const listScreen = document.getElementById('listScreen');
const createScreen = document.getElementById('createScreen');
const stepLabel = document.getElementById('stepLabel');
const slotsEl = document.getElementById('slots');

const continueBtn = document.getElementById('continueBtn');
const refreshBtn = document.getElementById('refreshBtn');
const disconnectBtn = document.getElementById('disconnectBtn');
const backToListBtn = document.getElementById('backToListBtn');
const createBtn = document.getElementById('createBtn');

const firstNameEl = document.getElementById('firstName');
const lastNameEl = document.getElementById('lastName');
const birthdateEl = document.getElementById('birthdate');
const genderEl = document.getElementById('gender');
const nationalityEl = document.getElementById('nationality');

const state = {
  mode: 'gate',
  show: false,
  characters: [],
  characterAmount: 5,
  allowDelete: true,
  selectedCid: null,
  countries: []
};

function post(name, payload = {}) {
  fetch(`https://${GetParentResourceName()}/${name}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(payload)
  });
}

function screen(name) {
  gateScreen.classList.remove('active');
  listScreen.classList.remove('active');
  createScreen.classList.remove('active');

  if (name === 'gate') {
    stepLabel.textContent = 'Entry';
    gateScreen.classList.add('active');
  } else if (name === 'create') {
    stepLabel.textContent = 'Create Character';
    createScreen.classList.add('active');
  } else {
    stepLabel.textContent = 'Character Manager';
    listScreen.classList.add('active');
  }
}

function fmtMoney(value) {
  if (typeof value !== 'number') return '$0';
  return '$' + value.toLocaleString('en-US');
}

function getCharByCid(cid) {
  return state.characters.find((c) => Number(c.cid) === Number(cid));
}

function renderSlots() {
  slotsEl.innerHTML = '';

  for (let i = 1; i <= state.characterAmount; i += 1) {
    const existing = getCharByCid(i);
    const card = document.createElement('article');
    card.className = 'slot ' + (existing ? 'filled' : 'empty');

    if (existing) {
      const name = `${existing.charinfo?.firstname || 'Unknown'} ${existing.charinfo?.lastname || ''}`.trim();
      const job = existing.job?.label || 'Unemployed';
      const cash = fmtMoney(existing.money?.cash || 0);
      const bank = fmtMoney(existing.money?.bank || 0);

      card.innerHTML = `
        <h3>${name}</h3>
        <p>${job} | Cash: ${cash} | Bank: ${bank}</p>
        <div class="row row-left">
          <button class="btn btn-gold" data-play="${existing.citizenid}">Play</button>
          ${state.allowDelete ? `<button class="btn btn-danger" data-delete="${existing.citizenid}">Delete</button>` : ''}
        </div>
      `;
    } else {
      card.innerHTML = `
        <h3>Empty Slot ${i}</h3>
        <p>Create a new character in this slot.</p>
        <div class="row row-left">
          <button class="btn btn-ghost" data-create="${i}">+ Create</button>
        </div>
      `;
    }

    slotsEl.appendChild(card);
  }
}

function openCreate(cid) {
  state.selectedCid = Number(cid);
  firstNameEl.value = '';
  lastNameEl.value = '';
  birthdateEl.value = '1998-04-23';
  genderEl.value = 'Male';
  nationalityEl.value = state.countries[0] || 'American';
  screen('create');
}

slotsEl.addEventListener('click', (e) => {
  const playId = e.target.getAttribute('data-play');
  const deleteId = e.target.getAttribute('data-delete');
  const createCid = e.target.getAttribute('data-create');

  if (playId) {
    const cData = state.characters.find((c) => c.citizenid === playId);
    if (cData) post('selectCharacter', { cData });
    return;
  }

  if (deleteId) {
    post('removeCharacter', { citizenid: deleteId });
    setTimeout(() => post('setupCharacters'), 300);
    return;
  }

  if (createCid) {
    openCreate(createCid);
  }
});

continueBtn?.addEventListener('click', () => post('acceptGate'));
refreshBtn?.addEventListener('click', () => post('setupCharacters'));
disconnectBtn?.addEventListener('click', () => post('disconnectButton'));
backToListBtn?.addEventListener('click', () => screen('list'));

createBtn?.addEventListener('click', () => {
  const firstname = firstNameEl.value.trim();
  const lastname = lastNameEl.value.trim();
  const birthdate = birthdateEl.value.trim();
  const gender = genderEl.value;
  const nationality = nationalityEl.value.trim() || 'American';

  if (!firstname || !lastname || !birthdate || !state.selectedCid) {
    return;
  }

  post('createNewCharacter', {
    firstname,
    lastname,
    nationality,
    birthdate,
    gender,
    cid: state.selectedCid
  });
});

window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && state.mode !== 'gate') {
    post('close');
  }
});

window.addEventListener('message', (event) => {
  const data = event.data || {};

  if (data.action === 'toggle') {
    state.mode = data.mode || 'gate';
    state.show = !!data.show;
    app.classList.toggle('hidden', !state.show);

    if (state.show) {
      if (state.mode === 'gate') {
        screen('gate');
      } else {
        screen('list');
      }
    }
    return;
  }

  if (data.action === 'ui') {
    state.mode = 'characters';
    state.show = true;
    state.characterAmount = Number(data.nChar) || 5;
    state.allowDelete = !!data.enableDeleteButton;
    state.countries = Array.isArray(data.countries) ? data.countries : [];

    app.classList.remove('hidden');
    screen('list');
    renderSlots();
    post('setupCharacters');
    return;
  }

  if (data.action === 'setupCharacters') {
    const raw = Array.isArray(data.characters) ? data.characters : [];
    state.characters = raw;
    renderSlots();
  }
});

screen('gate');
post('loaded');
