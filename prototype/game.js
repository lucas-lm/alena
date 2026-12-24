// Drawing, input and the stage builder. Rules live in core.js, stages in stages.js.
{
const $ = id => document.getElementById(id), T = 16;
const MAPS = [
  { name: 'Sky',    bg: '#2c5c8c', deep: '#1c3f64', floor: '#f3d8a4', dot: '#e2c088', wall: '#ffffff', shade: '#a9c8e6', rim: '#cfe2f4', block: 'a cloud' },
  { name: 'Frost',  bg: '#27646e', deep: '#18444c', floor: '#dfeef2', dot: '#c3dbe2', wall: '#2f7f78', shade: '#1d565a', rim: '#ffffff', block: 'a snowy pine' },
  { name: 'Garden', bg: '#28503a', deep: '#1b3828', floor: '#dcbc88', dot: '#c8a46c', wall: '#4c9a4e', shade: '#2c6638', rim: '#86c65e', block: 'a hedge' },
  { name: 'Marsh',  bg: '#54395f', deep: '#392643', floor: '#a69a6c', dot: '#8f8458', wall: '#c4567c', shade: '#4c2f55', rim: '#f6a6b4', block: 'a mushroom' },
  { name: 'Cave',   bg: '#6b352c', deep: '#47211c', floor: '#a8705a', dot: '#925c48', wall: '#4c3040', shade: '#2c1a28', rim: '#7a5262', block: 'rock' },
];
const WHAT = {
  '.': ['Floor', 'Safe to walk on.'], '#': ['Wall', 'Blocks walking and shifting. Every world has its own kind.'],
  S: ['Start', 'Where Alena wakes up.'], E: ['Exit', 'Reach it to finish the stage.'],
  '*': ['Ice', 'You slide until something stops you. A slide counts as one step.'],
  '~': ['Poison', `You have ${Core.POISON} moves to find a herb or the exit.`], '+': ['Herb', 'Cures poison. It grows back, so use it as often as you like.'],
  x: ['Spikes', 'Down for two steps, up for one. White tips mean they rise next. They stay down while you stand on them.'],
  k: ['Key', 'Opens every door in the stage.'], D: ['Door', 'A wall until you have the key.'],
};
const HOME = { '*': 1, '~': 3, x: 4, E: 2, '+': 2 };

// Alena, one letter per pixel
const body = ['....ssssssss....', '...ccccsscccc...', '...fccccccccf...', '....cccccccc....', '....dddddddd....', '.....bb..bb.....', '.....bb..bb.....'];
const hair = ['................', '.....hhhhhh.....', '....hhhhhhhh....', '...hhiihhhhhh...'];
const LOOK = {
  d: [...hair, '...hhhffffhhh...', '...hhffffffhh...', '...hhfeffefhh...', '...hhpffffphh...', '...hhhffffhhh...', ...body],
  u: [...hair, '...hhhhhhhhhh...', '...hhhhhhhhhh...', '...hhhhhhhhhh...', '...hhhhhhhhhh...', '...hhhhhhhhhh...', ...body],
  r: [...hair, '...hhhhhffff....', '...hhhhfffff....', '...hhhhffeff....', '...hhhhffffp....', '...hhhhhfff.....', ...body],
};
const INK = { h: '#b5432f', i: '#e0704a', f: '#ffd9b8', e: '#2b1a2b', p: '#f29a8c', s: '#fff3d0', c: '#f2b632', d: '#c98a1c', b: '#4a2f3c' };
const sprites = {};
for (const k of 'dur') {
  const c = sprites[k] = document.createElement('canvas'), g = c.getContext('2d'); c.width = c.height = 18;
  const put = (dx, dy, one) => LOOK[k].forEach((r, y) => [...r].forEach((p, x) => { if (p !== '.') { g.fillStyle = one || INK[p]; g.fillRect(x + 1 + dx, y + 1 + dy, 1, 1); } }));
  for (const [x, y] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) put(x, y, '#2b1a2b');
  put(0, 0);
}

const box = (g, c, x, y, w, h) => { g.fillStyle = c; g.fillRect(x, y, w, h); };
function floor(g, z, X, Y, x, y) {
  const m = MAPS[z], n = (x * 7 + y * 13 + z * 5) % 5;
  box(g, m.floor, X, Y, T, T);
  box(g, m.dot, X, Y + 15, T, 1); box(g, m.dot, X + 15, Y, 1, T);
  box(g, m.dot, X + 3 + n, Y + 4, 2, 1); box(g, m.dot, X + 10 - n, Y + 10, 2, 1);
}
function wall(g, z, X, Y) {            // 20px tall, so it overlaps the tile behind
  const m = MAPS[z], y = Y - 4;
  box(g, '#0003', X, Y + 14, T, 2);
  if (z === 1) {
    box(g, '#5a3a34', X + 7, Y + 11, 3, 4); box(g, m.shade, X + 1, y + 11, 14, 4); box(g, m.wall, X + 1, y + 10, 12, 4);
    box(g, m.shade, X + 3, y + 6, 11, 4); box(g, m.wall, X + 3, y + 5, 9, 4); box(g, m.wall, X + 5, y + 1, 6, 4);
    box(g, m.rim, X + 5, y + 1, 5, 2); box(g, m.rim, X + 3, y + 6, 4, 1); box(g, m.rim, X + 1, y + 11, 5, 1);
  } else if (z === 3) {
    box(g, m.shade, X, Y + 4, T, 11); box(g, '#ead9c0', X + 5, Y + 6, 6, 8); box(g, '#c9b29c', X + 9, Y + 6, 2, 8);
    box(g, m.wall, X + 1, y + 4, 14, 7); box(g, m.wall, X + 3, y + 1, 10, 3); box(g, '#96385f', X + 1, y + 9, 14, 2);
    box(g, m.rim, X + 4, y + 3, 3, 2); box(g, m.rim, X + 10, y + 5, 2, 2); box(g, m.rim, X + 3, y + 7, 2, 1);
  } else {
    box(g, m.shade, X, y + 3, T, 16); box(g, m.wall, X, y + 2, T, 12); box(g, m.wall, X + 2, y, 12, 2);
    box(g, m.rim, X + 2, y + 1, 5, 2); box(g, m.rim, X + 1, y + 4, 2, 2); box(g, m.shade, X + 11, y + 6, 3, 1); box(g, m.shade, X + 5, y + 10, 4, 1);
    if (z === 0) box(g, m.rim, X + 2, y + 12, 12, 3);
    if (z === 2) { box(g, '#ffd9e4', X + 9, y + 4, 2, 2); box(g, m.rim, X + 4, y + 7, 2, 1); }
    if (z === 4) { box(g, '#ff9a4a', X + 7, y + 11, 1, 4); box(g, '#ff9a4a', X + 8, y + 14, 3, 1); }
  }
}
function thing(g, c, X, Y, s, tick) {
  const B = (col, x, y, w, h) => box(g, col, X + x, Y + y, w, h);
  if (c === 'S') { B('#fff6e0', 3, 11, 10, 3); B('#b5432f', 4, 12, 8, 1); }
  if (c === 'E') { B('#3a2438', 1, -3, 14, 18); B('#ffd166', 2, -2, 12, 16); B(tick % 2 ? '#fff6e0' : '#ffeaa8', 4, 1, 8, 13); B('#fff', 6, 5, 4, 9); B('#3a2438', 1, 14, 14, 1); }
  if (c === '*') { B('#8fd0ea', 0, 0, 16, 16); B('#c9ecf8', 1, 1, 14, 13); B('#fff', 3, 4, 5, 1); B('#fff', 2, 5, 2, 1); B('#6fb6d6', 9, 10, 4, 1); B('#fff', 10, 7, 3, 1); }
  if (c === '~') { B('#5c2a6e', 1, 2, 14, 12); B('#5c2a6e', 3, 1, 10, 14); B('#a64fb0', 2, 3, 12, 9); B('#e08ae0', tick % 2 ? 4 : 5, 5, 3, 2); B('#e08ae0', 10, tick % 2 ? 8 : 9, 2, 2); }
  if (c === '+') { B('#2c6638', 7, 6, 2, 8); B('#4c9a4e', 3, 8, 4, 3); B('#4c9a4e', 9, 6, 4, 3); B('#fff', 5, 2, 6, 4); B('#fff', 6, 1, 4, 6); B('#ffd166', 7, 3, 2, 2); }
  if (c === 'x') {
    B('#3a2630', 1, 2, 14, 13);
    for (const [x, y] of [[2, 4], [7, 4], [12, 4], [2, 10], [7, 10], [12, 10]])
      if (s === 2) { B('#fff', x, y - 5, 1, 3); B('#dfe6ee', x, y - 2, 2, 3); B('#8d9aaa', x - (x > 11 ? 1 : 0), y + 1, 3, 2); } else { B('#8d9aaa', x, y + 1, 2, 1); if (s) B('#fff', x, y - 1, 1, 2); }   // tips show one step early
  }
  if (c === 'k') { const o = tick % 2; B('#8a5a10', 3, 5 - o, 6, 6); B('#ffd166', 3, 4 - o, 6, 6); B('#8a5a10', 5, 6 - o, 2, 2); B('#ffd166', 9, 6 - o, 5, 2); B('#ffd166', 12, 8 - o, 2, 2); }
  if (c === 'D') { B('#3a2438', 0, -4, 16, 19); B('#a8622e', 2, -2, 12, 16); B('#8a4c22', 6, -2, 1, 16); B('#8a4c22', 10, -2, 1, 16); B('#ffd166', 6, 5, 5, 5); B('#3a2438', 8, 7, 1, 2); }
  if (c === 'd') { B('#a8622e', 0, -4, 2, 18); B('#a8622e', 14, -4, 2, 18); B('#a8622e', 0, -4, 16, 2); }
}

// ---- State ----
const read = (k, d) => { try { return JSON.parse(localStorage.getItem('alena.' + k)) ?? d; } catch { return d; } };
const save = (k, v) => { try { localStorage.setItem('alena.' + k, JSON.stringify(v)); } catch {} };
let best = read('best2', {}), stage = 0, lv, past = [], now, moves = '', view = 2, face = 'd', flip = false, building = false, brush = '#', edits = [];
let mine = read('mine', null), anim = null, tick = 0, audio = null, par = 0;
const parsed = STAGES.map(s => Core.parse(s.map)), pars = parsed.map(l => Core.solve(l)?.length);
const cv = $('board'), g = cv.getContext('2d'), calm = matchMedia('(prefers-reduced-motion: reduce)');
try { mine = mine && Core.text(Core.parse(mine)); } catch { mine = null; }
mine ??= Core.text(parsed[1]);
const bestKey = i => STAGES[i].name + (parsed[i].w > 7 ? ' ' + parsed[i].w : '');   // a stage that grew starts a new record
const world = z => MAPS[lv.worlds[z]];

const title = () => stage < 0 ? 'Your stage' : STAGES[stage].name;
function setup() {                       // the parts of the page that change with the stage
  $('maps').hidden = lv.maps.length < 2 && !building;
  $('maps').replaceChildren(...lv.maps.map((m, z) => {
    const b = btn('', () => { if (!anim) { calmDown(); view = !building && view === z ? now.z : z; refresh(); } }), n = document.createElement('span');
    n.textContent = world(z).name; b.append(document.createElement('canvas'), n, document.createElement('small')); return b;
  }));
  const all = lv.maps.flat(2);
  $('guide').replaceChildren(...[...'E#*~+xkD'].filter(c => building || all.includes(c)).map(c => {
    const li = document.createElement('li'), d = document.createElement('div'), s = document.createElement('strong');
    s.textContent = WHAT[c][0]; d.append(s, document.createElement('br'), WHAT[c][1]); li.append(icon(c), d); return li;
  }));
  $('keyhelp').textContent = 'Arrows or WASD walk, hold to keep going. ' + (lv.maps.length > 1 ? 'Space shifts. ' : '') + (lv.maps.length > 2 ? 'If two worlds are open, E goes up and Q goes down. ' : '') + 'Z undoes, R restarts. Or click where to go.';
  $('addmap').disabled = lv.maps.length > 4; $('dropmap').disabled = lv.maps.length < 2;
  $('bigger').disabled = Math.max(lv.w, lv.h) > 11; $('smaller').disabled = Math.min(lv.w, lv.h) < 5;
}
const shut = c => c === '#' || (c === 'D' && !now.key);

function open(n, replay = '') {
  stage = n; lv = n < 0 ? Core.parse(mine) : parsed[n]; par = n < 0 ? Core.solve(lv)?.length : pars[n];
  calmDown(); note = '';
  past = []; moves = ''; now = Core.begin(lv); face = 'd'; anim = null;
  for (const d of replay) { const t = Core.step(lv, now, d); if (!t || now.won || now.dead) break; past.push(now); now = t; moves += d; }
  view = now.z; setup(); refresh();
}
// ---- Moving ----
// press() is a finger or key going down. Quick presses queue up; holding keeps walking, but only over safe tiles.
let hold = null, queue = null, route = [], goal = null, timer = 0, note = '';
const plain = c => '.S+kE'.includes(c) || (c === 'D' && now.key);
function calmDown() { hold = queue = goal = null; route = []; clearTimeout(timer); }
function press(d) { hold = 'lrud'.includes(d) ? { d, at: performance.now() } : null; route = []; goal = null; if (anim) queue = d; else move(d); }
function release(d) { if (!d || hold?.d === d) hold = null; }
function pump() {
  clearTimeout(timer);
  if (building || anim) return;
  if (now.won || now.dead) return calmDown();
  if (queue) { const d = queue; queue = null; return move(d); }
  if (route.length) { timer = setTimeout(() => route.length && !anim && move(route.shift()), calm.matches ? 90 : 0); return; }
  goal = null;
  if (hold) {
    const [, x, y] = Core.DIRS[hold.d];
    if (!plain(Core.at(lv, now.z, now.x + x, now.y + y))) return;
    timer = setTimeout(() => hold && !anim && move(hold.d), Math.max(calm.matches ? 110 : 0, 230 - (performance.now() - hold.at)));
  }
}
function move(d) {
  clearTimeout(timer);
  if (building || anim || now.won || now.dead) return;
  if ('lrud'.includes(d)) { face = d === 'l' ? 'r' : d; flip = d === 'l'; }
  const shift = d === 'U' || d === 'D', t = Core.step(lv, now, d), from = now;
  view = now.z; note = '';
  if (!t) { route = []; if (shift) note = there(now.z + Core.DIRS[d][0]); beep(110, .08); start({ bump: d, ms: 100 }); return refresh(); }
  past.push(now); moves += d; now = t;
  if (shift) { beep(140, .3); beep(d === 'U' ? 620 : 420, .22); } else beep(210, .07);
  start({ from, shift, ms: shift ? 340 : 70 + 35 * (Math.abs(t.x - from.x) + Math.abs(t.y - from.y)) });
  refresh();
}
const ways = () => 'UD'.split('').filter(d => lv.maps[now.z + Core.DIRS[d][0]]);
function shiftAny() {                    // Space, or a tap on Alena: shift if there is only one way to go
  if (now.won || now.dead || building) return;
  if (anim) return;
  const all = ways(), free = all.filter(d => !shut(Core.at(lv, now.z + Core.DIRS[d][0], now.x, now.y)));
  if (free.length === 1) press(free[0]); else if (all.length === 1) press(all[0]);
  else if (all.length) { note = free.length ? 'Two worlds are open. Pick one.' : 'Both worlds are blocked here.'; refresh(); }
}
function walkTo(x, y) {                  // tap a tile: walk there over safe floor, never through a hazard
  if (now.won || now.dead || anim) return;
  if (view !== now.z) { view = now.z; return refresh(); }
  if (x === now.x && y === now.y) return shiftAny();
  const target = Core.at(lv, now.z, x, y), seen = { [now.x + ',' + now.y]: '' }, q = [[now.x, now.y]];
  for (const [a, b] of q) {
    if (a === x && b === y) break;
    for (const d of 'lrud') {
      const [, i, j] = Core.DIRS[d], u = a + i, v = b + j, k = u + ',' + v, c = Core.at(lv, now.z, u, v);
      if (k in seen || shut(c) || ((u !== x || v !== y) && (!plain(c) || c === 'E'))) continue;
      seen[k] = seen[a + ',' + b] + d; q.push([u, v]);
    }
  }
  let p = seen[x + ',' + y];
  if (!p) { note = shut(target) ? 'That way is blocked here.' : 'No safe path there in this world.'; return refresh(); }
  if (p.length > 1 && !plain(target)) p = p.slice(0, -1);     // stop beside a hazard; the last step is yours
  calmDown(); goal = [x, y]; route = [...p]; move(route.shift());
}
function start(a) { if (calm.matches) return finish(); anim = { ...a, t: performance.now() }; requestAnimationFrame(frame); }
function finish() {
  anim = null; view = now.z;
  if (now.won) { beep(660, .1); setTimeout(beep, 110, 880, .2); const n = stage >= 0 && bestKey(stage); if (n && !(best[n] <= now.n)) { best[n] = now.n; save('best2', best); } }
  if (now.dead) beep(80, .3);
  refresh(); pump();
}
function frame(t) { if (!anim) return; if (t - anim.t >= anim.ms) return finish(); draw(t); requestAnimationFrame(frame); }
function undo() { calmDown(); anim = null; note = ''; if (!past.length) return refresh(); now = past.pop(); moves = moves.slice(0, -1); view = now.z; refresh(); }
function beep(f, len) {
  if (!audio) return;
  const o = audio.createOscillator(), v = audio.createGain(), t = audio.currentTime;
  o.type = 'triangle'; o.frequency.value = f; v.gain.setValueAtTime(.12, t); v.gain.exponentialRampToValueAtTime(.001, t + len);
  o.connect(v).connect(audio.destination); o.start(t); o.stop(t + len);
}

// ---- Drawing ----
function layer(z, hh) {
  const w = lv.worlds[z];
  const held = s => now.x === s[0] && now.y === s[1] && now.z === z && !building;
  for (let y = 0; y < lv.h; y++) {
    for (let x = 0; x < lv.w; x++) floor(g, w, x * T, y * T, x, y);
  }
  for (let y = 0; y < lv.h; y++) {
    for (let x = 0; x < lv.w; x++) {
      let c = lv.maps[z][y][x];
      if (c === '#') { wall(g, w, x * T, y * T); continue; }
      if (!building && now.key) { if (c === 'k') c = '.'; if (c === 'D') c = 'd'; }
      thing(g, c, x * T, y * T, held([x, y]) ? 0 : now.n % 3, tick);
    }
    if (hh && Math.round(hh.y) === y) hero(hh);
  }
}
function hero(h) {
  g.globalAlpha = h.a; box(g, '#0004', h.x * T + 3, h.y * T + 13, 10, 2);
  const X = Math.round(h.x * T) - 1, Y = Math.round(h.y * T - 4 - h.up) + (anim ? 0 : tick % 2);
  g.save(); if (flip && face === 'r') { g.translate(X * 2 + 18, 0); g.scale(-1, 1); }
  if (now.poison) g.filter = 'hue-rotate(250deg)';
  g.drawImage(sprites[face], X, Y); g.restore(); g.globalAlpha = 1;
}
function draw(t = 0) {
  const W = lv.w * T, H = lv.h * T;
  if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H; }
  const h = { x: now.x, y: now.y, up: 0, a: 1 }; let z = view;
  if (building) return layer(z, null), grid();
  if (anim) {
    const p = Math.min(1, Math.max(0, (t - anim.t) / anim.ms));
    if (anim.bump) { const [, x, y] = Core.DIRS[anim.bump], k = Math.sin(p * Math.PI) * .18; h.x += x * k; h.y += y * k; if ('UD'.includes(anim.bump)) h.up = Math.sin(p * Math.PI) * 4; }
    else if (anim.shift) {               // she stays put; an eye opens around her and the other world pours in
      const R = Math.hypot(W, H), cx = (h.x + .5) * T, cy = (h.y + .5) * T, rx = 6 + R * p ** 1.3, ry = 1 + R * p ** 2.4;
      const eye = (a, b) => { g.beginPath(); g.moveTo(cx - a, cy); g.quadraticCurveTo(cx, cy - b * 2, cx + a, cy); g.quadraticCurveTo(cx, cy + b * 2, cx - a, cy); };
      layer(anim.from.z, null); box(g, `rgba(20,8,30,${.45 * (1 - p)})`, 0, 0, W, H);
      eye(rx + 5, ry + 3); g.fillStyle = '#c8203c'; g.fill(); eye(rx + 2, ry + 1); g.fillStyle = '#fff6e0'; g.fill();
      g.save(); eye(rx, ry); g.clip(); layer(now.z, null); g.restore(); hero(h); return;
    } else { h.x = anim.from.x + (now.x - anim.from.x) * p; h.y = anim.from.y + (now.y - anim.from.y) * p; z = now.z; }
  } else if (z !== now.z) h.a = .45;
  if (now.dead && !anim) h.a = .5;
  layer(z, h);
  if (goal) { g.strokeStyle = '#fff6e0'; g.lineWidth = 1; g.strokeRect(goal[0] * T + 2.5, goal[1] * T + 2.5, T - 5, T - 5); }
}
function grid() { for (let y = 1; y < lv.h; y++) box(g, '#0003', 0, y * T, cv.width, 1); for (let x = 1; x < lv.w; x++) box(g, '#0003', x * T, 0, 1, cv.height); }
const MINI = { '*': '#7cc8ee', '~': '#a03cb4', '+': '#ffffff', x: '#20141c', E: '#ffd166', k: '#ff9d1e', D: '#8a4c22' };
function mini(c, z) {
  const q = 6, m = c.getContext('2d'); c.width = lv.w * q; c.height = lv.h * q;
  lv.maps[z].forEach((r, y) => r.forEach((t, x) => {
    if (now.key && !building && 'kD'.includes(t)) t = '.';
    box(m, t === '#' ? [ '#5a94c8', '#1f5f60', '#2f6e3a', '#5c2f5e', '#3a2230' ][lv.worlds[z]] : world(z).floor, x * q, y * q, q, q);
    if (MINI[t]) box(m, MINI[t], x * q + (t === 'E' ? 0 : 1), y * q + (t === 'E' ? 0 : 1), t === 'E' ? q : q - 2, t === 'E' ? q : q - 2);
  }));
  if (!building) { box(m, '#fff', now.x * q - 1, now.y * q - 1, q + 2, q + 2); box(m, '#e0301e', now.x * q, now.y * q, q, q); if (now.z !== z) box(m, shut(lv.maps[z][now.y][now.x]) ? '#2b1a2b' : '#fff', now.x * q + 1, now.y * q + 1, q - 2, q - 2); }
}

