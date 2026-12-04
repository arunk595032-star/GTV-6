/* Street Parkour Racers - game1.js
   Utilities, procedural audio, config, colors, track building.
   Road-projection technique based on the MIT-licensed
   github.com/jakesgordon/javascript-racer approach. */
"use strict";

var U = {
  clamp: function (v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); },
  lerp: function (a, b, t) { return a + (b - a) * t; },
  rnd: function (a, b) { return a + Math.random() * (b - a); },
  easeIn: function (a, b, p) { return a + (b - a) * p * p; },
  easeOut: function (a, b, p) { return a + (b - a) * (1 - (1 - p) * (1 - p)); },
  easeInOut: function (a, b, p) { return a + (b - a) * (-Math.cos(p * Math.PI) / 2 + 0.5); },
  fmtTime: function (ms) {
    ms = Math.max(0, Math.round(ms));
    var m = Math.floor(ms / 60000);
    var s = Math.floor((ms % 60000) / 1000);
    var c = Math.floor((ms % 1000) / 10);
    return m + ':' + (s < 10 ? '0' : '') + s + '.' + (c < 10 ? '0' : '') + c;
  },
  increase: function (start, inc, target) {
    if (start < target) { return Math.min(target, start + inc); }
    return Math.max(target, start - inc);
  },
  overlap: function (x1, w1, x2, w2, percent) {
    var half = (w1 + w2) * (percent || 1) / 2;
    return Math.abs(x1 - x2) < half;
  }
};

function $(id) { return document.getElementById(id); }
function show(el) { el.classList.remove('hidden'); }
function hide(el) { el.classList.add('hidden'); }

/* ================= AUDIO ================= */
var SOUND = (function () {
  var ac = null, master = null, engOsc = null, engOsc2 = null, engGain = null, noiseBuf = null;
  var on = true, ready = false, engVol = 0;

  function ensure() {
    if (ready || !(window.AudioContext || window.webkitAudioContext)) { return ready; }
    try {
      ac = new (window.AudioContext || window.webkitAudioContext)();
      master = ac.createGain();
      master.gain.value = 0.45;
      master.connect(ac.destination);
      noiseBuf = ac.createBuffer(1, ac.sampleRate, ac.sampleRate);
      var d = noiseBuf.getChannelData(0);
      for (var i = 0; i < d.length; i++) { d[i] = Math.random() * 2 - 1; }
      engGain = ac.createGain();
      engGain.gain.value = 0;
      engGain.connect(master);
      engOsc = ac.createOscillator();
      engOsc.type = 'sawtooth';
      engOsc.frequency.value = 60;
      engOsc2 = ac.createOscillator();
      engOsc2.type = 'square';
      engOsc2.frequency.value = 120;
      var engFilt = ac.createBiquadFilter();
      engFilt.type = 'lowpass';
      engFilt.frequency.value = 900;
      engOsc.connect(engFilt);
      engOsc2.connect(engFilt);
      engFilt.connect(engGain);
      engOsc.start();
      engOsc2.start();
      ready = true;
    } catch (e) { ready = false; }
    return ready;
  }

  function resume() {
    if (on && ac && ac.state === 'suspended') { ac.resume(); }
  }

  function beep(f, dur, type, vol) {
    if (!on || !ready) { return; }
    try {
      var o = ac.createOscillator();
      var g = ac.createGain();
      var t = ac.currentTime;
      o.type = type || 'sine';
      o.frequency.setValueAtTime(f, t);
      g.gain.setValueAtTime(vol || 0.15, t);
      g.gain.exponentialRampToValueAtTime(0.001, t + (dur || 0.1));
      o.connect(g); g.connect(master);
      o.start(t); o.stop(t + (dur || 0.1) + 0.05);
    } catch (e) {}
  }

  function noise(dur, vol, freq) {
    if (!on || !ready) { return; }
    try {
      var s = ac.createBufferSource();
      var g = ac.createGain();
      var f = ac.createBiquadFilter();
      var t = ac.currentTime;
      s.buffer = noiseBuf;
      f.type = 'lowpass';
      f.frequency.value = freq || 600;
      g.gain.setValueAtTime(vol || 0.2, t);
      g.gain.exponentialRampToValueAtTime(0.001, t + (dur || 0.25));
      s.connect(f); f.connect(g); g.connect(master);
      s.start(t); s.stop(t + (dur || 0.25) + 0.05);
    } catch (e) {}
  }

  function engine(speedPct, boost) {
    if (!ready) { return; }
    try {
      var f = 55 + speedPct * 190 + (boost ? 40 : 0);
      engOsc.frequency.setTargetAtTime(f, ac.currentTime, 0.05);
      engOsc2.frequency.setTargetAtTime(f * 2, ac.currentTime, 0.05);
      engVol = on ? (0.04 + speedPct * 0.09) : 0;
      engGain.gain.setTargetAtTime(engVol, ac.currentTime, 0.08);
    } catch (e) {}
  }

  return {
    ensure: ensure,
    resume: resume,
    engine: engine,
    beep: beep,
    get enabled() { return on; },
    set enabled(v) {
      on = v;
      if (ready && ac) { engGain.gain.setTargetAtTime(v ? engVol : 0, ac.currentTime, 0.05); }
      if (v) { resume(); }
    },
    coin: function () { beep(880, 0.08, 'square', 0.10); setTimeout(function () { beep(1320, 0.12, 'square', 0.10); }, 70); },
    crash: function () { noise(0.4, 0.35, 400); beep(90, 0.3, 'sawtooth', 0.2); },
    jump: function () { beep(440, 0.15, 'triangle', 0.15); setTimeout(function () { beep(660, 0.15, 'triangle', 0.15); }, 90); },
    nitro: function () { noise(0.5, 0.15, 2200); },
    count: function (go) { beep(go ? 880 : 440, go ? 0.5 : 0.18, 'sine', 0.25); },
    drift: function () { noise(0.15, 0.08, 1600); }
  };
})();

