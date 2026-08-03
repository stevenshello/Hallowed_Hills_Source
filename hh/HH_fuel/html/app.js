const app = document.getElementById('app');
const fuelScreen = document.getElementById('fuelScreen');
const stationScreen = document.getElementById('stationScreen');
let pumpData = null;
let stationData = null;
let selectedFuel = 'regular';
const money = (number) => `$${Number(number || 0).toLocaleString(undefined, {minimumFractionDigits: 2, maximumFractionDigits: 2})}`;
const number = (value, digits = 0) => Number(value || 0).toLocaleString(undefined, {minimumFractionDigits: digits, maximumFractionDigits: digits});
const post = (name, body = {}) => fetch(`https://${GetParentResourceName()}/${name}`, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(body) });
function show(screen) { app.classList.remove('hidden'); fuelScreen.classList.add('hidden'); stationScreen.classList.add('hidden'); screen.classList.remove('hidden'); }
function close() { app.classList.add('hidden'); post('close'); }
function stockText(stock) { return Number(stock) < 0 ? 'Supplied' : `${number(stock, 1)} L`; }
function renderFuel(data) {
    pumpData = data; selectedFuel = data.isElectric ? 'electric' : data.recommendedFuel;
    document.getElementById('title').textContent = data.label;
    document.getElementById('vehicleName').textContent = data.vehicleName || 'Vehicle';
    document.getElementById('tankReadout').textContent = `${number(data.vehicleLitres, 1)} / ${number(data.tankSize, 0)} L`;
    const types = data.isElectric ? ['electric'] : ['regular','plus','premium','diesel'];
    const box = document.getElementById('fuelTypes'); box.innerHTML = '';
    types.forEach(type => {
        const available = Number(data.stock[type]) < 0 || Number(data.stock[type]) > 0;
        const button = document.createElement('button');
        button.className = `fuel-type ${type === selectedFuel ? 'active' : ''} ${available ? '' : 'out'}`;
        button.innerHTML = `${data.fuelTypes[type].label}<small>${money(data.prices[type])}/L</small>`;
        button.disabled = !available; button.addEventListener('click', () => { selectedFuel = type; renderFuelSelection(); }); box.appendChild(button);
    });
    document.getElementById('litres').max = data.maximum;
    document.getElementById('litres').value = Math.max(0, Math.floor(Number(data.maximum) * 10) / 10);
    document.getElementById('jerryCan').classList.toggle('hidden', data.isElectric);
    renderFuelSelection(); show(fuelScreen);
}
function renderFuelSelection() {
    [...document.querySelectorAll('.fuel-type')].forEach((b) => b.classList.toggle('active', b.textContent.toLowerCase().startsWith(selectedFuel)));
    const litres = Math.min(Number(document.getElementById('litres').value || 0), Number(pumpData.maximum));
    const discount = Number(pumpData.discount || 0);
    const total = litres * Number(pumpData.prices[selectedFuel]) * (1 - discount / 100);
    document.getElementById('pricePerLitre').textContent = money(pumpData.prices[selectedFuel]);
    document.getElementById('fuelStock').textContent = stockText(pumpData.stock[selectedFuel]);
    document.getElementById('fuelTotal').textContent = money(total);
    const warning = document.getElementById('warning');
    const wrong = selectedFuel !== pumpData.recommendedFuel && !pumpData.isElectric;
    warning.classList.toggle('hidden', !wrong);
    warning.textContent = wrong ? `Warning: this vehicle is expected to use ${pumpData.fuelTypes[pumpData.recommendedFuel].label}. Wrong fuel can damage the engine.` : '';
}
function renderStation(data) {
    stationData = data; document.getElementById('title').textContent = `${data.label} Management`;
    document.getElementById('notOwned').classList.add('hidden'); document.getElementById('ownedByOther').classList.add('hidden'); document.getElementById('ownerDashboard').classList.add('hidden');
    if (!data.owned) {
        document.getElementById('notOwned').classList.remove('hidden'); document.getElementById('buyPrice').textContent = money(data.purchasePrice);
    } else if (!data.owner) {
        document.getElementById('ownedByOther').classList.remove('hidden'); document.getElementById('ownerName').textContent = data.ownerName;
    } else {
        document.getElementById('ownerDashboard').classList.remove('hidden');
        document.getElementById('balance').textContent = money(data.balance); document.getElementById('revenue').textContent = money(data.totalRevenue); document.getElementById('dashboardOwner').textContent = data.ownerName;
        const grid = document.getElementById('tankGrid'); grid.innerHTML = '';
        ['regular','plus','premium','diesel','electric'].forEach(type => {
            const stock = Number(data.stock[type]); const cap = Number(data.capacity[type]); const pct = Math.min(100, Math.max(0, (stock / cap) * 100));
            const el = document.createElement('div'); el.className = 'tank';
            el.innerHTML = `<div class="tank-head"><span>${data.fuelTypes[type].label}</span><span>${number(stock,0)} / ${number(cap,0)} L</span></div><div class="bar"><i style="width:${pct}%"></i></div><div class="price-row">$ <input data-price="${type}" type="number" min="${data.fuelTypes[type].minPrice}" max="${data.fuelTypes[type].maxPrice}" step="0.01" value="${Number(data.prices[type]).toFixed(2)}"> /L</div>`;
            grid.appendChild(el);
        });
        const deliveryFuel = document.getElementById('deliveryFuel'); deliveryFuel.innerHTML = '';
        ['regular','plus','premium','diesel'].forEach(type => deliveryFuel.add(new Option(data.fuelTypes[type].label, type)));
        for (const id of ['deliveryLitres','utilityLitres']) { const select = document.getElementById(id); select.innerHTML=''; data.deliverySizes.forEach(v => select.add(new Option(`${number(v)} L`, v))); }
    }
    show(stationScreen);
}
window.addEventListener('message', (event) => {
    const { action, data } = event.data;
    if (action === 'openFuel') renderFuel(data);
    if (action === 'openStation' || action === 'refreshStation') renderStation(data);
    if (action === 'close') app.classList.add('hidden');
});
document.getElementById('close').addEventListener('click', close);
document.addEventListener('keyup', event => { if (event.key === 'Escape') close(); });
document.getElementById('litres').addEventListener('input', renderFuelSelection);
document.getElementById('fillTank').addEventListener('click', () => { document.getElementById('litres').value = pumpData.maximum; renderFuelSelection(); });
document.querySelectorAll('[data-pay]').forEach(button => button.addEventListener('click', () => {
    const litres = Number(document.getElementById('litres').value || 0);
    if (litres <= 0) return;
    post('purchaseFuel', { fuelType:selectedFuel, litres, account:button.dataset.pay });
}));
document.getElementById('jerryCan').addEventListener('click', () => post('buyJerryCan', { account:'bank' }));
document.getElementById('purchaseStation').addEventListener('click', () => post('purchaseStation'));
document.getElementById('savePrices').addEventListener('click', () => {
    const prices = {}; document.querySelectorAll('[data-price]').forEach(input => prices[input.dataset.price] = Number(input.value)); post('setPrices', {prices});
});
document.getElementById('withdraw').addEventListener('click', () => post('withdraw', { amount:Number(document.getElementById('withdrawAmount').value || 0) }));
document.getElementById('orderDelivery').addEventListener('click', () => post('startDelivery', { fuelType:document.getElementById('deliveryFuel').value, litres:Number(document.getElementById('deliveryLitres').value), payment:document.getElementById('deliveryPayment').value }));
document.getElementById('orderUtility').addEventListener('click', () => post('purchaseUtility', { litres:Number(document.getElementById('utilityLitres').value), payment:document.getElementById('utilityPayment').value }));