// ---- Page ----
function there(z) {
  if (!lv.maps[z]) return 'No world there';
  const c = lv.maps[z][now.y][now.x], n = world(z).name;
  if (c === '#') return `${n}: blocked by ${world(z).block}`;
  if (c === 'D' && !now.key) return `${n}: locked door`;
  if (c === 'x') return `${n}: spikes, ${Core.spikesUp(now.n) ? 'up' : 'down'}`;
  return `${n}: ${'.S'.includes(c) || (now.key && 'kD'.includes(c)) ? 'clear' : WHAT[c][0].toLowerCase()}`;
}
const btn = (label, fn, go) => { const b = document.createElement('button'); b.textContent = label; if (go) b.className = 'go'; b.onclick = fn; return b; };
function refresh() {
  const m = world(view === now.z || !anim ? view : now.z), root = document.documentElement.style;
  root.setProperty('--bg', m.bg); root.setProperty('--deep', m.deep);
  $('name').textContent = building ? 'Build a stage' : title();
  $('hint').textContent = building ? 'Pick a map, pick a tile, then paint on the board. Start with one map and add more.' : stage < 0 ? 'Made in the builder.' : STAGES[stage].hint;
  document.querySelectorAll('#stages button').forEach((b, i) => { b.setAttribute('aria-pressed', !building && i === stage); b.classList.toggle('done', !!best[bestKey(i)]); });
  $('mode').textContent = building ? 'Back to playing' : 'Build a stage'; $('mode').setAttribute('aria-pressed', building);
  document.querySelectorAll('#maps button').forEach((b, z) => {
    mini(b.firstChild, z); b.classList.toggle('here', building ? z === view : z === now.z); b.setAttribute('aria-pressed', z === (anim ? now.z : view));
    b.lastChild.textContent = building ? '' : z === now.z ? 'Alena is here' : z === view && !anim ? 'Just looking' : Math.abs(z - now.z) > 1 ? 'Too far to shift' : there(z).split(': ')[1].replace(/^./, c => c.toUpperCase());
  });
  $('play').style.display = building ? 'none' : 'grid'; $('build').hidden = !building;
  if (building) document.querySelectorAll('#paint button').forEach(b => b.setAttribute('aria-pressed', b.dataset.c === brush));
  const over = now.won || now.dead;
  for (const [d, i] of [['U', -1], ['D', 1]]) {
    const b = document.querySelector(`[data-m=${d}]`), z = now.z + i, w = lv.maps[z] && world(z);
    b.style.display = lv.maps.length < 2 || (!w && lv.maps.length === 2) ? 'none' : ''; b.style.visibility = w ? '' : 'hidden';
    if (!w) continue;
    b.disabled = over || shut(lv.maps[z][now.y][now.x]); b.style.background = w.bg;
    b.firstChild.textContent = `Shift to ${w.name}`; b.lastChild.textContent = there(z).split(': ')[1].replace(/^./, c => c.toUpperCase());
  }
  $('steps').textContent = note || `${now.n} ${now.n === 1 ? 'step' : 'steps'}${now.key ? ', has key' : ''}`; $('undo').disabled = !past.length;
  $('poison').hidden = !now.poison; $('poison').textContent = `Poison: ${now.poison}`;
  const say = $('say'); say.hidden = building || anim || !over;
  if (!say.hidden) {
    const h = document.createElement('h2'), p = document.createElement('p'), r = document.createElement('div'); r.className = 'row';
    if (now.won) {
      h.textContent = 'Out of the maze'; p.textContent = now.n === par ? `${now.n} steps, the shortest way there is.` : `${now.n} steps. The shortest way takes ${par}.`;
      if (stage >= 0 && stage < STAGES.length - 1) r.append(btn('Next stage', () => open(stage + 1), 1));
      if (stage < 0) r.append(btn('Back to building', () => build(true), 1));
      r.append(btn('Play again', () => open(stage)));
    } else {
      h.textContent = now.dead === 'poison' ? 'The poison won' : 'Ouch, spikes'; p.textContent = 'Undo as far back as you like.';
      r.append(btn('Undo', undo, 1), btn('Restart', () => open(stage)));
    }
    say.replaceChildren(h, p, r);
  }
  draw(performance.now());
}

