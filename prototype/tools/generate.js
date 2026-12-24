// Grows one stage: carve a route, then change tiles one at a time towards the target below.
// node tools/generate.js 3   prints that stage, ready to paste into stages.js
const C = require('../core.js');
let seed = 7; const R = () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 2 ** 32; };
const I = n => Math.floor(R() * n);
// own: tiles each map may hold, top to bottom. want: how often the solution should use each.
const specs = [
  { name: 'Back and forth', hint: 'Shift more than once. Each world only shows half of the way.', worlds: [1, 2], own: ['', ''], n: 7, len: 13, jumps: 4, sz: 1, ez: 1, want: {} },
  { name: 'Thin ice', hint: 'On ice you slide until something stops you. Shifting onto it is safe.', worlds: [1, 2], own: ['***', ''], n: 7, len: 14, jumps: 4, sz: 1, ez: 0, want: { '*': 3 } },
  { name: 'Counting steps', hint: 'Spikes go down, down, up as you move. White tips mean they rise next.', worlds: [2, 4], own: ['', 'xxx'], n: 7, len: 16, jumps: 4, sz: 0, ez: 0, want: { x: 3 } },
  { name: 'Three worlds', hint: 'From the middle world you can shift two ways. You cannot skip a world.', worlds: [1, 2, 4], own: ['**', '', 'xx'], n: 8, len: 22, jumps: 7, sz: 1, ez: 2, want: { '*': 2, x: 2 } },
  { name: 'Bad mushrooms', hint: 'Poison gives you six moves. Find a herb, or the exit, in time.', worlds: [1, 2, 3], own: ['**', '+', '~~~'], n: 9, len: 27, jumps: 8, sz: 0, ez: 2, want: { '~': 2, '+': 1, '*': 1 } },
  { name: 'Lost key', hint: 'One key opens every door, in every world.', worlds: [2, 3, 4], own: ['+', '~~', 'xx'], n: 9, len: 33, jumps: 9, sz: 0, ez: 1, key: 1, want: { k: 1, D: 1, x: 2, '~': 1 } },
  { name: 'Four deep', hint: 'Tap a map to look at it before you shift.', worlds: [1, 2, 3, 4], own: ['***', '+', '~~~', 'xxx'], n: 10, len: 41, jumps: 12, sz: 3, ez: 0, key: 1, want: { k: 1, D: 1, '*': 2, x: 2, '~': 1, '+': 1 } },
  { name: 'All five', hint: 'Every world, every danger. Take your time.', worlds: [0, 1, 2, 3, 4], own: ['', '***', '+', '~~~', 'xxx'], n: 11, len: 50, jumps: 15, sz: 4, ez: 0, key: 1, want: { k: 1, D: 1, '*': 4, x: 4, '~': 2, '+': 2 } },
];
function use(lv, p) { const u = { zs: new Set() }; let s = C.begin(lv); for (const d of p) { s = C.step(lv, s, d); const c = C.at(lv, s.z, s.x, s.y); u[c] = (u[c] || 0) + 1; u.zs.add(s.z); } return u; }
function score(lv, sp) {
  const p = C.solve(lv); if (!p) return -1e9;
  const u = use(lv, p), j = p.replace(/[lrud]/g, '').length;
  let v = -Math.abs(p.length - sp.len) * 2 - Math.abs(j - sp.jumps) * 2 - (lv.maps.length - u.zs.size) * (sp.len > 12 ? 5 : 1);
  for (const c in sp.want) v -= Math.max(0, sp.want[c] - (u[c] || 0)) * 8;
  v -= (p.match(/lr|rl|ud|du|UD|DU/g) || []).length * 4;   // no walking on the spot
  const wall = lv.maps.flat(2).filter(c => c === '#').length / (lv.maps.length * sp.n ** 2);
  return v - Math.abs(wall - .6) * 40;
}
// Carve one long route that never touches itself, so the finished stage starts out with no shortcuts.
function carve(sp) {
  const n = sp.n, dirs = Object.entries(C.DIRS), maps = sp.worlds.map(() => Array.from({ length: n }, () => Array(n).fill('#')));
  const open = (z, x, y) => (maps[z]?.[y]?.[x] ?? '#') !== '#';
  let c = [sp.sz, 1 + I(n - 2), 1 + I(n - 2)]; const start = { z: c[0], x: c[1], y: c[2] }; maps[c[0]][c[2]][c[1]] = 'S';
  let len = 0, last, end = null;
  while (len < sp.len + 4) {
    const go = dirs.map(([k, d]) => ({ k, p: c.map((v, i) => v + d[i]) })).filter(({ p: [z, x, y] }) =>
      z >= 0 && z < maps.length && x > 0 && y > 0 && x < n - 1 && y < n - 1 && !open(z, x, y) &&
      dirs.filter(([, d]) => open(z + d[0], x + d[1], y + d[2])).length === 1);
    if (!go.length) break;
    const keep = go.filter(g => g.k === last), hop = go.filter(g => 'UD'.includes(g.k));
    const g = keep.length && !'UD'.includes(last) && R() < .45 ? keep[0] : hop.length && R() < .4 ? hop[I(hop.length)] : go[I(go.length)];
    c = g.p; last = g.k; len++; maps[c[0]][c[2]][c[1]] = '.';
    if (len >= sp.len - 3 && c[0] === sp.ez) end = [...c];
  }
  if (!end) return null;
  maps[end[0]][end[2]][end[1]] = 'E';
  if (sp.key) for (const k of 'kD') { let z, x, y; do { z = I(maps.length); x = 1 + I(n - 2); y = 1 + I(n - 2); } while ('SEk'.includes(maps[z][y][x])); maps[z][y][x] = k; }
  const lv = { maps, worlds: sp.worlds, w: n, h: n, start };
  return C.solve(lv) ? lv : null;
}
function grow(sp) {
  let lv; while (!(lv = carve(sp)));
  let v = score(lv, sp), top = v, best = C.text(lv);
  const n = sp.n, N = 5000;
  for (let i = 0; i < N; i++) {
    const heat = 2 * (1 - i / N) + .01, z = I(lv.maps.length), x = 1 + I(n - 2), y = 1 + I(n - 2), m = lv.maps[z], a = m[y][x];
    if (a === 'S' || a === 'E') continue;
    let undo;
    if (a === 'k' || a === 'D') {
      const z2 = I(lv.maps.length), x2 = 1 + I(n - 2), y2 = 1 + I(n - 2), b = lv.maps[z2][y2][x2];
      if ('SEkD'.includes(b)) continue;
      m[y][x] = '.'; lv.maps[z2][y2][x2] = a; undo = () => { lv.maps[z2][y2][x2] = b; m[y][x] = a; };
    } else { const own = sp.own[z]; m[y][x] = ('##..' + own)[I(4 + own.length)]; undo = () => { m[y][x] = a; }; }
    const w = score(lv, sp);
    if (w >= v || R() < Math.exp((w - v) / heat)) { v = w; if (v > top) { top = v; best = C.text(lv); } } else undo();
  }
  return { lv: C.parse(best), v: top };
}
const i = +process.argv[2], sp = specs[i], until = Date.now() + 20000; seed = 100 + i;
let best; do { const g = grow(sp); if (!best || g.v > best.v) best = g; } while (Date.now() < until && best.v < -1);
const p = C.solve(best.lv), u = use(best.lv, p);
console.error(sp.name, best.v.toFixed(1), p.length, p, JSON.stringify({ ...u, zs: [...u.zs] }));
console.log(`  { name: ${JSON.stringify(sp.name)}, hint: ${JSON.stringify(sp.hint)}, map: \`\n${C.text(best.lv)}\` },`);
