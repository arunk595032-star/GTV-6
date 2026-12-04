/* Street Parkour Racers - game3.js
   Rendering, HUD, game flow (menu, countdown, pause, results), main loop. */
"use strict";

/* ================= RENDERING ================= */
var canvas = $('game');
var ctx = canvas.getContext('2d');
var W = 0, H = 0, DPR = 1;
var currentFogColor = '#a8d8f0';

function resize() {
  DPR = Math.min(window.devicePixelRatio || 1, 2);
  W = window.innerWidth;
  H = window.innerHeight;
  canvas.width = Math.round(W * DPR);
  canvas.height = Math.round(H * DPR);
  canvas.style.width = W + 'px';
  canvas.style.height = H + 'px';
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
}
window.addEventListener('resize', resize);
resize();

function project(p, camX, camY, camZ, camDepth, width, height, roadW) {
  p.camera.x = (p.world.x || 0) - camX;
  p.camera.y = (p.world.y || 0) - camY;
  p.camera.z = (p.world.z || 0) - camZ;
  p.screen.scale = camDepth / p.camera.z;
  p.screen.x = Math.round((width / 2) + (p.screen.scale * p.camera.x * width / 2));
  p.screen.y = Math.round((height / 2) - (p.screen.scale * p.camera.y * height / 2));
  p.screen.w = Math.round(p.screen.scale * roadW * width / 2);
}

function drawPolygon(g, x1, y1, x2, y2, x3, y3, x4, y4, color) {
  g.fillStyle = color;
  g.beginPath();
  g.moveTo(x1, y1);
  g.lineTo(x2, y2);
  g.lineTo(x3, y3);
  g.lineTo(x4, y4);
  g.closePath();
  g.fill();
}

function renderSegment(g, width, lanes, x1, y1, w1, x2, y2, w2, fog, color) {
  var r1 = w1 / Math.max(6, 2 * lanes);
  var r2 = w2 / Math.max(6, 2 * lanes);
  var l1 = w1 / Math.max(32, 2 * lanes);
  var l2 = w2 / Math.max(32, 2 * lanes);

  g.fillStyle = color.grass;
  g.fillRect(0, y2, width, y1 - y2);

  drawPolygon(g, x1 - w1 - r1, y1, x1 - w1, y1, x2 - w2, y2, x2 - w2 - r2, y2, color.rumble);
  drawPolygon(g, x1 + w1 + r1, y1, x1 + w1, y1, x2 + w2, y2, x2 + w2 + r2, y2, color.rumble);
  drawPolygon(g, x1 - w1, y1, x1 + w1, y1, x2 + w2, y2, x2 - w2, y2, color.road);

  if (color.lane) {
    var lw1 = (w1 * 2) / lanes;
    var lw2 = (w2 * 2) / lanes;
    var lx1 = x1 - w1 + lw1;
    var lx2 = x2 - w2 + lw2;
    for (var lane = 1; lane < lanes; lane++, lx1 += lw1, lx2 += lw2) {
      drawPolygon(g, lx1 - l1 / 2, y1, lx1 + l1 / 2, y1, lx2 + l2 / 2, y2, lx2 - l2 / 2, y2, color.lane);
    }
  }

  if (fog < 1) {
    g.globalAlpha = 1 - fog;
    g.fillStyle = currentFogColor;
    g.fillRect(0, y2, width, y1 - y2);
    g.globalAlpha = 1;
  }
}

function drawVehicleSprite(g, destX, destY, destW, destH, color, isBike, lean) {
  var w = Math.max(2, destW), h = Math.max(2, destH);
  g.save();
  g.translate(destX, destY);
  var s = w / 100;
  g.scale(s, s);
  g.rotate(lean || 0);
  if (isBike) {
    g.fillStyle = '#222';
    g.beginPath(); g.arc(-14, -8, 10, 0, 6.2832); g.fill();
    g.beginPath(); g.arc(14, -8, 10, 0, 6.2832); g.fill();
    g.fillStyle = color;
    g.fillRect(-10, -42, 20, 26);
    g.fillStyle = '#ffd766';
    g.fillRect(-4, -52, 8, 10);
    g.fillStyle = 'rgba(255,255,255,0.35)';
    g.fillRect(-6, -46, 12, 8);
  } else {
    g.fillStyle = '#1a1a1a';
    g.fillRect(-34, -12, 68, 10);
    g.fillStyle = color;
    g.fillRect(-30, -36, 60, 26);
    g.fillStyle = 'rgba(255,255,255,0.28)';
    g.fillRect(-24, -50, 48, 16);
    g.fillStyle = '#1a1a1a';
    g.fillRect(-16, -47, 32, 12);
    g.fillStyle = '#ffd766';
    g.fillRect(-28, -32, 8, 8);
    g.fillRect(20, -32, 8, 8);
    g.fillStyle = '#ff4444';
    g.fillRect(-28, -12, 7, 4);
    g.fillRect(21, -12, 7, 4);
  }
  g.restore();
}

