/* OpenShot Y hero title animation: the name gets screenshotted. */
const GLYPHS = [{"c":"O","o":"180,9,162,7,145,4,129,-1,114,-8,100,-16,87,-25,76,-36,66,-48,57,-61,50,-76,44,-91,39,-108,36,-126,34,-146,33,-166,33,-534,34,-554,36,-574,39,-592,44,-608,50,-624,57,-639,66,-652,76,-664,87,-675,100,-684,114,-692,129,-698,145,-704,162,-707,180,-709,200,-710,220,-709,238,-707,255,-704,272,-698,286,-692,300,-684,313,-675,324,-664,334,-652,343,-639,350,-624,356,-608,361,-592,364,-574,366,-554,367,-534,367,-166,366,-146,364,-126,361,-108,356,-91,350,-76,343,-61,334,-48,324,-36,313,-25,300,-16,286,-8,272,-1,255,4,238,7,220,9,200,10","h":["213,-91,225,-94,235,-100,243,-107,249,-117,253,-129,256,-143,257,-159,257,-541,256,-557,253,-571,249,-583,243,-593,235,-600,225,-606,213,-609,200,-610,187,-609,175,-606,165,-600,157,-593,151,-583,147,-571,144,-557,143,-541,143,-159,144,-143,147,-129,151,-117,157,-107,165,-100,175,-94,187,-91,200,-90"]},{"c":"P","o":"471,0,471,-700,633,-700,653,-699,671,-697,689,-694,705,-689,719,-683,733,-675,745,-666,756,-656,766,-644,774,-631,781,-617,787,-602,791,-585,794,-567,796,-548,797,-527,797,-458,796,-437,794,-418,791,-400,787,-383,781,-368,774,-354,766,-341,756,-329,745,-319,733,-310,719,-302,705,-296,689,-291,671,-288,653,-286,633,-285,581,-285,581,0","h":["581,-385,633,-385,640,-385,646,-386,651,-387,657,-389,661,-391,666,-393,670,-396,674,-400,677,-404,679,-409,682,-414,684,-420,685,-427,686,-434,687,-442,687,-451,687,-534,687,-543,686,-551,685,-558,684,-565,682,-571,679,-576,677,-581,674,-585,670,-589,666,-592,661,-594,657,-596,651,-598,646,-599,640,-600,633,-600,581,-600"]},{"c":"E","o":"887,0,887,-700,1187,-700,1187,-600,997,-600,997,-415,1148,-415,1148,-315,997,-315,997,-100,1187,-100,1187,0","h":[]},{"c":"N","o":"1280,0,1280,-700,1418,-700,1525,-281,1527,-281,1527,-700,1625,-700,1625,0,1512,0,1380,-511,1378,-511,1378,0","h":[]},{"c":"S","o":"1861,9,1842,7,1825,4,1810,-1,1795,-8,1782,-16,1770,-25,1759,-35,1749,-47,1741,-61,1734,-75,1728,-91,1724,-108,1721,-126,1719,-145,1718,-166,1718,-206,1822,-206,1822,-158,1823,-142,1826,-128,1830,-117,1836,-107,1844,-100,1854,-94,1866,-91,1879,-90,1886,-90,1892,-91,1898,-92,1904,-94,1909,-96,1913,-99,1918,-103,1922,-106,1925,-111,1928,-116,1930,-122,1932,-128,1934,-135,1935,-143,1936,-151,1936,-160,1936,-171,1935,-181,1933,-192,1931,-201,1928,-211,1925,-220,1921,-229,1916,-237,1910,-246,1904,-255,1896,-265,1888,-274,1878,-285,1867,-295,1855,-306,1842,-318,1826,-333,1811,-347,1797,-361,1784,-375,1773,-389,1763,-402,1754,-414,1747,-426,1741,-439,1735,-452,1731,-465,1727,-478,1724,-492,1722,-506,1720,-521,1720,-536,1721,-556,1723,-575,1726,-593,1731,-610,1736,-625,1744,-639,1752,-653,1762,-664,1773,-675,1785,-684,1799,-692,1814,-699,1829,-704,1846,-707,1865,-709,1884,-710,1903,-709,1921,-707,1938,-704,1953,-699,1968,-692,1981,-684,1993,-675,2004,-664,2013,-653,2021,-639,2028,-625,2034,-609,2038,-592,2041,-574,2043,-555,2044,-534,2044,-505,1940,-505,1940,-541,1940,-550,1939,-558,1938,-565,1937,-572,1935,-578,1932,-584,1929,-589,1926,-593,1922,-597,1918,-601,1914,-604,1909,-606,1903,-608,1898,-609,1892,-610,1885,-610,1872,-609,1861,-606,1851,-601,1844,-593,1838,-584,1833,-572,1831,-559,1830,-543,1830,-534,1831,-524,1833,-515,1835,-506,1838,-497,1842,-489,1846,-480,1851,-472,1856,-464,1863,-455,1871,-445,1879,-435,1889,-425,1900,-415,1912,-404,1925,-392,1942,-377,1957,-363,1971,-349,1983,-335,1994,-321,2004,-308,2013,-295,2020,-283,2026,-270,2031,-257,2036,-244,2040,-230,2042,-215,2044,-200,2046,-184,2046,-168,2045,-147,2043,-127,2040,-109,2035,-92,2029,-76,2022,-61,2013,-48,2004,-36,1992,-25,1980,-16,1966,-8,1951,-1,1935,4,1918,7,1900,9,1880,10","h":[]},{"c":"H","o":"2139,0,2139,-700,2249,-700,2249,-415,2367,-415,2367,-700,2477,-700,2477,0,2367,0,2367,-315,2249,-315,2249,0","h":[]},{"c":"O","o":"2728,9,2710,7,2693,4,2677,-1,2662,-8,2648,-16,2635,-25,2624,-36,2614,-48,2605,-61,2598,-76,2592,-91,2587,-108,2584,-126,2582,-146,2581,-166,2581,-534,2582,-554,2584,-574,2587,-592,2592,-608,2598,-624,2605,-639,2614,-652,2624,-664,2635,-675,2648,-684,2662,-692,2677,-698,2693,-704,2710,-707,2728,-709,2748,-710,2768,-709,2786,-707,2803,-704,2820,-698,2834,-692,2848,-684,2861,-675,2872,-664,2882,-652,2891,-639,2898,-624,2904,-608,2909,-592,2912,-574,2914,-554,2915,-534,2915,-166,2914,-146,2912,-126,2909,-108,2904,-91,2898,-76,2891,-61,2882,-48,2872,-36,2861,-25,2848,-16,2834,-8,2820,-1,2803,4,2786,7,2768,9,2748,10","h":["2761,-91,2773,-94,2783,-100,2791,-107,2797,-117,2801,-129,2804,-143,2805,-159,2805,-541,2804,-557,2801,-571,2797,-583,2791,-593,2783,-600,2773,-606,2761,-609,2748,-610,2735,-609,2723,-606,2713,-600,2705,-593,2699,-583,2695,-571,2692,-557,2691,-541,2691,-159,2692,-143,2695,-129,2699,-117,2705,-107,2713,-100,2723,-94,2735,-91,2748,-90"]},{"c":"T","o":"3101,0,3101,-600,2986,-600,2986,-700,3326,-700,3326,-600,3211,-600,3211,0","h":[]},{"c":"Y","o":"3627,0,3627,-298,3494,-700,3611,-700,3686,-443,3688,-443,3763,-700,3870,-700,3737,-298,3737,0","h":[]}];