/* ================= CONFIG / COLORS ================= */
var CFG = {
  fps: 60,
  step: 1 / 60,
  roadWidth: 2000,
  segLen: 200,
  rumbleLen: 3,
  drawDist: 160,
  fov: 100,
  camHeight: 1000,
  fogDensity: 4,
  lanes: 3,
  maxSpeed: 12000,
  accel: 3600,
  braking: -10000,
  decel: -1200,
  offroadDecel: -6000,
  offroadLimit: 3000,
  centripetal: 0.3
};

var COLORS = {
  LIGHT: { road: '#6b6b74', grass: '#3d7a3d', rumble: '#e8e8e8', lane: '#cccccc' },
  DARK: { road: '#666670', grass: '#356d35', rumble: '#cc3333' },
  START: { road: '#ffffff', grass: '#3d7a3d', rumble: '#e8e8e8' },
  FINISH: { road: '#1a1a1a', grass: '#3d7a3d', rumble: '#e8e8e8' },
  SKY_HARBOR: { top: '#3b8fd4', bottom: '#bfe6ff' },
  SKY_SKY: { top: '#1a2b6b', bottom: '#7a5fbf' },
  FOG_HARBOR: '#a8d8f0',
  FOG_SKY: '#6a5fb0',
  BIKE: '#e74c3c'
};

/* ================= TRACK BUILDING ================= */
function lastY(segments) {
  return segments.length === 0 ? 0 : segments[segments.length - 1].p2.world.y;
}

function addSegment(segments, curve, y) {
  var n = segments.length;
  segments.push({
    index: n,
    p1: { world: { y: lastY(segments), z: n * CFG.segLen }, camera: {}, screen: {} },
    p2: { world: { y: y, z: (n + 1) * CFG.segLen }, camera: {}, screen: {} },
    curve: curve,
    sprites: [],
    coins: [],
    cars: [],
    clip: 0,
    color: Math.floor(n / CFG.rumbleLen) % 2 ? COLORS.DARK : COLORS.LIGHT
  });
}

