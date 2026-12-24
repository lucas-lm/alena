// Rules of the game. No drawing here, so the same code runs in the page and in tools/generate.js.
// A stage is one to five maps, top to bottom, with a blank line between them. An optional first line
// such as "@ frost garden" names the worlds. One character per tile:
//   # wall   . floor   S start   E exit   * ice   ~ poison   + herb   x spikes   k key   D door
const Core = (() => {
  const POISON = 6;          // moves left after touching poison
  const DIRS = { l: [0, -1, 0], r: [0, 1, 0], u: [0, 0, -1], d: [0, 0, 1], U: [-1, 0, 0], D: [1, 0, 0] };
  const TILES = '#.SE*~+xkD';

  const WORLDS = ['sky', 'frost', 'garden', 'marsh', 'cave'];
  const USUAL = [[2], [1, 2], [1, 2, 3], [1, 2, 3, 4], [0, 1, 2, 3, 4]];   // worlds for 1 to 5 maps when none are named

  function parse(text) {
    let src = text.trim(), worlds = null;
    if (src[0] === '@') {
      const [head, ...rest] = src.split('\n'); src = rest.join('\n');
      worlds = head.slice(1).trim().toLowerCase().split(/\s+/).map(n => { if (!WORLDS.includes(n)) throw Error(`"${n}" is not a world. Use ${WORLDS.join(', ')}.`); return WORLDS.indexOf(n); });
    }
    const maps = src.trim().split(/\n\s*\n/).map(m => m.trim().split('\n').map(r => [...r.trim()]));
    if (maps.length > 5) throw Error(`A stage has 1 to 5 maps; this has ${maps.length}.`);
    worlds ??= [...USUAL[maps.length - 1]];
    if (worlds.length !== maps.length) throw Error(`The first line names ${worlds.length} worlds, but there are ${maps.length} maps.`);
    const h = maps[0].length, w = maps[0][0].length;
    if (w < 3 || h < 3 || w > 12 || h > 12) throw Error('Maps must be 3 to 12 tiles on each side.');
    let start, exits = 0, starts = 0;
    maps.forEach((m, z) => {
      if (m.length !== h || m.some(r => r.length !== w)) throw Error(`Map ${z + 1} is not ${w} by ${h} like the first.`);
      m.forEach((r, y) => r.forEach((c, x) => {
        if (!TILES.includes(c)) throw Error(`"${c}" on map ${z + 1} is not a tile.`);
        if (c === 'S') { start = { z, x, y }; starts++; }
        if (c === 'E') exits++;
      }));
    });
    if (starts !== 1 || exits !== 1) throw Error('A stage needs exactly one start (S) and one exit (E).');
    return { maps, worlds, w, h, start };
  }
  const text = lv => `@ ${lv.worlds.map(w => WORLDS[w]).join(' ')}\n` + lv.maps.map(m => m.map(r => r.join('')).join('\n')).join('\n\n');
  const at = (lv, z, x, y) => lv.maps[z]?.[y]?.[x] ?? '#';
  const begin = lv => ({ ...lv.start, n: 0, poison: 0, key: false });
  const spikesUp = n => n % 3 === 2;            // down, down, up
  const solid = (c, s) => c === '#' || (c === 'D' && !s.key);

  // One move. Returns the next state, or null when the way is blocked.
  function step(lv, s, d) {
    const [dz, dx, dy] = DIRS[d];
    let z = s.z + dz, x = s.x + dx, y = s.y + dy;
    if (solid(at(lv, z, x, y), s)) return null;
    if (!dz) while (at(lv, z, x, y) === '*' && !solid(at(lv, z, x + dx, y + dy), s)) { x += dx; y += dy; }
    const c = at(lv, z, x, y);
    const t = { z, x, y, n: s.n + 1, poison: s.poison, key: s.key || c === 'k' };
    if (c === 'E') { t.won = true; return t; }
    if (c === 'x' && spikesUp(s.n)) { t.dead = 'spikes'; return t; }
    if (c === '+') t.poison = 0;
    else if (s.poison) { if (!--t.poison) t.dead = 'poison'; }
    else if (c === '~') t.poison = POISON;
    return t;
  }

  // Shortest solution as a string of moves, or null.
  function solve(lv) {
    const id = s => ((((s.z * lv.h + s.y) * lv.w + s.x) * 7 + s.poison) * 3 + s.n % 3) * 2 + +s.key;
    const s0 = begin(lv), seen = new Set([id(s0)]), q = [{ s: s0 }];
    for (let i = 0; i < q.length; i++) for (const d in DIRS) {
      const t = step(lv, q[i].s, d);
      if (!t || t.dead) continue;
      if (t.won) { let p = d, e = q[i]; while (e.p) { p = e.d + p; e = e.p; } return p; }
      const k = id(t);
      if (!seen.has(k)) { seen.add(k); q.push({ s: t, p: q[i], d }); }
    }
    return null;
  }
  return { POISON, DIRS, TILES, WORLDS, parse, text, at, begin, step, solve, solid, spikesUp };
})();
if (typeof module !== 'undefined') module.exports = Core;