// The hero title is taken like a screenshot: the word sits dimmed like a frozen screen, a crosshair
// drags a loose selection over it (cutting the O and the Y), auto-padding snaps the frame out to
// even margins around the word, the shutter flashes and the frame goes away, leaving the title.
// Letter outlines are Bebas Neue (SIL OFL), flattened.
(() => {
  const h1 = document.querySelector('.hero h1');
  const fallback = h1 && h1.querySelector('.decode');
  if (!h1 || !fallback) return;

  const NS = 'http://www.w3.org/2000/svg';
  const VB = { x: 0, y: -715, w: 3903, h: 730 };
  const B = { x0: 33, y0: -710, x1: 3870, y1: 10 };   // ink bounds of the word
  const M = 120;                                       // the even margin auto-padding settles on
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  const clamp01 = v => (v < 0 ? 0 : v > 1 ? 1 : v);
  const lerp = (a, b, t) => a + (b - a) * t;
  const easeOut = t => 1 - (1 - t) ** 3;
  const easeInOut = t => (t < 0.5 ? 4 * t * t * t : 1 - (-2 * t + 2) ** 3 / 2);
  const easeOutBack = t => { const c = 1.5; return 1 + (c + 1) * (t - 1) ** 3 + c * (t - 1) ** 2; };
  const px = x => ((x - VB.x) / VB.w) * 100;            // font units -> % of the title box
  const py = y => ((y - VB.y) / VB.h) * 100;

  // ---------- markup ----------
  const d = GLYPHS.map(g => [g.o, ...g.h].map(r => 'M' + r.replace(/(-?\d+),(-?\d+),?/g, '$1 $2L').replace(/L$/, '') + 'Z').join('')).join('');
  const word = fill => `<svg viewBox="${VB.x} ${VB.y} ${VB.w} ${VB.h}" aria-hidden="true">${fill}<path d="${d}" fill-rule="evenodd" fill="${fill ? 'url(#st-fill)' : 'currentColor'}"/></svg>`;
  const root = document.createElement('span');
  root.className = 'shot-title';
  root.setAttribute('aria-hidden', 'true');
  root.innerHTML = `
    <span class="st-dim">${word('')}</span>
    <span class="st-lit">${word(`<defs><linearGradient id="st-fill" gradientUnits="userSpaceOnUse" x1="0" y1="-715" x2="0" y2="15"><stop offset="0.3" stop-color="#fff"/><stop offset="0.75" stop-color="#ffd9cc"/><stop offset="1" stop-color="#ff9a6b"/></linearGradient></defs>`)}</span>
    <span class="st-sel"><i class="c tl"></i><i class="c tr"></i><i class="c bl"></i><i class="c br"></i><span class="st-flash"></span><span class="st-dims"><b></b><em>auto padding</em></span></span>
    <svg class="st-cursor" viewBox="0 0 24 24"><path d="M12 1v22M1 12h22" stroke="#000" stroke-width="4" stroke-linecap="round" opacity=".55"/><path d="M12 1v22M1 12h22" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/></svg>`;
  const $ = s => root.querySelector(s);
  const dim = $('.st-dim'), lit = $('.st-lit'), sel = $('.st-sel'), flash = $('.st-flash');
  const dims = $('.st-dims'), dimsNum = $('.st-dims b'), dimsTag = $('.st-dims em'), cursor = $('.st-cursor');

  // ---------- timeline (ms) ----------
  const T_DRAG = 520, DRAG = 980, T_SNAP = 1720, SNAP = 440, T_FLASH = 2300, T_FADE = 2750, T_END = 3300;
  const P0 = [B.x0 + 150, B.y0 - 190];   // a loose press: cuts into the O, too much room on top
  const P1 = [B.x1 - 170, B.y1 + 230];   // and a loose release: cuts the Y, too much room below
  const SNAPPED = [B.x0 - M, B.y0 - M, B.x1 + M, B.y1 + M];

  function render(t) {
    const appear = easeOut(clamp01(t / 360));
    const dg = easeInOut(clamp01((t - T_DRAG) / DRAG));
    const wob = Math.sin(dg * Math.PI);                     // a hand doesn't drag in a straight line
    const cx = lerp(P0[0], P1[0], dg) + wob * 60, cy = lerp(P0[1], P1[1], dg) - wob * 70;
    const s = easeOutBack(clamp01((t - T_SNAP) / SNAP));
    const r = [lerp(P0[0], SNAPPED[0], s), lerp(P0[1], SNAPPED[1], s), lerp(cx, SNAPPED[2], s), lerp(cy, SNAPPED[3], s)];
    const x0 = Math.min(r[0], r[2]), x1 = Math.max(r[0], r[2]), y0 = Math.min(r[1], r[3]), y1 = Math.max(r[1], r[3]);

    const done = t >= T_FADE;
    dim.style.opacity = done ? 0 : appear;
    lit.style.clipPath = done ? 'none' : t < T_DRAG ? 'inset(50% 50%)' :
      `inset(${py(y0)}% ${100 - px(x1)}% ${100 - py(y1)}% ${px(x0)}%)`;

    Object.assign(sel.style, { left: px(x0) + '%', top: py(y0) + '%', width: px(x1) - px(x0) + '%', height: py(y1) - py(y0) + '%' });
    sel.style.opacity = t < T_DRAG ? 0 : 1 - easeInOut(clamp01((t - T_FADE) / (T_END - T_FADE)));
    const unit = (root.getBoundingClientRect().width || VB.w) / VB.w * 2;   // Retina pixels per font unit
    dimsNum.textContent = `${Math.round((x1 - x0) * unit)} × ${Math.round((y1 - y0) * unit)}`;
    dimsTag.style.opacity = clamp01((t - T_SNAP - 120) / 300);
    dimsTag.style.display = t < T_SNAP ? "none" : "";
    dims.style.opacity = t < T_FLASH ? 1 : 1 - clamp01((t - T_FLASH) / 250);
    flash.style.opacity = t < T_FLASH ? 0 : 0.85 * (1 - easeOut(clamp01((t - T_FLASH) / 420)));

    Object.assign(cursor.style, { left: px(cx) + '%', top: py(cy) + '%' });
    cursor.style.opacity = t < 260 ? 0 : t < T_SNAP ? clamp01((t - 260) / 200) : 1 - clamp01((t - T_SNAP) / 260);
    return t < T_END;
  }

  let raf = 0;
  function play() {
    cancelAnimationFrame(raf);
    const t0 = performance.now();
    const tick = now => { if (render(now - t0)) raf = requestAnimationFrame(tick); };
    render(0);
    raf = requestAnimationFrame(tick);
  }

  fallback.replaceWith(root);
  const freeze = new URLSearchParams(location.search).get('tt');   // ?tt=<ms> freezes a frame (for checking)
  if (freeze !== null) { render(+freeze); return; }
  if (reduce) { render(T_END); return; }
  play();
  root.addEventListener('click', play);
})();
