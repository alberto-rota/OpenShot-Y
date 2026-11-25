// Interactive OpenShot-Y mocks: the hero and each feature section get their own mock Mac screen.
// They follow the app's own code as closely as a web page can: SelectionOverlay.swift (dim, white
// border, accent frame, label and hint pills, crosshair, magnifier, detect stepping, auto-padding
// preview), ScrollingCapture.swift (border, controls, preview strip), QuickAccess.swift, Toast.swift,
// PinWindow.swift and the default settings (save to Desktop, Quick Access on, closes after 8 s,
// window shadow on). The editor lives in demo-editor.js.
// Geometry is in points of a fixed 1200 x 750 screen scaled to fit; labels show 2x pixels.
(() => {
  const W = 1200, H = 750, MENUBAR = 28, SCALE = 2, SHADOW = 34;
  const touch = matchMedia('(hover: none)').matches;
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const p2 = n => String(n).padStart(2, '0');

  // ---------- screen contents ----------
  const SIDEBAR = on => `<nav class="side" data-d="Panel" data-surface data-bg="#17171a">
      <div data-item data-d="Line" class="side-logo">◆ Acme Cloud</div>
      ${['Overview', 'Projects', 'Billing', 'Activity', 'Team', 'Settings'].map(s => `<div data-item data-d="Line"${s === on ? ' class="on"' : ''}>${s}</div>`).join('')}
    </nav>`;
  const BILLING = `
    <div class="win" data-d="Window" data-title="Billing">
      <div class="win-bar"><i></i><i></i><i></i><span>Billing</span></div>
      <div class="win-body">${SIDEBAR('Billing')}
        <div class="main" data-d="Panel" data-surface data-bg="#111113">
          <header class="main-h"><h4 data-item data-d="Line">Billing</h4><p data-item data-d="Line">Plan, payment details and invoices for your workspace.</p></header>
          <div class="cards">
            <section class="card" data-item data-d="Section" data-surface data-bg="#1b1b1f">
              <h5 data-item data-d="Line">Account</h5>
              <div class="row" data-item data-d="Line"><span>Owner</span><span>Dana Reyes</span></div>
              <div class="row" data-item data-d="Line"><span>Email</span><span data-secret="email">dana.reyes@example.com</span></div>
              <div class="row" data-item data-d="Line"><span>Phone</span><span data-secret="phone number">+1 (415) 555-0139</span></div>
              <div class="row" data-item data-d="Line"><span>Plan</span><span><em class="tag">Team · yearly</em></span></div>
            </section>
            <section class="card" data-item data-d="Section" data-surface data-bg="#1b1b1f">
              <h5 data-item data-d="Line">API key</h5>
              <p class="muted" data-item data-d="Line">Use this key to call the Billing API from your server.</p>
              <div class="key" data-item data-d="Line"><code data-secret="token">nwk_live_8Hq2Lr5Xv9Tz3Mp7Ws4Bc6Dn</code></div>
              <div class="btns" data-item data-d="Button"><span class="b1">Copy key</span><span class="b2">Rotate</span></div>
            </section>
            <section class="card" data-item data-d="Section" data-surface data-bg="#1b1b1f">
              <h5 data-item data-d="Line">Revenue this month</h5>
              <div class="big" data-item data-d="Line">$48,210 <small>+12.4%</small></div>
              <div class="bars" data-item data-d="Box">${[38, 52, 44, 61, 57, 70, 66, 82, 76, 92].map(h => `<i style="height:${h}%"></i>`).join('')}</div>
            </section>
            <section class="card" data-item data-d="Section" data-surface data-bg="#1b1b1f">
              <h5 data-item data-d="Line">Invoices</h5>
              <div class="tr th" data-item data-d="Line"><span>Number</span><span>Date</span><span>Amount</span></div>
              <div class="tr" data-item data-d="Line"><span>INV-1042</span><span>Nov 1</span><span>$1,280.00</span></div>
              <div class="tr" data-item data-d="Line"><span>INV-1031</span><span>Oct 1</span><span>$1,280.00</span></div>
              <div class="tr" data-item data-d="Line"><span>INV-1019</span><span>Sep 1</span><span>$960.00</span></div>
            </section>
          </div>
        </div>
      </div>
    </div>`;
  const EVENTS = [
    ['Invoice INV-1042 paid', 'Dana Reyes', 'ok'], ['API key rotated', 'Sam Okafor', 'ok'], ['Deploy web@4.18.2', 'CI', 'ok'],
    ['Login from new device', 'Dana Reyes', 'warn'], ['Project “Atlas” created', 'Lena Park', 'ok'], ['Seat added', 'Sam Okafor', 'ok'],
    ['Webhook failed (502)', 'System', 'err'], ['Webhook retried', 'System', 'ok'], ['Plan changed to Team', 'Dana Reyes', 'ok'],
    ['Export downloaded', 'Lena Park', 'ok'], ['Deploy api@2.9.0', 'CI', 'ok'], ['Password reset', 'Marco Silva', 'warn'],
    ['Invoice INV-1031 paid', 'Dana Reyes', 'ok'], ['Domain verified', 'Sam Okafor', 'ok'], ['Backup completed', 'System', 'ok'],
    ['Usage alert at 80 %', 'System', 'warn'], ['Member removed', 'Lena Park', 'ok'], ['Deploy web@4.18.1', 'CI', 'ok'],
    ['SSO enabled', 'Dana Reyes', 'ok'], ['Rate limit reached', 'System', 'err'], ['Invoice INV-1019 paid', 'Dana Reyes', 'ok'],
    ['Project “Atlas” renamed', 'Lena Park', 'ok'], ['Deploy worker@1.4.0', 'CI', 'ok'], ['Seat added', 'Marco Silva', 'ok'],
    ['Token created', 'Sam Okafor', 'ok'], ['Backup completed', 'System', 'ok'], ['Deploy web@4.18.0', 'CI', 'ok'],
    ['Billing email changed', 'Dana Reyes', 'warn'], ['Workspace created', 'Dana Reyes', 'ok'], ['Welcome email sent', 'System', 'ok'],
  ];
  const ACTIVITY = `
    <div class="win" data-d="Window" data-title="Activity">
      <div class="win-bar"><i></i><i></i><i></i><span>Activity</span></div>
      <div class="win-body">${SIDEBAR('Activity')}
        <div class="main" data-d="Panel" data-surface data-bg="#111113">
          <header class="main-h"><h4 data-item data-d="Line">Activity</h4><p data-item data-d="Line">Every event in your workspace, newest first.</p></header>
          <section class="card log" data-item data-d="Section" data-surface data-bg="#1b1b1f">
            <div class="lr lh" data-item data-d="Line"><span>Time</span><span>Event</span><span>By</span><span>Status</span></div>
            <div class="lscroll" data-scroll><div class="lin">${EVENTS.map(([e, u, s], i) => {
              const m = 41 - i * 23, d = new Date(2026, 10, 25, 9, 0); d.setMinutes(m);
              return `<div class="lr" data-item data-d="Line"><span>${d.getDate() === 25 ? 'Today' : 'Nov ' + d.getDate()} ${p2(d.getHours())}:${p2(d.getMinutes())}</span><span>${e}</span><span>${u}</span><span><em class="st ${s}">${s === 'ok' ? 'Done' : s === 'warn' ? 'Review' : 'Failed'}</em></span></div>`;
            }).join('')}<div class="lend" data-item data-d="Line">Workspace created · that’s everything</div></div></div>
          </section>
        </div>
      </div>
    </div>`;
  const SCREEN = content => `
    <div class="scr">
      <div class="desk" data-d="Screen">
        <div class="mb">
          <b class="mb-apple"></b><b>Acme Cloud</b><span>File</span><span>Edit</span><span>View</span><span>Window</span>
          <span class="mb-tray"><button type="button" class="mb-icon" aria-label="OpenShot-Y menu"><svg><use href="#i-status"/></svg></button><svg><use href="#i-batt"/></svg><span>9:41</span></span>
        </div>
        ${content === 'activity' ? ACTIVITY : BILLING}
      </div>
      <div class="icons"></div>
      <div class="pins"></div>
      <div class="windows"></div>
      <div class="finder" hidden>
        <div class="f-bar"><i data-close></i><i></i><i></i><span>Desktop</span></div>
        <div class="f-body">
          <div class="f-side"><b>Favourites</b><span>AirDrop</span><span>Recents</span><span>Applications</span><span class="on">Desktop</span><span>Documents</span><span>Downloads</span><span>Pictures</span></div>
          <div class="f-list"><div class="f-row f-head"><span>Name</span><span>Date Modified</span><span>Size</span></div></div>
        </div>
      </div>
      <div class="qa-stack"></div>
      <div class="sc" hidden><div class="sc-border"></div><div class="sc-preview"><div class="sc-strip"></div></div>
        <div class="sc-ctl"><span class="sc-msg"></span><label class="sc-auto"><span>Auto</span><input type="checkbox"><i></i></label><button type="button" data-sc="cancel">Cancel</button><button type="button" data-sc="done" class="prom">Done</button></div></div>
      <div class="ov" hidden>
        <svg class="dim" viewBox="0 0 1200 750" preserveAspectRatio="none"><path/></svg>
        <div class="xh"></div>
        <div class="hole" hidden></div>
        <div class="out" hidden></div>
        <div class="loupe" hidden><div class="loupe-in"></div><i></i></div>
        <div class="pill coords" hidden></div>
        <div class="pill lbl" hidden></div>
        <div class="pill hintpill"></div>
      </div>
      <div class="prompt" hidden><span class="prompt-keys"></span><span class="prompt-text"></span></div>
      <div class="dmenu" hidden>
        <button type="button" data-act="soon"><span>All-in-One…</span><span>⌥⇧0</span></button>
        <hr>
        <button type="button" data-act="area"><span>Capture Area</span><span>⌥⇧1</span></button>
        <button type="button" data-act="window"><span>Capture Window</span><span>⌥⇧2</span></button>
        <button type="button" data-act="fullscreen"><span>Capture Fullscreen</span><span>⌥⇧3</span></button>
        <button type="button" data-act="previous"><span>Capture Previous Area</span><span>⌥⇧7</span></button>
        <button type="button" data-act="scrolling"><span>Scrolling Capture</span><span>⌥⇧4</span></button>
        <button type="button" data-act="ocr"><span>Capture Text (OCR)</span><span>⌥⇧6</span></button>
        <button type="button" data-act="soon"><span>Self-Timer</span><span>›</span></button>
        <hr>
        <button type="button" data-act="soon"><span>Record Screen</span><span>⌥⇧5</span></button>
        <button type="button" data-act="soon"><span>Record GIF</span><span></span></button>
        <hr>
        <button type="button" data-act="restore"><span>Restore Recently Closed</span><span></span></button>
        <button type="button" data-act="closeall"><span>Close All Previews</span><span></span></button>
        <hr>
        <button type="button" data-act="soon"><span>Open Image to Annotate…</span><span></span></button>
        <button type="button" data-act="soon"><span>Capture History…</span><span></span></button>
        <button type="button" data-act="soon"><span>After Capture</span><span>›</span></button>
        <button type="button" data-act="autopad" class="check"><span>Auto-Padding</span><span></span></button>
        <hr>
        <button type="button" data-act="soon"><span>Settings…</span><span>⌘,</span></button>
      </div>
      <div class="toast" role="status"><svg viewBox="0 0 20 20"></svg><span></span></div>
    </div>`;

  const ICONS = {
    check: '<circle cx="10" cy="10" r="9" fill="#fff"/><path d="M5.8 10.3l2.7 2.7 5.7-6" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
    text: '<path d="M3 7V4.5A1.5 1.5 0 0 1 4.5 3H7M13 3h2.5A1.5 1.5 0 0 1 17 4.5V7M17 13v2.5a1.5 1.5 0 0 1-1.5 1.5H13M7 17H4.5A1.5 1.5 0 0 1 3 15.5V13M7 8h6M10 8v5" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>',
    pad: '<rect x="2.5" y="3.5" width="15" height="13" rx="2" fill="none" stroke="#fff" stroke-width="1.6"/><rect x="6.5" y="7.5" width="7" height="5" rx="1" fill="#fff"/>',
    eye: '<path d="M2 10s3-5.5 8-5.5S18 10 18 10s-3 5.5-8 5.5S2 10 2 10z" fill="none" stroke="#fff" stroke-width="1.6"/><circle cx="10" cy="10" r="2.5" fill="#fff"/><path d="M3.5 3.5l13 13" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/>',
    shield: '<path d="M10 2.5l6 2.2v4.6c0 4-2.6 6.9-6 8.2-3.4-1.3-6-4.2-6-8.2V4.7z" fill="none" stroke="#fff" stroke-width="1.6"/><path d="M7 10l2.2 2.2L13.3 8" fill="none" stroke="#fff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>',
    warn: '<path d="M10 3l8 14H2z" fill="none" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/><path d="M10 8v4" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/><circle cx="10" cy="14.5" r="1" fill="#fff"/>',
  };

  const instances = [];

  function createDemo(figure) {
    const stage = figure.querySelector('.stage');
    const cfg = { modes: (stage.dataset.modes || 'area').split(','), content: stage.dataset.content || 'billing', start: stage.dataset.start || stage.dataset.modes.split(',')[0] };
    stage.insertAdjacentHTML('beforeend', SCREEN(cfg.content));
    stage.querySelector('.stage-fallback')?.remove();
    const $ = s => stage.querySelector(s);
    const scr = $('.scr'), desk = $('.desk'), win = $('.desk .win'), ov = $('.ov');
    const dimPath = $('.dim path'), xh = $('.xh'), hole = $('.hole'), out = $('.out');
    const loupe = $('.loupe'), loupeIn = $('.loupe-in'), coords = $('.coords'), lbl = $('.lbl'), hintPill = $('.hintpill');
    const stack = $('.qa-stack'), toastEl = $('.toast'), menu = $('.dmenu'), prompt = $('.prompt');
    const pinsEl = $('.pins'), finder = $('.finder'), iconsEl = $('.icons'), windowsEl = $('.windows');
    const hint = figure.querySelector('.demo-hint');
    const modesEl = figure.querySelector('.demo-modes');
    const scroller = desk.querySelector('[data-scroll]');

    let k = 1;
    const fit = () => { k = stage.clientWidth / W; scr.style.transform = `scale(${k})`; };
    new ResizeObserver(fit).observe(stage);
    fit();

    // ---------- geometry ----------
    const pt = e => { const r = scr.getBoundingClientRect(); return [(e.clientX - r.left) / k, (e.clientY - r.top) / k]; };
    const rectOf = el => { const r = scr.getBoundingClientRect(), b = el.getBoundingClientRect(); return { x: (b.left - r.left) / k, y: (b.top - r.top) / k, w: b.width / k, h: b.height / k }; };
    const place = (el, R) => Object.assign(el.style, { left: R.x + 'px', top: R.y + 'px', width: R.w + 'px', height: R.h + 'px' });
    const inside = (a, b) => a.x >= b.x - 0.5 && a.y >= b.y - 0.5 && a.x + a.w <= b.x + b.w + 0.5 && a.y + a.h <= b.y + b.h + 0.5;
    const hits = (a, b) => a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
    const inset = (R, d) => ({ x: R.x + d, y: R.y + d, w: R.w - 2 * d, h: R.h - 2 * d });
    const union = (a, b) => { const x = Math.min(a.x, b.x), y = Math.min(a.y, b.y); return { x, y, w: Math.max(a.x + a.w, b.x + b.w) - x, h: Math.max(a.y + a.h, b.y + b.h) - y }; };
    const clip = (a, b) => { const x = Math.max(a.x, b.x), y = Math.max(a.y, b.y); return { x, y, w: Math.max(0, Math.min(a.x + a.w, b.x + b.w) - x), h: Math.max(0, Math.min(a.y + a.h, b.y + b.h) - y) }; };
    const integral = R => { const x = Math.floor(R.x), y = Math.floor(R.y); return { x, y, w: Math.ceil(R.x + R.w) - x, h: Math.ceil(R.y + R.h) - y }; };
    const BOUNDS = { x: 0, y: 0, w: W, h: H };
    const px = R => `${Math.round(R.w * SCALE)} × ${Math.round(R.h * SCALE)}`;
    const say = html => { if (hint) hint.innerHTML = html; };

    // ---------- settings: the app's defaults, except auto-padding (off by default, on here) ----------
    let autoPad = true;
    let customPadding = null;

    // ---------- auto-padding analysis (AutoPadding.analyze, on the mock's layout) ----------
    function analyze(S) {
      let surface = null, best = Infinity;
      for (const s of desk.querySelectorAll('[data-surface]')) { const r = rectOf(s); if (inside(S, r) && r.w * r.h < best) { best = r.w * r.h; surface = { el: s, r }; } }
      if (!surface) return { fail: 'Auto-pad: background isn’t solid here' };
      const items = [...desk.querySelectorAll('[data-item]')].filter(el => el.parentElement.closest('[data-surface]') === surface.el && (!scroller || !scroller.contains(el) || hits(rectOf(el), rectOf(scroller))))
        .map(el => (scroller && scroller.contains(el) ? clip(rectOf(el), rectOf(scroller)) : rectOf(el))).filter(r => r.w > 0 && r.h > 0 && hits(r, S));
      if (items.some(r => !inside(r, S))) return { fail: 'Auto-pad: background isn’t solid here' };
      if (!items.length) return { fail: 'Auto-pad: nothing to pad' };
      const c = items.reduce(union);
      const auto = Math.max(16, ((c.x - S.x) + (c.y - S.y) + (S.x + S.w - c.x - c.w) + (S.y + S.h - c.y - c.h)) / 4);
      return { content: c, padding: auto, surface: surface.r };
    }
    // Content rebuilt with margin m, kept on its own background.
    function balanced(a, m) {
      const s = a.surface, c = a.content;
      const fitM = Math.max(0, Math.min(m, c.x - s.x, c.y - s.y, s.x + s.w - c.x - c.w, s.y + s.h - c.y - c.h));
      return integral(inset(c, -fitM));
    }

    // ---------- overlay state (SelectionView) ----------
    let intent = null, windowMode = false;
    let mouse = null, dragStart = null, selection = null, hovered = null, pad = null;
    let cands = [], ci = 0, preferredKind = null, scrollAcc = 0;
    const TITLES = { area: 'Capture Area', window: 'Capture Window', detect: 'Detect & Capture', ocr: 'Capture Text (OCR)', scrolling: 'Scrolling Capture' };
    const supportsAutoPadFor = i => i === 'area' || i === 'detect';
    const autoPadActive = () => supportsAutoPadFor(intent) && !windowMode && autoPad;
    const allowsWindowPick = i => i === 'area' || i === 'window' || i === 'detect';
    const allowsFullDisplay = i => i !== 'scrolling';

    function hintText() {
      const ap = `B: auto-padding ${autoPad ? 'on' : 'off'}`;
      let parts;
      if (intent === 'window') parts = ['Click a window', 'Space: area mode', 'F: full display'];
      else if (intent === 'detect') { parts = ['Point at something', 'scroll or ↑↓: bigger / smaller', 'click: capture', 'drag: custom area', ap]; if (autoPad) parts.splice(2, 0, '⌥-scroll or −/+: margin'); }
      else if (intent === 'ocr') parts = ['Select text to copy', 'F: full display'];
      else if (intent === 'scrolling') parts = ['Select the area that scrolls'];
      else { parts = ['Drag to select', 'Space: window mode', 'F: full display', ap]; if (autoPad) parts.push('scroll or −/+ while dragging: margin'); }
      parts.push('Esc: cancel');
      return `${TITLES[intent]} · ${parts.join(' · ')}`;
    }

    function open(newIntent) {
      closeMenu();
      if (intent) finish(null);
      if (session) return;
      prompt.hidden = true;
      intent = newIntent;
      windowMode = newIntent === 'window';
      selection = dragStart = hovered = pad = null;
      cands = []; customPadding = null;
      loupeIn.replaceChildren(cloneDesk());
      ov.hidden = false;
      stage.dataset.mode = newIntent;
      syncButtons();
      const r = stage.getBoundingClientRect();
      if (r.top < 0 || r.bottom > innerHeight) stage.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'center' });
      coach();
      refresh();
    }
    function finish(result) {
      ov.hidden = true;
      const was = intent;
      intent = null;
      stage.dataset.mode = 'idle';
      syncButtons();
      if (result) route({ intent: was, ...result }); else coach();
    }

    // ---------- pointer ----------
    ov.addEventListener('pointerdown', e => {
      e.preventDefault();
      ov.setPointerCapture(e.pointerId);
      const p = pt(e);
      dragStart = p; mouse = p; selection = null; pad = null;
    });
    ov.addEventListener('pointermove', e => {
      mouse = pt(e);
      if (dragStart) {
        let w = mouse[0] - dragStart[0], h = mouse[1] - dragStart[1];
        if (e.shiftKey) { const s = Math.max(Math.abs(w), Math.abs(h)); w = s * Math.sign(w || 1); h = s * Math.sign(h || 1); }
        selection = clip({ x: Math.min(dragStart[0], dragStart[0] + w), y: Math.min(dragStart[1], dragStart[1] + h), w: Math.abs(w), h: Math.abs(h) }, BOUNDS);
        updatePad();
      } else {
        if (intent === 'detect') detect();
        refreshHover();
      }
      refresh();
    });
    ov.addEventListener('pointerleave', () => { if (!dragStart) { mouse = null; hovered = null; refresh(); } });
    ov.addEventListener('pointerup', () => {
      const sel = selection;
      dragStart = null; selection = null;
      if (sel && sel.w >= 4 && sel.h >= 4) return finish({ rect: integral(sel), analysis: pad, custom: customPadding });
      const c = cands[ci];
      if (intent === 'detect' && c) {
        if (c.window) return finish({ window: true });
        if (pad && pad.content) return finish({ rect: padTarget(), analysis: pad, custom: customPadding });
        return finish({ rect: c.rect, analysis: null });
      }
      if (windowMode && hovered) return finish({ window: true });
      pad = null;
      refresh();
    });
    ov.addEventListener('wheel', e => {
      e.preventDefault();
      const precise = e.deltaMode === 0 && Math.abs(e.deltaY) < 40;
      const up = -e.deltaY;
      if (selection) { adjustPadding(precise ? up * 0.25 : Math.sign(up) * 4); return; }
      if (intent !== 'detect') return;
      if (e.altKey) { adjustPadding(precise ? up * 0.25 : Math.sign(up) * 4); return; }
      scrollAcc += precise ? up : Math.sign(up) * 24;
      if (Math.abs(scrollAcc) >= 24) { stepDetect(scrollAcc > 0 ? 1 : -1); scrollAcc = 0; }
    }, { passive: false });

    function adjustPadding(points) {
      if (!autoPadActive()) return;
      const base = customPadding ?? pad?.padding ?? 16;
      customPadding = Math.max(0, Math.min(400, Math.round(base + points)));
      refresh();
    }
    function refreshHover() {
      hovered = null;
      if (!windowMode || !mouse) return;
      const r = rectOf(win);
      if (mouse[0] >= r.x && mouse[0] <= r.x + r.w && mouse[1] >= r.y && mouse[1] <= r.y + r.h) hovered = clip(r, BOUNDS);
    }

    // ---------- detect ----------
    function detect() {
      if (!mouse) return;
      const r = scr.getBoundingClientRect();
      const under = document.elementsFromPoint(r.left + mouse[0] * k, r.top + mouse[1] * k).find(el => desk.contains(el));
      const list = [];
      for (let el = under && under.closest('[data-d]'); el && desk.contains(el); el = el.parentElement.closest('[data-d]')) {
        if (el === desk) continue;
        let R = rectOf(el);
        if (scroller && scroller.contains(el)) R = clip(R, rectOf(scroller));
        list.push({ el, kind: el.dataset.d, rect: integral(clip(R, BOUNDS)), window: el === win });
      }
      list.push({ el: desk, kind: 'Display', rect: BOUNDS });
      const prev = cands[ci];
      cands = list;
      let i = prev ? list.findIndex(c => c.el === prev.el) : -1;
      if (i < 0 && preferredKind) i = list.findIndex(c => c.kind === preferredKind);
      if (i < 0) i = list.findIndex(c => c.rect.w * c.rect.h >= 5000 && c.rect.w >= 80);
      ci = i < 0 ? list.length - 1 : i;
      updatePad();
    }
    function stepDetect(d) {
      if (!cands.length) return;
      ci = Math.max(0, Math.min(cands.length - 1, ci + d));
      preferredKind = cands[ci].kind;
      updatePad();
      refresh();
    }
    function padTarget() {
      if (!autoPadActive()) return null;
      if (selection) return selection.w >= 8 && selection.h >= 8 ? selection : null;
      const c = cands[ci];
      if (intent !== 'detect' || dragStart || !c || c.window || c.kind === 'Display') return null;
      return integral(clip(inset(c.rect, -6), BOUNDS));
    }
    function updatePad() { const t = padTarget(); pad = t ? analyze(t) : null; }
    const effectivePadding = () => (pad && pad.content ? Math.max(0, Math.round(customPadding ?? pad.padding)) : null);

    // ---------- drawing (SelectionView.draw) ----------
    function refresh() {
      if (!intent) return;
      const detectC = intent === 'detect' && !dragStart ? cands[ci] : null;
      const detectRect = detectC ? detectC.rect : null;
      const H0 = selection || detectRect || (windowMode && !dragStart ? hovered : null);
      const m = effectivePadding();
      const output = H0 && pad && pad.content && m !== null ? inset(pad.content, -m) : null;
      const cut = H0 ? (output ? union(output, H0) : H0) : null;
      dimPath.setAttribute('d', `M0 0H${W}V${H}H0Z` + (cut ? `M${cut.x} ${cut.y}h${cut.w}v${cut.h}h${-cut.w}Z` : ''));
      hole.hidden = !H0;
      if (H0) { place(hole, H0); hole.classList.toggle('fill', !selection); }
      out.hidden = !output;
      if (output) place(out, inset(output, -0.5));
      lbl.hidden = !H0;
      if (H0) {
        let text = px(H0);
        if (output) {
          const how = detectRect ? '⌥-scroll or −/+ to adjust' : 'scroll to adjust';
          text = `${px(output)} · ${m} pt margin` + (customPadding !== null ? ' · Delete: auto' : ` (auto) · ${how}`);
          if (detectC) text = `${detectC.kind} · ${ci + 1}/${cands.length}  ·  ` + text;
        } else if (pad && pad.fail) text += ` · ${pad.fail}`;
        else if (detectC) text = `${detectC.kind} · ${px(detectC.rect)}  ·  ${ci + 1}/${cands.length}  ·  scroll ↕`;
        lbl.textContent = text;
        const anchor = output ? union(output, H0) : H0;
        let x = anchor.x, y = anchor.y + anchor.h + 6;
        if (y + 22 > H) { y = H0.y + H0.h - 28; x = H0.x + 6; }
        lbl.style.left = x + 'px'; lbl.style.top = y + 'px';
      }
      xh.hidden = !!H0 || !mouse || windowMode;
      if (!xh.hidden) { xh.style.setProperty('--x', mouse[0] + 'px'); xh.style.setProperty('--y', mouse[1] + 'px'); }
      const showLoupe = !!mouse && !touch && !detectRect && !(windowMode && !dragStart && hovered);
      loupe.hidden = coords.hidden = !showLoupe;
      if (showLoupe) {
        const size = 120, zoom = size / (15 / SCALE);
        let ox = mouse[0] + 20, oy = mouse[1] + 20;
        if (ox + size > W) ox = mouse[0] - 20 - size;
        if (oy + size + 28 > H) oy = mouse[1] - 20 - size - 28;
        place(loupe, { x: ox, y: oy, w: size, h: size });
        loupeIn.firstChild.style.transform = `translate(${size / 2 - mouse[0] * zoom}px, ${size / 2 - mouse[1] * zoom}px) scale(${zoom})`;
        coords.textContent = `${Math.round(mouse[0])}, ${Math.round(mouse[1])}`;
        coords.style.left = ox + 'px'; coords.style.top = oy + size + 6 + 'px';
      }
      hintPill.hidden = !!selection || (!mouse && !touch);
      hintPill.textContent = hintText();
    }

    // ---------- keys while the overlay is up ----------
    function overlayKey(e) {
      const key = e.key;
      if (key === 'Escape') { finish(null); return true; }
      if (key === 'ArrowUp' || key === 'ArrowDown') {
        const step = (key === 'ArrowUp' ? 1 : -1) * (e.shiftKey ? 16 : 4);
        if (selection) adjustPadding(step);
        else if (intent === 'detect' && e.altKey) adjustPadding(step);
        else if (intent === 'detect') stepDetect(key === 'ArrowUp' ? 1 : -1);
        return true;
      }
      if (e.code === 'Space') {
        if (intent === 'area' || intent === 'window') { intent = intent === 'area' ? 'window' : 'area'; windowMode = intent === 'window'; stage.dataset.mode = intent; refreshHover(); updatePad(); refresh(); }
        else if (allowsWindowPick(intent)) { windowMode = !windowMode; refreshHover(); updatePad(); refresh(); }
        return true;
      }
      if (e.code === 'KeyF') { if (allowsFullDisplay(intent)) finish({ full: true }); return true; }
      if (e.code === 'KeyB') { autoPad = !autoPad; syncMenu(); updatePad(); refresh(); return true; }
      if (supportsAutoPadFor(intent) && autoPad && !e.metaKey && !e.ctrlKey) {
        const big = e.shiftKey || e.altKey;
        if (key === '-' || key === '_') { adjustPadding(big ? -16 : -4); return true; }
        if (key === '=' || key === '+') { adjustPadding(big ? 16 : 4); return true; }
        if (key === 'Backspace' || key === 'Delete') { customPadding = null; refresh(); return true; }
      }
      return false;
    }

    // ---------- after the overlay (CaptureCoordinator) ----------
    let lastArea = null;
    function route(r) {
      if (r.intent === 'ocr') return recognizeText(r.full ? BOUNDS : r.rect);
      if (r.intent === 'scrolling') return startScroll(r.rect);
      if (r.window || (windowMode && r.window)) return deliver(windowItem());
      if (r.full) return deliver(areaItem(BOUNDS));
      lastArea = r.rect;
      let rect = r.rect;
      const a = r.analysis && r.analysis.content ? r.analysis : (autoPad && supportsAutoPadFor(r.intent) ? analyze(r.rect) : null);
      if (autoPad && supportsAutoPadFor(r.intent) && a && a.content) rect = balanced(a, Math.round(r.custom ?? a.padding));
      deliver(areaItem(rect));
    }
    function recognizeText(S) {
      const leaves = [...desk.querySelectorAll('[data-item]')].filter(el => !el.querySelector('[data-item]') && el.innerText.trim());
      const lines = leaves.filter(el => { let r = rectOf(el); if (scroller && scroller.contains(el)) { r = clip(r, rectOf(scroller)); if (!r.h) return false; } const cx = r.x + r.w / 2, cy = r.y + r.h / 2; return cx > S.x && cx < S.x + S.w && cy > S.y && cy < S.y + S.h; })
        .map(el => el.innerText.replace(/\s*\n\s*/g, ' ').trim());
      if (!lines.length) { toast('No text found', 'text'); coach(); return; }
      navigator.clipboard?.writeText(lines.join('\n')).catch(() => {});
      toast(`Copied ${lines.length} line${lines.length === 1 ? '' : 's'} of text`, 'text');
      coach('copiedText');
    }

    // ---------- scrolling capture (ScrollingCaptureSession) ----------
    const sc = $('.sc'), scBorder = $('.sc-border'), scPrev = $('.sc-preview'), scStrip = $('.sc-strip'), scCtl = $('.sc-ctl'), scMsg = $('.sc-msg'), scAuto = $('.sc-auto input');
    let session = null;
    function startScroll(R) {
      const S = scroller ? rectOf(scroller) : null;
      const vis = S ? clip(R, S) : null;
      const t = scroller ? scroller.scrollTop : 0;
      session = { R, S, vis: vis && vis.h > 0 ? vis : null, minT: t, maxT: t, lastT: t, lost: false, lastGrowth: Date.now(), timer: 0 };
      place(scBorder, inset(R, -2));
      // Preview strip: 132 pt wide, beside the region, top-aligned.
      const pw = 132, ph = Math.min(R.h, H - MENUBAR - 40, 520);
      let x = R.x + R.w + 14;
      if (x + pw > W) x = R.x - 14 - pw;
      scPrev.hidden = x < 0;
      place(scPrev, { x, y: Math.max(MENUBAR + 10, Math.min(R.y, H - ph - 10)), w: pw, h: ph });
      sc.hidden = false;
      scAuto.checked = false;
      scCtl.style.visibility = 'hidden';
      requestAnimationFrame(() => {
        const cw = scCtl.offsetWidth, ch = scCtl.offsetHeight;
        let cy = R.y + R.h + 10;
        if (cy + ch > H) cy = R.y - ch - 10;
        if (cy < MENUBAR) cy = Math.min(R.y + R.h, H) - ch - 10;
        Object.assign(scCtl.style, { left: Math.min(Math.max(R.x + R.w / 2 - cw / 2, 8), W - cw - 8) + 'px', top: cy + 'px', visibility: '' });
      });
      updateScroll();
      coach('scrolling');
    }
    function onScroll() {
      if (!session || !session.vis) return;
      const s = session, t = scroller.scrollTop, step = Math.abs(t - s.lastT), visH = s.vis.h;
      if (s.lost) {
        if (t >= s.minT - visH * 0.8 && t <= s.maxT + visH * 0.8) { s.lost = false; s.lastT = Math.min(Math.max(t, s.minT), s.maxT); }
      } else if (step > visH * 0.9) {
        s.lost = true;     // consecutive frames no longer overlap
      } else {
        if (t < s.minT) { s.minT = t; s.lastGrowth = Date.now(); }
        if (t > s.maxT) { s.maxT = t; s.lastGrowth = Date.now(); }
        s.lastT = t;
      }
      updateScroll();
    }
    scroller?.addEventListener('scroll', onScroll);
    scroller?.addEventListener('wheel', e => { if (session && session.lost) return; if (scroller.scrollHeight > scroller.clientHeight) e.stopPropagation(); }, { passive: true });
    function scrollHeightPts() { const s = session; return Math.round(s.R.h + (s.maxT - s.minT)); }
    function updateScroll() {
      const s = session;
      scMsg.innerHTML = s.lost
        ? '<svg viewBox="0 0 20 20" class="warn"><path d="M10 2.5l8.3 14.5H1.7z" fill="#ff9f0a"/><path d="M10 7.5v4.5" stroke="#000" stroke-width="1.8" stroke-linecap="round"/><circle cx="10" cy="14.3" r="1" fill="#000"/></svg><b class="too">Too fast. Scroll back up a little</b>'
        : `<svg viewBox="0 0 20 20"><path d="M5 2.5h6.5L15 6v11.5H5z" fill="none" stroke="#0a84ff" stroke-width="1.5" stroke-linejoin="round"/><path d="M10 8v6m-2.5-2.5L10 14l2.5-2.5" fill="none" stroke="#0a84ff" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/></svg><span>Scroll up or down · ${scrollHeightPts()} pt</span>`;
      const shot = makeScrollShot(s);
      const pw = 132 - 12, f = pw / s.R.w;
      shot.style.transform = `scale(${f})`;
      const holder = document.createElement('div');
      holder.className = 'sc-img';
      Object.assign(holder.style, { width: pw + 'px', height: s.size.h * f + 'px' });
      holder.append(shot);
      scStrip.replaceChildren(holder);
    }
    function makeScrollShot(s) {
      const R = s.R, vis = s.vis;
      const topH = vis ? vis.y - R.y : R.h, midH = vis ? vis.h + (s.maxT - s.minT) : 0, botH = vis ? R.y + R.h - vis.y - vis.h : 0;
      s.size = { w: R.w, h: topH + midH + botH };
      const box = document.createElement('div');
      box.className = 'shot';
      Object.assign(box.style, { width: R.w + 'px', height: s.size.h + 'px' });
      const slice = (y, h, build) => { if (h <= 0) return; const d = document.createElement('div'); d.className = 'slice'; Object.assign(d.style, { top: y + 'px', width: R.w + 'px', height: h + 'px' }); d.append(build()); box.append(d); };
      slice(0, topH, () => { const c = cloneDesk(); Object.assign(c.style, { left: -R.x + 'px', top: -R.y + 'px' }); return c; });
      if (vis) {
        slice(topH, midH, () => {
          const wrap = document.createElement('div');
          wrap.className = 'lscroll-clone';
          Object.assign(wrap.style, { left: -(R.x - s.S.x) + 'px', top: -(vis.y - s.S.y + s.minT) + 'px', width: s.S.w + 'px' });
          wrap.append(scroller.firstElementChild.cloneNode(true));
          return wrap;
        });
        slice(topH + midH, botH, () => { const c = cloneDesk(); Object.assign(c.style, { left: -R.x + 'px', top: -(vis.y + vis.h) + 'px' }); return c; });
      }
      return box;
    }
    function toggleAuto(on) {
      const s = session;
      clearInterval(s.timer);
      if (!on) return;
      s.lastGrowth = Date.now();
      const started = Date.now();
      s.timer = setInterval(() => {
        if (Date.now() - s.lastGrowth > 1500 && Date.now() - started > 1500) return endScroll(true);
        if (s.lost || !scroller) return;
        scroller.scrollTop += Math.max(20, s.R.h * 0.22);
      }, 100);
    }
    scAuto.addEventListener('change', () => toggleAuto(scAuto.checked));
    function endScroll(keep) {
      const s = session;
      if (!s) return;
      clearInterval(s.timer);
      session = null;
      sc.hidden = true;
      if (keep) {
        const snap = { ...s };
        makeScrollShot(snap);
        deliver({ kind: 'scroll', size: snap.size, rect: s.R, make: () => makeScrollShot({ ...snap }) });
      } else coach();
    }
    sc.addEventListener('click', e => { const b = e.target.closest('[data-sc]'); if (b) endScroll(b.dataset.sc === 'done'); });

    // ---------- items: what a capture holds (a recipe for its image) ----------
    function cloneDesk() {
      const c = desk.cloneNode(true);
      c.classList.add('clone');
      c.inert = true;
      // Clones don't keep scroll positions: shift the scrolled content instead.
      const orig = desk.querySelectorAll('[data-scroll]'), copy = c.querySelectorAll('[data-scroll]');
      orig.forEach((o, i) => { copy[i].style.overflow = 'hidden'; copy[i].firstElementChild.style.transform = `translateY(${-o.scrollTop}px)`; });
      return c;
    }
    function areaItem(rect) {
      return { kind: 'area', rect, size: { w: rect.w, h: rect.h }, make() { const box = shotBox(this.size), c = cloneDesk(); Object.assign(c.style, { left: -this.rect.x + 'px', top: -this.rect.y + 'px' }); box.append(c); return box; } };
    }
    function windowItem() {
      const wr = rectOf(win);
      return { kind: 'window', rect: wr, size: { w: wr.w + 2 * SHADOW, h: wr.h + 2 * SHADOW }, make() {
        const box = shotBox(this.size), w = win.cloneNode(true);
        w.classList.add('clone', 'win-shot'); w.inert = true;
        const o = win.querySelector('[data-scroll]'), cpy = w.querySelector('[data-scroll]');
        if (o) { cpy.style.overflow = 'hidden'; cpy.firstElementChild.style.transform = `translateY(${-o.scrollTop}px)`; }
        Object.assign(w.style, { left: SHADOW + 'px', top: SHADOW + 'px' });
        box.append(w);
        return box;
      } };
    }
    function shotBox(size) { const b = document.createElement('div'); b.className = 'shot'; Object.assign(b.style, { width: size.w + 'px', height: size.h + 'px' }); return b; }
    // What a finished capture looks like: the item, or the editor's saved version of it.
    const render = item => (item.rendered ? item.rendered() : item.make());
    function fileName(item) {
      const d = new Date(), date = `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}`, time = `${p2(d.getHours())}.${p2(d.getMinutes())}.${p2(d.getSeconds())}`;
      const R = item.rect, wr = rectOf(win), cx = R.x + R.w / 2, cy = R.y + R.h / 2;
      const overWindow = item.kind !== 'area' || R.w >= W || (cx > wr.x && cx < wr.x + wr.w && cy > wr.y && cy < wr.y + wr.h);
      return (overWindow ? `Acme Cloud – ${win.dataset.title} ${date} at ${time}` : `Screenshot ${date} at ${time}`) + '.png';
    }

    // ---------- shutter sound ----------
    let actx = null;
    function shutter() {
      try {
        actx = actx || new (window.AudioContext || window.webkitAudioContext)();
        const t = actx.currentTime, len = 0.09;
        for (const [at, gain] of [[0, 0.22], [0.075, 0.16]]) {
          const buf = actx.createBuffer(1, Math.round(actx.sampleRate * len), actx.sampleRate), d = buf.getChannelData(0);
          for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / d.length, 4);
          const src = actx.createBufferSource(), f = actx.createBiquadFilter(), g = actx.createGain();
          src.buffer = buf; f.type = 'bandpass'; f.frequency.value = 2600; f.Q.value = 0.8; g.gain.value = gain;
          src.connect(f).connect(g).connect(actx.destination);
          src.start(t + at);
        }
      } catch { /* no audio */ }
    }

    // OutputPipeline.handle with the defaults: save to the Desktop, show the Quick Access card.
    const saved = [];
    function deliver(item, { silent = false } = {}) {
      if (!silent) shutter();
      item.name = fileName(item);
      item.when = new Date();
      item.bytes = Math.round(item.size.w * item.size.h * SCALE * SCALE * 0.18);
      saved.unshift(item);
      addDesktopIcon(item);
      if (!silent) { showCard(item); coach('captured'); }
      return item;
    }

    // ---------- Quick Access ----------
    const cards = [], recentlyClosed = [];
    const QI = {
      x: '<svg viewBox="0 0 10 10"><path d="M2.6 2.6l4.8 4.8m0-4.8L2.6 7.4" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"/></svg>',
      pencil: '<svg viewBox="0 0 10 10"><path d="M6.6 1.5l1.9 1.9-5.1 5.1H1.5V6.6z" fill="currentColor"/></svg>',
      pin: '<svg viewBox="0 0 10 10"><path d="M3.5 1.2h3l-.4 2.4 1.7 1.7H2.2l1.7-1.7z" fill="currentColor" stroke="currentColor" stroke-width="1" stroke-linejoin="round"/><path d="M5 5.4v3.5" stroke="currentColor" stroke-width="1.3" stroke-linecap="round"/></svg>',
    };
    function showCard(item) {
      const i = recentlyClosed.indexOf(item); if (i >= 0) recentlyClosed.splice(i, 1);
      const s = item.size, kf = Math.min(300 / Math.max(s.w, 1), 200 / Math.max(s.h, 1));
      const cw = Math.max(170, Math.round(s.w * kf)), ch = Math.max(110, Math.round(s.h * kf));
      const el = document.createElement('div');
      el.className = 'qa';
      Object.assign(el.style, { width: cw + 'px', height: ch + 'px' });
      el.innerHTML = `<div class="qa-img"></div><div class="qa-hover"><div class="qa-pills"><button type="button" data-qa="copy">Copy</button><button type="button" data-qa="save">Show in Finder</button></div>
        <button type="button" class="qa-c tl" data-qa="close" aria-label="Close">${QI.x}</button>
        <button type="button" class="qa-c tr" data-qa="edit" aria-label="Annotate">${QI.pencil}</button>
        <button type="button" class="qa-c bl" data-qa="pin" aria-label="Pin">${QI.pin}</button></div>`;
      const shot = render(item), fill = Math.max(cw / s.w, ch / s.h);
      Object.assign(shot.style, { transform: `scale(${fill})`, left: (cw - s.w * fill) / 2 + 'px', top: (ch - s.h * fill) / 2 + 'px' });
      el.firstChild.append(shot);
      const card = { el, item, w: cw, h: ch, timer: 0 };
      el.addEventListener('pointerenter', () => clearTimeout(card.timer));
      el.addEventListener('pointerleave', () => schedule(card));
      el.addEventListener('dblclick', e => { if (!e.target.closest('[data-qa]')) act(card, 'edit'); });
      el.addEventListener('click', e => { const b = e.target.closest('[data-qa]'); if (b) act(card, b.dataset.qa); });
      cards.unshift(card);
      while (cards.length > 6) dismiss(cards[cards.length - 1], false);
      stack.append(el);
      el.style.transition = 'none';
      el.style.transform = `translateX(${-cw - 20}px)`;
      layout();
      void el.offsetWidth;
      el.style.transition = '';
      el.style.transform = '';
      schedule(card);
      syncMenu();
    }
    function layout() { let y = H - 20; for (const c of cards) { y -= c.h; c.el.style.top = y + 'px'; y -= 12; } }
    function schedule(card) { clearTimeout(card.timer); card.timer = setTimeout(() => dismiss(card), 8000); }
    function dismiss(card, animated = true) {
      const i = cards.indexOf(card);
      if (i < 0) return;
      clearTimeout(card.timer);
      cards.splice(i, 1);
      recentlyClosed.push(card.item);
      if (recentlyClosed.length > 10) recentlyClosed.shift();
      if (animated) { card.el.classList.add('leaving'); card.el.style.transform = `translateX(${-card.w - 30}px)`; setTimeout(() => card.el.remove(), 220); }
      else card.el.remove();
      layout();
      syncMenu();
    }
    function act(card, what) {
      if (what === 'close') dismiss(card);
      if (what === 'copy') { toast('Copied to clipboard'); dismiss(card); }
      if (what === 'save') { showFinder(card.item); dismiss(card); }
      if (what === 'edit') { openEditor(card.item); dismiss(card); }
      if (what === 'pin') { pin(card.item); dismiss(card); }
      if (what === 'copy' || what === 'save' || what === 'pin') coach(what);
    }

    // ---------- Pin ----------
    function pin(item) {
      const s = item.size, vh = H - MENUBAR;
      const kf = Math.min(1, (W * 0.7) / s.w, (vh * 0.7) / s.h);
      let w = s.w * kf, h = s.h * kf, x = (W - w) / 2, y = MENUBAR + (vh - h) / 2;
      const el = document.createElement('div');
      el.className = 'pin';
      const shot = render(item);
      el.append(shot);
      pinsEl.append(el);
      const draw = () => { place(el, { x, y, w, h }); shot.style.transform = `scale(${w / s.w})`; };
      draw();
      let grab = null;
      el.addEventListener('pointerdown', e => { e.preventDefault(); el.setPointerCapture(e.pointerId); const [a, b] = pt(e); grab = [a - x, b - y]; pinsEl.append(el); });
      el.addEventListener('pointermove', e => { if (!grab) return; const [a, b] = pt(e); x = a - grab[0]; y = b - grab[1]; draw(); });
      el.addEventListener('pointerup', () => { grab = null; });
      el.addEventListener('dblclick', () => el.remove());
      el.addEventListener('wheel', e => { e.preventDefault(); const f = 1 - e.deltaY * 0.0015, nw = Math.max(60, w * f), nh = nw * h / w; x += (w - nw) / 2; y += (h - nh) / 2; w = nw; h = nh; draw(); }, { passive: false });
    }

    // ---------- Desktop and Finder ----------
    function addDesktopIcon(item) {
      const el = item.icon || document.createElement('div');
      el.className = 'dicon';
      const th = document.createElement('div');
      th.className = 'dicon-img';
      const s = item.size, f = Math.min(48 / s.w, 40 / s.h);
      const shot = render(item);
      shot.style.transform = `scale(${f})`;
      Object.assign(th.style, { width: s.w * f + 'px', height: s.h * f + 'px' });
      th.append(shot);
      const name = document.createElement('span');
      name.textContent = item.name;
      el.replaceChildren(th, name);
      if (!item.icon) { iconsEl.prepend(el); item.icon = el; }
      while (iconsEl.children.length > 7) iconsEl.lastChild.remove();
    }
    function showFinder(sel) {
      const list = finder.querySelector('.f-list');
      list.querySelectorAll('.f-row:not(.f-head)').forEach(r => r.remove());
      for (const it of saved.slice(0, 9)) {
        const row = document.createElement('div');
        row.className = 'f-row' + (it === sel ? ' on' : '');
        row.innerHTML = `<span><i></i></span><span>Today at ${p2(it.when.getHours())}.${p2(it.when.getMinutes())}</span><span>${Math.max(1, Math.round(it.bytes / 1000))} KB</span>`;
        row.firstChild.append(it.name);
        list.append(row);
      }
      finder.hidden = false;
    }
    finder.querySelector('[data-close]').addEventListener('click', () => { finder.hidden = true; });

    // ---------- Toast ----------
    let toastTimer = 0;
    function toast(msg, icon = 'check', duration = 1.6) {
      toastEl.querySelector('svg').innerHTML = ICONS[icon] || ICONS.check;
      toastEl.querySelector('span').textContent = msg;
      toastEl.classList.add('in');
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => toastEl.classList.remove('in'), duration * 1000);
    }

    // ---------- the status menu ----------
    const icon = $('.mb-icon');
    function closeMenu() { menu.hidden = true; icon.classList.remove('open'); }
    function syncMenu() {
      menu.querySelector('[data-act="autopad"]').classList.toggle('on', autoPad);
      menu.querySelector('[data-act="restore"]').disabled = !recentlyClosed.length;
      menu.querySelector('[data-act="closeall"]').disabled = !cards.length;
    }
    icon.addEventListener('click', e => { e.stopPropagation(); const show = menu.hidden; closeMenu(); if (show) { syncMenu(); menu.hidden = false; icon.classList.add('open'); prompt.hidden = true; } });
    menu.addEventListener('click', e => { const b = e.target.closest('[data-act]'); if (!b || b.disabled) return; closeMenu(); run(b.dataset.act); });
    scr.addEventListener('pointerdown', e => { if (!menu.hidden && !menu.contains(e.target) && !icon.contains(e.target)) closeMenu(); });

    function run(a) {
      if (['area', 'window', 'detect', 'ocr', 'scrolling'].includes(a)) return open(a);
      if (intent) finish(null);
      if (a === 'fullscreen') return deliver(areaItem(BOUNDS));
      if (a === 'previous') return lastArea ? deliver(areaItem(lastArea)) : open('area');
      if (a === 'restore') { const it = recentlyClosed.pop(); return it ? showCard(it) : toast('Nothing to restore'); }
      if (a === 'closeall') return [...cards].forEach(c => dismiss(c));
      if (a === 'autopad') { autoPad = !autoPad; syncMenu(); return toast(autoPad ? 'Auto-padding on' : 'Auto-padding off', 'pad', 1.2); }
      if (a === 'editor') return openEditor(editorSample());
      toast('Download OpenShot-Y to try this one');
    }

    // ---------- editor (demo-editor.js) ----------
    let editor = null;
    function openEditor(item) {
      if (!window.OpenShotEditor) return toast('Opens the editor in the app', 'check');
      editor?.close();
      editor = window.OpenShotEditor.open(api, item);
      prompt.hidden = true;
      coach('editor');
    }
    // The editor section starts with this shot: both top cards, with the private details in view.
    function editorSample() {
      const cardsEls = desk.querySelectorAll('.card');
      const r = union(rectOf(cardsEls[0]), rectOf(cardsEls[1]));
      const it = areaItem(integral(inset(r, -24)));
      deliver(it, { silent: true });
      return it;
    }

    // ---------- coaching line under the screen (page, not app) ----------
    const KEYOF = { area: '1', window: '2', fullscreen: '3', scrolling: '4', ocr: '6', detect: '9' };
    const LABEL = { area: 'Area', window: 'Window', scrolling: 'Scrolling', ocr: 'Text', detect: 'Detect', editor: 'Open editor' };
    function startMessage() {
      const s = cfg.start;
      if (s === 'detect') return touch ? 'Tap <b>Detect</b>, then tap something on the screen.' : 'Press <kbd>9</kbd> (or click <b>Detect</b>), then point at something. Scroll to step up from a line to the whole card.';
      if (s === 'scrolling') return touch ? 'Tap <b>Scrolling</b>, select the activity list, then scroll it.' : 'Press <kbd>4</kbd> (or click <b>Scrolling</b>), select the activity list, then scroll it. In the app it’s <kbd>⌥⇧4</kbd>.';
      if (s === 'editor') return 'The editor, with a fresh capture. Try <b>Redact</b> (the eye in the toolbar), then <b>Background</b>, or draw with the tools.';
      return touch ? 'Tap <b>Area</b>, then drag loosely around one of the cards.' : 'Press <kbd>1</kbd> (or click <b>Area</b>), then drag loosely around one of the cards. In the app it’s <kbd>⌥⇧1</kbd>, from anywhere.';
    }
    function coach(step) {
      if (intent === 'area') return say(touch ? 'Drag loosely around a card. The blue frame is the screenshot you’ll get: the same margin on every side.' : 'Drag loosely around a card. The blue frame is the screenshot you’ll get: the same margin on every side. Scroll while dragging to change it.');
      if (intent === 'window') return say('Click the window. It’s captured on its own, with its shadow.');
      if (intent === 'detect') return say(touch ? 'Tap something to capture it.' : 'Point at something and scroll to step from a line up to the card, the panel, the window. Click to capture.');
      if (intent === 'ocr') return say('Drag over some text, the invoice table for example. It goes to your clipboard.');
      if (intent === 'scrolling') return say('Select the part that scrolls: drag around the activity list, below its column titles or including them.');
      if (step === 'scrolling') return say(session && session.vis ? 'Now scroll the list, down or up. The strip on the side shows the page growing. Turn on <b>Auto</b> to let it scroll by itself, then <b>Done</b>.' : 'This area doesn’t scroll. Click <b>Cancel</b> and select the activity list.');
      if (step === 'captured') return say(touch ? 'Saved to the Desktop. Tap the card for <b>Copy</b>, <b>Show in Finder</b>, <b>Pin</b> or the pencil to annotate.' : 'Saved to the Desktop and named after the app and window. Hover the card in the corner: <b>Copy</b>, <b>Show in Finder</b>, the pencil to annotate, or the pin.');
      if (step === 'pin') return say('Pinned: it floats above everything. Drag it, scroll to resize, double-click to close.');
      if (step === 'editor') return say('Try <b>Redact</b> (the eye) to cover the email, phone number and key, then <b>Background</b>. Tools: arrow, box, text, numbered steps, blur and more. <b>Save</b> when done.');
      if (step === 'copiedText') return say('That text is on your clipboard now. Paste it anywhere.');
      if (step === 'save' || step === 'copy') return say('Try another mode below, or the pencil on a card to annotate.');
      say(startMessage());
    }
    function syncButtons() { modesEl?.querySelectorAll('[data-demo]').forEach(b => b.setAttribute('aria-pressed', b.dataset.demo === intent)); }
    if (modesEl) {
      modesEl.innerHTML = cfg.modes.map(m => `<button type="button" data-demo="${m}" aria-pressed="false">${KEYOF[m] ? `<kbd>${KEYOF[m]}</kbd>` : ''}${LABEL[m]}</button>`).join('');
      modesEl.addEventListener('click', e => { const b = e.target.closest('[data-demo]'); if (!b) return; if (b.dataset.demo === 'editor') return run('editor'); intent === b.dataset.demo ? finish(null) : open(b.dataset.demo); });
    }
    // Idle prompt on the screen.
    const startKey = KEYOF[cfg.start];
    if (startKey && !touch) {
      prompt.querySelector('.prompt-keys').innerHTML = `<kbd>${startKey}</kbd>`;
      prompt.querySelector('.prompt-text').textContent = { area: 'Try it: press 1, then drag around a card', detect: 'Try it: press 9, then point at something', scrolling: 'Try it: press 4, then select the list' }[cfg.start];
      prompt.hidden = false;
    } else if (startKey) {
      prompt.querySelector('.prompt-keys').innerHTML = `Tap <b>${LABEL[cfg.start]}</b> below`;
      prompt.querySelector('.prompt-text').textContent = '';
      prompt.hidden = false;
    }
    if (touch) stage.classList.add('touch');
    syncMenu();
    coach();

    // ---------- keyboard (routed here when this screen is the one on screen) ----------
    function key(e, plainAllowed) {
      if (editor && editor.isOpen() && editor.key(e)) return true;
      if (intent) return overlayKey(e);
      if (session && e.key === 'Escape') { endScroll(false); return true; }
      const a = { Digit1: 'area', Digit2: 'window', Digit3: 'fullscreen', Digit4: 'scrolling', Digit6: 'ocr', Digit7: 'previous', Digit9: 'detect' }[e.code];
      if (a && !e.metaKey && !e.ctrlKey && !e.repeat) {
        const combo = e.altKey && e.shiftKey, plain = !e.altKey && !e.shiftKey;
        if (combo || (plain && plainAllowed)) { run(a); return true; }
      }
      if (e.key === 'Escape') {
        if (!menu.hidden) { closeMenu(); return true; }
        if (!finder.hidden) { finder.hidden = true; return true; }
        if (pinsEl.lastChild) { pinsEl.lastChild.remove(); return true; }
      }
      return false;
    }
    const visible = () => { const r = stage.getBoundingClientRect(); return Math.max(0, Math.min(r.bottom, innerHeight) - Math.max(r.top, 0)) / r.height; };

    // What demo-editor.js gets to work with.
    const api = { scr, windowsEl, W, H, MENUBAR, toast, pin, rectOf, analyze, balanced, areaItem, render, addDesktopIcon, coach, say, touch, onClose() { editor = null; coach(); } };
    if (cfg.start === 'editor') {
      const io = new IntersectionObserver(es => { if (es.some(e => e.isIntersecting)) { io.disconnect(); requestAnimationFrame(() => openEditor(editorSample())); } }, { rootMargin: '200px' });
      io.observe(stage);
    }
    return { stage, key, visible, isHero: figure.classList.contains('hero-clip') };
  }

  // ---------- set up every demo on the page and route keys to the one in view ----------
  for (const fig of document.querySelectorAll('[data-demo-figure]')) instances.push(createDemo(fig));
  addEventListener('keydown', e => {
    if (e.target.closest && e.target.closest('input:not([type=checkbox]):not([type=range]), textarea, select, [contenteditable]')) return;
    const ranked = instances.map(d => ({ d, v: d.visible() })).sort((a, b) => b.v - a.v);
    const top = ranked[0];
    if (!top) return;
    // Plain keys only for a screen that is mostly in view; ⌥⇧ shortcuts also reach the hero from anywhere.
    let target = top.v > 0.5 ? top.d : null;
    const combo = e.altKey && e.shiftKey && /^Digit\d$/.test(e.code);
    if (!target && combo) target = instances.find(d => d.isHero) || top.d;
    if (target && target.key(e, top.v > 0.5)) e.preventDefault();
  });
})();