// ---- Builder ----
function build(on) {
  building = on; anim = null; calmDown();
  if (on) { lv = Core.parse(mine); past = []; now = Core.begin(lv); view = lv.start.z; setup(); checkup(); refresh(); } else open(stage);
}
function checkup() {
  mine = Core.text(lv); save('mine', mine); $('src').value = mine;
  const p = Core.solve(lv), hops = p && p.replace(/[lrud]/g, '').length;
  $('check').textContent = p ? `Solvable. The shortest way takes ${p.length} steps, with ${hops} ${hops === 1 ? 'shift' : 'shifts'}.` : 'No way out yet. Open a path to the exit.';
}
let stroke = false;
function paint(e) {
  const r = cv.getBoundingClientRect(), x = Math.floor((e.clientX - r.left) / r.width * lv.w), y = Math.floor((e.clientY - r.top) / r.height * lv.h);
  const row = lv.maps[view][y], old = row?.[x];
  if (!old || old === brush || old === 'S' || old === 'E') return;
  if (!stroke) { edits.push(Core.text(lv)); stroke = true; }
  if ('SE'.includes(brush)) { for (const m of lv.maps) for (const q of m) q.forEach((c, i) => { if (c === brush) q[i] = '.'; }); if (brush === 'S') { lv.start = { z: view, x, y }; now = Core.begin(lv); } }
  row[x] = brush; refresh();
}
function loadText(t) {
  try { const l = Core.parse(t); edits.push(mine); lv = l; now = Core.begin(lv); view = lv.start.z; setup(); checkup(); refresh(); }
  catch (e) { $('check').textContent = e.message; }
}

