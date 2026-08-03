const keyfobContainer = document.querySelector('.container');
const hotwireGame = document.getElementById('hotwire-game');
const hotwireCanvas = document.getElementById('hotwire-canvas');
const hotwireRoundLabel = document.getElementById('hotwire-round');
const hotwireKeyLabel = document.getElementById('hotwire-key');
const hotwireCtx = hotwireCanvas.getContext('2d');

const HOTWIRE_DEFAULTS = {
    duration: 18000,
    rounds: 4,
    keys: ['E', 'Q', 'R', 'F', 'G'],
    zoneWidth: 0.42,
};

const hotwireState = {
    active: false,
    startTime: 0,
    duration: HOTWIRE_DEFAULTS.duration,
    keys: [...HOTWIRE_DEFAULTS.keys],
    rounds: HOTWIRE_DEFAULTS.rounds,
    currentRound: 1,
    targetKey: 'E',
    zoneCenter: 0,
    zoneWidth: HOTWIRE_DEFAULTS.zoneWidth,
    rafId: null,
};

const TWO_PI = Math.PI * 2;
const HOTWIRE_CENTER = 210;
const HOTWIRE_RADIUS = 150;
const HOTWIRE_RING_WIDTH = 22;

function normalizeAngle(angle) {
    let value = angle % TWO_PI;
    if (value < 0) value += TWO_PI;
    return value;
}

function angleDistance(a, b) {
    const diff = Math.abs(a - b) % TWO_PI;
    return diff > Math.PI ? TWO_PI - diff : diff;
}

function getNeedleAngleAt(time) {
    const elapsed = time - hotwireState.startTime;
    const progress = Math.min(1, elapsed / hotwireState.duration);
    return normalizeAngle((progress * TWO_PI) - (Math.PI / 2));
}

function clearHotwireCanvas() {
    hotwireCtx.clearRect(0, 0, hotwireCanvas.width, hotwireCanvas.height);
}

function resetHotwireUi() {
    hotwireRoundLabel.textContent = 'Round 1/4';
    hotwireKeyLabel.textContent = 'E';
    clearHotwireCanvas();
}

function hideHotwireScreen() {
    hotwireGame.style.display = 'none';
}

function showHotwireScreen() {
    hotwireGame.style.display = 'flex';
}

function drawHotwireFrame(time) {
    if (!hotwireState.active) return;

    const elapsed = time - hotwireState.startTime;
    const progress = Math.min(1, elapsed / hotwireState.duration);
    const needleAngle = getNeedleAngleAt(time);

    clearHotwireCanvas();

    hotwireCtx.beginPath();
    hotwireCtx.strokeStyle = 'rgba(255,255,255,0.16)';
    hotwireCtx.lineWidth = HOTWIRE_RING_WIDTH;
    hotwireCtx.arc(HOTWIRE_CENTER, HOTWIRE_CENTER, HOTWIRE_RADIUS, 0, TWO_PI);
    hotwireCtx.stroke();

    const zoneStart = hotwireState.zoneCenter - (hotwireState.zoneWidth / 2);
    const zoneEnd = hotwireState.zoneCenter + (hotwireState.zoneWidth / 2);
    hotwireCtx.beginPath();
    hotwireCtx.strokeStyle = 'rgba(255,255,255,0.95)';
    hotwireCtx.lineWidth = HOTWIRE_RING_WIDTH;
    hotwireCtx.lineCap = 'round';
    hotwireCtx.arc(HOTWIRE_CENTER, HOTWIRE_CENTER, HOTWIRE_RADIUS, zoneStart, zoneEnd);
    hotwireCtx.stroke();

    hotwireCtx.beginPath();
    hotwireCtx.strokeStyle = '#ffd86b';
    hotwireCtx.lineWidth = 6;
    hotwireCtx.moveTo(HOTWIRE_CENTER, HOTWIRE_CENTER);
    hotwireCtx.lineTo(
        HOTWIRE_CENTER + Math.cos(needleAngle) * (HOTWIRE_RADIUS - 6),
        HOTWIRE_CENTER + Math.sin(needleAngle) * (HOTWIRE_RADIUS - 6)
    );
    hotwireCtx.stroke();

    hotwireCtx.beginPath();
    hotwireCtx.fillStyle = '#ffffff';
    hotwireCtx.arc(HOTWIRE_CENTER, HOTWIRE_CENTER, 8, 0, TWO_PI);
    hotwireCtx.fill();

    hotwireCtx.beginPath();
    hotwireCtx.strokeStyle = 'rgba(255,216,107,0.85)';
    hotwireCtx.lineWidth = 8;
    hotwireCtx.arc(HOTWIRE_CENTER, HOTWIRE_CENTER, HOTWIRE_RADIUS + 28, -Math.PI / 2, (progress * TWO_PI) - (Math.PI / 2));
    hotwireCtx.stroke();

    if (elapsed >= hotwireState.duration) {
        finishHotwire(false, 'timeout');
        return;
    }

    hotwireState.rafId = requestAnimationFrame(drawHotwireFrame);
}

