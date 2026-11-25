/* OpenShot-Y hero title animation. */
const GLYPHS = [{"c":"O","o":"180,9,162,7,145,4,129,-1,114,-8,100,-16,87,-25,76,-36,66,-48,57,-61,50,-76,44,-91,39,-108,36,-126,34,-146,33,-166,33,-534,34,-554,36,-574,39,-592,44,-608,50,-624,57,-639,66,-652,76,-664,87,-675,100,-684,114,-692,129,-698,145,-704,162,-707,180,-709,200,-710,220,-709,238,-707,255,-704,272,-698,286,-692,300,-684,313,-675,324,-664,334,-652,343,-639,350,-624,356,-608,361,-592,364,-574,366,-554,367,-534,367,-166,366,-146,364,-126,361,-108,356,-91,350,-76,343,-61,334,-48,324,-36,313,-25,300,-16,286,-8,272,-1,255,4,238,7,220,9,200,10","h":["213,-91,225,-94,235,-100,243,-107,249,-117,253,-129,256,-143,257,-159,257,-541,256,-557,253,-571,249,-583,243,-593,235,-600,225,-606,213,-609,200,-610,187,-609,175,-606,165,-600,157,-593,151,-583,147,-571,144,-557,143,-541,143,-159,144,-143,147,-129,151,-117,157,-107,165,-100,175,-94,187,-91,200,-90"]},{"c":"P","o":"471,0,471,-700,633,-700,653,-699,671,-697,689,-694,705,-689,719,-683,733,-675,745,-666,756,-656,766,-644,774,-631,781,-617,787,-602,791,-585,794,-567,796,-548,797,-527,797,-458,796,-437,794,-418,791,-400,787,-383,781,-368,774,-354,766,-341,756,-329,745,-319,733,-310,719,-302,705,-296,689,-291,671,-288,653,-286,633,-285,581,-285,581,0","h":["581,-385,633,-385,640,-385,646,-386,651,-387,657,-389,661,-391,666,-393,670,-396,674,-400,677,-404,679,-409,682,-414,684,-420,685,-427,686,-434,687,-442,687,-451,687,-534,687,-543,686,-551,685,-558,684,-565,682,-571,679,-576,677,-581,674,-585,670,-589,666,-592,661,-594,657,-596,651,-598,646,-599,640,-600,633,-600,581,-600"]},{"c":"E","o":"887,0,887,-700,1187,-700,1187,-600,997,-600,997,-415,1148,-415,1148,-315,997,-315,997,-100,1187,-100,1187,0","h":[]},{"c":"N","o":"1280,0,1280,-700,1418,-700,1525,-281,1527,-281,1527,-700,1625,-700,1625,0,1512,0,1380,-511,1378,-511,1378,0","h":[]},{"c":"S","o":"1861,9,1842,7,1825,4,1810,-1,1795,-8,1782,-16,1770,-25,1759,-35,1749,-47,1741,-61,1734,-75,1728,-91,1724,-108,1721,-126,1719,-145,1718,-166,1718,-206,1822,-206,1822,-158,1823,-142,1826,-128,1830,-117,1836,-107,1844,-100,1854,-94,1866,-91,1879,-90,1886,-90,1892,-91,1898,-92,1904,-94,1909,-96,1913,-99,1918,-103,1922,-106,1925,-111,1928,-116,1930,-122,1932,-128,1934,-135,1935,-143,1936,-151,1936,-160,1936,-171,1935,-181,1933,-192,1931,-201,1928,-211,1925,-220,1921,-229,1916,-237,1910,-246,1904,-255,1896,-265,1888,-274,1878,-285,1867,-295,1855,-306,1842,-318,1826,-333,1811,-347,1797,-361,1784,-375,1773,-389,1763,-402,1754,-414,1747,-426,1741,-439,1735,-452,1731,-465,1727,-478,1724,-492,1722,-506,1720,-521,1720,-536,1721,-556,1723,-575,1726,-593,1731,-610,1736,-625,1744,-639,1752,-653,1762,-664,1773,-675,1785,-684,1799,-692,1814,-699,1829,-704,1846,-707,1865,-709,1884,-710,1903,-709,1921,-707,1938,-704,1953,-699,1968,-692,1981,-684,1993,-675,2004,-664,2013,-653,2021,-639,2028,-625,2034,-609,2038,-592,2041,-574,2043,-555,2044,-534,2044,-505,1940,-505,1940,-541,1940,-550,1939,-558,1938,-565,1937,-572,1935,-578,1932,-584,1929,-589,1926,-593,1922,-597,1918,-601,1914,-604,1909,-606,1903,-608,1898,-609,1892,-610,1885,-610,1872,-609,1861,-606,1851,-601,1844,-593,1838,-584,1833,-572,1831,-559,1830,-543,1830,-534,1831,-524,1833,-515,1835,-506,1838,-497,1842,-489,1846,-480,1851,-472,1856,-464,1863,-455,1871,-445,1879,-435,1889,-425,1900,-415,1912,-404,1925,-392,1942,-377,1957,-363,1971,-349,1983,-335,1994,-321,2004,-308,2013,-295,2020,-283,2026,-270,2031,-257,2036,-244,2040,-230,2042,-215,2044,-200,2046,-184,2046,-168,2045,-147,2043,-127,2040,-109,2035,-92,2029,-76,2022,-61,2013,-48,2004,-36,1992,-25,1980,-16,1966,-8,1951,-1,1935,4,1918,7,1900,9,1880,10","h":[]},{"c":"H","o":"2139,0,2139,-700,2249,-700,2249,-415,2367,-415,2367,-700,2477,-700,2477,0,2367,0,2367,-315,2249,-315,2249,0","h":[]},{"c":"O","o":"2728,9,2710,7,2693,4,2677,-1,2662,-8,2648,-16,2635,-25,2624,-36,2614,-48,2605,-61,2598,-76,2592,-91,2587,-108,2584,-126,2582,-146,2581,-166,2581,-534,2582,-554,2584,-574,2587,-592,2592,-608,2598,-624,2605,-639,2614,-652,2624,-664,2635,-675,2648,-684,2662,-692,2677,-698,2693,-704,2710,-707,2728,-709,2748,-710,2768,-709,2786,-707,2803,-704,2820,-698,2834,-692,2848,-684,2861,-675,2872,-664,2882,-652,2891,-639,2898,-624,2904,-608,2909,-592,2912,-574,2914,-554,2915,-534,2915,-166,2914,-146,2912,-126,2909,-108,2904,-91,2898,-76,2891,-61,2882,-48,2872,-36,2861,-25,2848,-16,2834,-8,2820,-1,2803,4,2786,7,2768,9,2748,10","h":["2761,-91,2773,-94,2783,-100,2791,-107,2797,-117,2801,-129,2804,-143,2805,-159,2805,-541,2804,-557,2801,-571,2797,-583,2791,-593,2783,-600,2773,-606,2761,-609,2748,-610,2735,-609,2723,-606,2713,-600,2705,-593,2699,-583,2695,-571,2692,-557,2691,-541,2691,-159,2692,-143,2695,-129,2699,-117,2705,-107,2713,-100,2723,-94,2735,-91,2748,-90"]},{"c":"T","o":"3101,0,3101,-600,2986,-600,2986,-700,3326,-700,3326,-600,3211,-600,3211,0","h":[]},{"c":"-","o":"3320,-300,3320,-400,3540,-400,3540,-300","h":[]},{"c":"Y","o":"3687,0,3687,-298,3554,-700,3671,-700,3746,-443,3748,-443,3823,-700,3930,-700,3797,-298,3797,0","h":[]}];