// ---- Wiring ----
STAGES.forEach((s, i) => { const b = btn(i + 1, () => { building = false; open(i); }); b.setAttribute('aria-label', `Stage ${i + 1}, ${s.name}`); $('stages').append(b); });
function icon(c) { const k = document.createElement('canvas'), q = k.getContext('2d'), z = HOME[c] ?? 2; k.width = 16; k.height = 20; q.translate(0, 4); floor(q, z, 0, 0, 0, 0); c === '#' ? wall(q, z, 0, 0) : thing(q, c, 0, 0, 2, 0); return k; }
for (const c of '.#*~+xkDSE') { const b = btn('', () => { brush = c; refresh(); }); b.dataset.c = c; b.append(icon(c), WHAT[c][0]); $('paint').append(b); }
document.querySelectorAll('[data-m]').forEach(b => b.onclick = e => { if (b.classList.contains('hop')) press(b.dataset.m); else if (!e.detail) { press(b.dataset.m); release(); } });
// The arrow buttons work as one pad: slide a thumb across it to turn, hold to keep walking.
{ const pad = $('dpad'); let on = null;
  const feel = e => { const d = document.elementFromPoint(e.clientX, e.clientY)?.closest('#dpad button')?.dataset.m; if (d && d !== on) { on = d; press(d); } };
  pad.addEventListener('pointerdown', e => { e.preventDefault(); pad.setPointerCapture(e.pointerId); on = null; feel(e); });
  pad.addEventListener('pointermove', e => { if (on) feel(e); });
  for (const n of ['pointerup', 'pointercancel']) pad.addEventListener(n, () => { on = null; release(); });
}
$('addmap').onclick = () => {
  const w = [2, 1, 3, 4, 0].find(i => !lv.worlds.includes(i)); if (w === undefined) return;
  edits.push(mine); let z = lv.worlds.findIndex(i => i > w); if (z < 0) z = lv.worlds.length;
  lv.worlds.splice(z, 0, w); lv.maps.splice(z, 0, lv.maps[0].map((r, y) => r.map((c, x) => !x || !y || x === lv.w - 1 || y === lv.h - 1 ? '#' : '.')));
  if (z <= lv.start.z) lv.start.z++; now = Core.begin(lv); view = z; setup(); checkup(); refresh();
};
function resize(by) {                      // add or remove the row and column just inside the far walls
  const n = lv.w - 2, k = lv.h - 2;
  if (by < 0 && lv.maps.some(m => m.some((r, y) => r.some((c, x) => (x === n || y === k) && 'SE'.includes(c))))) { $('check').textContent = 'The start or the exit is on the edge that would go. Move it first.'; return; }
  edits.push(mine);
  for (const m of lv.maps) {
    if (by > 0) { m.forEach((r, y) => r.splice(-1, 0, y && y < lv.h - 1 ? '.' : '#')); m.splice(-1, 0, m[0].map((c, x) => x && x < lv.w ? '.' : '#')); }
    else { m.splice(k, 1); m.forEach(r => r.splice(n, 1)); }
  }
  lv.w += by; lv.h += by; setup(); checkup(); refresh();
}
$('bigger').onclick = () => resize(1); $('smaller').onclick = () => resize(-1);
$('dropmap').onclick = () => {
  if (lv.maps[view].flat().some(c => 'SE'.includes(c))) { $('check').textContent = 'This map holds the start or the exit. Move them to another map first.'; return; }
  edits.push(mine); lv.maps.splice(view, 1); lv.worlds.splice(view, 1); if (view < lv.start.z) lv.start.z--; now = Core.begin(lv); view = lv.start.z; setup(); checkup(); refresh();
};
$('undo').onclick = undo; $('again').onclick = () => open(stage); $('mode').onclick = () => { if (building && stage < 0) stage = 0; build(!building); };
$('test').onclick = () => { building = false; open(-1); };
$('unpaint').onclick = () => { if (edits.length) { const t = edits.pop(), z = view; loadText(t); edits.pop(); view = Math.min(z, lv.maps.length - 1); refresh(); } };
$('blank').onclick = () => { edits.push(mine); lv.maps.forEach(m => m.forEach((r, y) => r.forEach((c, x) => { if (!'SE'.includes(c)) r[x] = !x || !y || x === lv.w - 1 || y === lv.h - 1 ? '#' : '.'; }))); checkup(); refresh(); };
$('copy').onclick = async () => { try { await navigator.clipboard.writeText(mine); $('copy').textContent = 'Copied'; } catch { $('src').select(); $('copy').textContent = 'Selected, copy it'; } setTimeout(() => $('copy').textContent = 'Copy text', 1500); };
$('load').onclick = () => loadText($('src').value);
$('sound').onclick = () => { if (audio) { audio.close(); audio = null; } else { try { audio = new AudioContext(); beep(520, .1); } catch {} } $('sound').textContent = audio ? 'Sound on' : 'Sound off'; $('sound').setAttribute('aria-pressed', !!audio); };
const KEYS = { arrowup: 'u', w: 'u', arrowdown: 'd', s: 'd', arrowleft: 'l', a: 'l', arrowright: 'r', d: 'r', e: 'U', q: 'D', pageup: 'U', pagedown: 'D' };
addEventListener('keydown', e => {
  if (building || e.ctrlKey || e.metaKey || e.altKey) return;
  const k = e.key.toLowerCase(), d = KEYS[k];
  if (d) { e.preventDefault(); if (!e.repeat) press(d); }
  else if (k === ' ' || k === 'enter') {
    if (document.activeElement.matches('button,textarea')) return;      // someone is using the buttons by keyboard
    e.preventDefault(); if (e.repeat) return;
    if (!$('say').hidden) $('say').querySelector('button').click(); else if (k === ' ') shiftAny();
  } else if (k === 'z') undo(); else if (k === 'r') open(stage);
});
addEventListener('keyup', e => release(KEYS[e.key.toLowerCase()] ?? '-'));
addEventListener('blur', () => release());
addEventListener('click', e => { if (e.detail) e.target.closest?.('button')?.blur(); });   // so Space keeps meaning "shift"
const spot = e => { const r = cv.getBoundingClientRect(); return [Math.floor((e.clientX - r.left) / r.width * lv.w), Math.floor((e.clientY - r.top) / r.height * lv.h)]; };
let from = null, swiped = null;
cv.addEventListener('pointerdown', e => { cv.setPointerCapture(e.pointerId); from = [e.clientX, e.clientY]; swiped = null; if (building) { stroke = false; paint(e); } });
cv.addEventListener('pointermove', e => {
  if (!from) return; if (building) return paint(e);
  const x = e.clientX - from[0], y = e.clientY - from[1];               // swipe to walk, keep the finger down to keep walking
  if (Math.max(Math.abs(x), Math.abs(y)) < 22) return;
  const d = Math.abs(x) > Math.abs(y) ? (x < 0 ? 'l' : 'r') : y < 0 ? 'u' : 'd';
  from = [e.clientX, e.clientY]; if (d !== swiped) { swiped = d; press(d); }
});
cv.addEventListener('pointerup', e => {
  if (!from) return; from = null; release();
  if (building) { if (stroke) checkup(); stroke = false; } else if (!swiped) walkTo(...spot(e));
});
cv.addEventListener('pointercancel', () => { if (building && stroke) checkup(); from = null; stroke = false; release(); });
setInterval(() => { tick++; if (!anim && !document.hidden) draw(); }, 450);

const hot = window.claude?.hot;
hot?.snapshot?.(() => ({ v: 3, stage, moves, building }));
const boot = (d = {}) => { if (d?.v !== 3) d = {}; open(d.stage >= -1 && d.stage < STAGES.length ? d.stage : 0, d.moves || ''); if (d.building) build(true); };
hot?.ready ? hot.ready(boot) : boot(hot?.data);
}