function setupHotwireRound() {
    const selectedKey = hotwireState.keys[Math.floor(Math.random() * hotwireState.keys.length)] || 'E';
    hotwireState.targetKey = String(selectedKey).toUpperCase();
    hotwireState.zoneCenter = Math.random() * TWO_PI;
    hotwireState.startTime = performance.now();
    hotwireRoundLabel.textContent = `Round ${hotwireState.currentRound}/${hotwireState.rounds}`;
    hotwireKeyLabel.textContent = hotwireState.targetKey;
}

function openHotwireScreen(data) {
    $(keyfobContainer).hide();
    hotwireState.keys = Array.isArray(data.keys) && data.keys.length > 0 ? data.keys : [...HOTWIRE_DEFAULTS.keys];
    hotwireState.rounds = Number(data.rounds) > 0 ? Math.floor(Number(data.rounds)) : HOTWIRE_DEFAULTS.rounds;
    hotwireState.duration = Number(data.duration) > 0 ? Number(data.duration) : HOTWIRE_DEFAULTS.duration;
    hotwireState.zoneWidth = Number(data.zoneWidth) > 0 ? Number(data.zoneWidth) : HOTWIRE_DEFAULTS.zoneWidth;
    hotwireState.currentRound = 1;
    hotwireState.active = true;

    setupHotwireRound();
    showHotwireScreen();

    if (hotwireState.rafId) {
        cancelAnimationFrame(hotwireState.rafId);
    }
    hotwireState.rafId = requestAnimationFrame(drawHotwireFrame);
}

function finishHotwire(success, reason) {
    if (!hotwireState.active) return;

    hotwireState.active = false;
    if (hotwireState.rafId) {
        cancelAnimationFrame(hotwireState.rafId);
        hotwireState.rafId = null;
    }

    hideHotwireScreen();
    resetHotwireUi();

    $.post('https://qb-vehiclekeys/hotwireFinished', JSON.stringify({
        success: success === true,
        reason: reason || 'ended',
        key: hotwireState.targetKey,
        rounds: hotwireState.rounds,
    }));
}

window.addEventListener('message', function(event) {
    const data = event.data || {};

    if (data.casemenue === 'open') {
        $(keyfobContainer).show();
    }

    if (data.action === 'openHotwireScreen') {
        openHotwireScreen(data);
    }
}, false);

document.onkeyup = function(data) {
    if (data.which !== 27) return;

    if (hotwireState.active) {
        finishHotwire(false, 'escape');
        return;
    }

    $.post('https://qb-vehiclekeys/closui', JSON.stringify({ message: null }));
    $(keyfobContainer).hide();
};

document.addEventListener('keydown', function(event) {
    if (!hotwireState.active) return;

    const key = String(event.key || '').toUpperCase();
    if (!key || key.length !== 1) return;

    if (key !== hotwireState.targetKey) {
        finishHotwire(false, 'wrong_key');
        return;
    }

    const needleAngle = getNeedleAngleAt(performance.now());
    const hit = angleDistance(needleAngle, hotwireState.zoneCenter) <= (hotwireState.zoneWidth / 2);
    if (!hit) {
        finishHotwire(false, 'bad_timing');
        return;
    }

    if (hotwireState.currentRound >= hotwireState.rounds) {
        finishHotwire(true, 'success');
        return;
    }

    hotwireState.currentRound += 1;
    setupHotwireRound();
});

function unlock() {
    $.post('https://qb-vehiclekeys/unlock', JSON.stringify({}));
    $(keyfobContainer).hide();
}

function lock() {
    $.post('https://qb-vehiclekeys/lock', JSON.stringify({}));
    $(keyfobContainer).hide();
}

function trunk() {
    $.post('https://qb-vehiclekeys/trunk', JSON.stringify({}));
    $(keyfobContainer).hide();
}

function engine() {
    $.post('https://qb-vehiclekeys/engine', JSON.stringify({}));
    $(keyfobContainer).hide();
}

$(function() {
    $(keyfobContainer).hide();
    hideHotwireScreen();
    resetHotwireUi();
});