function drawCoin(g, x, y, w, spin) {
  var r = Math.max(1.5, w / 2);
  var sq = Math.abs(Math.cos(spin));
  g.fillStyle = '#ffb400';
  g.beginPath(); g.ellipse(x, y, r * (0.25 + 0.75 * sq), r, 0, 0, 6.2832); g.fill();
  g.fillStyle = '#ffe08a';
  g.beginPath(); g.ellipse(x, y, r * (0.25 + 0.75 * sq) * 0.55, r * 0.55, 0, 0, 6.2832); g.fill();
}

function renderBackground(sky) {
  var grad = ctx.createLinearGradient(0, 0, 0, H * 0.55);
  grad.addColorStop(0, sky.top);
  grad.addColorStop(1, sky.bottom);
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, W, H);
  var horizon = H * 0.5;
  ctx.fillStyle = 'rgba(15,22,45,0.55)';
  for (var i = 0; i < 14; i++) {
    var seed = (i * 9301 + 49297) % 233280;
    var bw = 30 + (seed % 70);
    var bh = 30 + (seed % 110);
    var bx = ((i * 137 + (G.pos * 0.012)) % (W + 160)) - 80;
    if (bx < -80) { bx += W + 160; }
    ctx.fillRect(bx, horizon - bh, bw, bh);
  }
  ctx.fillStyle = currentFogColor;
  ctx.globalAlpha = 0.35;
  ctx.fillRect(0, horizon, W, H * 0.15);
  ctx.globalAlpha = 1;
}

function render() {
  var track = TRACKS[G.trackIndex];
  currentFogColor = track.fog;
  renderBackground(track.sky);

  var baseSeg = findSegment(G.segments, G.pos);
  if (!baseSeg) { return; }
  var basePercent = (G.pos % CFG.segLen) / CFG.segLen;
  var camDepth = 1 / Math.tan(((CFG.fov / 2) * Math.PI) / 180);
  var camHeight = CFG.camHeight + (G.air.on ? G.air.y * 6 : 0);
  var playerY = baseSeg.p1.world.y + basePercent * (baseSeg.p2.world.y - baseSeg.p1.world.y);
  var maxy = H;
  var n, i, segment;
  var x = 0;
  var dx = -(baseSeg.curve * basePercent);

  if (G.shake > 0) {
    ctx.save();
    ctx.translate((Math.random() - 0.5) * G.shake * 16, (Math.random() - 0.5) * G.shake * 8);
  }

  var loopLen = G.segments.length * CFG.segLen;

  for (n = 0; n < CFG.drawDist; n++) {
    segment = G.segments[(baseSeg.index + n) % G.segments.length];
    segment.looped = segment.index < baseSeg.index;
    segment.clip = maxy;
    var camZ = G.pos - (segment.looped ? loopLen : 0);

    project(segment.p1, G.playerX * CFG.roadWidth, camHeight - playerY, camZ, camDepth, W, H, CFG.roadWidth);
    project(segment.p2, G.playerX * CFG.roadWidth - x - dx, camHeight - playerY, camZ, camDepth, W, H, CFG.roadWidth);
    x += dx;
    dx += segment.curve;

    if ((segment.p1.camera.z <= camDepth) || (segment.p2.screen.y >= maxy) || (segment.p2.screen.y >= segment.p1.screen.y)) {
      continue;
    }

    renderSegment(ctx, W, CFG.lanes, segment.p1.screen.x, segment.p1.screen.y, segment.p1.screen.w, segment.p2.screen.x, segment.p2.screen.y, segment.p2.screen.w, Math.max(0, 1 - Math.pow(n / CFG.drawDist, 3)), segment.color);
    maxy = segment.p1.screen.y;
  }

  /* Sprites: coins and rivals (back to front) */
  for (n = CFG.drawDist - 1; n >= 0; n--) {
    segment = G.segments[(baseSeg.index + n) % G.segments.length];
    if (segment.p1.camera.z <= camDepth) { continue; }
    if (segment.p1.screen.y > segment.clip) { continue; }
    for (i = 0; i < segment.coins.length; i++) {
      var coin = segment.coins[i];
      if (coin.taken) { continue; }
      var coinScale = segment.p1.screen.scale;
      var coinX = segment.p1.screen.x + coinScale * coin.offset * CFG.roadWidth * W / 2;
      var coinY = segment.p1.screen.y - coinScale * 40;
      var coinW = 30 * coinScale * W / 2;
      drawCoin(ctx, coinX, coinY, coinW, G.raceTime * 0.01 + segment.index);
    }
    for (i = 0; i < G.racers.length; i++) {
      var rv = G.racers[i];
      var rvSegIdx = Math.floor(rv.pos / CFG.segLen) % G.segments.length;
      if (rvSegIdx !== segment.index) { continue; }
      var rvScale = segment.p1.screen.scale;
      var rvX = segment.p1.screen.x + rvScale * rv.offset * CFG.roadWidth * W / 2;
      var rvY = segment.p1.screen.y;
      var rvW = 90 * rvScale * W / 2;
      var rvH = 56 * rvScale * W / 2;
      drawVehicleSprite(ctx, rvX, rvY, rvW, rvH, rv.color, rv.veh === 'bike', 0);
    }
  }

  /* Player */
  drawVehicleSprite(
    ctx,
    W / 2,
    H - 84 - (G.air.on ? G.air.y * 0.35 : 0),
    100,
    60,
    '#4da6ff',
    G.vehicle === 'bike',
    G.drift.active ? (G.playerX > 0 ? -0.12 : 0.12) : 0
  );

  if (G.shake > 0) { ctx.restore(); }
}

