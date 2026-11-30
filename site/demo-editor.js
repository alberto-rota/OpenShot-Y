// The OpenShot Y editor, for the mock screens in demo.js. Built after EditorWindow.swift (one sidebar,
// no toolbar), EditorInspector.swift (its lower sections), Backdrop.swift (backgrounds), AnnotationRenderer.swift (how
// marks are drawn) and Redactor.swift (what Redact covers and how it reports it).
(() => {
  const NS = 'http://www.w3.org/2000/svg';
  const TOOLS = [
    ['select', 'Select / Move (V)', 'KeyV', '<path d="M4 2.5l9 6.2-4.1.8 2.4 4.6-1.6.8-2.4-4.6L4 13z" fill="currentColor"/>'],
    ['arrow', 'Arrow (A)', 'KeyA', '<path d="M3.5 12.5l9-9M6 3.5h6.5V10" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>'],
    ['line', 'Line (L)', 'KeyL', '<path d="M3.5 12.5l9-9" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>'],
    ['rect', 'Rectangle (R)', 'KeyR', '<rect x="2.5" y="4" width="11" height="8" rx="1.2" fill="none" stroke="currentColor" stroke-width="1.5"/>'],
    ['filledRect', 'Filled Rectangle (F)', 'KeyF', '<rect x="2.5" y="4" width="11" height="8" rx="1.2" fill="currentColor"/>'],
    ['ellipse', 'Ellipse (O)', 'KeyO', '<circle cx="8" cy="8" r="5.3" fill="none" stroke="currentColor" stroke-width="1.5"/>'],
    ['pen', 'Pen (P)', 'KeyP', '<path d="M10.8 2.8l2.4 2.4-7.4 7.4-3.2.8.8-3.2z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/>'],
    ['highlighter', 'Highlighter (H)', 'KeyH', '<path d="M9.5 2.5l4 4-5 5H5v-3.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M2.5 14h11" stroke="currentColor" stroke-width="1.6" opacity=".5"/>'],
    ['text', 'Text (T)', 'KeyT', '<path d="M3.5 4.5V3h9v1.5M8 3v10M6 13h4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>'],
    ['callout', 'Callout: text in a bubble (K)', 'KeyK', '<path d="M3 3.5h10a1.5 1.5 0 0 1 1.5 1.5v4.5A1.5 1.5 0 0 1 13 11H7l-3 2.5V11H3a1.5 1.5 0 0 1-1.5-1.5V5A1.5 1.5 0 0 1 3 3.5z" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linejoin="round"/><path d="M5 6.5h6M5 8.5h4" stroke="currentColor" stroke-width="1.2" stroke-linecap="round"/>'],
    ['counter', 'Counter (N)', 'KeyN', '<circle cx="8" cy="8" r="5.6" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M7 6.2l1.4-1V11" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>'],
    ['spotlight', 'Spotlight: dim everything else (S)', 'KeyS', '<rect x="1.5" y="2.5" width="13" height="11" rx="1.5" fill="currentColor" opacity=".35"/><rect x="5" y="5.5" width="6.5" height="5" rx="1.2" fill="currentColor"/>'],
    ['magnifier', 'Magnifier: drag from the centre outwards (M)', 'KeyM', '<circle cx="7" cy="7" r="4.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M10.4 10.4l3.6 3.6M7 4.9v4.2M4.9 7h4.2" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>'],
    ['blur', 'Blur (B)', 'KeyB', '<path d="M8 2.2c2.6 3.2 4.3 5.4 4.3 7.5a4.3 4.3 0 0 1-8.6 0c0-2.1 1.7-4.3 4.3-7.5z" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M8 5.5v8.4a4.3 4.3 0 0 1-4.3-4.2c0-1.4.8-2.7 4.3-4.2z" fill="currentColor"/>'],
    ['pixelate', 'Pixelate (X)', 'KeyX', '<path d="M3 3h3v3H3zM7 3h3v3H7zM11 3h2v3h-2zM3 7h3v3H3zM7 7h3v3H7zM11 7h2v3h-2zM3 11h3v2H3zM7 11h3v2H7zM11 11h2v2h-2z" fill="currentColor"/>'],
    ['crop', 'Crop (C), Return to apply', 'KeyC', '<path d="M4.5 1.5v10h10M1.5 4.5h10v10" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>'],
  ];
  // Sidebar sections, as in the app (ToolGroup).
  const GROUPS = [
    ['Select & Crop', ['select', 'crop']], ['Shapes', ['arrow', 'line', 'rect', 'filledRect', 'ellipse']], ['Draw', ['pen', 'highlighter']],
    ['Annotate', ['text', 'callout', 'counter']], ['Focus', ['spotlight', 'magnifier']], ['Privacy', ['blur', 'pixelate']],
  ];
  const SWATCHES = ['#ff453a', '#ff9f0a', '#ffd60a', '#30d158', '#0a84ff', '#bf5af2', '#000000', '#ffffff'];
  const PRESETS = [
    ['Sunset', ['#FF5F6D', '#FFC371']], ['Ocean', ['#2193B0', '#6DD5ED']], ['Grape', ['#8E2DE2', '#4A00E0']], ['Mint', ['#11998E', '#38EF7D']],
    ['Peach', ['#FFB199', '#FF0844']], ['Sky', ['#A1C4FD', '#C2E9FB']], ['Aurora', ['#00C9FF', '#92FE9D']], ['Candy', ['#FC5C7D', '#6A82FB']],
    ['Dusk', ['#2C3E50', '#FD746C']], ['Lemon', ['#F7971E', '#FFD200']], ['Midnight', ['#0F2027', '#203A43', '#2C5364']],
    ['Rainbow', ['#FF6A88', '#FFB86C', '#7EE8FA', '#9B8CFF']], ['Graphite', ['#232526', '#414345']], ['Paper', ['#F5F5F7', '#E3E3E8']],
    ['Lavender', ['#E0C3FC', '#8EC5FC']], ['Coral', ['#FF9A8B', '#FF6A88', '#FF99AC']], ['Forest', ['#134E5E', '#71B280']], ['Neon', ['#12C2E9', '#C471ED', '#F64F59']],
    ['Ember', ['#F12711', '#F5AF19']], ['Arctic', ['#E0EAFC', '#CFDEF3']], ['Royal', ['#141E30', '#243B55']], ['Blush', ['#FFDEE9', '#B5FFFC']],
    ['Cosmic', ['#FF00CC', '#333399']], ['Dune', ['#FDFCFB', '#E2D1C3']], ['Steel', ['#485563', '#29323C']],
  ];
  const SOLIDS = ['#FFFFFF', '#F2F2F7', '#D1D1D6', '#1C1C1E', '#000000', '#FFE8D6', '#DDF4E4', '#DCE9FF', '#EDE3FF'];
  const FILLS = [
    ['gradient', 'Gradient', '<circle cx="8" cy="8" r="5.5" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M8 2.5a5.5 5.5 0 0 0 0 11z" fill="currentColor"/>'],
    ['solid', 'Color', '<path d="M10.5 2.5l3 3-5.5 5.5-3-3zM5 8.5l2.5 2.5c-.5 2-2 3-4.5 2.5.5-1 .5-2 2-5z" fill="currentColor"/>'],
    ['image', 'Image', '<rect x="2" y="3.5" width="12" height="9" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M3 11.5l3.2-3.5 2.3 2.3 1.6-1.6 2.9 2.8" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><circle cx="10.5" cy="6.3" r="1.1" fill="currentColor"/>'],
    ['wallpaper', 'Wallpaper', '<rect x="2" y="3" width="12" height="10" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M2 5.5h12" stroke="currentColor" stroke-width="1.3"/><rect x="5" y="10.2" width="6" height="1.6" rx=".8" fill="currentColor"/>'],
    ['blur', 'Blur', '<path d="M8 2.2c2.6 3.2 4.3 5.4 4.3 7.5a4.3 4.3 0 0 1-8.6 0c0-2.1 1.7-4.3 4.3-7.5z" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M8 5.5v8.4a4.3 4.3 0 0 1-4.3-4.2c0-1.4.8-2.7 4.3-4.2z" fill="currentColor"/>'],
    ['none', 'None', '<circle cx="8" cy="8" r="5.5" fill="none" stroke="currentColor" stroke-width="1.4"/><path d="M4.2 11.8l7.6-7.6" stroke="currentColor" stroke-width="1.4"/>'],
  ];
  const ASPECTS = [['auto', 'Auto', null], ['square', '1:1', 1], ['fourThree', '4:3', 4 / 3], ['threeTwo', '3:2', 1.5], ['sixteenNine', '16:9', 16 / 9], ['fourFive', '4:5', 0.8], ['nineSixteen', '9:16', 9 / 16]];
  const IC = {
    lineweight: '<path d="M2.5 4h11" stroke="currentColor" stroke-width="1"/><path d="M2.5 8h11" stroke="currentColor" stroke-width="2"/><path d="M2.5 12.5h11" stroke="currentColor" stroke-width="3"/>',
    redact: '<path d="M1.8 8s2.4-4.3 6.2-4.3S14.2 8 14.2 8 11.8 12.3 8 12.3 1.8 8 1.8 8z" fill="none" stroke="currentColor" stroke-width="1.3"/><circle cx="8" cy="8" r="1.9" fill="currentColor"/><path d="M3 2.8l10 10.4" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    margins: '<rect x="1.8" y="2.8" width="12.4" height="10.4" rx="1.6" fill="none" stroke="currentColor" stroke-width="1.3"/><rect x="5" y="6" width="6" height="4" rx=".8" fill="currentColor"/>',
    bg: '<rect x="1.8" y="3.8" width="10" height="8.6" rx="1.4" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M4.4 2h9.8v8.4" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/><path d="M2.8 11l2.7-2.7 2 2 1.3-1.3 2.1 2" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linejoin="round"/>',
    bgOn: '<rect x="1.8" y="3.8" width="10" height="8.6" rx="1.4" fill="currentColor"/><path d="M4.4 2h9.8v8.4" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/>',
    sidebar: '<rect x="1.8" y="2.8" width="12.4" height="10.4" rx="1.6" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M10 2.8v10.4" stroke="currentColor" stroke-width="1.3"/><path d="M11.4 5.2h1.4M11.4 7.2h1.4" stroke="currentColor" stroke-width="1.1"/>',
    undo: '<path d="M5.5 4L2.5 7l3 3" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/><path d="M3 7h6.5a4 4 0 0 1 0 8H7" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    redo: '<path d="M10.5 4l3 3-3 3" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/><path d="M13 7H6.5a4 4 0 0 0 0 8H9" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    pin: '<path d="M6 1.8h4l-.6 3.4L12 7.6H4l2.6-2.4z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/><path d="M8 7.6v6.6" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/>',
    hand: '<path d="M5.5 8V3.6a1 1 0 0 1 2 0V7m0-.6V2.8a1 1 0 0 1 2 0V7m0-.4V3.6a1 1 0 0 1 2 0v5.2c0 3-1.8 5-4.4 5-2 0-3-.9-4.2-3L1.8 8.6a1 1 0 0 1 1.6-1.2L5.5 9.6" fill="none" stroke="currentColor" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>',
    rotate: '<path d="M12.5 7.5A4.6 4.6 0 1 1 10.7 4" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round"/><path d="M9.6 1.8l1.6 2.3-2.5 1.1" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>',
    swap: '<path d="M3 5.5h10M10.5 3l2.5 2.5L10.5 8M13 10.5H3M5.5 8L3 10.5 5.5 13" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>',
    sliders: '<path d="M3 4.5h10M3 8h10M3 11.5h10" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/><circle cx="6" cy="4.5" r="1.5" fill="currentColor"/><circle cx="10.5" cy="8" r="1.5" fill="currentColor"/><circle cx="5" cy="11.5" r="1.5" fill="currentColor"/>',
    layout: '<rect x="2" y="2" width="12" height="12" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.3" stroke-dasharray="2 1.6"/>',
    window: '<rect x="1.8" y="2.8" width="12.4" height="10.4" rx="1.6" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M1.8 5.6h12.4" stroke="currentColor" stroke-width="1.2"/><circle cx="3.8" cy="4.2" r=".6" fill="currentColor"/><circle cx="5.6" cy="4.2" r=".6" fill="currentColor"/>',
    glass: '<rect x="1.8" y="1.8" width="12.4" height="12.4" rx="3" fill="none" stroke="currentColor" stroke-width="1.3" stroke-dasharray="2 1.5"/><rect x="4.6" y="4.6" width="6.8" height="6.8" rx="1.2" fill="none" stroke="currentColor" stroke-width="1.3"/>',
    style: '<circle cx="8" cy="8" r="6" fill="none" stroke="currentColor" stroke-width="1.3"/><circle cx="5.6" cy="6.4" r="1" fill="currentColor"/><circle cx="8.6" cy="5" r="1" fill="currentColor"/><circle cx="10.8" cy="7.6" r="1" fill="currentColor"/>',
    photoPlus: '<rect x="2" y="4" width="10" height="8" rx="1.4" fill="none" stroke="currentColor" stroke-width="1.3"/><path d="M13 1.5v4M11 3.5h4" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/>',
  };
  const svg16 = p => `<svg viewBox="0 0 16 16" width="16" height="16">${p}</svg>`;
  const hexA = (hex, a) => { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16 & 255},${n >> 8 & 255},${n & 255},${a})`; };

  function open(api, item, opts = {}) {
    const { W, H, MENUBAR } = api;
    // EditorWindowController: width max(image + 48, 960) + side panel, height max(image + 100, 520), within 90 % of the screen.
    const st = {
      tool: 'arrow', color: '#ff453a', lineWidth: 4, showInspector: true,
      anns: [], undo: [], redo: [], sel: -1, crop: null, redacting: false,
      rect: item.rect ? { ...item.rect } : null, size: { ...item.size }, balanced: false, margin: 16, autoMargin: 16, analysis: null,
      bd: { enabled: false, fill: 'gradient', preset: 0, custom: ['#FF5F6D', '#6A82FB'], angle: 135, padding: 56, corners: 12, shadow: 0.6, aspect: 'auto', solid: '#FFFFFF', blur: 0, blurStrength: 40, image: null,
        style: 'linear', window: false, title: item.title || item.name || 'Untitled', dark: false, lightsRight: false, glass: 0 },
    };
    if (opts.frames) Object.assign(st.bd, { enabled: true, fill: 'gradient', style: 'mesh', preset: 18, angle: 150, window: true, dark: true, glass: 16, padding: 44, title: 'Billing — Acme Cloud' }, opts.frames);
    if (opts.anns) st.anns = opts.anns.map(a => ({ color: st.color, width: st.lineWidth, fontSize: 12 + st.lineWidth * 3, ...a }));
    const active = () => st.bd.enabled || st.bd.window || st.bd.glass > 0;
    const ww = Math.min(Math.max(st.size.w + 48, 640) + 288, W * 0.9);
    const wh = Math.min(Math.max(st.size.h + 100, 600), (H - MENUBAR) * 0.94);
    const el = document.createElement('div');
    el.className = 'ed';
    Object.assign(el.style, { left: (W - ww) / 2 + 'px', top: MENUBAR + ((H - MENUBAR) - wh) / 2 + 'px', width: ww + 'px', height: wh + 'px' });
    el.innerHTML = `
      <div class="ed-titlebar"><i data-ed="close" title="Close"></i><i></i><i></i><span class="ed-title"></span></div>
      <div class="ed-main"><div class="ed-canvas"><div class="ed-stagebox"></div></div>
        <div class="ed-side">
          <div class="ed-scroll">
            <div class="ed-static">
              ${GROUPS.map(([name, ids]) => `<section class="ed-grp"><div class="ed-h"><b>${name}</b></div><div class="ed-tools">${ids.map(id => { const t = TOOLS.find(x => x[0] === id); return `<button type="button" data-tool="${id}" title="${t[1]}">${svg16(t[3])}</button>`; }).join('')}${name === 'Privacy' ? `<button type="button" class="ed-redact" data-ed="redact" title="Hide emails, keys, card numbers and other sensitive text (⇧⌘R). Runs on this Mac.">${svg16(IC.redact)}<span>Redact</span></button>` : ''}${name === 'Select & Crop' ? '<button type="button" class="ed-btn small" data-ed="applycrop" hidden>Apply Crop</button>' : ''}</div></section>`).join('')}
              <hr>
              <section class="ed-grp"><div class="ed-h">${svg16(IC.style)}<b>Style</b></div>
                <div class="ed-sw">${SWATCHES.map(c => `<button type="button" data-color="${c}" style="background:${c}" title="${c}"></button>`).join('')}<label class="ed-picker" title="Colors"><input type="color" value="#ff453a"></label></div>
                <div class="ed-row ed-lw"><span>Width</span><input type="range" min="1" max="16" step="0.5" value="4"><b>4 pt</b></div></section>
              <hr>
            </div>
            <div class="ed-insp"></div>
          </div>
          <div class="ed-foot">
            <div class="ed-foot-r"><button type="button" class="ed-ib" data-ed="undo" title="Undo (⌘Z)">${svg16(IC.undo)}</button><button type="button" class="ed-ib" data-ed="redo" title="Redo (⇧⌘Z)">${svg16(IC.redo)}</button><span class="ed-spacer"></span><button type="button" class="ed-ib" data-ed="pin" title="Pin to screen">${svg16(IC.pin)}</button><span class="ed-ib ed-hand" title="Drag out to another app">${svg16(IC.hand)}</span></div>
            <div class="ed-foot-r"><button type="button" class="ed-btn" data-ed="copy" title="Copy image (⇧⌘C)">Copy</button><button type="button" class="ed-btn" data-ed="saveas">Save As…</button><button type="button" class="ed-btn prom" data-ed="save">Save</button></div>
          </div>
        </div>
      </div>
      <input type="file" accept="image/*" class="ed-file" hidden>`;
    api.windowsEl.append(el);
    const $ = s => el.querySelector(s);
    const canvas = $('.ed-canvas'), box = $('.ed-stagebox'), insp = $('.ed-insp');
    $('.ed-title').textContent = item.name || 'Annotate';
    let open_ = true;

    // ---------- composition: the image, its marks, and the background ----------
    const fontSize = () => 12 + st.lineWidth * 3;
    // Backdrop.layout: glass, then the window's title bar, then the screenshot.
    const TB = 28;
    function layoutOut() {
      const iw = st.size.w, ih = st.size.h, b = st.bd;
      if (!active()) return { w: iw, h: ih, ix: 0, iy: 0, t: 0, g: 0 };
      const t = b.window ? TB : 0, g = b.glass;
      const ow = iw + 2 * g, oh = ih + t + 2 * g;
      let w = ow + 2 * b.padding, h = oh + 2 * b.padding;
      const r = ASPECTS.find(a => a[0] === b.aspect)[2];
      if (r) { if (w / h < r) w = h * r; else h = w / r; }
      return { w, h, ix: (w - iw) / 2, iy: (h - oh) / 2 + g + t, t, g };
    }
    // Linear, radial (a glow from where the angle points from) or mesh (soft blobs over a blend).
    function gradientCss(cols, b) {
      if (b.style === 'radial') {
        const a = (b.angle + 180) * Math.PI / 180;
        return `radial-gradient(circle at ${50 + Math.sin(a) * 30}% ${50 - Math.cos(a) * 30}%, ${cols.join(', ')})`;
      }
      if (b.style === 'mesh') {
        const rgb = cols.map(c => { const n = parseInt(c.slice(1), 16); return [n >> 16 & 255, n >> 8 & 255, n & 255]; });
        const avg = [0, 1, 2].map(i => Math.round(rgb.reduce((s, c) => s + c[i], 0) / rgb.length));
        const turn = (b.angle - 135) * Math.PI / 180;
        const spots = [[-0.35, 0.3], [0.35, 0.35], [0.3, -0.35], [-0.3, -0.3]].map(([x, y], i) => {
          const rx = x * Math.cos(turn) - y * Math.sin(turn), ry = x * Math.sin(turn) + y * Math.cos(turn);
          return `radial-gradient(circle at ${50 + rx * 100}% ${50 - ry * 100}%, ${cols[i % cols.length]}, ${hexA(cols[i % cols.length], 0)} 75%)`;
        });
        return `${spots.join(', ')}, rgb(${avg.join(',')})`;
      }
      return `linear-gradient(${b.angle}deg, ${cols.join(', ')})`;
    }
    function baseImage() {
      if (item.kind === 'area' && st.rect) { const it = api.areaItem(st.rect); return it.make(); }
      return item.make();
    }
    function background(o, img) {
      const b = st.bd, bg = document.createElement('div');
      bg.className = 'ed-bgfill';
      if (b.fill === 'gradient') { const cols = b.preset >= 0 ? PRESETS[b.preset][1] : b.custom; bg.style.background = gradientCss(cols, b); }
      if (b.fill === 'solid') bg.style.background = b.solid;
      if (b.fill === 'image' || b.fill === 'wallpaper') {
        const pic = document.createElement('div');
        pic.className = 'ed-bgpic' + (b.fill === 'wallpaper' ? ' wall' : '');
        if (b.fill === 'image' && b.image) pic.style.backgroundImage = `url("${b.image}")`;
        if (b.fill === 'image' && !b.image) pic.style.background = `linear-gradient(${b.angle}deg, ${PRESETS[0][1].join(', ')})`;
        pic.style.filter = b.blur ? `blur(${b.blur}px)` : '';
        bg.append(pic);
      }
      if (b.fill === 'blur') {
        const c = img.cloneNode(true), s = Math.max(o.w / st.size.w, o.h / st.size.h);
        c.classList.add('ed-bgblur');
        Object.assign(c.style, { transform: `translate(${(o.w - st.size.w * s) / 2}px, ${(o.h - st.size.h * s) / 2}px) scale(${s})`, filter: `blur(${b.blurStrength / s}px) saturate(1.2)` });
        bg.append(c);
      }
      if (b.fill === 'none') bg.classList.add('none');
      return bg;
    }
    // Builds the finished picture; `live` adds the layers the canvas needs for drawing.
    function compose(live) {
      const o = layoutOut();
      const comp = document.createElement('div');
      comp.className = 'ed-comp';
      Object.assign(comp.style, { width: o.w + 'px', height: o.h + 'px' });
      const img = baseImage(), b = st.bd;
      if (b.enabled) comp.append(background(o, img));
      const radius = active() ? b.corners : 0;
      const card = { x: o.ix, y: o.iy - o.t, w: st.size.w, h: st.size.h + o.t };     // window incl. title bar
      const shadow = active() && b.shadow ? `0 ${12 + 18 * b.shadow}px ${30 + 40 * b.shadow}px rgba(0,0,0,${0.55 * b.shadow})` : 'none';
      if (o.g > 0) {
        // Glass frame: the background behind it, blurred and brightened, with a light edge.
        const gl = document.createElement('div');
        gl.className = 'ed-glass';
        Object.assign(gl.style, { left: card.x - o.g + 'px', top: card.y - o.g + 'px', width: card.w + 2 * o.g + 'px', height: card.h + 2 * o.g + 'px', borderRadius: radius + o.g + 'px', boxShadow: `inset 0 0 0 1px rgba(255,255,255,.45), ${shadow}` });
        comp.append(gl);
      }
      if (o.t) {
        const bar = document.createElement('div');
        bar.className = 'ed-winbar' + (b.dark ? ' dark' : '') + (b.lightsRight ? ' right' : '');
        Object.assign(bar.style, { left: card.x + 'px', top: card.y + 'px', width: card.w + 'px', height: o.t + 'px', borderRadius: `${radius}px ${radius}px 0 0`, boxShadow: o.g ? 'none' : shadow });
        bar.innerHTML = '<span class="ed-lights"><i></i><i></i><i></i></span><span class="ed-wtitle"></span>';
        bar.querySelector('.ed-wtitle').textContent = b.title;
        comp.append(bar);
      }
      const wrap = document.createElement('div');
      wrap.className = 'ed-img';
      Object.assign(wrap.style, { left: o.ix + 'px', top: o.iy + 'px', width: st.size.w + 'px', height: st.size.h + 'px',
        borderRadius: o.t ? `0 0 ${radius}px ${radius}px` : radius + 'px', boxShadow: o.g || o.t ? 'none' : shadow });
      if (o.t && !o.g && shadow !== 'none') wrap.style.boxShadow = shadow;
      img.style.position = 'absolute';
      wrap.append(img);
      const fx = document.createElement('div'); fx.className = 'ed-fx'; wrap.append(fx);
      const marks = document.createElementNS(NS, 'svg'); marks.setAttribute('class', 'ed-marks');
      marks.setAttribute('viewBox', `0 0 ${st.size.w} ${st.size.h}`);
      Object.assign(marks.style, { width: st.size.w + 'px', height: st.size.h + 'px' });
      wrap.append(marks);
      const fx2 = document.createElement('div'); fx2.className = 'ed-fx ed-fx2'; wrap.append(fx2);    // magnifiers, above the dimming
      comp.append(wrap);
      curImg = img;
      drawMarks(marks, fx, live, fx2);
      return { comp, wrap, marks, fx, fx2, o };
    }

    // ---------- marks (AnnotationRenderer) ----------
    let curImg = null, maskN = 0;
    const measure = document.createElement('canvas').getContext('2d');
    const calloutFont = a => `600 ${a.fontSize * 0.85}px -apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif`;
    const calloutBubble = a => { measure.font = calloutFont(a); const tw = measure.measureText(a.text).width; return { x: a.start[0], y: a.start[1], w: tw + a.fontSize * 1.2, h: a.fontSize * 0.85 * 1.25 + a.fontSize * 0.7 }; };
    const lightColor = c => { const n = parseInt(c.slice(1), 16); return (0.299 * (n >> 16 & 255) + 0.587 * (n >> 8 & 255) + 0.114 * (n & 255)) / 255 > 0.65; };
    const sv = (tag, attrs) => { const n = document.createElementNS(NS, tag); for (const k in attrs) n.setAttribute(k, attrs[k]); return n; };
    function markNode(a) {
      const g = sv('g', { class: 'mk' + (a.kind === 'filledRect' && a.color === '#000000' ? ' redaction' : '') });
      const w = a.width, c = a.color, [x1, y1] = a.start, [x2, y2] = a.end || a.start;
      const r = { x: Math.min(x1, x2), y: Math.min(y1, y2), w: Math.abs(x2 - x1), h: Math.abs(y2 - y1) };
      if (a.kind === 'arrow') {
        const dx = x2 - x1, dy = y2 - y1, len = Math.hypot(dx, dy);
        if (len > 1) {
          const ux = dx / len, uy = dy / len, head = Math.min(Math.max(w * 4.5, 12), len * 0.7), half = head * 0.5;
          const bx = x2 - ux * head, by = y2 - uy * head, px = -uy, py = ux;
          g.append(sv('line', { x1, y1, x2: bx + ux * head * 0.3, y2: by + uy * head * 0.3, stroke: c, 'stroke-width': w, 'stroke-linecap': 'round' }));
          g.append(sv('path', { d: `M${x2} ${y2}L${bx + px * half} ${by + py * half}L${bx - px * half} ${by - py * half}Z`, fill: c, stroke: c, 'stroke-width': Math.max(1, w * 0.3), 'stroke-linejoin': 'round' }));
        }
        g.classList.add('shadowed');
      }
      if (a.kind === 'line') { g.append(sv('line', { x1, y1, x2, y2, stroke: c, 'stroke-width': w, 'stroke-linecap': 'round' })); g.classList.add('shadowed'); }
      if (a.kind === 'rect') { g.append(sv('rect', { x: r.x, y: r.y, width: r.w, height: r.h, rx: Math.min(4, w), fill: 'none', stroke: c, 'stroke-width': w })); g.classList.add('shadowed'); }
      if (a.kind === 'filledRect') g.append(sv('rect', { x: r.x, y: r.y, width: r.w, height: r.h, fill: c }));
      if (a.kind === 'ellipse') { g.append(sv('ellipse', { cx: r.x + r.w / 2, cy: r.y + r.h / 2, rx: r.w / 2, ry: r.h / 2, fill: 'none', stroke: c, 'stroke-width': w })); g.classList.add('shadowed'); }
      if (a.kind === 'pen') { g.append(sv('polyline', { points: a.points.map(p => p.join(',')).join(' '), fill: 'none', stroke: c, 'stroke-width': w, 'stroke-linecap': 'round', 'stroke-linejoin': 'round' })); g.classList.add('shadowed'); }
      if (a.kind === 'highlighter') g.append(sv('polyline', { points: a.points.map(p => p.join(',')).join(' '), fill: 'none', stroke: c, 'stroke-opacity': 0.35, 'stroke-width': w * 4, 'stroke-linecap': 'butt', 'stroke-linejoin': 'round' }));
      if (a.kind === 'text') {
        const t = sv('text', { x: x1, y: y1 + a.fontSize * 0.8, fill: c, 'font-size': a.fontSize, 'font-weight': 700, class: 'mk-text' });
        t.textContent = a.text;
        t.style.filter = `drop-shadow(0 ${a.fontSize * 0.04}px ${a.fontSize * 0.12}px rgba(0,0,0,.45))`;
        g.append(t);
      }
      if (a.kind === 'callout') {
        const bb = calloutBubble(a), r = Math.min(bb.h / 2, a.fontSize * 0.5), tail = a.fontSize * 0.5, tx = bb.x + Math.max(r, a.fontSize * 0.7);
        g.append(sv('rect', { x: bb.x, y: bb.y, width: bb.w, height: bb.h, rx: r, fill: c }));
        g.append(sv('path', { d: `M${tx} ${bb.y + bb.h - 1}L${tx + tail * 1.1} ${bb.y + bb.h - 1}L${tx - tail * 0.2} ${bb.y + bb.h + tail}Z`, fill: c }));
        const t = sv('text', { x: bb.x + a.fontSize * 0.6, y: bb.y + bb.h / 2 + a.fontSize * 0.3, fill: lightColor(c) ? '#000' : '#fff', 'font-size': a.fontSize * 0.85, 'font-weight': 600 });
        t.textContent = a.text;
        g.append(t);
        g.classList.add('shadowed');
      }
      if (a.kind === 'counter') {
        const rr = a.fontSize * 0.75;
        g.append(sv('circle', { cx: x1, cy: y1, r: rr, fill: c }));
        const t = sv('text', { x: x1, y: y1 + rr * 0.38, fill: '#fff', 'font-size': rr * 1.1, 'font-weight': 800, 'text-anchor': 'middle' });
        t.textContent = a.number;
        g.append(t);
        g.classList.add('shadowed');
      }
      return g;
    }
    function drawMarks(marks, fx, live, fx2 = view && view.fx2) {
      marks.replaceChildren(); fx.replaceChildren(); fx2?.replaceChildren();
      // Spotlights: one dimming layer with every spotlight cut out of it, under the other marks.
      const spots = st.anns.map((a, i) => [a, i]).filter(([a]) => a.kind === 'spotlight');
      if (spots.length) {
        const id = `edm${++maskN}`, m = sv('mask', { id });
        m.append(sv('rect', { x: 0, y: 0, width: st.size.w, height: st.size.h, fill: '#fff' }));
        for (const [a] of spots) { const r = rectOfAnn(a); m.append(sv('rect', { x: r.x, y: r.y, width: r.w, height: r.h, rx: Math.min(10, r.w / 2, r.h / 2), fill: '#000' })); }
        const defs = sv('defs', {}); defs.append(m); marks.append(defs);
        marks.append(sv('rect', { x: 0, y: 0, width: st.size.w, height: st.size.h, fill: 'rgba(0,0,0,.55)', mask: `url(#${id})`, 'pointer-events': 'none' }));
      }
      st.anns.forEach((a, i) => {
        if (a.kind === 'spotlight') {
          if (live) { const r = rectOfAnn(a); marks.append(sv('rect', { x: r.x, y: r.y, width: r.w, height: r.h, fill: 'transparent', 'data-i': i, class: 'hitbox' })); }
          return;
        }
        if (a.kind === 'magnifier') {
          const [cx, cy] = a.start, rr = Math.hypot(a.end[0] - cx, a.end[1] - cy);
          if (rr < 2 || !curImg || !fx2) return;
          const lens = document.createElement('div');
          lens.className = 'ed-lens';
          Object.assign(lens.style, { left: cx - rr + 'px', top: cy - rr + 'px', width: 2 * rr + 'px', height: 2 * rr + 'px', borderColor: a.color, borderWidth: Math.max(2, a.width) + 'px' });
          const z = curImg.cloneNode(true);
          Object.assign(z.style, { position: 'absolute', left: rr - cx * 2 - Math.max(2, a.width) + 'px', top: rr - cy * 2 - Math.max(2, a.width) + 'px', transform: 'scale(2)', transformOrigin: '0 0' });
          lens.append(z);
          fx2.append(lens);
          if (live) marks.append(sv('circle', { cx, cy, r: rr, fill: 'transparent', 'data-i': i, class: 'hitbox' }));
          return;
        }
        if (a.kind === 'blur' || a.kind === 'pixelate') {
          const r = rectOfAnn(a), d = document.createElement('div');
          d.className = 'ed-fxbox ' + a.kind;
          Object.assign(d.style, { left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px' });
          d.dataset.i = i;
          fx.append(d);
          if (live) marks.append(Object.assign(sv('rect', { x: r.x, y: r.y, width: r.w, height: r.h, fill: 'transparent', 'data-i': i, class: 'hitbox' })));
          return;
        }
        const n = markNode(a);
        n.dataset.i = i;
        marks.append(n);
      });
      if (!live) return;
      if (st.sel >= 0 && st.anns[st.sel]) { const b = annBounds(st.anns[st.sel]); marks.append(sv('rect', { x: b.x - 4, y: b.y - 4, width: b.w + 8, height: b.h + 8, class: 'ed-selbox' })); }
      if (st.crop) {
        const c = st.crop, { w, h } = st.size;
        marks.append(sv('path', { d: `M0 0H${w}V${h}H0ZM${c.x} ${c.y}h${c.w}v${c.h}h${-c.w}Z`, class: 'ed-cropdim' }));
        marks.append(sv('rect', { x: c.x, y: c.y, width: c.w, height: c.h, class: 'ed-cropbox' }));
      }
    }
    const rectOfAnn = a => ({ x: Math.min(a.start[0], a.end[0]), y: Math.min(a.start[1], a.end[1]), w: Math.abs(a.end[0] - a.start[0]), h: Math.abs(a.end[1] - a.start[1]) });
    function annBounds(a) {
      if (a.points) { const xs = a.points.map(p => p[0]), ys = a.points.map(p => p[1]); return { x: Math.min(...xs), y: Math.min(...ys), w: Math.max(...xs) - Math.min(...xs), h: Math.max(...ys) - Math.min(...ys) }; }
      if (a.kind === 'counter') { const r = a.fontSize * 0.75; return { x: a.start[0] - r, y: a.start[1] - r, w: 2 * r, h: 2 * r }; }
      if (a.kind === 'text') return { x: a.start[0], y: a.start[1], w: a.text.length * a.fontSize * 0.58, h: a.fontSize * 1.1 };
      if (a.kind === 'callout') { const bb = calloutBubble(a); return { x: bb.x, y: bb.y, w: bb.w, h: bb.h + a.fontSize * 0.5 }; }
      if (a.kind === 'magnifier') { const r = Math.hypot(a.end[0] - a.start[0], a.end[1] - a.start[1]); return { x: a.start[0] - r, y: a.start[1] - r, w: 2 * r, h: 2 * r }; }
      return rectOfAnn(a);
    }

    // ---------- canvas ----------
    let view = null, f = 1;
    function render() {
      view = compose(true);
      const cw = canvas.clientWidth, ch = canvas.clientHeight;
      f = Math.min(1, (cw - 48) / view.o.w, (ch - 48) / view.o.h);
      Object.assign(box.style, { width: view.o.w * f + 'px', height: view.o.h * f + 'px' });
      view.comp.style.transform = `scale(${f})`;
      box.replaceChildren(view.comp);
      syncToolbar();
      api.changed?.();
    }
    function redrawMarks() { if (view) { drawMarks(view.marks, view.fx, true, view.fx2); syncToolbar(); api.changed?.(); } }
    const imgPt = e => { const r = view.wrap.getBoundingClientRect(); return [((e.clientX - r.left) / r.width) * st.size.w, ((e.clientY - r.top) / r.height) * st.size.h]; };
    const checkpoint = () => { st.undo.push(snapshot()); if (st.undo.length > 80) st.undo.shift(); st.redo = []; };
    const snapshot = () => JSON.stringify({ anns: st.anns, rect: st.rect, size: st.size, balanced: st.balanced, margin: st.margin });
    const restore = s => { const o = JSON.parse(s); Object.assign(st, o); st.sel = -1; };

    let drag = null;
    canvas.addEventListener('pointerdown', e => {
      if (!view || e.button) return;
      const p = imgPt(e);
      commitText();
      const t = st.tool;
      if (t === 'select') {
        const hit = e.target.closest && e.target.closest('[data-i]');
        st.sel = hit ? +hit.dataset.i : -1;
        if (st.sel >= 0) { checkpoint(); drag = { kind: 'move', last: p }; canvas.setPointerCapture(e.pointerId); }
        redrawMarks();
        return;
      }
      if (t === 'text' || t === 'callout') { e.preventDefault(); startText(p, t); return; }
      if (t === 'counter') {
        checkpoint();
        const n = (Math.max(0, ...st.anns.filter(a => a.kind === 'counter').map(a => a.number))) + 1;
        st.anns.push({ kind: 'counter', start: p, color: st.color, width: st.lineWidth, fontSize: fontSize(), number: n });
        redrawMarks();
        return;
      }
      e.preventDefault();
      canvas.setPointerCapture(e.pointerId);
      if (t === 'crop') { drag = { kind: 'crop', start: p }; st.crop = { x: p[0], y: p[1], w: 0, h: 0 }; return; }
      checkpoint();
      const a = { kind: t, start: p, end: p, color: st.color, width: st.lineWidth, fontSize: fontSize() };
      if (t === 'pen' || t === 'highlighter') a.points = [p];
      st.anns.push(a);
      drag = { kind: 'draw', a };
    });
    canvas.addEventListener('pointermove', e => {
      if (!drag) return;
      const p = imgPt(e);
      if (drag.kind === 'draw') { const a = drag.a; if (a.points) a.points.push(p); else a.end = e.shiftKey && (a.kind === 'rect' || a.kind === 'ellipse' || a.kind === 'filledRect') ? square(a.start, p) : p; }
      if (drag.kind === 'move') {
        const a = st.anns[st.sel], dx = p[0] - drag.last[0], dy = p[1] - drag.last[1];
        a.start = [a.start[0] + dx, a.start[1] + dy]; if (a.end) a.end = [a.end[0] + dx, a.end[1] + dy]; if (a.points) a.points = a.points.map(q => [q[0] + dx, q[1] + dy]);
        drag.last = p;
      }
      if (drag.kind === 'crop') { const s = drag.start; st.crop = clampRect({ x: Math.min(s[0], p[0]), y: Math.min(s[1], p[1]), w: Math.abs(p[0] - s[0]), h: Math.abs(p[1] - s[1]) }); }
      redrawMarks();
    });
    canvas.addEventListener('pointerup', () => {
      if (!drag) return;
      if (drag.kind === 'draw') { const b = annBounds(drag.a); if (!drag.a.points && b.w < 3 && b.h < 3) { st.anns.pop(); st.undo.pop(); } }
      if (drag.kind === 'crop' && st.crop && (st.crop.w < 6 || st.crop.h < 6)) st.crop = null;
      drag = null;
      redrawMarks();
    });
    const square = (s, p) => { const d = Math.max(Math.abs(p[0] - s[0]), Math.abs(p[1] - s[1])); return [s[0] + Math.sign(p[0] - s[0] || 1) * d, s[1] + Math.sign(p[1] - s[1] || 1) * d]; };
    const clampRect = r => { const x = Math.max(0, r.x), y = Math.max(0, r.y); return { x, y, w: Math.min(r.x + r.w, st.size.w) - x, h: Math.min(r.y + r.h, st.size.h) - y }; };

    // Text: a field on the canvas, committed with Return or by clicking elsewhere.
    let field = null;
    let textKind = 'text';
    function startText(p, kind = 'text') {
      textKind = kind;
      field = document.createElement('input');
      field.className = 'ed-field';
      field.style.cssText = `left:${p[0]}px;top:${p[1]}px;font-size:${fontSize()}px;color:${st.color}`;
      field.dataset.x = p[0]; field.dataset.y = p[1];
      view.wrap.append(field);
      setTimeout(() => field && field.focus(), 0);
      field.addEventListener('keydown', e => { e.stopPropagation(); if (e.key === 'Enter') commitText(); if (e.key === 'Escape') { field.remove(); field = null; } });
    }
    function commitText() {
      if (!field) return;
      const text = field.value.trim(), x = +field.dataset.x, y = +field.dataset.y;
      field.remove(); field = null;
      if (!text) return;
      checkpoint();
      st.anns.push({ kind: textKind, start: [x, y], color: st.color, width: st.lineWidth, fontSize: fontSize(), text });
      redrawMarks();
    }
    function applyCrop() {
      const c = st.crop;
      if (!c) return;
      checkpoint();
      st.anns = st.anns.map(a => shift(a, -c.x, -c.y));
      if (item.kind === 'area' && st.rect) st.rect = { x: st.rect.x + c.x, y: st.rect.y + c.y, w: c.w, h: c.h };
      else { const base = item.make; const off = { x: c.x, y: c.y }; const prev = item; item = { ...prev, make: () => { const b = document.createElement('div'); b.className = 'shot'; Object.assign(b.style, { width: c.w + 'px', height: c.h + 'px' }); const inner = base.call(prev); inner.style.left = -off.x + 'px'; inner.style.top = -off.y + 'px'; inner.style.position = 'absolute'; b.append(inner); return b; } }; }
      st.size = { w: Math.round(c.w), h: Math.round(c.h) };
      st.crop = null; st.balanced = false;
      render();
    }
    const shift = (a, dx, dy) => ({ ...a, start: [a.start[0] + dx, a.start[1] + dy], end: a.end && [a.end[0] + dx, a.end[1] + dy], points: a.points && a.points.map(q => [q[0] + dx, q[1] + dy]) });

    // ---------- Redact (Redactor + EditorModel.redactSensitive) ----------
    function redact() {
      if (st.redacting) return;
      st.redacting = true; syncToolbar();
      setTimeout(() => {
        st.redacting = false;
        st.tried = true;
        api.done?.('redact');
        const found = secretsInImage();
        if (!found.length) { syncToolbar(); api.changed?.(); return api.toast('No sensitive info found', 'shield'); }
        checkpoint();
        for (const f of found) st.anns.push({ kind: 'filledRect', start: [f.r.x - 3, f.r.y - 3], end: [f.r.x + f.r.w + 3, f.r.y + f.r.h + 3], color: '#000000', width: st.lineWidth, fontSize: fontSize() });
        const order = ['email', 'phone number', 'card number', 'IBAN', 'IP address', 'secret', 'token'];
        const counts = {}; for (const f of found) counts[f.cat] = (counts[f.cat] || 0) + 1;
        const summary = order.filter(c => counts[c]).map(c => `${counts[c]} ${c}${counts[c] === 1 ? '' : 's'}`).join(', ');
        redrawMarks();
        api.toast(`Redacted ${summary} · ⌘Z to undo`, 'eye', 2.5);
        api.done?.('redact');
        api.say('Covered with solid boxes, which can’t be reversed like a blur can. Now switch on <b>Background</b> further down the sidebar and pick a gradient.');
      }, 380);
    }
    function secretsInImage() {
      const desk = api.scr.querySelector('.desk');
      const origin = item.kind === 'area' ? { x: st.rect.x, y: st.rect.y } : item.kind === 'window' ? { x: item.rect.x - 34, y: item.rect.y - 34 } : null;
      if (!origin) return [];
      return [...desk.querySelectorAll('[data-secret]')].map(s => { const r = api.rectOf(s); return { cat: s.dataset.secret, r: { x: r.x - origin.x, y: r.y - origin.y, w: r.w, h: r.h } }; })
        .filter(f => f.r.x >= 0 && f.r.y >= 0 && f.r.x + f.r.w <= st.size.w && f.r.y + f.r.h <= st.size.h);
    }

    // ---------- Even margins (EditorModel.toggleBalance) ----------
    function toggleBalance() {
      if (st.balanced) { checkpoint(); setRect(item.rect); st.balanced = false; render(); return; }
      if (item.kind !== 'area') return api.toast('Background isn\'t a solid color, can\'t balance padding', 'pad');
      const a = api.analyze(item.rect);
      if (!a.content) return api.toast(a.fail.includes('nothing') ? 'No content found to balance' : 'Background isn\'t a solid color, can\'t balance padding', 'pad');
      checkpoint();
      st.analysis = a; st.autoMargin = Math.round(a.padding); st.margin = st.autoMargin; st.balanced = true;
      setRect(api.balanced(a, st.margin));
      render();
    }
    function setMargin(m) {
      if (!st.balanced || !st.analysis) return;
      st.margin = Math.round(m);
      setRect(api.balanced(st.analysis, st.margin));
      render();
    }
    function setRect(r) {
      if (!r || !st.rect) return;
      const dx = st.rect.x - r.x, dy = st.rect.y - r.y;
      st.anns = st.anns.map(a => shift(a, dx, dy));
      st.rect = { ...r };
      st.size = { w: r.w, h: r.h };
    }

    // ---------- toolbar ----------
    function syncToolbar() {
      el.querySelectorAll('[data-tool]').forEach(b => b.classList.toggle('on', b.dataset.tool === st.tool));
      el.querySelectorAll('[data-color]').forEach(b => b.classList.toggle('on', b.dataset.color === st.color));
      $('[data-ed="redact"]').classList.toggle('busy', st.redacting);
      $('[data-ed="applycrop"]').hidden = !(st.tool === 'crop' && st.crop);
      $('[data-ed="undo"]').disabled = !st.undo.length;
      $('[data-ed="redo"]').disabled = !st.redo.length;
      canvas.dataset.tool = st.tool;
    }
    const sideClick = e => {
      const t = e.target.closest('[data-tool]'), c = e.target.closest('[data-color]'), b = e.target.closest('[data-ed]');
      if (t) { setTool(t.dataset.tool); }
      if (c) { st.color = c.dataset.color; recolorSelection(); syncToolbar(); }
      if (b) action(b.dataset.ed);
    };
    $('.ed-static').addEventListener('click', sideClick);
    $('.ed-foot').addEventListener('click', sideClick);
    $('.ed-picker input').addEventListener('input', e => { st.color = e.target.value; recolorSelection(); syncToolbar(); });
    $('.ed-lw input').addEventListener('input', e => { st.lineWidth = +e.target.value; e.target.nextElementSibling.textContent = `${Math.round(st.lineWidth)} pt`; });
    $('.ed-titlebar [data-ed="close"]').addEventListener('click', () => close());
    function setTool(t) { commitText(); st.tool = t; if (t !== 'crop') st.crop = null; if (t !== 'select') st.sel = -1; redrawMarks(); }
    function recolorSelection() { if (st.sel >= 0 && st.anns[st.sel]) { checkpoint(); st.anns[st.sel].color = st.color; redrawMarks(); } }

    function setBackground(on) {
      st.bd.enabled = on;
      render();
      if (on) api.say('Pick a gradient, a color, your wallpaper or a picture in the sidebar, and set padding, corners and shadow. <b>Save</b> when you like it.');
    }
    function exportItem() {
      const o = layoutOut();
      return { kind: 'edited', size: { w: o.w, h: o.h }, make: () => { const c = compose(false).comp; c.classList.add('shot'); return c; } };
    }
    function action(a) {
      if (a === 'redact') redact();
      if (a === 'margins') toggleBalance();
      if (a === 'bg') { setBackground(!st.bd.enabled); renderInspector(); }
      if (a === 'applycrop') applyCrop();
      if (a === 'undo' && st.undo.length) { st.redo.push(snapshot()); restore(st.undo.pop()); render(); }
      if (a === 'redo' && st.redo.length) { st.undo.push(snapshot()); restore(st.redo.pop()); render(); }
      if (a === 'pin') api.pin(exportItem());
      if (a === 'copy') api.toast('Copied to clipboard');
      if (a === 'save' || a === 'saveas') {
        commitText();
        const ex = exportItem();
        item.size = ex.size;
        item.rendered = ex.make;
        st.saved = true;
        if (item.icon) api.addDesktopIcon(item);
        api.toast(`Saved ${item.name || 'image.png'}`);
        api.changed?.();
        api.say('Saved over the file on the Desktop: its icon shows the new version. Close the editor with the red button.');
      }
    }

    // ---------- side panel (EditorInspector) ----------
    const sliderRow = (label, key, min, max, val, unit, step = 1) => `<div class="ed-row"><span>${label}</span><input type="range" min="${min}" max="${max}" step="${step}" value="${val}" data-k="${key}"><b>${Math.round(val)} ${unit}</b></div>`;
    const sw = (on, attrs) => `<label class="ed-switch"><input type="checkbox" ${on ? 'checked' : ''} ${attrs}><i></i></label>`;
    function renderInspector() {
      const b = st.bd;
      let fillControls = '';
      if (b.fill === 'gradient') {
        fillControls = `<div class="ed-seg">${['linear', 'radial', 'mesh'].map(v => `<button type="button" data-style="${v}" class="${b.style === v ? 'on' : ''}">${v[0].toUpperCase() + v.slice(1)}</button>`).join('')}</div>
          <div class="ed-grid7">${PRESETS.map(([n, cols], i) => `<button type="button" class="ed-gsw${b.preset === i ? ' on' : ''}" data-preset="${i}" title="${n}" style="background:linear-gradient(135deg, ${cols.join(', ')})"></button>`).join('')}
          <button type="button" class="ed-gsw custom${b.preset === -1 ? ' on' : ''}" data-preset="-1" title="Your own colors" style="background:linear-gradient(135deg, ${b.custom.join(', ')})">${svg16(IC.sliders)}</button></div>
          ${b.preset === -1 ? `<div class="ed-row"><span>Colors</span><input type="color" value="${b.custom[0]}" data-cc="0"><button type="button" class="ed-mini" data-swap title="Swap colors">${svg16(IC.swap)}</button><input type="color" value="${b.custom[1]}" data-cc="1"></div>` : ''}
          <div class="ed-rowx">${sliderRow('Angle', 'angle', 0, 360, b.angle, '°')}<button type="button" class="ed-mini" data-rotate title="Rotate 45°">${svg16(IC.rotate)}</button></div>`;
      }
      if (b.fill === 'solid') fillControls = `<div class="ed-grid7">${SOLIDS.map(c => `<button type="button" class="ed-ssw${b.solid === c ? ' on' : ''}" data-solid="${c}" style="background:${c}"></button>`).join('')}</div><div class="ed-row"><span>Custom</span><i class="ed-flex"></i><input type="color" value="${b.solid.length === 7 ? b.solid : '#ffffff'}" data-solidpick></div>`;
      if (b.fill === 'image') fillControls = `<button type="button" class="ed-drop" data-choose>${b.image ? `<span style="background-image:url('${b.image}')"></span>` : `${svg16(IC.photoPlus)}<em>Drop an image here</em>`}</button>
          <div class="ed-row"><button type="button" class="ed-btn small" data-choose>Choose…</button><button type="button" class="ed-btn small" disabled title="Use the image on the clipboard">Paste</button></div>${sliderRow('Blur', 'blur', 0, 80, b.blur, 'pt')}`;
      if (b.fill === 'wallpaper') fillControls = `${sliderRow('Blur', 'blur', 0, 80, b.blur, 'pt')}<p class="ed-cap">Uses the desktop picture of the screen the pointer is on.</p>`;
      if (b.fill === 'blur') fillControls = `${sliderRow('Blur', 'blurStrength', 4, 120, b.blurStrength, 'pt')}<p class="ed-cap">A soft, blurred copy of the screenshot fills the background.</p>`;
      if (b.fill === 'none') fillControls = '<p class="ed-cap">Transparent around the image: keeps padding, corners and shadow. Needs PNG.</p>';
      insp.innerHTML = `
        <section><div class="ed-h">${svg16(IC.margins)}<b>Even Margins</b>${sw(st.balanced, 'data-balance title="Equal margins around the content (⇧⌘B)"')}</div>
          ${st.balanced ? `${sliderRow('Margin', 'margin', 0, 200, st.margin, 'pt')}<div class="ed-chips">${[0, 8, 16, 32, 64].map(v => `<button type="button" data-m="${v}" class="${st.margin === v ? 'on' : ''}">${v}</button>`).join('')}<button type="button" data-m="auto" class="${st.margin === st.autoMargin ? 'on' : ''}">Auto</button></div>`
            : '<p class="ed-cap">Finds the content on a solid background and gives it the same margin on every side.</p>'}</section>
        <hr>
        <section data-bgsec><div class="ed-h">${svg16(IC.bg)}<b>Background</b>${sw(b.enabled, 'data-bgtoggle title="Show the image on a background (⌥⌘B)"')}</div>
          <div class="ed-fills">${FILLS.map(([id, label, icon]) => `<button type="button" data-fill="${id}" class="${b.enabled && b.fill === id ? 'on' : ''}">${svg16(icon)}<span>${label}</span></button>`).join('')}</div>
          ${fillControls}</section>
        <hr>
        <section data-winsec><div class="ed-h">${svg16(IC.window)}<b>Window</b>${sw(b.window, 'data-wintoggle title="Put the screenshot in a macOS window"')}</div>
          ${b.window ? `<div class="ed-row"><span>Title</span><input type="text" class="ed-text" data-title value=""></div>
            <div class="ed-row"><span>Look</span><div class="ed-seg">${[['light', false], ['dark', true]].map(([l, v]) => `<button type="button" data-dark="${v}" class="${b.dark === v ? 'on' : ''}">${l[0].toUpperCase() + l.slice(1)}</button>`).join('')}</div></div>
            <div class="ed-row"><span>Buttons</span><div class="ed-seg">${[['Left', false], ['Right', true]].map(([l, v]) => `<button type="button" data-lights="${v}" class="${b.lightsRight === v ? 'on' : ''}">${l}</button>`).join('')}</div></div>`
            : '<p class="ed-cap">Adds a title bar with the traffic lights and a title you can edit.</p>'}</section>
        <hr>
        <section data-glasssec><div class="ed-h">${svg16(IC.glass)}<b>Glass Frame</b>${sw(b.glass > 0, 'data-glasstoggle title="A frosted, blurred border around the screenshot"')}</div>
          ${b.glass > 0 ? sliderRow('Width', 'glass', 4, 64, b.glass, 'pt') : '<p class="ed-cap">A frosted border that blurs the background behind it.</p>'}</section>
        ${active() ? `<hr><section><div class="ed-h">${svg16(IC.layout)}<b>Layout</b></div>
          ${sliderRow('Padding', 'padding', 0, 200, b.padding, 'pt')}${sliderRow('Corners', 'corners', 0, 48, b.corners, 'pt')}${sliderRow('Shadow', 'shadow', 0, 100, b.shadow * 100, '%')}
          <div class="ed-row"><span>Ratio</span><select data-aspect>${ASPECTS.map(([id, l]) => `<option value="${id}"${b.aspect === id ? ' selected' : ''}>${l}</option>`).join('')}</select></div></section>` : ''}`;
      fillTitle();
    }
    const setBd = (k, v) => { st.bd[k] = v; st.bd.enabled = true; st.picked = true; render(); renderInspector(); };
    // Window, glass and layout settings leave the background as it is.
    const setFrame = (k, v) => { st.bd[k] = v; render(); renderInspector(); };
    const fillTitle = () => { const f = insp.querySelector('[data-title]'); if (f) f.value = st.bd.title; };
    insp.addEventListener('input', e => {
      const t = e.target;
      if (t.dataset.k) {
        const v = +t.value;
        t.nextElementSibling.textContent = `${Math.round(v)} ${t.dataset.k === 'shadow' ? '%' : t.dataset.k === 'angle' ? '°' : 'pt'}`;
        if (t.dataset.k === 'margin') return setMargin(v);
        if (t.dataset.k === 'glass') { st.bd.glass = v; render(); return; }
        st.bd[t.dataset.k] = t.dataset.k === 'shadow' ? v / 100 : v;
        if (['angle', 'blur', 'blurStrength'].includes(t.dataset.k)) st.bd.enabled = true;
        render();
      }
      if (t.dataset.cc !== undefined) { st.bd.custom[+t.dataset.cc] = t.value; render(); }
      if (t.hasAttribute('data-solidpick')) { st.bd.solid = t.value; render(); }
      if (t.hasAttribute('data-title')) { st.bd.title = t.value; st.retitled = true; render(); }
    });
    insp.addEventListener('change', e => {
      const t = e.target;
      if (t.hasAttribute('data-balance')) { toggleBalance(); renderInspector(); }
      if (t.hasAttribute('data-bgtoggle')) { setBackground(t.checked); renderInspector(); }
      if (t.hasAttribute('data-wintoggle')) setFrame('window', t.checked);
      if (t.hasAttribute('data-glasstoggle')) setFrame('glass', t.checked ? 16 : 0);
      if (t.hasAttribute('data-aspect')) setFrame('aspect', t.value);
      if (t.dataset.cc !== undefined || t.hasAttribute('data-solidpick')) renderInspector();
    });
    insp.addEventListener('click', e => {
      const t = e.target.closest('button');
      if (!t) return;
      if (t.dataset.fill) setBd('fill', t.dataset.fill);
      if (t.dataset.preset !== undefined) { st.bd.fill = 'gradient'; setBd('preset', +t.dataset.preset); }
      if (t.dataset.style) setBd('style', t.dataset.style);
      if (t.dataset.dark !== undefined) setFrame('dark', t.dataset.dark === 'true');
      if (t.dataset.lights !== undefined) setFrame('lightsRight', t.dataset.lights === 'true');
      if (t.dataset.solid) setBd('solid', t.dataset.solid);
      if (t.hasAttribute('data-rotate')) setBd('angle', (st.bd.angle + 45) % 360);
      if (t.hasAttribute('data-swap')) setBd('custom', st.bd.custom.slice().reverse());
      if (t.dataset.m !== undefined) { setMargin(t.dataset.m === 'auto' ? st.autoMargin : +t.dataset.m); renderInspector(); }
      if (t.hasAttribute('data-choose')) $('.ed-file').click();
    });
    // A picture for the Image background: read locally, never uploaded.
    $('.ed-file').addEventListener('change', e => { const file = e.target.files[0]; if (!file) return; const url = URL.createObjectURL(file); setBd('image', url); });

    // ---------- keys ----------
    function key(e) {
      if (!open_) return false;
      if (field) return false;
      if (document.activeElement && el.contains(document.activeElement) && document.activeElement.matches('input[type="text"]')) return false;
      const mod = e.metaKey || e.ctrlKey;
      if (mod && e.code === 'KeyZ') { action(e.shiftKey ? 'redo' : 'undo'); return true; }
      if (mod && e.code === 'KeyS') { action(e.shiftKey ? 'saveas' : 'save'); return true; }
      if (mod && e.shiftKey && e.code === 'KeyC') { action('copy'); return true; }
      if (mod && e.shiftKey && e.code === 'KeyB') { toggleBalance(); renderInspector(); return true; }
      if (mod && e.altKey && e.code === 'KeyB') { action('bg'); return true; }
      if (mod) return false;
      if (e.key === 'Enter' && st.crop) { applyCrop(); return true; }
      if (e.key === 'Escape') { if (st.crop) st.crop = null; else st.sel = -1; redrawMarks(); return true; }
      if ((e.key === 'Backspace' || e.key === 'Delete') && st.sel >= 0) { checkpoint(); st.anns.splice(st.sel, 1); st.sel = -1; redrawMarks(); return true; }
      const t = TOOLS.find(x => x[2] === e.code);
      if (t && !e.altKey && !e.shiftKey) { setTool(t[0]); return true; }
      return false;
    }

    function close() {
      if (!open_) return;
      open_ = false;
      el.classList.add('closing');
      setTimeout(() => el.remove(), 160);
      api.onClose();
    }

    new ResizeObserver(() => render()).observe(canvas);
    renderInspector();
    render();
    // What the page's guide needs to know.
    const isCover = a => a.kind === 'filledRect' && a.color === '#000000';
    const state = () => ({ redacted: st.anns.some(isCover), tried: !!st.tried, secrets: secretsInImage().length, bg: st.bd.enabled, picked: !!st.picked,
      drew: st.anns.some(a => !isCover(a)), saved: !!st.saved, tool: st.tool, redacting: st.redacting,
      frames: !!opts.frames, magnified: st.anns.some(a => a.kind === 'magnifier'), retitled: !!st.retitled, window: st.bd.window, glass: st.bd.glass > 0 });
    // Scrolls the sidebar so a guided control is in view.
    // Only the sidebar scrolls: scrollIntoView would also move the page under the reader.
    function reveal(sel) {
      const n = el.querySelector(sel), sc = $('.ed-scroll');
      if (!n || !sc.contains(n)) return n;
      const a = n.getBoundingClientRect(), b = sc.getBoundingClientRect();
      if (!b.height) return n;
      const ratio = sc.clientHeight / b.height, m = 10;
      if (a.top < b.top) sc.scrollTop += (a.top - b.top) * ratio - m;
      else if (a.bottom > b.bottom) sc.scrollTop += (a.bottom - b.bottom) * ratio + m;
      return n;
    }
    return { close, key, state, el, reveal, isOpen: () => open_ };
  }

  window.OpenShotEditor = { open };
})();
