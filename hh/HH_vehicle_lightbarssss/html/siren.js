let ctx = null;
let gainNode = null;
let oscA = null;
let lfo = null;
let lfoGain = null;
let active = false;

const ensureAudio = () => {
  if (ctx) return;
  const Ctx = window.AudioContext || window.webkitAudioContext;
  if (!Ctx) return;
  ctx = new Ctx();
  gainNode = ctx.createGain();
  gainNode.gain.value = 0.0;
  gainNode.connect(ctx.destination);

  oscA = ctx.createOscillator();
  oscA.type = 'sine';
  oscA.frequency.value = 760;

  lfo = ctx.createOscillator();
  lfo.type = 'sine';
  lfo.frequency.value = 0.82;

  lfoGain = ctx.createGain();
  lfoGain.gain.value = 130;

  lfo.connect(lfoGain);
  lfoGain.connect(oscA.frequency);

  oscA.connect(gainNode);

  oscA.start();
  lfo.start();
};

const setSiren = (enabled, volume) => {
  ensureAudio();
  if (!ctx || !gainNode) return;

  if (ctx.state === 'suspended') {
    ctx.resume().catch(() => {});
  }

  const now = ctx.currentTime;
  const target = enabled ? Math.max(0.0, Math.min(1.0, Number(volume) || 0.0)) : 0.0;
  gainNode.gain.cancelScheduledValues(now);
  gainNode.gain.linearRampToValueAtTime(target, now + 0.14);
  active = !!enabled;
};

window.addEventListener('message', (event) => {
  const data = event.data || {};
  if (data.action === 'hh_lightbar_siren') {
    setSiren(!!data.enabled, data.volume);
  }
});

document.addEventListener('click', () => {
  if (ctx && ctx.state === 'suspended') ctx.resume().catch(() => {});
});