function addRoad(segments, enter, hold, leave, curve, y) {
  var startY = lastY(segments);
  var endY = startY + (y || 0) * CFG.segLen;
  var total = enter + hold + leave;
  var n;
  for (n = 0; n < enter; n++) {
    addSegment(segments, U.easeIn(0, curve, n / enter), U.easeInOut(startY, endY, n / total));
  }
  for (n = 0; n < hold; n++) {
    addSegment(segments, curve, U.easeInOut(startY, endY, (enter + n) / total));
  }
  for (n = 0; n < leave; n++) {
    addSegment(segments, U.easeIn(curve, 0, n / leave), U.easeInOut(startY, endY, (enter + hold + n) / total));
  }
}

function markJump(segments, at, len, height) {
  for (var i = 0; i < len; i++) {
    var seg = segments[at + i];
    if (seg) { seg.jump = height; seg.jumpStart = (i === 0); }
  }
}

var TRACKS = [
  {
    name: 'HARBOR LOOP',
    sky: COLORS.SKY_HARBOR,
    fog: COLORS.FOG_HARBOR,
    decor: 'harbor',
    jumps: [{ at: 180, len: 14, height: 300 }, { at: 520, len: 14, height: 260 }],
    build: function () {
      var s = [];
      addRoad(s, 25, 50, 25, 0, 0);
      addRoad(s, 25, 50, 25, 2, 10);
      addRoad(s, 25, 50, 25, -4, -20);
      addRoad(s, 25, 50, 25, 3, 15);
      addRoad(s, 25, 50, 25, 0, 0);
      addRoad(s, 25, 50, 25, -2, 0);
      addRoad(s, 25, 50, 25, 4, 5);
      addRoad(s, 25, 50, 25, 0, -10);
      addRoad(s, 20, 40, 20, -3, 0);
      addRoad(s, 25, 50, 25, 0, 0);
      for (var j = 0; j < this.jumps.length; j++) {
        markJump(s, this.jumps[j].at, this.jumps[j].len, this.jumps[j].height);
      }
      for (var c = 0; c < s.length; c += 40) {
        if (!s[c].jump) { s[c].coins.push({ offset: (c % 2 === 0) ? -0.35 : 0.30, taken: false }); }
      }
      return s;
    }
  },
  {
    name: 'SKY RAMP',
    sky: COLORS.SKY_SKY,
    fog: COLORS.FOG_SKY,
    decor: 'sky',
    jumps: [{ at: 150, len: 12, height: 340 }, { at: 420, len: 12, height: 300 }, { at: 560, len: 12, height: 320 }],
    build: function () {
      var s = [];
      addRoad(s, 20, 40, 20, 0, 0);
      addRoad(s, 20, 40, 20, 4, 30);
      addRoad(s, 20, 40, 20, -4, 10);
      addRoad(s, 20, 40, 20, 3, -15);
      addRoad(s, 20, 40, 20, 0, 40);
      addRoad(s, 20, 40, 20, -3, -20);
      addRoad(s, 20, 40, 20, 4, 0);
      addRoad(s, 20, 40, 20, -4, 10);
      addRoad(s, 15, 30, 15, 0, -25);
      addRoad(s, 20, 40, 20, 0, 0);
      for (var j = 0; j < this.jumps.length; j++) {
        markJump(s, this.jumps[j].at, this.jumps[j].len, this.jumps[j].height);
      }
      for (var c = 0; c < s.length; c += 36) {
        if (!s[c].jump) { s[c].coins.push({ offset: (c % 2 === 0) ? -0.35 : 0.0, taken: false }); }
      }
      return s;
    }
  }
];
