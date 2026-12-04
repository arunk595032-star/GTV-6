/* Street Parkour Racers - game2.js
   Game state, input handling, physics, parkour air system, rival AI. */
"use strict";

/* ================= GAME STATE ================= */
var G = {
  mode: 'menu',
  segments: null,
  trackIndex: 0,
  laps: 3,
  rivals: 3,
  vehicle: 'car',
  lap: 1,
  raceTime: 0,
  currentLapTime: 0,
  lapTimes: [],
  position: 1,
  speed: 0,
  pos: 0,
  playerX: 0,
  nitroFuel: 100,
  nitroActive: false,
  drift: { active: false, time: 0, score: 0 },
  air: { on: false, y: 0, vy: 0, spin: 0, flips: 0 },
  coins: 0,
  airTime: 0,
  trickPts: 0,
  best: {},
  msg: '',
  msgTimer: 0,
  shake: 0,
  particles: [],
  racers: [],
  results: null,
  countdownStart: 0,
  countdownShown: ''
};

function loadBest() {
  try { G.best = JSON.parse(localStorage.getItem('spr-best') || '{}') || {}; }
  catch (e) { G.best = {}; }
}
function saveBest() {
  try { localStorage.setItem('spr-best', JSON.stringify(G.best)); }
  catch (e) {}
}
function bestKey() { return G.trackIndex + ':' + G.laps; }

var RIVAL_DEFS = [
  { name: 'BLAZE', color: '#e74c3c', skill: 1.02 },
  { name: 'NOVA', color: '#2ecc71', skill: 0.95 },
  { name: 'REX', color: '#9b59b6', skill: 0.86 }
];

function initRivals() {
  G.racers = [];
  for (var i = 0; i < G.rivals; i++) {
    G.racers.push({
      name: RIVAL_DEFS[i].name,
      color: RIVAL_DEFS[i].color,
      skill: RIVAL_DEFS[i].skill,
      pos: 60 * (i + 1),
      offset: (i === 0 ? -0.4 : i === 1 ? 0.4 : 0),
      speed: 0,
      lap: 1,
      finished: false,
      finishTime: 0,
      veh: 'car'
    });
  }
}

function findSegment(segments, z) {
  return segments[Math.floor(z / CFG.segLen) % segments.length];
}

function showMsg(text, t) {
  G.msg = text;
  G.msgTimer = t || 1.2;
}

/* ================= INPUT ================= */
var keys = {};
var touchState = { left: false, right: false, gas: false, brake: false, nitro: false, drift: false };
var IS_TOUCH = ('ontouchstart' in window) || (navigator.maxTouchPoints > 0);

window.addEventListener('keydown', function (e) {
  keys[e.code] = true;
  if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].indexOf(e.code) >= 0) { e.preventDefault(); }
  if (e.code === 'Escape') {
    if (G.mode === 'race' || G.mode === 'pause') { togglePause(); }
  }
  if (e.code === 'KeyR' && G.mode === 'race') { respawn(); }
  if (e.code === 'KeyV' && G.mode === 'race') { switchVehicle(); }
});
window.addEventListener('keyup', function (e) { keys[e.code] = false; });

function bindTouch(id, prop) {
  var el = $(id);
  function press(e) { e.preventDefault(); touchState[prop] = true; SOUND.ensure(); SOUND.resume(); }
  function release(e) { e.preventDefault(); touchState[prop] = false; }
  el.addEventListener('touchstart', press, { passive: false });
  el.addEventListener('touchend', release, { passive: false });
  el.addEventListener('touchcancel', release, { passive: false });
  el.addEventListener('mousedown', press);
  el.addEventListener('mouseup', release);
  el.addEventListener('mouseleave', release);
}
bindTouch('t-left', 'left');
bindTouch('t-right', 'right');
bindTouch('t-gas', 'gas');
bindTouch('t-brake', 'brake');
bindTouch('t-nitro', 'nitro');
bindTouch('t-drift', 'drift');

$('t-pause').addEventListener('click', function () {
  if (G.mode === 'race' || G.mode === 'pause') { togglePause(); }
});
$('t-switch').addEventListener('click', function () {
  if (G.mode === 'race') { switchVehicle(); }
});