// The hero title: the aperture logo opens, its pieces fly apart and each one morphs into a letter
// of OPENSHOT-Y. Two rings become the two Os, the six blades become P E N S H T, the lens becomes
// the Y and the glint becomes the hyphen. Letter outlines are Bebas Neue (SIL OFL), flattened.
(() => {
  const h1 = document.querySelector('.hero h1');
  const fallback = h1 && h1.querySelector('.decode');
  if (!h1 || !fallback) return;

  const NS = 'http://www.w3.org/2000/svg';
  const VB = { x: 0, y: -715, w: 3963, h: 730 };
  const CX = VB.w / 2, CY = -350;           // iris centre, mid cap height
  const S = 1.06;                            // logo units -> font units
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------- geometry helpers ----------
  const parse = s => { const a = s.split(',').map(Number), out = []; for (let i = 0; i < a.length; i += 2) out.push([a[i], a[i + 1]]); return out; };
  const area = p => { let a = 0; for (let i = 0; i < p.length; i++) { const q = p[(i + 1) % p.length]; a += p[i][0] * q[1] - q[0] * p[i][1]; } return a / 2; };
  const centroid = p => { let x = 0, y = 0; for (const q of p) { x += q[0]; y += q[1]; } return [x / p.length, y / p.length]; };
  const circle = (cx, cy, r, n, a0 = 0) => Array.from({ length: n }, (_, i) => { const a = a0 + (i / n) * Math.PI * 2; return [cx + r * Math.cos(a), cy + r * Math.sin(a)]; });
  const orient = (p, sign) => (Math.sign(area(p)) === sign ? p : p.slice().reverse());

  // Resample a closed polygon to n points, keeping every original corner.
  function resample(p, n) {
    const m = p.length, len = [];
    let total = 0;
    for (let i = 0; i < m; i++) { const q = p[(i + 1) % m]; const l = Math.hypot(q[0] - p[i][0], q[1] - p[i][1]); len.push(l); total += l; }
    const cnt = len.map(l => Math.max(1, Math.floor((n * l) / total)));
    let sum = cnt.reduce((a, b) => a + b, 0);
    while (sum < n) { let b = 0, bv = -1; for (let i = 0; i < m; i++) { const v = len[i] / cnt[i]; if (v > bv) { bv = v; b = i; } } cnt[b]++; sum++; }
    while (sum > n) { let b = -1, bv = Infinity; for (let i = 0; i < m; i++) { if (cnt[i] < 2) continue; const v = len[i] / cnt[i]; if (v < bv) { bv = v; b = i; } } if (b < 0) break; cnt[b]--; sum--; }
    const out = [];
    for (let i = 0; i < m; i++) {
      const a = p[i], q = p[(i + 1) % m];
      for (let k = 0; k < cnt[i]; k++) { const t = k / cnt[i]; out.push([a[0] + (q[0] - a[0]) * t, a[1] + (q[1] - a[1]) * t]); }
    }
    return out;
  }

  // Rotate b's starting index so its points line up best with a's (shapes compared at unit size).
  function align(a, b) {
    const n = a.length, norm = p => { const c = centroid(p); let r = 0; for (const q of p) r += (q[0] - c[0]) ** 2 + (q[1] - c[1]) ** 2; r = Math.sqrt(r / p.length) || 1; return p.map(q => [(q[0] - c[0]) / r, (q[1] - c[1]) / r]); };
    const A = norm(a), B = norm(b), step = Math.max(1, n >> 6);
    let best = 0, bv = Infinity;
    for (let k = 0; k < n; k++) {
      let d = 0;
      for (let i = 0; i < n; i += step) { const p = A[i], q = B[(i + k) % n]; d += (p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2; }
      if (d < bv) { bv = d; best = k; }
    }
    return b.slice(best).concat(b.slice(0, best));
  }

  const rot = (p, a) => { const c = Math.cos(a), s = Math.sin(a); return p.map(q => [q[0] * c - q[1] * s, q[0] * s + q[1] * c]); };
  const toPath = rings => rings.map(r => 'M' + r.map(q => q[0].toFixed(1) + ' ' + q[1].toFixed(1)).join('L') + 'Z').join('');
  const clamp01 = v => (v < 0 ? 0 : v > 1 ? 1 : v);
  const easeOut = t => 1 - (1 - t) ** 3;
  const easeInOut = t => (t < 0.5 ? 4 * t * t * t : 1 - (-2 * t + 2) ** 3 / 2);
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
  const mix = (a, b, t) => 'rgb(' + a.map((v, i) => Math.round(v + (b[i] - v) * t)).join(',') + ')';

  // ---------- the logo, in its own 1024 grid (same drawing as icon.svg) ----------
  const L = (x, y) => [CX + (x - 512) * S, CY + (y - 512) * S];
  const arc = (a, b, steps) => {   // clockwise arc on the r=300 blade circle, from point a to point b
    let t0 = Math.atan2(a[1] - 512, a[0] - 512), t1 = Math.atan2(b[1] - 512, b[0] - 512);
    if (t1 < t0) t1 += Math.PI * 2;
    return Array.from({ length: steps - 1 }, (_, i) => { const t = t0 + ((i + 1) / steps) * (t1 - t0); return [512 + 300 * Math.cos(t), 512 + 300 * Math.sin(t)]; });
  };
  const blade = (a, b, c, d) => [a, b, ...arc(b, c, 22), c, d];
  const BLADES = [
    [blade([626.0, 481.5], [783.7, 639.2], [537.7, 810.9], [595.4, 595.4]), '#D8361C'],
    [blade([595.4, 595.4], [537.7, 810.9], [266.0, 683.7], [481.5, 626.0]), '#E8472A'],
    [blade([481.5, 626.0], [266.0, 683.7], [240.3, 384.8], [398.0, 542.5]), '#FF8550'],
    [blade([398.0, 542.5], [240.3, 384.8], [486.3, 213.1], [428.6, 428.6]), '#FF9A5C'],
    [blade([428.6, 428.6], [486.3, 213.1], [758.0, 340.3], [542.5, 398.0]), '#FF7A45'],
    [blade([542.5, 398.0], [758.0, 340.3], [783.7, 639.2], [626.0, 481.5]), '#F25A2C'],
  ];
  const LENS = [[542.5, 398.0], [626.0, 481.5], [595.4, 595.4], [481.5, 626.0], [398.0, 542.5], [428.6, 428.6]];

  // ---------- target letters ----------
  const letters = GLYPHS.map(g => ({ ch: g.c, outer: parse(g.o), holes: g.h.map(parse) }));
  const OUTER = Math.sign(area(letters[0].outer)), HOLE = -OUTER;

  // ---------- pieces: logo shape (logo grid) -> letter index ----------
  // `open` moves a piece while the aperture opens: d = outward travel, k = scale about its centre.
  const pieces = [];
  const add = (outer, holes, color, letter, open = {}) => pieces.push({ outer, holes, color, letter, open, z: pieces.length });
  add(circle(512, 512, 338, 96), [circle(512, 512, 300, 96)], '#3a3633', 0);                 // barrel -> O
  add(circle(512, 512, 336, 96), [circle(512, 512, 316, 96)], '#e9e5dc', 6);                 // rim -> O
  // Blades go to P E N S H T, matched left to right by where they sit once the iris is open.
  const bladeLetters = [1, 2, 3, 4, 5, 7];
  const order = BLADES.map((b, i) => [i, centroid(b[0])[0]]).sort((a, b) => a[1] - b[1]).map(e => e[0]);
  const bladePieces = BLADES.map(() => null);
  order.forEach((bi, rank) => { bladePieces[bi] = bladeLetters[rank]; });
  BLADES.forEach(([shape, color], i) => add(shape, [], color, bladePieces[i], { d: 62, clip: true }));
  add(LENS, [], '#1b2129', 9, { k: 1.55 });                                                   // lens -> Y
  add(circle(478, 474, 22, 40), [], '#f4f1ea', 8, { d: 0 });                                  // glint -> hyphen

  // Draw order: barrel, blades, lens, glint, rim (the rim hides the blades' outer edge while opening).
  const drawOrder = [0, 2, 3, 4, 5, 6, 7, 8, 9, 1];

  // ---------- timeline (ms) ----------
  const T_IN = 0, T_OPEN = 520, T_FLY = 1180, STAGGER = 48, FLY = 1050, SPIN = 0.42; // SPIN: iris turn while opening (rad)
  const flightOrder = [4, 5, 3, 6, 2, 7, 1, 8, 0, 9];  // centre letters leave first
  const T_END = T_FLY + STAGGER * 9 + FLY;

  // Logo-grid point -> font space, for an iris at appear progress a (0..1) and open progress o (0..1).
  function irisXform(p, piece, a, o) {
    const cx = 512, cy = 512, c = centroid(piece.outer);
    let x = p[0], y = p[1];
    if (piece.open.k) { const k = 1 + (piece.open.k - 1) * o; x = c[0] + (x - c[0]) * k; y = c[1] + (y - c[1]) * k; }
    if (piece.open.d) { const ux = c[0] - cx, uy = c[1] - cy, l = Math.hypot(ux, uy) || 1; x += (ux / l) * piece.open.d * o; y += (uy / l) * piece.open.d * o; }
    const ang = -1.1 * (1 - a) + SPIN * o, sc = 0.55 + 0.45 * a;
    const dx = (x - cx) * sc, dy = (y - cy) * sc, cs = Math.cos(ang), sn = Math.sin(ang);
    return [CX + (dx * cs - dy * sn) * S, CY + (dx * sn + dy * cs) * S];
  }

  // ---------- precompute each piece's flight ----------
  for (const pc of pieces) {
    const tgt = letters[pc.letter];
    const srcOuter = orient(pc.outer.map(p => irisXform(p, pc, 1, 1)), OUTER);
    const tgtOuter = orient(tgt.outer, OUTER);
    const n = Math.max(160, 2 * Math.max(srcOuter.length, tgtOuter.length));
    const cs = centroid(srcOuter), ct = centroid(tgtOuter);
    const sx = (cs[0] - CX), sy = (cs[1] - CY);
    // Pieces turn as they travel; the source is stored in a frame rotated back by that turn.
    pc.turn = (ct[0] > cs[0] ? 1 : -1) * (pc.letter === 0 || pc.letter === 6 ? 0 : 1.6);
    const A = rot(resample(srcOuter, n).map(q => [q[0] - cs[0], q[1] - cs[1]]), -pc.turn);
    const B = align(A, resample(tgtOuter, n).map(q => [q[0] - ct[0], q[1] - ct[1]]));
    pc.fly = { cs, ct, A, B, ctrl: [(cs[0] + ct[0]) / 2 + sx * 0.7, (cs[1] + ct[1]) / 2 + sy * 0.7 - 140] };
    pc.holeFly = tgt.holes.map((h, i) => {
      const th = orient(h, HOLE), m = Math.max(96, 2 * th.length);
      const tb = resample(th, m).map(q => [q[0] - ct[0], q[1] - ct[1]]);
      if (pc.holes[i]) {
        const sh = orient(pc.holes[i].map(p => irisXform(p, pc, 1, 1)), HOLE);
        const sa = rot(resample(sh, m).map(q => [q[0] - cs[0], q[1] - cs[1]]), -pc.turn);
        return { A: sa, B: align(sa, tb) };
      }
      const hc = centroid(tb);                       // no hole in the source: it opens from a point
      return { A: tb.map(() => hc.slice()), B: tb, grow: true };
    });
    pc.start = T_FLY + STAGGER * flightOrder.indexOf(pc.letter);
    pc.c0 = hex(pc.color);
  }

  // ---------- build the SVG ----------
  const svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('class', 'iris-title');
  svg.setAttribute('viewBox', `${VB.x} ${VB.y} ${VB.w} ${VB.h}`);
  svg.setAttribute('aria-hidden', 'true');
  svg.innerHTML = `<defs>
      <linearGradient id="tt-fill" gradientUnits="userSpaceOnUse" x1="0" y1="-715" x2="0" y2="15">
        <stop offset="0.3" stop-color="#fff"/><stop offset="0.75" stop-color="#ffd9cc"/><stop offset="1" stop-color="#ff9a6b"/>
      </linearGradient>
      <linearGradient id="tt-sheen" gradientUnits="userSpaceOnUse" x1="-600" y1="0" x2="0" y2="0">
        <stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.9"/><stop offset="1" stop-color="#fff" stop-opacity="0"/>
      </linearGradient>
      <clipPath id="tt-clip"><circle cx="${CX}" cy="${CY}" r="${318 * S}"/></clipPath>
    </defs>`;
  const live = document.createElementNS(NS, 'g');
  const final = document.createElementNS(NS, 'g');
  const sheen = document.createElementNS(NS, 'path');
  final.setAttribute('fill', 'url(#tt-fill)');
  sheen.setAttribute('fill', 'url(#tt-sheen)');
  sheen.setAttribute('opacity', '0');
  const finalD = toPath(letters.flatMap(l => [l.outer, ...l.holes]));
  const fp = document.createElementNS(NS, 'path');
  fp.setAttribute('d', finalD); fp.setAttribute('fill-rule', 'evenodd');
  sheen.setAttribute('d', finalD); sheen.setAttribute('fill-rule', 'evenodd');
  final.append(fp);
  svg.append(live, final, sheen);
  const els = [];
  for (const i of drawOrder) {
    const p = document.createElementNS(NS, 'path');
    p.setAttribute('fill-rule', 'evenodd');
    live.append(p);
    els[i] = p;
  }

  // ---------- frame ----------
  const WHITE = hex('#fff1ea');
  function render(t) {
    const a = easeOut(clamp01((t - T_IN) / T_OPEN));
    const o = easeInOut(clamp01((t - T_OPEN) / (T_FLY - T_OPEN)));
    for (const pc of pieces) {
      const el = els[pc.z];
      const ft = clamp01((t - pc.start) / FLY);
      if (ft <= 0) {
        el.setAttribute('d', toPath([pc.outer, ...pc.holes].map(r => r.map(p => irisXform(p, pc, a, o)))));
        el.setAttribute('fill', pc.color);
        el.setAttribute('clip-path', pc.open.clip ? 'url(#tt-clip)' : '');
        continue;
      }
      el.removeAttribute('clip-path');
      const f = pc.fly, pt = easeInOut(ft), m = easeInOut(clamp01((ft - 0.08) / 0.84));
      const u = 1 - pt, c = [u * u * f.cs[0] + 2 * u * pt * f.ctrl[0] + pt * pt * f.ct[0], u * u * f.cs[1] + 2 * u * pt * f.ctrl[1] + pt * pt * f.ct[1]];
      const ang = pc.turn * (1 - easeOut(ft));
      const shape = (A, B, mm) => rot(A.map((q, i) => [q[0] + (B[i][0] - q[0]) * mm, q[1] + (B[i][1] - q[1]) * mm]), ang).map(q => [q[0] + c[0], q[1] + c[1]]);
      const rings = [shape(f.A, f.B, m)];
      for (const h of pc.holeFly) rings.push(shape(h.A, h.B, h.grow ? easeInOut(clamp01((ft - 0.45) / 0.55)) : m));
      el.setAttribute('d', toPath(rings));
      el.setAttribute('fill', mix(pc.c0, WHITE, clamp01((ft - 0.25) / 0.75)));
    }
    // Hand over to the crisp gradient letters, then one sheen pass across them.
    const handoff = clamp01((t - (T_END - 220)) / 380);
    live.setAttribute('opacity', 1 - handoff);
    final.setAttribute('opacity', handoff);
    // The sheen is a soft white band in a gradient that slides across the letters.
    const st = clamp01((t - T_END) / 900);
    sheen.setAttribute('opacity', st > 0 && st < 1 ? 0.55 : 0);
    sheenGrad.setAttribute('gradientTransform', `translate(${easeInOut(st) * (VB.w + 1200)} 0)`);
    return t < T_END + 900;
  }
  const sheenGrad = svg.querySelector('#tt-sheen');
  const frame = render;

  let raf = 0;
  function play() {
    cancelAnimationFrame(raf);
    const t0 = performance.now();
    const tick = now => { if (frame(now - t0)) raf = requestAnimationFrame(tick); };
    frame(0);
    raf = requestAnimationFrame(tick);
  }

  fallback.replaceWith(svg);
  const freeze = new URLSearchParams(location.search).get('tt');   // ?tt=<ms> freezes a frame (for checking)
  if (freeze !== null) { frame(+freeze); return; }
  if (reduce) { frame(T_END + 900); return; }
  play();
  svg.addEventListener('click', play);
  svg.style.cursor = 'pointer';
})();