/* ================= HUD ================= */
function updateHUD() {
  if (G.mode !== 'race' && G.mode !== 'pause' && G.mode !== 'countdown') { return; }
  var lap = U.clamp(G.lap, 1, G.laps);
  $('hud-lap').textContent = 'LAP ' + lap + '/' + G.laps;
  $('hud-time').textContent = U.fmtTime(G.currentLapTime);
  $('hud-pos').textContent = G.position + '/' + (G.racers.length + 1);
  $('hud-speed').textContent = Math.round((G.speed / MAX_SPEED) * 240) + ' KM/H';
  $('hud-score').textContent = 'COINS ' + G.coins + ' | TRICK PTS ' + G.trickPts;
  $('nitro-bar').style.width = G.nitroFuel + '%';
  if (G.drift.active) {
    var dl = $('drift-label');
    dl.textContent = 'DRIFT +' + Math.floor(G.drift.score);
    dl.style.opacity = 1;
  } else {
    $('drift-label').style.opacity = 0;
  }
  var msgEl = $('hud-msg');
  if (G.msgTimer > 0) {
    msgEl.textContent = G.msg;
    msgEl.style.opacity = U.clamp(G.msgTimer, 0, 1);
  } else {
    msgEl.style.opacity = 0;
  }
}

/* ================= GAME FLOW ================= */
function buildMenu() {
  var groups = [
    { el: $('m-track'), opts: ['HARBOR LOOP', 'SKY RAMP'], sel: 0, apply: function (v) { G.trackIndex = v; } },
    { el: $('m-veh'), opts: ['CAR', 'BIKE'], sel: 0, apply: function (v) { G.vehicle = (v === 0) ? 'car' : 'bike'; } },
    { el: $('m-laps'), opts: ['1', '3', '5'], sel: 1, apply: function (v) { G.laps = [1, 3, 5][v]; } },
    { el: $('m-rivals'), opts: ['1', '2', '3'], sel: 2, apply: function (v) { G.rivals = [1, 2, 3][v]; } }
  ];
  for (var gi = 0; gi < groups.length; gi++) {
    (function (grp) {
      while (grp.el.firstChild) { grp.el.removeChild(grp.el.firstChild); }
      for (var oi = 0; oi < grp.opts.length; oi++) {
        (function (optIdx) {
          var btn = document.createElement('button');
          btn.className = 'btn' + (grp.sel === optIdx ? ' on' : '');
          btn.textContent = grp.opts[optIdx];
          btn.addEventListener('click', function () {
            grp.sel = optIdx;
            grp.apply(optIdx);
            var kids = grp.el.children;
            for (var k = 0; k < kids.length; k++) { kids[k].classList.toggle('on', k === optIdx); }
            refreshBestLabel();
            SOUND.ensure(); SOUND.resume(); SOUND.beep(600, 0.05, 'sine', 0.08);
          });
          grp.el.appendChild(btn);
        })(oi);
      }
      grp.apply(grp.sel);
    })(groups[gi]);
  }
  refreshBestLabel();
}

function refreshBestLabel() {
  var b = G.best[bestKey()];
  $('m-best').textContent = b ? 'BEST TIME (' + TRACKS[G.trackIndex].name + ', ' + G.laps + ' laps): ' + U.fmtTime(b) : 'No best time yet for this setup - set one!';
}

