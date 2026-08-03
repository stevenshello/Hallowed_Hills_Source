const hudRoot = document.getElementById('hudRoot');
const leftHud = document.getElementById('leftHud');
const configMenu = document.getElementById('configMenu');

const closeMenu = document.getElementById('closeMenu');
const saveHud = document.getElementById('saveHud');
const gaugeMode = document.getElementById('gaugeMode');
const leftOpacity = document.getElementById('leftOpacity');
const borderOpacity = document.getElementById('borderOpacity');
const speedoOpacity = document.getElementById('speedoOpacity');
const iconPack = document.getElementById('iconPack');
const mapMode = document.getElementById('mapMode');
const extraIcons = document.getElementById('extraIcons');
const hudExtras = document.getElementById('hudExtras');

const foodGauge = document.getElementById('foodGauge');
const waterGauge = document.getElementById('waterGauge');
const micGauge = document.getElementById('micGauge');
const oxygenGauge = document.getElementById('oxygenGauge');
const staminaGauge = document.getElementById('staminaGauge');

const healthBar = document.getElementById('healthBar');
const armorBar = document.getElementById('armorBar');
const healthText = document.getElementById('healthText');
const armorText = document.getElementById('armorText');

const speedo = document.getElementById('speedo');
const speedVal = document.getElementById('speedVal');
const speedArc = document.getElementById('speedArc');
const fuelBadge = document.getElementById('fuelBadge');
const fuelVal = document.getElementById('fuelVal');
const vehicleStateIcon = document.getElementById('vehicleStateIcon');
const seatbeltState = document.getElementById('seatbeltState');
const speedStreet = document.getElementById('speedStreet');
const iconFood = document.getElementById('iconFood');
const iconWater = document.getElementById('iconWater');
const iconVoice = document.getElementById('iconVoice');
const iconOxygen = document.getElementById('iconOxygen');
const iconStamina = document.getElementById('iconStamina');
const topName = document.getElementById('topName');
const topId = document.getElementById('topId');
const topCash = document.getElementById('topCash');
const topBank = document.getElementById('topBank');
const topJob = document.getElementById('topJob');
const topTime = document.getElementById('topTime');
const topDate = document.getElementById('topDate');
const topInfo = document.getElementById('topInfo');

const iconSets = {
  classic: ['bi-cup-straw', 'bi-droplet-fill', 'bi-mic-fill', 'bi-lungs-fill', 'bi-person-running'],
  modern: ['bi-basket2-fill', 'bi-water', 'bi-megaphone-fill', 'bi-wind', 'bi-lightning-charge-fill'],
  outline: ['bi-cup-straw', 'bi-droplet', 'bi-mic', 'bi-lungs', 'bi-person']
};

function clamp(v) {
  const n = Number(v) || 0;
  return Math.max(0, Math.min(100, Math.floor(n)));
}

function setGauge(gauge, value) {
  if (!gauge) return;
  gauge.style.setProperty('--value', String(clamp(value)));
}

function formatMoney(v) {
  const n = Math.max(0, Math.floor(Number(v) || 0));
  return `$${n.toLocaleString()}`;
}

function setText(el, value) {
  if (!el) return;
  el.textContent = value;
}

function getVehicleState(health) {
  const value = clamp(health);
  if (value <= 10) return 'destroyed';
  if (value <= 35) return 'severe';
  if (value <= 75) return 'damaged';
  return 'healthy';
}

function setVehicleState(health) {
  if (!vehicleStateIcon) return;
  vehicleStateIcon.classList.remove('healthy', 'damaged', 'severe', 'destroyed');
  vehicleStateIcon.classList.add(getVehicleState(health));
}

function applyLocalSettings() {
  const mode = localStorage.getItem('hh_hud_gauge_mode') || 'ring';
  const opacity = localStorage.getItem('hh_hud_left_opacity') || '0.00';
  const border = localStorage.getItem('hh_hud_border_opacity') || '0.00';
  const speedo = localStorage.getItem('hh_hud_speedo_opacity') || '0.00';
  const pack = localStorage.getItem('hh_hud_icon_pack') || 'classic';
  const map = localStorage.getItem('hh_hud_map_mode') || 'square';
  const extras = localStorage.getItem('hh_hud_extra_icons') || 'off';

  if (gaugeMode) gaugeMode.value = mode;
  if (leftOpacity) leftOpacity.value = opacity;
  if (borderOpacity) borderOpacity.value = border;
  if (speedoOpacity) speedoOpacity.value = speedo;
  if (iconPack) iconPack.value = pack;
  if (mapMode) mapMode.value = map;
  if (extraIcons) extraIcons.value = extras;

  if (hudRoot) hudRoot.classList.toggle('gauge-solid', mode === 'solid');
  document.documentElement.style.setProperty('--left-bg-alpha', opacity);
  document.documentElement.style.setProperty('--border-alpha', border);
  document.documentElement.style.setProperty('--speedo-bg-alpha', speedo);
  if (hudExtras) hudExtras.classList.toggle('hidden', extras !== 'on');

  const set = iconSets[pack] || iconSets.classic;
  if (iconFood) iconFood.className = `bi ${set[0]}`;
  if (iconWater) iconWater.className = `bi ${set[1]}`;
  if (iconVoice) iconVoice.className = `bi ${set[2]}`;
  if (iconOxygen) iconOxygen.className = `bi ${set[3]}`;
  if (iconStamina) iconStamina.className = `bi ${set[4]}`;
}