/* ================= PHYSICS / UPDATE ================= */
var MAX_SPEED = CFG.maxSpeed;

function respawn() {
  G.speed = 0;
  G.playerX = 0;
  G.air.on = false;
  G.air.y = 0;
  G.air.vy = 0;
  G.air.spin = 0;
  G.air.flips = 0;
  G.shake = 0.2;
  showMsg('RESPAWN', 0.8);
}

function switchVehicle() {
  G.vehicle = (G.vehicle === 'car') ? 'bike' : 'car';
  $('t-switch').textContent = (G.vehicle === 'car') ? 'CAR' : 'BIKE';
  showMsg(G.vehicle === 'car' ? 'CAR MODE' : 'BIKE MODE', 1.0);
  SOUND.beep(660, 0.1, 'triangle', 0.15);
}

function update(dt) {
  if (G.mode !== 'race') { SOUND.engine(0, false); return; }

  var seg = findSegment(G.segments, G.pos);
  if (!seg) { return; }
  var speedPct = G.speed / MAX_SPEED;
  var dx = dt * 2 * speedPct;
  var inputLeft = keys['ArrowLeft'] || keys['KeyA'] || touchState.left;
  var inputRight = keys['ArrowRight'] || keys['KeyD'] || touchState.right;
  var inputGas = keys['ArrowUp'] || keys['KeyW'] || touchState.gas;
  var inputBrake = keys['ArrowDown'] || keys['KeyS'] || touchState.brake;
  var inputNitro = keys['ShiftLeft'] || keys['ShiftRight'] || touchState.nitro;
  var inputDrift = keys['Space'] || touchState.drift;
  var boost = 0;

  /* --- nitro --- */
  if (inputNitro && G.nitroFuel > 0 && G.speed > 200 && !G.air.on) {
    boost = 0.30;
    G.nitroFuel = U.clamp(G.nitroFuel - dt * 20, 0, 100);
    if (!G.nitroActive) { SOUND.nitro(); G.nitroActive = true; }
  } else {
    G.nitroActive = false;
    G.nitroFuel = U.clamp(G.nitroFuel + dt * 4, 0, 100);
  }

  /* --- air / parkour --- */
  if (!G.air.on && seg.jump && seg.jumpStart && G.speed > MAX_SPEED * 0.45) {
    G.air.on = true;
    G.air.vy = seg.jump * 2.4;
    G.air.y = 0;
    G.air.spin = 0;
    G.air.flips = 0;
    G.airTime = 0;
    SOUND.jump();
  }
  if (G.air.on) {
    G.airTime += dt;
    G.air.vy -= dt * 60;
    G.air.y += G.air.vy;
    if (inputDrift) { G.air.spin += dt * 7; }
    if (inputNitro && G.nitroFuel > 5) { G.air.spin += dt * 13; G.air.flips += dt * 1.5; }
    if (G.air.y <= 0) {
      var flips = Math.floor(Math.abs(G.air.spin) / 6.2832);
      var trick = flips * 100 + Math.floor(G.airTime * 15);
      if (trick > 10) {
        G.trickPts += trick;
        showMsg(flips >= 1 ? 'FLIP x' + flips + '  +' + trick : 'AIR +' + trick, 1.1);
        SOUND.coin();
      }
      if (G.airTime > 0.25 && trick <= 10) { G.shake = 0.25; SOUND.crash(); }
      G.air.on = false; G.air.y = 0; G.air.vy = 0; G.air.spin = 0; G.airTime = 0;
    }
  }

  /* --- steering --- */
  var steer = (inputLeft ? -1 : 0) + (inputRight ? 1 : 0);
  if (G.air.on) { steer *= 0.35; }
  G.playerX += steer * dx;
  var centri = (dx * MAX_SPEED / 400) * seg.curve * CFG.centripetal;
  G.playerX -= centri;
  if (G.playerX < -2.2) { G.playerX = -2.2; }
  if (G.playerX > 2.2) { G.playerX = 2.2; }

  /* --- drift --- */
  if (inputDrift && !G.air.on && G.speed > MAX_SPEED * 0.3) {
    G.drift.active = true;
    G.drift.time += dt;
    G.drift.score += dt * G.speed * 0.0045;
    if (Math.random() < 0.25) { SOUND.drift(); }
  } else {
    if (G.drift.active && G.drift.time > 0.35) {
      G.trickPts += Math.floor(G.drift.score);
      showMsg('DRIFT +' + Math.floor(G.drift.score), 0.9);
      SOUND.coin();
    }
    G.drift.active = false; G.drift.time = 0; G.drift.score = 0;
  }

  /* --- acceleration --- */
  var onRoad = (G.playerX >= -1 && G.playerX <= 1);
  var maxSpd = MAX_SPEED * (G.vehicle === 'bike' ? 1.06 : 1) * (1 + boost);
  var accel = CFG.accel * (G.vehicle === 'bike' ? 1.12 : 1);
  if (inputGas) { G.speed = U.increase(G.speed, accel * dt, maxSpd); }
  else if (inputBrake) { G.speed = U.increase(G.speed, CFG.braking * dt, 0); }
  else { G.speed = U.increase(G.speed, CFG.decel * dt, 0); }
  if (!onRoad && G.speed > CFG.offroadLimit) {
    G.speed = U.increase(G.speed, CFG.offroadDecel * dt, CFG.offroadLimit);
    if (Math.random() < 0.2) { G.shake = Math.max(G.shake, 0.15); }
  }
  if (G.speed < 0) { G.speed = 0; }
  if (G.speed > maxSpd) { G.speed = maxSpd; }

  /* --- move + lap --- */
  var oldPos = G.pos;
  G.pos = (G.pos + G.speed * dt) % (G.segments.length * CFG.segLen);
  if (G.pos < oldPos) {
    G.lap += 1;
    if (G.lap > G.laps) { finishRace(); return; }
    G.lapTimes.push(G.currentLapTime);
    G.currentLapTime = 0;
    showMsg('LAP ' + G.lap, 1.2);
    SOUND.count(true);
  }
  G.currentLapTime += dt * 1000;
  G.raceTime += dt * 1000;

  /* --- coins --- */
  var coins = seg.coins;
  if (coins) {
    for (var c = 0; c < coins.length; c++) {
      var coin = coins[c];
      if (!coin.taken && Math.abs(coin.offset - G.playerX) < 0.30 && !G.air.on) {
        coin.taken = true;
        G.coins += 1;
        SOUND.coin();
        G.particles.push({ x: G.playerX, y: 0, z: G.pos, life: 0.5, vy: 1.5, vx: U.rnd(-1, 1) });
      }
    }
  }

  /* --- rivals --- */
  for (var r = 0; r < G.racers.length; r++) {
    var rv = G.racers[r];
    if (rv.finished) { continue; }
    var rvSeg = findSegment(G.segments, rv.pos);
    var curve = rvSeg ? rvSeg.curve : 0;
    var target = MAX_SPEED * rv.skill * 0.94;
    rv.speed = U.increase(rv.speed, CFG.accel * dt, target);
    if (curve !== 0) {
      rv.offset = U.clamp(rv.offset - curve * dt * 0.22, -0.85, 0.85);
    }
    var rvOld = rv.pos;
    rv.pos = (rv.pos + rv.speed * dt) % (G.segments.length * CFG.segLen);
    if (rv.pos < rvOld && rv.pos < 200) {
      rv.lap += 1;
      if (rv.lap > G.laps) { rv.finished = true; rv.finishTime = G.raceTime; }
    }
  }

  /* --- position --- */
  var playerScore = G.lap * 1e9 + G.pos;
  var ahead = 0;
  for (var p = 0; p < G.racers.length; p++) {
    if ((G.racers[p].lap * 1e9 + G.racers[p].pos) > playerScore) { ahead += 1; }
  }
  G.position = ahead + 1;

  /* --- misc decay --- */
  G.shake = Math.max(0, G.shake - dt);
  if (G.msgTimer > 0) { G.msgTimer -= dt; }
  for (var pi = G.particles.length - 1; pi >= 0; pi--) {
    var pp = G.particles[pi];
    pp.life -= dt;
    pp.y += pp.vy * dt;
    pp.x += pp.vx * dt;
    if (pp.life <= 0) { G.particles.splice(pi, 1); }
  }

  SOUND.engine(speedPct, boost > 0);
}