function startRace() {
  SOUND.ensure();
  SOUND.resume();
  G.segments = TRACKS[G.trackIndex].build();
  G.lap = 1;
  G.raceTime = 0;
  G.currentLapTime = 0;
  G.lapTimes = [];
  G.speed = 0;
  G.pos = 0;
  G.playerX = 0;
  G.nitroFuel = 100;
  G.nitroActive = false;
  G.drift = { active: false, time: 0, score: 0 };
  G.air = { on: false, y: 0, vy: 0, spin: 0, flips: 0 };
  G.coins = 0;
  G.airTime = 0;
  G.trickPts = 0;
  G.shake = 0;
  G.particles = [];
  G.msg = '';
  G.msgTimer = 0;
  G.position = 1;
  G.countdownShown = '';
  initRivals();
  G.mode = 'countdown';
  hide($('menu'));
  hide($('results'));
  hide($('pause'));
  show($('count'));
  show($('hud'));
  if (IS_TOUCH) { show($('touch')); } else { hide($('touch')); }
  $('t-switch').textContent = (G.vehicle === 'car') ? 'CAR' : 'BIKE';
  G.countdownStart = performance.now();
}

function updateCountdown(now) {
  var t = (now - G.countdownStart) / 1000;
  var display = (t < 1) ? '3' : (t < 2) ? '2' : (t < 3) ? '1' : 'GO!';
  if (G.countdownShown !== display) {
    G.countdownShown = display;
    SOUND.count(display === 'GO!');
  }
  if (t < 3.7) {
    $('count-num').textContent = display;
  } else {
    hide($('count'));
    G.mode = 'race';
  }
}

function togglePause() {
  if (G.mode === 'race') {
    G.mode = 'pause';
    show($('pause'));
  } else if (G.mode === 'pause') {
    G.mode = 'race';
    hide($('pause'));
  }
}

function finishRace() {
  G.mode = 'finished';
  hide($('hud'));
  hide($('touch'));
  hide($('pause'));
  hide($('count'));
  var playerFinish = G.raceTime;
  var standings = [{ name: 'YOU', time: playerFinish, isYou: true }];
  for (var r = 0; r < G.racers.length; r++) {
    var rv = G.racers[r];
    var rvFinish = rv.finished ? rv.finishTime : playerFinish + (1 - rv.skill) * 40000;
    standings.push({ name: rv.name, time: rvFinish, isYou: false });
  }
  standings.sort(function (a, b) { return a.time - b.time; });
  G.results = standings;
  var myIdx = 0;
  for (var i = 0; i < standings.length; i++) { if (standings[i].isYou) { myIdx = i; } }
  $('r-title').textContent = (standings[0].isYou ? 'VICTORY!' : 'FINISHED P' + (myIdx + 1));
  var stats = 'Time: ' + U.fmtTime(G.raceTime) + ' | Coins: ' + G.coins + ' | Trick points: ' + G.trickPts;
  var b = G.best[bestKey()];
  if (!b || G.raceTime < b) {
    G.best[bestKey()] = G.raceTime;
    saveBest();
    stats += ' | NEW BEST TIME!';
  } else {
    stats += ' | Best: ' + U.fmtTime(b);
  }
  $('r-stats').textContent = stats;
  var rows = '';
  for (var j = 0; j < standings.length; j++) {
    rows += '<tr class="' + (standings[j].isYou ? 'you' : '') + '"><td>' + (j + 1) + '</td><td>' + standings[j].name + '</td><td>' + U.fmtTime(standings[j].time) + '</td></tr>';
  }
  $('r-table').innerHTML = '<tr><th>POS</th><th>RACER</th><th>TIME</th></tr>' + rows;
  show($('results'));
  SOUND.count(true);
}

function quitToMenu() {
  G.mode = 'menu';
  hide($('hud')); hide($('touch')); hide($('pause')); hide($('count')); hide($('results'));
  show($('menu'));
  refreshBestLabel();
}

/* ================= MENU BUTTONS ================= */
$('m-start').addEventListener('click', startRace);
$('p-resume').addEventListener('click', togglePause);
$('p-restart').addEventListener('click', startRace);
$('p-quit').addEventListener('click', quitToMenu);
$('r-again').addEventListener('click', startRace);
$('r-menu').addEventListener('click', quitToMenu);
$('b-sound').addEventListener('click', function () {
  SOUND.ensure();
  SOUND.enabled = !SOUND.enabled;
  $('b-sound').textContent = 'SOUND: ' + (SOUND.enabled ? 'ON' : 'OFF');
});

/* ================= MAIN LOOP ================= */
var last = performance.now();
var gdt = 0;

function frame(now) {
  gdt = (now - last) / 1000;
  last = now;
  if (gdt > 0.25) { gdt = 0.25; }
  if (G.mode === 'countdown') {
    updateCountdown(now);
    render();
  } else if (G.mode === 'race') {
    update(gdt);
    render();
  } else if (G.mode === 'finished') {
    render();
  } else {
    if (G.segments) { render(); } else { renderMenuBg(); }
  }
  updateHUD();
  requestAnimationFrame(frame);
}

function renderMenuBg() {
  currentFogColor = TRACKS[0].fog;
  renderBackground(TRACKS[0].sky);
}

loadBest();
buildMenu();
requestAnimationFrame(frame);