function saveLocalSettings() {
  localStorage.setItem('hh_hud_gauge_mode', gaugeMode ? gaugeMode.value : 'ring');
  localStorage.setItem('hh_hud_left_opacity', leftOpacity ? leftOpacity.value : '0.00');
  localStorage.setItem('hh_hud_border_opacity', borderOpacity ? borderOpacity.value : '0.00');
  localStorage.setItem('hh_hud_speedo_opacity', speedoOpacity ? speedoOpacity.value : '0.00');
  localStorage.setItem('hh_hud_icon_pack', iconPack ? iconPack.value : 'classic');
  localStorage.setItem('hh_hud_map_mode', mapMode ? mapMode.value : 'square');
  localStorage.setItem('hh_hud_extra_icons', extraIcons ? extraIcons.value : 'off');
  applyLocalSettings();

  fetch(`https://${GetParentResourceName()}/setMapMode`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify({ mode: mapMode ? mapMode.value : 'square' })
  });
}

window.addEventListener('message', (event) => {
  const d = event.data || {};

  if (d.action === 'toggleMenu') {
    if (configMenu) configMenu.classList.toggle('hidden', !d.state);
    return;
  }
  
  if (d.action === 'toggleTopInfo') {
    if (topInfo) topInfo.classList.toggle('hidden', !d.state);
    return;
  }

  if (d.action !== 'update') return;

  const health = clamp(d.health);
  const armor = clamp(d.armor);
  const hunger = clamp(d.hunger);
  const thirst = clamp(d.thirst);
  const oxygen = clamp(d.oxygen);
  const stamina = clamp(d.stamina);

  if (healthBar) healthBar.style.width = `${health}%`;
  if (armorBar) armorBar.style.width = `${armor}%`;
  setText(healthText, `${health}%`);
  setText(armorText, `${armor}%`);

  setGauge(foodGauge, hunger);
  setGauge(waterGauge, thirst);
  setGauge(oxygenGauge, oxygen);
  setGauge(staminaGauge, stamina);

  if (micGauge) micGauge.classList.toggle('talking', !!d.talking);
  setText(topName, d.playerName || 'Citizen');
  setText(topId, `ID ${d.playerId ?? 0}`);
  setText(topCash, formatMoney(d.cash));
  setText(topBank, formatMoney(d.bank));
  setText(topJob, d.job || 'Unemployed');
  setText(topTime, d.time || '00:00');
  setText(topDate, d.date || '00.00.0000');
  if (speedStreet) speedStreet.innerHTML = `<i class="bi bi-geo-alt-fill"></i> ${d.street || 'Unknown Street'}`;

  if (d.inVehicle) {
    if (speedo) speedo.classList.remove('hidden');
    const speed = Math.max(0, Math.floor(Number(d.speed) || 0));
    const fuel = Math.max(0, Math.min(100, Math.floor(Number(d.fuel) || 0)));
    setText(speedVal, String(speed));
    setText(fuelVal, `${fuel}%`);
    if (fuelBadge) fuelBadge.classList.toggle('low', fuel <= 20);
    setVehicleState(d.vehicleHealth ?? 100);

    const arc = Math.min(220, speed * 1.4);
    if (speedArc) speedArc.style.transform = `rotate(${35 + arc}deg)`;
  } else {
    if (speedo) speedo.classList.add('hidden');
  }

  const beltOn = !!d.seatbelt;
  setText(seatbeltState, beltOn ? 'ON' : 'OFF');
  if (seatbeltState) {
    seatbeltState.classList.toggle('on', beltOn);
    seatbeltState.classList.toggle('off', !beltOn);
  }
});

if (closeMenu) closeMenu.addEventListener('click', () => {
  fetch(`https://${GetParentResourceName()}/close`, { method: 'POST' });
});

if (saveHud) saveHud.addEventListener('click', saveLocalSettings);
if (gaugeMode) gaugeMode.addEventListener('change', saveLocalSettings);
if (leftOpacity) leftOpacity.addEventListener('change', saveLocalSettings);
if (borderOpacity) borderOpacity.addEventListener('change', saveLocalSettings);
if (speedoOpacity) speedoOpacity.addEventListener('change', saveLocalSettings);
if (iconPack) iconPack.addEventListener('change', saveLocalSettings);
if (mapMode) mapMode.addEventListener('change', saveLocalSettings);
if (extraIcons) extraIcons.addEventListener('change', saveLocalSettings);

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape') {
    fetch(`https://${GetParentResourceName()}/close`, { method: 'POST' });
  }
});

// Reset to transparent defaults and reliable map mode on load.
localStorage.setItem('hh_hud_left_opacity', '0.00');
localStorage.setItem('hh_hud_border_opacity', '0.00');
localStorage.setItem('hh_hud_speedo_opacity', '0.00');
localStorage.setItem('hh_hud_map_mode', 'square');

applyLocalSettings();
saveLocalSettings();


