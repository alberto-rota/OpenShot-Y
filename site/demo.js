// Interactive OpenShot Y mocks: the hero and each feature section get their own mock Mac screen.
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
  // Pin demo: the expense app that opens on top of Billing, so the invoices are out of sight.
  const EXPENSE = `
    <div class="win xp" hidden>
      <div class="win-bar"><i></i><i></i><i></i><span>Expenses — New report</span></div>
      <div class="xp-body">
        <h4>New expense</h4>
        <p class="muted">Get reimbursed for the Acme Cloud subscription.</p>
        <div class="xp-f"><span>Vendor</span><div class="xp-in done">Acme Cloud</div></div>
        <div class="xp-f"><span>Invoice number</span><button type="button" class="xp-in" data-val="INV-1042"></button></div>
        <div class="xp-f"><span>Invoice date</span><button type="button" class="xp-in" data-val="Nov 1, 2026"></button></div>
        <div class="xp-f"><span>Amount</span><button type="button" class="xp-in" data-val="$1,280.00"></button></div>
        <div class="xp-actions"><span class="xp-note">Copy the details from the invoice.</span><button type="button" class="xp-submit" disabled>Submit report</button></div>
      </div>
    </div>`;
  const SCREEN = content => `
    <div class="scr">
      <div class="desk" data-d="Screen">
        <div class="mb">
          <b class="mb-apple"></b><b>Acme Cloud</b><span>File</span><span>Edit</span><span>View</span><span>Window</span>
          <span class="mb-tray"><button type="button" class="mb-icon" aria-label="OpenShot Y menu"><svg><use href="#i-status"/></svg></button><svg><use href="#i-batt"/></svg><span>9:41</span></span>
        </div>
        ${content === 'activity' ? ACTIVITY : BILLING}
        ${content === 'expense' ? EXPENSE : ''}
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
        <div class="modebar" hidden></div>
      </div>
      <div class="countdown" hidden><b></b><button type="button">Cancel</button></div>
      <div class="prompt" hidden><span class="prompt-keys"></span><span class="prompt-text"></span></div>
      <div class="dmenu" hidden>
        <button type="button" data-act="allinone"><span>All-in-One…</span><span>⌥⇧0</span></button>
        <hr>
        <button type="button" data-act="area"><span>Capture Area</span><span>⌥⇧1</span></button>
        <button type="button" data-act="window"><span>Capture Window</span><span>⌥⇧2</span></button>
        <button type="button" data-act="fullscreen"><span>Capture Fullscreen</span><span>⌥⇧3</span></button>
        <button type="button" data-act="previous"><span>Capture Previous Area</span><span>⌥⇧7</span></button>
        <button type="button" data-act="scrolling"><span>Scrolling Capture</span><span>⌥⇧4</span></button>
        <button type="button" data-act="ocr"><span>Capture Text (OCR)</span><span>⌥⇧6</span></button>
        <button type="button" data-act="timer"><span>Self-Timer Capture</span><span>⌥⇧8</span></button>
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
      <div class="guide" aria-live="polite">
        <div class="g-ring" hidden></div>
        <div class="g-ghost" hidden><i class="g-box"></i><svg class="g-cur" viewBox="0 0 24 24"><path d="M5 3l13 8.5-5.6 1.2 3.3 6.3-2.4 1.2-3.3-6.3L5 18z" fill="#fff" stroke="#000" stroke-width="1.3" stroke-linejoin="round"/></svg></div>
        <div class="g-wheel" hidden><svg viewBox="0 0 40 56"><rect x="3" y="3" width="34" height="50" rx="17" fill="rgba(0,0,0,.55)" stroke="#fff" stroke-width="3"/><rect class="g-wheel-dot" x="17" y="12" width="6" height="12" rx="3" fill="#fff"/></svg></div>
        <div class="g-clip" hidden><p class="g-clip-h"><b>Copied to your clipboard</b><button type="button" aria-label="Close">×</button></p><pre></pre><p class="g-clip-f"></p></div>
        <div class="g-bub" hidden><span class="g-step"></span><p></p><button type="button" class="g-x" aria-label="Hide tips" title="Hide tips">×</button><i class="g-arrow"></i></div>
      </div>
    </div>`;

  const ICONS = {
    check: '<circle cx="10" cy="10" r="9" fill="#fff"/><path d="M5.8 10.3l2.7 2.7 5.7-6" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
    text: '<path d="M3 7V4.5A1.5 1.5 0 0 1 4.5 3H7M13 3h2.5A1.5 1.5 0 0 1 17 4.5V7M17 13v2.5a1.5 1.5 0 0 1-1.5 1.5H13M7 17H4.5A1.5 1.5 0 0 1 3 15.5V13M7 8h6M10 8v5" fill="none" stroke="#fff" stroke-width="1.6" stroke-linecap="round"/>',
    pad: '<rect x="2.5" y="3.5" width="15" height="13" rx="2" fill="none" stroke="#fff" stroke-width="1.6"/><rect x="6.5" y="7.5" width="7" height="5" rx="1" fill="#fff"/>',
    eye: '<path d="M2 10s3-5.5 8-5.5S18 10 18 10s-3 5.5-8 5.5S2 10 2 10z" fill="none" stroke="#fff" stroke-width="1.6"/><circle cx="10" cy="10" r="2.5" fill="#fff"/><path d="M3.5 3.5l13 13" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/>',
    shield: '<path d="M10 2.5l6 2.2v4.6c0 4-2.6 6.9-6 8.2-3.4-1.3-6-4.2-6-8.2V4.7z" fill="none" stroke="#fff" stroke-width="1.6"/><path d="M7 10l2.2 2.2L13.3 8" fill="none" stroke="#fff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>',
    warn: '<path d="M10 3l8 14H2z" fill="none" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/><path d="M10 8v4" stroke="#fff" stroke-width="1.8" stroke-linecap="round"/><circle cx="10" cy="14.5" r="1" fill="#fff"/>',
  };

  const MODES = [
    ['area', 'Area', '<rect x="3" y="4" width="14" height="12" rx="1.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-dasharray="2.6 2"/>'],
    ['detect', 'Detect', '<path d="M3 7V4.5A1.5 1.5 0 0 1 4.5 3H7M13 3h2.5A1.5 1.5 0 0 1 17 4.5V7M17 13v2.5a1.5 1.5 0 0 1-1.5 1.5H13M7 17H4.5A1.5 1.5 0 0 1 3 15.5V13" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>'],
    ['window', 'Window', '<rect x="2.5" y="4" width="15" height="12" rx="2" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M2.5 7.5h15" stroke="currentColor" stroke-width="1.4"/><circle cx="5" cy="5.8" r=".7" fill="currentColor"/><circle cx="7" cy="5.8" r=".7" fill="currentColor"/>'],
    ['fullscreen', 'Screen', '<rect x="2.5" y="3.5" width="15" height="13" rx="2" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M2.5 6.5h15" stroke="currentColor" stroke-width="1.4"/><rect x="6" y="13" width="8" height="1.8" rx=".9" fill="currentColor"/>'],
    ['scrolling', 'Scrolling', '<path d="M6 4.5v11M3.8 6.7L6 4.5l2.2 2.2M3.8 13.3L6 15.5l2.2-2.2M10.5 6.5h6M10.5 10h6M10.5 13.5h4" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>'],
    ['timer', 'Timer', '<circle cx="10" cy="11" r="6.2" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M10 11V7.8M8 2.5h4" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>'],
    ['ocr', 'Text', '<path d="M3 7V4.5A1.5 1.5 0 0 1 4.5 3H7M13 3h2.5A1.5 1.5 0 0 1 17 4.5V7M17 13v2.5a1.5 1.5 0 0 1-1.5 1.5H13M7 17H4.5A1.5 1.5 0 0 1 3 15.5V13M7 8h6M10 8v5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"/>'],
    ['record', 'Record', '<circle cx="10" cy="10" r="7" fill="none" stroke="currentColor" stroke-width="1.6"/><circle cx="10" cy="10" r="3.6" fill="currentColor"/>'],
    ['recordGIF', 'GIF', '<rect x="5" y="2.8" width="12" height="10" rx="1.6" fill="none" stroke="currentColor" stroke-width="1.5"/><path d="M3 5.5v9.2c0 .9.7 1.6 1.6 1.6h9.2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>'],
  ];
  const AUTOPAD_ICON = '<rect x="2.5" y="3.5" width="15" height="13" rx="2" fill="none" stroke="currentColor" stroke-width="1.6"/><rect x="6.5" y="7.5" width="7" height="5" rx="1" fill="currentColor"/>';
  const TOUR = [
    ['area', 'Capture an area', '1'], ['edit', 'Annotate it', '✎'], ['redact', 'Redact private data', ''],
    ['ocr', 'Copy text off the screen', '6'], ['detect', 'Point instead of dragging', '9'], ['allinone', 'Every mode in one place', '0'],
  ];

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

    let k = 1, guideReady = false;
    const fit = () => { k = stage.clientWidth / W; scr.style.transform = `scale(${k})`; scr.style.setProperty('--gk', Math.min(2.6, Math.max(1, 0.92 / k)).toFixed(3)); guideSoon(); };
    new ResizeObserver(fit).observe(stage);
    fit();

    let actx = null;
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
    let intent = null, windowMode = false, modeBar = false;
    let mouse = null, dragStart = null, selection = null, hovered = null, pad = null;
    // stepped: the current size was picked by scrolling, so it's kept while the pointer stays over it.
    let cands = [], ci = 0, preferredKind = null, scrollAcc = 0, stepped = false;
    const TITLES = { area: 'Capture Area', window: 'Capture Window', detect: 'Detect & Capture', ocr: 'Capture Text (OCR)', scrolling: 'Scrolling Capture', timer: 'Self-Timer Capture', record: 'Record Screen', recordGIF: 'Record GIF' };
    const supportsAutoPadFor = i => i === 'area' || i === 'detect';
    const autoPadActive = () => supportsAutoPadFor(intent) && !windowMode && autoPad;
    const allowsWindowPick = i => ['area', 'window', 'detect', 'timer', 'record', 'recordGIF'].includes(i);
    const allowsFullDisplay = i => i !== 'scrolling';

    function hintText() {
      const ap = `B: auto-padding ${autoPad ? 'on' : 'off'}`;
      let parts;
      if (intent === 'window') parts = ['Click a window', 'Space: area mode', 'F: full display'];
      else if (intent === 'detect') { parts = ['Point at something', 'scroll or ↑↓: bigger / smaller', 'click: capture', 'drag: custom area', ap]; if (autoPad) parts.splice(2, 0, '⌥-scroll or −/+: margin'); }
      else if (intent === 'ocr') parts = ['Select text to copy', 'F: full display'];
      else if (intent === 'scrolling') parts = ['Select the area that scrolls'];
      else if (intent === 'timer') parts = ['Select an area for the 5 s timer', 'Space: window', 'F: full display'];
      else if (intent === 'record' || intent === 'recordGIF') parts = ['Drag an area or click a window to record' + (intent === 'recordGIF' ? ' a GIF' : ''), 'F: full display'];
      else { parts = ['Drag to select', 'Space: window mode', 'F: full display', ap]; if (autoPad) parts.push('scroll or −/+ while dragging: margin'); }
      if (modeBar) parts.push('1–9: mode');
      parts.push('Esc: cancel');
      return `${TITLES[intent]} · ${parts.join(' · ')}`;
    }

    function open(newIntent) {
      closeMenu();
      if (intent) finish(null);
      if (session) return;
      prompt.hidden = true;
      gClip.hidden = true;
      modeBar = newIntent === 'allinone';
      if (modeBar) { newIntent = 'area'; done('allinone'); barTouched = false; }
      intent = newIntent;
      windowMode = ['window', 'record', 'recordGIF'].includes(newIntent);
      selection = dragStart = hovered = pad = null;
      cands = []; customPadding = null; stepped = false;
      loupeIn.replaceChildren(cloneDesk());
      ov.hidden = false;
      stage.dataset.mode = newIntent;
      syncButtons();
      renderBar();
      // Bring the screen fully into view, counting the page's fixed top bar.
      const r = stage.getBoundingClientRect(), bar = document.querySelector('.topbar')?.getBoundingClientRect().bottom || 0;
      if (r.top < bar || r.bottom > innerHeight) stage.scrollIntoView({ behavior: reduce ? 'auto' : 'smooth', block: 'center' });
      coach();
      refresh();
    }
    function finish(result) {
      ov.hidden = true;
      const was = intent;
      intent = null; modeBar = false;
      guideSoon();
      stage.dataset.mode = 'idle';
      syncButtons();
      if (result) route({ intent: was, ...result }); else coach();
    }

    // ---------- All-in-One mode bar (ModeBar) ----------
    const bar = $('.modebar');
    function renderBar() {
      bar.hidden = !modeBar;
      if (!modeBar) return;
      bar.innerHTML = MODES.map(([id, label, icon], i) => `<button type="button" data-mode="${id}" class="${id === intent ? 'on' : ''}" title="${TITLES[id] || 'Capture Fullscreen'}"><svg viewBox="0 0 20 20">${icon}</svg><span>${label}</span><i>${i + 1}</i></button>`).join('')
        + `<hr><button type="button" data-autopad class="pad${autoPad ? ' on' : ''}${supportsAutoPadFor(intent) ? '' : ' dim'}" title="Equal margins around the content of area and detect captures."><svg viewBox="0 0 20 20">${AUTOPAD_ICON}</svg><span>${customPadding !== null ? customPadding + ' pt' : 'Auto-pad'}</span></button>`;
    }
    function setIntent(m) {
      barTouched = true;
      if (m === 'fullscreen') return finish({ full: true });
      intent = m;
      windowMode = ['window', 'record', 'recordGIF'].includes(m);
      stage.dataset.mode = m;
      cands = []; selection = null; pad = null; stepped = false;
      if (m === 'detect') detect();
      refreshHover(); updatePad(); renderBar(); coach(); refresh();
    }
    bar.addEventListener('pointerdown', e => e.stopPropagation());
    bar.addEventListener('pointerup', e => e.stopPropagation());
    bar.addEventListener('click', e => {
      const b = e.target.closest('button');
      if (!b) return;
      if (b.dataset.mode) setIntent(b.dataset.mode);
      if (b.hasAttribute('data-autopad')) { autoPad = !autoPad; syncMenu(); updatePad(); renderBar(); refresh(); }
    });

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
      renderBar();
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
      // Keep the suggestion only if it was scrolled to. Otherwise a panel picked up on the way in (the
      // pointer crosses the gaps first) would stick as the pointer moves onto a line inside it.
      let i = prev && stepped ? list.findIndex(c => c.el === prev.el) : -1;
      if (i < 0 && preferredKind) i = list.findIndex(c => c.kind === preferredKind);
      if (i < 0) i = list.findIndex(c => c.rect.w * c.rect.h >= 5000 && c.rect.w >= 80);
      ci = i < 0 ? list.length - 1 : i;
      updatePad();
    }
    function stepDetect(d) {
      if (!cands.length) return;
      ci = Math.max(0, Math.min(cands.length - 1, ci + d));
      preferredKind = cands[ci].kind;
      stepped = true;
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
        } else if (pad && pad.fail) text = (detectC ? `${detectC.kind} · ${ci + 1}/${cands.length}  ·  ` : '') + text + ` · ${pad.fail}`;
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
      guideSoon();
      hintPill.hidden = !!selection || (!mouse && !touch);
      bar.style.visibility = selection ? 'hidden' : '';
      hintPill.textContent = hintText();
    }

    // ---------- keys while the overlay is up ----------
    function overlayKey(e) {
      const key = e.key;
      if (key === 'Escape') { finish(null); return true; }
      if (modeBar && !e.metaKey && !e.altKey && !e.ctrlKey) {
        const d = /^Digit([1-9])$/.exec(e.code);
        if (d) { setIntent(MODES[+d[1] - 1][0]); return true; }
        if (key === 'ArrowLeft' || key === 'ArrowRight' || key === 'Tab') {
          const back = key === 'ArrowLeft' || (key === 'Tab' && e.shiftKey), ids = MODES.map(m => m[0]);
          let i = (ids.indexOf(intent) + (back ? ids.length - 1 : 1)) % ids.length;
          if (ids[i] === 'fullscreen') i = (i + (back ? ids.length - 1 : 1)) % ids.length;
          setIntent(ids[i]);
          return true;
        }
      }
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
      if (e.code === 'KeyB') { autoPad = !autoPad; syncMenu(); updatePad(); renderBar(); refresh(); return true; }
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
      if (r.intent === 'record' || r.intent === 'recordGIF') return toast('Recording isn’t part of this demo. Download OpenShot Y to record');
      if (r.intent === 'timer') return countdown(r);
      if (r.window || (windowMode && r.window)) return deliver(windowItem());
      if (r.full) return deliver(areaItem(BOUNDS));
      lastArea = r.rect;
      let rect = r.rect;
      const a = r.analysis && r.analysis.content ? r.analysis : (autoPad && supportsAutoPadFor(r.intent) ? analyze(r.rect) : null);
      if (autoPad && supportsAutoPadFor(r.intent) && a && a.content) rect = balanced(a, Math.round(r.custom ?? a.padding));
      deliver(areaItem(rect));
      done(r.intent === 'detect' ? 'detect' : 'area');
    }
    function recognizeText(S) {
      const leaves = [...desk.querySelectorAll('[data-item]')].filter(el => !el.querySelector('[data-item]') && el.innerText.trim());
      const lines = leaves.filter(el => { let r = rectOf(el); if (scroller && scroller.contains(el)) { r = clip(r, rectOf(scroller)); if (!r.h) return false; } const cx = r.x + r.w / 2, cy = r.y + r.h / 2; return cx > S.x && cx < S.x + S.w && cy > S.y && cy < S.y + S.h; })
        .map(el => el.innerText.replace(/\s*\n\s*/g, ' ').trim());
      if (!lines.length) { toast('No text found', 'text'); coach(); return; }
      navigator.clipboard?.writeText(lines.join('\n')).catch(() => {});
      showClip(lines, S);
      toast(`Copied ${lines.length} line${lines.length === 1 ? '' : 's'} of text`, 'text');
      done('ocr');
      coach('copiedText');
    }

    // ---------- what Text capture copied (page layer, not the app) ----------
    const gClip = $('.g-clip');
    function showClip(lines, S) {
      gClip.querySelector('pre').textContent = lines.join('\n');
      gClip.querySelector('.g-clip-f').innerHTML = touch ? 'It’s on your clipboard for real: paste it anywhere.' : 'It’s on your clipboard for real: press <kbd>⌘V</kbd> in any app to paste it.';
      gClip.hidden = false;
      const w = Math.min(460 * (parseFloat(scr.style.getPropertyValue('--gk')) || 1), W - 40);
      gClip.style.width = w + 'px';
      requestAnimationFrame(() => {
        const h = gClip.offsetHeight;
        let x = S.x + S.w / 2 - w / 2, y = S.y + S.h + 16;
        if (y + h > H - 10) y = S.y - h - 16;
        if (y < MENUBAR + 10) y = MENUBAR + 10;
        gClip.style.left = Math.min(Math.max(x, 16), W - w - 16) + 'px';
        gClip.style.top = y + 'px';
      });
      guideSoon();
    }
    gClip.querySelector('button').addEventListener('click', () => { gClip.hidden = true; if (!intent) coach(); guideSoon(); });

    // ---------- self-timer (Countdown.swift) ----------
    const cd = $('.countdown');
    function tink() {
      try {
        actx = actx || new (window.AudioContext || window.webkitAudioContext)();
        const o = actx.createOscillator(), g = actx.createGain(), t = actx.currentTime;
        o.frequency.value = 2400; o.type = 'sine';
        g.gain.setValueAtTime(0.12, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.18);
        o.connect(g).connect(actx.destination); o.start(t); o.stop(t + 0.2);
      } catch { /* no audio */ }
    }
    function countdown(r) {
      const R = r.full ? BOUNDS : r.window ? rectOf(win) : r.rect;
      let left = 5, cancelled = false;
      place(cd, { x: R.x + R.w / 2 - 75, y: R.y + R.h / 2 - 75, w: 150, h: 150 });
      cd.hidden = false;
      guideSoon();
      const num = cd.querySelector('b');
      const step = () => {
        if (cancelled) return;
        if (left === 0) {
          cd.hidden = true;
          guideSoon();
          setTimeout(() => deliver(r.window ? windowItem() : areaItem(R)), 150);
          return;
        }
        num.textContent = left; num.classList.remove('tick'); void num.offsetWidth; num.classList.add('tick');
        tink();
        left--;
        setTimeout(step, 1000);
      };
      cd.querySelector('button').onclick = () => { cancelled = true; cd.hidden = true; coach(); guideSoon(); };
      say('Five seconds to open a menu or hover something before the shot is taken. <b>Cancel</b> stops it.');
      step();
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
      guideSoon();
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
      guideSoon();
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
      if (!silent) { stats.captures++; if (item.kind === 'area') stats[autoPad ? 'padOn' : 'padOff']++; showCard(item); coach('captured'); }
      guideSoon();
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
      el.addEventListener('pointerenter', () => { clearTimeout(card.timer); cardHover = card; guideSoon(); });
      el.addEventListener('pointerleave', () => { schedule(card); if (cardHover === card) cardHover = null; guideSoon(); });
      // The card slides in; re-place the guide ring once it has landed.
      el.addEventListener('transitionend', e => { if (e.target === el) guideSoon(); });
      el.addEventListener('dblclick', e => { if (!e.target.closest('[data-qa]')) act(card, 'edit'); });
      el.addEventListener('click', e => { const b = e.target.closest('[data-qa]'); if (b) act(card, b.dataset.qa); });
      cards.unshift(card);
      // An older card the guide was holding open goes back on the normal timer.
      for (const c of cards.slice(1)) if (!c.timer && cardHover !== c) schedule(c);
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
    // The app closes a card after 8 s. While the guide is pointing at the newest card and it hasn't
    // been used yet, the demo keeps it open so nobody loses it while reading the tip.
    const holdCard = card => !guideOff && !stats.cardActed && cards[0] === card && !cfg.modes.includes('autopad');
    function schedule(card) { clearTimeout(card.timer); card.timer = 0; if (!holdCard(card)) card.timer = setTimeout(() => dismiss(card), 8000); }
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
      if (cardHover === card) cardHover = null;
      // Last card gone and nothing else open: the line under the screen moves on too.
      if (!cards.length && !intent && !session && !(editor && editor.isOpen()) && !(xp && xpState.open)) coach();
      guideSoon();
    }
    function act(card, what) {
      stats.cardActed = true;
      if (what === 'close') dismiss(card);
      if (what === 'copy') { toast('Copied to clipboard'); dismiss(card); }
      if (what === 'save') { showFinder(card.item); dismiss(card); }
      if (what === 'edit') { openEditor(card.item); dismiss(card); }
      if (what === 'pin') { pin(card.item); dismiss(card); done('pin'); }
      if (what === 'copy' || what === 'save' || what === 'pin') coach(what);
    }

    // ---------- Pin ----------
    function pin(item) {
      const s = item.size, vh = H - MENUBAR;
      const kf = Math.min(1, (W * 0.7) / s.w, (vh * 0.7) / s.h);
      let w = s.w * kf, h = s.h * kf, x = (W - w) / 2, y = MENUBAR + (vh - h) / 2;
      if (xp) {
        // Pin demo: the expense form opens over Billing; the pin sits beside it, above everything.
        const pw = Math.min(400, s.w), ph = pw * s.h / s.w;
        w = pw; h = ph; x = 30; y = MENUBAR + 70;
      }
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
      if (xp) openExpense();      // after the pin's picture is taken, so the form isn't in it
    }

    // ---------- Pin demo: an expense form to fill in from the pinned invoices ----------
    const xp = desk.querySelector('.xp');
    const xpState = { open: false, submitted: false };
    function openExpense() {
      if (xpState.open) return;
      xpState.open = true;
      xp.hidden = false;
      say('The expense form now covers Billing, but the pin stays on top. Click each field and type what the pin shows.');
      guideSoon();
    }
    const xpFields = () => [...(xp ? xp.querySelectorAll('button.xp-in') : [])];
    function typeInto(f) {
      if (f.classList.contains('done') || f.dataset.typing) return;
      f.dataset.typing = '1';
      const v = f.dataset.val; let i = 0;
      f.classList.add('typing');
      const tick = () => { f.textContent = v.slice(0, ++i); if (i < v.length) setTimeout(tick, reduce ? 0 : 45); else { f.classList.remove('typing'); f.classList.add('done'); delete f.dataset.typing; syncExpense(); } };
      tick();
    }
    function syncExpense() {
      const all = xpFields().every(f => f.classList.contains('done'));
      xp.querySelector('.xp-submit').disabled = !all || xpState.submitted;
      if (all && !xpState.submitted) say('All copied from the pin, without switching back to Billing once. Click <b>Submit report</b>.');
      guideSoon();
    }
    if (xp) {
      xp.addEventListener('click', e => {
        const f = e.target.closest('button.xp-in');
        if (f) return typeInto(f);
        const sb = e.target.closest('.xp-submit');
        if (sb && !sb.disabled) {
          xpState.submitted = true; sb.disabled = true; sb.textContent = 'Submitted ✓';
          xp.querySelector('.xp-note').textContent = 'Sent for approval.';
          toast('Expense report submitted');
          say('That’s what Pin is for: a reference that stays on top while you work in another window. Drag it, scroll to resize, double-click to close.');
          guideSoon();
        }
      });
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
      guideSoon();
    }
    finder.querySelector('[data-close]').addEventListener('click', () => { finder.hidden = true; guideSoon(); });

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
      if (['area', 'window', 'detect', 'ocr', 'scrolling', 'timer', 'allinone'].includes(a)) return open(a);
      if (intent) finish(null);
      if (a === 'fullscreen') return deliver(areaItem(BOUNDS));
      if (a === 'previous') return lastArea ? deliver(areaItem(lastArea)) : open('area');
      if (a === 'restore') { const it = recentlyClosed.pop(); return it ? showCard(it) : toast('Nothing to restore'); }
      if (a === 'closeall') return [...cards].forEach(c => dismiss(c));
      if (a === 'autopad') { autoPad = !autoPad; syncMenu(); syncButtons(); guideSoon(); return toast(autoPad ? 'Auto-padding on' : 'Auto-padding off', 'pad', 1.2); }
      if (a === 'editor') return openEditor(editorSample());
      if (a === 'frames') return openEditor(...framesSample());
      toast('Download OpenShot Y to try this one');
    }

    // ---------- editor (demo-editor.js) ----------
    let editor = null;
    function openEditor(item, opts) {
      if (!window.OpenShotEditor) return toast('Opens the editor in the app', 'check');
      editor?.close();
      editor = window.OpenShotEditor.open(api, item, opts);
      done('edit');
      prompt.hidden = true;
      coach(opts && opts.frames ? 'frames' : 'editor');
    }
    // Frames section: the same shot, already in a dark window on a mesh gradient behind glass, with a
    // spotlight on the API key card and a callout.
    function framesSample() {
      const it = editorSample();
      const key = rectOf(desk.querySelectorAll('.card')[1]), o = it.rect;
      const sx = key.x - o.x, sy = key.y - o.y;
      return [it, { frames: {}, anns: [
        { kind: 'spotlight', start: [sx - 6, sy - 6], end: [sx + key.w + 6, sy + key.h + 6] },
        { kind: 'callout', start: [sx + key.w - 190, Math.max(4, sy - 30)], text: 'Rotate this key', color: '#ff9f0a' },
      ] }];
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
    const KEYOF = { area: '1', window: '2', fullscreen: '3', scrolling: '4', ocr: '6', timer: '8', detect: '9', allinone: '0', autopad: 'B' };
    const LABEL = { area: 'Area', window: 'Window', scrolling: 'Scrolling', ocr: 'Text', timer: 'Timer', detect: 'Detect', allinone: 'All-in-One', autopad: 'Auto-padding', editor: 'Open editor', frames: 'Open editor' };
    // Hero: once the tour has started, the line names the next thing on the list.
    function nextTour() {
      if (!tourEl || !doneSet.size) return '';
      if (!doneSet.has('area')) return `Next: ${touch ? 'tap <b>Area</b>' : 'press <kbd>1</kbd>'} and drag loosely around a card.`;
      if (!doneSet.has('edit')) return 'Next: capture a card and click the <b>pencil</b> on its preview to open the editor.';
      if (!doneSet.has('redact')) return 'Next: capture the Account card, open it with the <b>pencil</b> and click <b>Redact</b>.';
      if (!doneSet.has('ocr')) return `Next: copy text off the screen. ${touch ? 'Tap <b>Text</b>' : 'Press <kbd>6</kbd>'} and drag over the invoice table.`;
      if (!doneSet.has('detect')) return `Next: no dragging at all. ${touch ? 'Tap <b>Detect</b>' : 'Press <kbd>9</kbd>'} and point at the API key.`;
      if (!doneSet.has('allinone')) return `Last one: ${touch ? 'tap <b>All-in-One</b>' : 'press <kbd>0</kbd>'} to see every mode in one bar.`;
      return 'You’ve tried them all. Keep playing, or download OpenShot Y and press <kbd>⌥⇧1</kbd> anywhere.';
    }
    function startMessage() {
      const s = cfg.start;
      if (nextTour()) return nextTour();
      if (s === 'detect') return touch ? 'Tap <b>Detect</b>, then tap something on the screen.' : 'Press <kbd>9</kbd> (or click <b>Detect</b>), then point at something. Scroll to step up from a line to the whole card.';
      if (s === 'scrolling') return touch ? 'Tap <b>Scrolling</b>, select the activity list, then scroll it.' : 'Press <kbd>4</kbd> (or click <b>Scrolling</b>), select the activity list, then scroll it. In the app it’s <kbd>⌥⇧4</kbd>.';
      if (cfg.modes.includes('autopad')) return touch ? 'Tap <b>Area</b> and drag loosely around a card. Then turn <b>Auto-padding</b> off and try again to see the difference.' : 'Press <kbd>1</kbd> and drag loosely around a card: the blue frame snaps to even margins. Press <kbd>B</kbd> (or click <b>Auto-padding</b>) and try again to see the difference.';
      if (s === 'editor') return 'The editor, with a fresh capture. Try <b>Redact</b> in the sidebar, then <b>Background</b>, or draw with the tools.';
      if (s === 'frames') return 'A capture in a window, on a mesh gradient behind frosted glass, with a spotlight and a callout. Try the magnifier (<kbd>M</kbd>), rename the window, or switch its look.';
      if (s === 'pin') return touch ? 'Tap <b>Area</b> and drag around the <b>Invoices</b> card. Then pin it from the preview.' : 'Press <kbd>1</kbd> and drag around the <b>Invoices</b> card. Then pin it from the preview in the corner.';
      return touch ? 'Tap <b>Area</b>, then drag loosely around one of the cards.' : 'Press <kbd>1</kbd> (or click <b>Area</b>), then drag loosely around one of the cards. In the app it’s <kbd>⌥⇧1</kbd>, from anywhere.';
    }
    function coach(step) {
      if (modeBar) return say('All-in-One: every mode in one bar. Press <kbd>1</kbd>–<kbd>9</kbd> or click a mode, then capture. <kbd>B</kbd> turns auto-padding on or off.');
      if (intent === 'area') return say(touch ? 'Drag loosely around a card. The blue frame is the screenshot you’ll get: the same margin on every side.' : 'Drag loosely around a card. The blue frame is the screenshot you’ll get: the same margin on every side. Scroll while dragging to change it.');
      if (intent === 'window') return say('Click the window. It’s captured on its own, with its shadow.');
      if (intent === 'detect') return say(touch ? 'Tap something to capture it.' : 'Point at something and scroll to step from a line up to the card, the panel, the window. Click to capture.');
      if (intent === 'ocr') return say('Drag over some text, the invoice table for example. It goes to your clipboard.');
      if (intent === 'timer') return say('Select the area first; the countdown starts when you let go.');
      if (intent === 'scrolling') return say('Select the part that scrolls: drag around the activity list, below its column titles or including them.');
      if (step === 'scrolling') return say(session && session.vis ? 'Now scroll the list, down or up. The strip on the side shows the page growing. Turn on <b>Auto</b> to let it scroll by itself, then <b>Done</b>.' : 'This area doesn’t scroll. Click <b>Cancel</b> and select the activity list.');
      if (step === 'captured' && cfg.start === 'pin' && !xpState.open) return say(`Saved. Now ${touch ? 'tap' : 'hover'} the card in the corner and click the <b>pin</b>, bottom left.`);
      if (step === 'captured' && cfg.modes.includes('autopad')) return say(stats.padOn && stats.padOff
        ? 'Compare the two icons on the Desktop: one has even margins, one is exactly as you dragged.'
        : `Saved to the Desktop. Now ${touch ? 'tap <b>Auto-padding</b>' : 'press <kbd>B</kbd>'} to turn auto-padding ${autoPad ? 'off' : 'on'} and capture the same card again.`);
      if (step === 'captured') return say(touch ? 'Saved to the Desktop. Tap the card for <b>Copy</b>, <b>Show in Finder</b>, <b>Pin</b> or the pencil to annotate.' : 'Saved to the Desktop and named after the app and window. Hover the card in the corner: <b>Copy</b>, <b>Show in Finder</b>, the pencil to annotate, or the pin.');
      if (step === 'pin' && xp && xpState.open) return say('The expense form now covers Billing, but the pin stays on top. Click each field and type what the pin shows.');
      if (step === 'pin') return say('Pinned: it floats above everything. Drag it, scroll to resize, double-click to close.');
      if (step === 'editor') return say(`Try <b>Redact</b> in the sidebar ${editor && !editor.state().secrets ? '(this shot has nothing private, so it will say so)' : 'to cover what’s private'}, then <b>Background</b>. Tools: arrow, box, text, callout, spotlight, magnifier, blur and more. <b>Save</b> when done.`);
      if (step === 'frames') return say(startMessage());
      if (step === 'copiedText') return say(`That text is on your clipboard now: paste it anywhere.${tourEl ? ' Close the panel when you’re done. ' + nextTour() : ''}`);
      if (step === 'save' || step === 'copy') return say(nextTour() || 'Try another mode below, or the pencil on a card to annotate.');
      say(startMessage());
    }
    function syncButtons() { modesEl?.querySelectorAll('[data-demo]').forEach(b => b.setAttribute('aria-pressed', b.dataset.demo === 'autopad' ? autoPad : b.dataset.demo === 'allinone' ? modeBar : b.dataset.demo === intent && !modeBar)); }
    if (modesEl) {
      modesEl.innerHTML = cfg.modes.map(m => `<button type="button" data-demo="${m}" aria-pressed="false">${KEYOF[m] ? `<kbd>${KEYOF[m]}</kbd>` : ''}${LABEL[m]}</button>`).join('');
      syncButtons();
      modesEl.addEventListener('click', e => { const b = e.target.closest('[data-demo]'); if (!b) return; const m = b.dataset.demo; if (m === 'editor' || m === 'frames' || m === 'autopad') return run(m); (intent === m && !modeBar) || (m === 'allinone' && modeBar) ? finish(null) : open(m); });
    }
    // Idle prompt on the screen.
    const startKey = KEYOF[cfg.start];
    if (false && startKey && !touch) {
      prompt.querySelector('.prompt-keys').innerHTML = `<kbd>${startKey}</kbd>`;
      prompt.querySelector('.prompt-text').textContent = { area: 'Try it: press 1, then drag around a card', detect: 'Try it: press 9, then point at something', scrolling: 'Try it: press 4, then select the list' }[cfg.start];
      prompt.hidden = false;
    } else if (false && startKey) {
      prompt.querySelector('.prompt-keys').innerHTML = `Tap <b>${LABEL[cfg.start]}</b> below`;
      prompt.querySelector('.prompt-text').textContent = '';
      prompt.hidden = false;
    }
    // ---------- in-screen guide: what to do next ----------
    // Orange so it never looks like part of the app. Recomputed from the demo's state after every change.
    const gRing = $('.g-ring'), gGhost = $('.g-ghost'), gWheel = $('.g-wheel'), gBub = $('.g-bub'), gText = gBub.querySelector('p'), gStep = gBub.querySelector('.g-step');
    const stats = { captures: 0, padOn: 0, padOff: 0 };
    let cardHover = null, guideOff = false, barTouched = false, guideRaf = 0;
    gBub.querySelector('.g-x').addEventListener('click', () => { guideOff = true; cards.forEach(c => { if (!c.timer && cardHover !== c) schedule(c); }); guideNow(); });
    function guideSoon() { if (!guideReady) return; if (!guideRaf) guideRaf = requestAnimationFrame(() => { guideRaf = 0; guideNow(); }); }
    const q = sel => scr.querySelector(sel);
    const R = el => (el ? rectOf(el) : null);
    const press = (key, label) => (touch ? `Tap <b>${label}</b> below` : `Press <kbd>${key}</kbd>`);
    const firstCard = () => desk.querySelector('.card');
    // Where a Quick Access card sits once it has landed: its transform is only the slide-in, so the
    // guide points at the final spot instead of chasing the animation.
    const cardRect = c => ({ x: 20, y: parseFloat(c.el.style.top) || 0, w: c.w, h: c.h });
    const inCard = (c, el) => { const a = rectOf(el), b = rectOf(c.el), f = cardRect(c); return { x: a.x - b.x + f.x, y: a.y - b.y + f.y, w: a.w, h: a.h }; };

    function guideStep() {
      if (guideOff) return null;
      // Things on top come first.
      if (!finder.hidden) return { ring: R(finder.querySelector('[data-close]')), pad: 6, text: 'This is your file on the Desktop, named after the app and window. Close Finder with the red button.', side: 'bottom' };
      if (!gClip.hidden && !intent) return null;
      if (!cd.hidden) return { ring: rectOf(cd), text: 'The self-timer: five seconds to open a menu or hover something. Then the shot is taken.', side: 'right' };
      if (intent) return overlayStep();
      if (session) {
        if (!session.vis) return { ring: rectOf(scCtl.querySelector('[data-sc="cancel"]')), pad: 4, text: 'That area doesn’t scroll. Click <b>Cancel</b> and select the activity list instead.', side: 'top' };
        const grown = scrollHeightPts() > session.R.h + 4;
        // Inside the list, at its top: beside it the tip would cover the strip it talks about.
        if (!grown) return { wheel: session.vis, ring: session.vis, text: 'Now scroll the list. Watch the strip on the side grow into one long image.', side: 'insidetop' };
        return { ring: rectOf(scCtl), pad: 4, text: `${session.lost ? 'Too fast: scroll back up a little and it picks up again.' : 'Keep scrolling, or switch on <b>Auto</b>.'} Click <b>Done</b> when you have it all.`, side: 'top' };
      }
      if (editor && editor.isOpen()) {
        // Tips for sidebar controls sit beside the sidebar, so they never cover the tools next to the target.
        const g = editorStep();
        if (g && g.side === 'left') g.edge = rectOf(editor.el.querySelector('.ed-side'));
        return g;
      }
      if (xp && xpState.open) return expenseStep();
      if (cards.length && cfg.start === 'pin') return { ring: inCard(cards[0], cards[0].el.querySelector('[data-qa="pin"]')), pad: 5, round: true, text: 'Now <b>pin</b> it: hover the card and click the pin, bottom left.', side: 'right' };
      // The auto-padding demo is about comparing captures, not about the card.
      if (cards.length && !cfg.modes.includes('autopad')) {
        const c = cardHover || cards[0];
        if (!cardHover) return { ring: cardRect(c), pad: 3, text: `Your screenshot: saved to the Desktop and waiting here. <b>${touch ? 'Tap' : 'Hover'} it</b> to see what you can do.`, side: 'right' };
        return { ring: inCard(c, c.el.querySelector('[data-qa="edit"]')), pad: 4, round: true, text: 'Click the <b>pencil</b> to annotate it. Or <b>Copy</b> it, <b>Show in Finder</b>, or <b>pin</b> it above your windows.', side: 'right' };
      }
      return idleStep();
    }
    const invoicesCard = () => desk.querySelectorAll('.card')[3];
    function expenseStep() {
      const next = xpFields().find(f => !f.classList.contains('done'));
      if (next) return { ring: rectOf(next), pad: 3, text: `Click <b>${next.previousElementSibling.textContent}</b>. It’s on the pin: no need to go back to Billing.`, side: 'top' };
      const sb = xp.querySelector('.xp-submit');
      if (!xpState.submitted) return { ring: rectOf(sb), pad: 4, text: 'All filled in from the pin. Click <b>Submit report</b>.', side: 'bottom' };
      const p = pinsEl.lastChild;
      return p ? { ring: rectOf(p), pad: 4, text: 'Done. Drag the pin, scroll on it to resize, or double-click to close it.', side: 'left' } : null;
    }
    function overlayStep() {
      const card = cfg.start === 'pin' ? invoicesCard() : firstCard();
      if (modeBar && !barTouched && !selection) return { ring: rectOf(bar), pad: 4, text: 'All-in-One: every mode in one bar. Press <kbd>1</kbd>–<kbd>9</kbd> or click one. Or just drag to capture an area now.', side: 'top' };
      if (intent === 'area' || intent === 'timer') {
        if (!selection) return { ghost: R(card), text: intent === 'timer' ? 'Select an area first, like this card. The countdown starts when you let go.' : 'Drag loosely around this card. You don’t need to be precise.', side: 'right' };
        if (pad && pad.content && autoPad) return { at: inset(pad.content, -(effectivePadding() || 0)), text: 'The <b style="color:#0a84ff">blue frame</b> is your screenshot: the same margin on all four sides. Scroll to change it, then <b>let go</b>.', side: 'right' };
        if (pad && pad.fail && pad.fail.includes('solid')) return { at: selection, text: 'This selection cuts through other content, so the margins can’t be evened out. Try around just one card.', side: 'right' };
        return { at: selection, text: 'Let go to capture.', side: 'right' };
      }
      if (intent === 'window' || intent === 'record' || intent === 'recordGIF') return { ring: rectOf(win), pad: 2, text: hovered ? '<b>Click</b> to capture the window on its own, with its shadow.' : 'Move over the window.', side: 'inside' };
      if (intent === 'ocr') {
        const t = desk.querySelectorAll('.card')[3] || q('.desk .card.log');
        return selection ? { at: selection, text: '<b>Let go</b> and the text goes to your clipboard.', side: 'right' } : { ghost: R(t), text: 'Drag over the invoice table. Its text will go to your clipboard.', side: 'left' };
      }
      if (intent === 'detect') {
        const c = cands[ci], key = q('.desk .key');
        const name = k => (k === 'Section' ? 'card' : k.toLowerCase());
        const onKey = c && c.kind !== 'Display' && (c.el === key || key.contains(c.el) || c.el.contains(key));
        if (!onKey) return { ring: R(key), pad: 6, text: 'Point at the <b>API key</b>.', side: 'bottom' };
        if (c.el !== key && c.el.contains(key)) return { at: c.rect, text: `The outline is the whole <b>${name(c.kind)}</b>. Scroll the other way (or press <kbd>↓</kbd>) to shrink it to just the key.`, side: 'bottom' };
        return { at: c.rect, text: '<b>Click</b> to capture just the key, with even margins. Scroll up (or <kbd>↑</kbd>) and it grows to the whole card.', side: 'bottom' };
      }
      if (intent === 'scrolling') {
        const list = q('.desk .card.log');
        return selection ? { at: selection, text: '<b>Let go</b>, then scroll.', side: 'left' } : { ghost: R(list), text: 'Select the part that scrolls: drag around the activity list.', side: 'left' };
      }
      return null;
    }
    function editorStep() {
      const es = editor.state(), ed = editor.el, b = s2 => { const n = editor.reveal(s2); return n ? rectOf(n) : null; };
      if (es.redacting) return null;
      if (es.frames) {
        if (!es.magnified) return { ring: b('button[data-tool="magnifier"]'), pad: 3, text: 'Press <kbd>M</kbd> (or click the magnifier), then drag on the image from the middle of something outwards.', side: 'left' };
        if (es.window && !es.retitled) return { ring: b('[data-title]'), pad: 3, text: 'The window title is yours: type a new one.', side: 'left' };
        if (!es.saved) return { ring: b('[data-ed="save"]'), pad: 3, text: 'Try <b>Glass Frame</b>, <b>Look</b> and the gradient styles. <b>Save</b> when you like it.', side: 'left' };
        return { ring: rectOf(ed.querySelector('.ed-titlebar i')), pad: 5, round: true, text: 'Saved. Close the editor with the red button.', side: 'bottom' };
      }
      if (!es.tried) return { ring: b('[data-ed="redact"]'), pad: 3, text: es.secrets ? 'There’s private data in this shot. Click <b>Redact</b> to cover it.' : 'Click <b>Redact</b>: it looks for emails, phone numbers and keys. This shot has none, so it will say so.', side: 'left' };
      if (!es.bg) return { ring: b('[data-bgsec] .ed-h'), pad: 4, text: `${es.redacted ? 'Covered for good. ' : ''}Now switch on <b>Background</b> to put the shot on a backdrop.`, side: 'left' };
      if (!es.picked) return { ring: b('.ed-grid7') || b('.ed-fills'), pad: 5, text: 'Pick a look: a gradient, a colour, your wallpaper or a picture. Window, glass, padding and corners are below.', side: 'left' };
      if (!es.drew) {
        if (es.tool === 'select' || es.tool === 'crop') return { ring: b('button[data-tool="arrow"]'), pad: 3, text: 'Pick a drawing tool, like the <b>arrow</b>. Every tool has its own key.', side: 'left' };
        const name = (ed.querySelector(`button[data-tool="${es.tool}"]`)?.title || 'Arrow').replace(/\s*[(:].*$/, '');
        return { ring: rectOf(ed.querySelector('.ed-img')), pad: 4, text: `The <b>${name}</b> tool is on. Now <b>drag on the image</b> to point at something.`, side: 'bottom', order: ['bottom', 'top', 'inside'] };
      }
      if (!es.saved) return { ring: b('[data-ed="save"]'), pad: 3, text: 'Looks good. Click <b>Save</b>.', side: 'left' };
      return { ring: rectOf(ed.querySelector('.ed-titlebar i')), pad: 5, round: true, text: 'Saved over the file on the Desktop. Close the editor with the red button.', side: 'bottom' };
    }
    function idleStep() {
      const card = firstCard();
      if (cfg.start === 'scrolling') return { ring: R(q('.desk .card.log')), pad: 4, text: `${press('4', 'Scrolling')} to start a scrolling capture of this list.`, side: 'left' };
      if (cfg.start === 'detect') return stats.captures ? null : { ring: R(q('.desk .key')), pad: 6, text: `${press('9', 'Detect')}, then point at the API key. No dragging.`, side: 'bottom' };
      if (cfg.start === 'editor') return { ring: R(card), pad: 4, text: `${press('1', 'Area')} and capture a card, then click the pencil on it. Or click <b>Open editor</b> below.`, side: 'right' };
      if (cfg.start === 'frames') return { ring: R(card), pad: 4, text: 'Click <b>Open editor</b> below to frame the shot again.', side: 'right' };
      if (cfg.start === 'pin') return xpState.open ? null : { ghost: R(invoicesCard()), text: `Your expense report needs this invoice. ${press('1', 'Area')} and drag around the <b>Invoices</b> card.`, side: 'left' };
      if (cfg.modes.includes('autopad')) {
        if (!stats.padOn && !stats.padOff) return { ghost: R(card), text: `${press('1', 'Area')}, then drag loosely around this card.`, side: 'right' };
        const toggle = touch ? 'the <b>Auto-padding</b> button' : '<kbd>B</kbd>';
        if (stats.padOn && !stats.padOff) return autoPad
          ? { ring: R(card), pad: 4, text: `Now turn auto-padding off with ${toggle} and capture the same card again.`, side: 'right' }
          : { ghost: R(card), text: `Auto-padding is off. ${press('1', 'Area')} and drag around the same card, just as loosely.`, side: 'right' };
        if (stats.padOff && !stats.padOn) return !autoPad
          ? { ring: R(card), pad: 4, text: `Turn auto-padding back on with ${toggle} and capture it again: see how the margins even out.`, side: 'right' }
          : { ghost: R(card), text: `Auto-padding is on. ${press('1', 'Area')} and drag around the same card again.`, side: 'right' };
        return { ring: R(card), pad: 4, text: 'See the difference on the Desktop? Hover the icons: one has even margins, one is exactly as dragged.', side: 'right' };
      }
      // Hero: the next thing on the list.
      if (!doneSet.has('area')) return { ghost: R(card), text: `Try it: ${press('1', 'Area')}, then drag loosely around this card.`, side: 'right' };
      if (!doneSet.has('edit')) return { ring: R(card), pad: 4, text: `Capture a card (${press('1', 'Area')}) and click the <b>pencil</b> on it to try the editor.`, side: 'right' };
      if (!doneSet.has('redact')) return { ring: R(card), pad: 4, text: `Capture this card (${press('1', 'Area')}), open it with the <b>pencil</b> and click <b>Redact</b>: the email and phone number get covered.`, side: 'right' };
      if (!doneSet.has('ocr')) return { ring: R(desk.querySelectorAll('.card')[3]), pad: 4, text: `Next: copy text off the screen. ${press('6', 'Text')} and drag over this table.`, side: 'left' };
      if (!doneSet.has('detect')) return { ring: R(q('.desk .key')), pad: 6, text: `Next: no dragging at all. ${press('9', 'Detect')} and point at the API key.`, side: 'bottom' };
      if (!doneSet.has('allinone')) return { at: rectOf(win), text: `Last one: ${press('0', 'All-in-One')} to see every mode in one bar.`, side: 'inside' };
      return null;
    }
    function guideNow() {
      const g = guideStep();
      gRing.hidden = gGhost.hidden = gWheel.hidden = gBub.hidden = true;
      if (!g || !g.text) return;
      const gk = parseFloat(scr.style.getPropertyValue('--gk')) || 1;
      let T = g.ring || g.ghost || g.at || g.wheel;
      if (!T) return;
      if (g.ring) { const pd = g.pad ?? 4; const r = inset(g.ring, -pd); place(gRing, r); gRing.classList.toggle('round', !!g.round); gRing.hidden = false; T = r; }
      if (g.ghost) {
        const r = integral(inset(g.ghost, -22));
        place(gGhost, r); gGhost.style.setProperty('--w', r.w + 'px'); gGhost.style.setProperty('--h', r.h + 'px'); gGhost.hidden = false; T = r;
      }
      if (g.wheel) { const r = g.wheel, s2 = 40 * gk; place(gWheel, { x: r.x + r.w / 2 - s2 / 2, y: r.y + r.h * (g.side === 'insidetop' ? 0.7 : 0.5) - s2 * 0.7, w: s2, h: s2 * 1.4 }); gWheel.hidden = false; }
      // Keep clear of the size label under a selection: it's the app's own readout.
      if (intent && g.at && !lbl.hidden) T = union(T, rectOf(lbl));
      // Anchored to an edge (the editor's sidebar): sit outside it, level with the target.
      if (g.edge) T = { x: g.edge.x, y: T.y, w: Math.max(0, T.x + T.w - g.edge.x), h: T.h };
      gStep.innerHTML = '';
      gText.innerHTML = g.text;
      gBub.hidden = false;
      placeBubble(T, g.side || 'right', gk, g.order);
    }
    function placeBubble(T, side, gk, order = ['right', 'left', 'bottom', 'top']) {
      const bw = gBub.offsetWidth, bh = gBub.offsetHeight, gap = 14 * gk, m = 8;
      const fits = { right: T.x + T.w + gap + bw < W - m, left: T.x - gap - bw > m, bottom: T.y + T.h + gap + bh < H - m, top: T.y - gap - bh > MENUBAR + m, inside: true };
      let s2 = side;
      if (s2 === 'insidetop') fits.insidetop = T.h > bh + 2 * gap;
      if (s2 !== 'inside' && !fits[s2]) s2 = order.find(x => fits[x]) || 'inside';
      let x, y;
      if (s2 === 'right') { x = T.x + T.w + gap; y = T.y + T.h / 2 - bh / 2; }
      if (s2 === 'left') { x = T.x - gap - bw; y = T.y + T.h / 2 - bh / 2; }
      if (s2 === 'bottom') { x = T.x + T.w / 2 - bw / 2; y = T.y + T.h + gap; }
      if (s2 === 'top') { x = T.x + T.w / 2 - bw / 2; y = T.y - gap - bh; }
      if (s2 === 'inside') { x = T.x + T.w / 2 - bw / 2; y = T.y + T.h / 2 - bh / 2; }
      if (s2 === 'insidetop') { x = T.x + T.w / 2 - bw / 2; y = T.y + gap; }
      const cx = Math.min(Math.max(x, m), W - bw - m), cy = Math.min(Math.max(y, MENUBAR + m), H - bh - m);
      Object.assign(gBub.style, { left: cx + 'px', top: cy + 'px' });
      gBub.dataset.side = s2;
      // Arrow points at the target's middle.
      const arrow = gBub.querySelector('.g-arrow');
      if (s2 === 'left' || s2 === 'right') arrow.style.cssText = `top:${Math.min(Math.max(T.y + T.h / 2 - cy, 14 * gk), bh - 14 * gk)}px;left:''`;
      else if (s2 === 'top' || s2 === 'bottom') arrow.style.cssText = `left:${Math.min(Math.max(T.x + T.w / 2 - cx, 14 * gk), bw - 14 * gk)}px`;
    }

    // ---------- the end of the tour: the screen fades, a big card takes over ----------
    let finaleShown = false;
    function maybeFinale() {
      if (finaleShown) return;
      // Wait until nothing is in progress.
      if (intent || session || (editor && editor.isOpen()) || !cd.hidden || !gClip.hidden || !finder.hidden) return setTimeout(maybeFinale, 700);
      finaleShown = true;
      const fin = document.createElement('div');
      fin.className = 'finale';
      fin.innerHTML = `<div class="finale-card" role="dialog" aria-label="Demo complete">
          <img src="/openshot/icon.svg" alt="" width="84" height="84">
          <h3>That’s OpenShot Y.</h3>
          <p>Even margins while you drag, an editor that hides what’s private, text straight off the screen, and Detect instead of pixel-hunting. All from the menu bar, all one shortcut away.</p>
          <p class="finale-price"><s>$35</s> <b>Free forever</b></p>
          <div class="finale-cta"><a class="btn" href="/openshot/downloads/OpenShot-Y-0.1.1.dmg"><svg aria-hidden="true"><use href="#i-down"/></svg>Download for Mac</a><button type="button" class="btn ghost" data-keep>Keep playing</button></div>
        </div>`;
      stage.append(fin);
      requestAnimationFrame(() => stage.classList.add('done'));
      fin.querySelector('[data-keep]').addEventListener('click', () => { stage.classList.remove('done'); setTimeout(() => fin.remove(), 500); });
    }

    // ---------- “Things to try” (hero only): ticks itself off as you go ----------
    const tourEl = figure.hasAttribute('data-tour') ? document.createElement('ol') : null;
    const doneSet = new Set();
    function done(step) {
      if (doneSet.has(step)) return;
      doneSet.add(step);
      guideSoon();
      if (!tourEl) return;
      const li = tourEl.querySelector(`[data-step="${step}"]`);
      if (li) li.classList.add('done');
      tourEl.dataset.count = `${doneSet.size} of ${TOUR.length}`;
      if (doneSet.size === TOUR.length) setTimeout(maybeFinale, 900);
      tourEl.parentElement.querySelector('.tour-count').textContent = doneSet.size === TOUR.length ? 'All done. That’s OpenShot Y.' : `${doneSet.size} of ${TOUR.length} done`;
    }
    if (tourEl) {
      const wrap = document.createElement('div');
      wrap.className = 'tour';
      wrap.innerHTML = '<p class="tour-h"><b>Try all the features</b><span class="tour-count">0 of 6 done</span></p>';
      tourEl.className = 'tour-list';
      tourEl.innerHTML = TOUR.map(([id, label, k]) => `<li data-step="${id}"><button type="button"><i aria-hidden="true"></i><span>${label}</span>${k ? `<kbd>${k}</kbd>` : ''}</button></li>`).join('');
      tourEl.addEventListener('click', e => {
        const li = e.target.closest('[data-step]');
        if (!li) return;
        const st = li.dataset.step;
        guideOff = false;
        if (st === 'edit' || st === 'redact') { const last = cards[0]?.item || saved[0]; return last ? openEditor(last) : (open('area'), say('First capture something: drag around a card. Then click the pencil on the card in the corner.')); }
        run(st === 'ocr' ? 'ocr' : st);
      });
      wrap.append(tourEl);
      figure.querySelector('.demo-bar').after(wrap);
    }
    if (touch) stage.classList.add('touch');
    syncMenu();
    coach();
    guideReady = true;
    guideSoon();

    // ---------- keyboard (routed here when this screen is the one on screen) ----------
    function key(e, plainAllowed) {
      if (editor && editor.isOpen() && editor.key(e)) return true;
      if (intent) return overlayKey(e);
      if (session && e.key === 'Escape') { endScroll(false); return true; }
      const a = { Digit0: 'allinone', Digit1: 'area', Digit2: 'window', Digit3: 'fullscreen', Digit4: 'scrolling', Digit6: 'ocr', Digit7: 'previous', Digit8: 'timer', Digit9: 'detect' }[e.code];
      if (a && !e.metaKey && !e.ctrlKey && !e.repeat) {
        const combo = e.altKey && e.shiftKey, plain = !e.altKey && !e.shiftKey;
        if (combo || (plain && plainAllowed)) { run(a); return true; }
      }
      // B toggles auto-padding outside the overlay too, where the demo has that button.
      if (e.code === 'KeyB' && plainAllowed && !e.metaKey && !e.ctrlKey && !e.altKey && !e.repeat && cfg.modes.includes('autopad')) { run('autopad'); return true; }
      if (e.key === 'Escape') {
        if (!menu.hidden) { closeMenu(); return true; }
        if (!finder.hidden) { finder.hidden = true; return true; }
        if (pinsEl.lastChild) { pinsEl.lastChild.remove(); return true; }
      }
      return false;
    }
    const visible = () => { const r = stage.getBoundingClientRect(); return Math.max(0, Math.min(r.bottom, innerHeight) - Math.max(r.top, 0)) / r.height; };

    // What demo-editor.js gets to work with.
    const api = { done, scr, windowsEl, W, H, MENUBAR, toast, pin, rectOf, analyze, balanced, areaItem, render, addDesktopIcon, coach, say, touch, onClose() { editor = null; coach(); guideSoon(); }, changed: () => guideSoon() };
    if (cfg.start === 'editor' || cfg.start === 'frames') {
      const io = new IntersectionObserver(es => { if (es.some(e => e.isIntersecting)) { io.disconnect(); requestAnimationFrame(() => cfg.start === 'frames' ? openEditor(...framesSample()) : openEditor(editorSample())); } }, { rootMargin: '200px' });
      io.observe(stage);
    }
    return { stage, key, visible, isHero: figure.classList.contains('hero-clip') };
  }

  // ---------- set up every demo on the page and route keys to the one in view ----------
  for (const fig of document.querySelectorAll('[data-demo-figure]')) instances.push(createDemo(fig));
  let lastPointed = null;
  for (const d of instances) d.stage.addEventListener('pointerenter', () => { lastPointed = d; });
  addEventListener('keydown', e => {
    if (e.target.closest && e.target.closest('input:not([type=checkbox]):not([type=range]), textarea, select, [contenteditable]')) return;
    // The screen under the pointer wins; otherwise the most visible one, then the one nearest the middle.
    const mid = innerHeight / 2, dist = d => { const r = d.stage.getBoundingClientRect(); return Math.abs((r.top + r.bottom) / 2 - mid); };
    const ranked = instances.map(d => ({ d, v: d.visible() })).sort((a, b) => (b.d === lastPointed && b.v > 0.5) - (a.d === lastPointed && a.v > 0.5) || (b.v - a.v) || (dist(a.d) - dist(b.d)));
    const top = ranked[0];
    if (!top) return;
    // Plain keys only for a screen that is mostly in view; ⌥⇧ shortcuts also reach the hero from anywhere.
    let target = top.v > 0.5 ? top.d : null;
    const combo = e.altKey && e.shiftKey && /^Digit\d$/.test(e.code);
    if (!target && combo) target = instances.find(d => d.isHero) || top.d;
    if (target && target.key(e, top.v > 0.5)) e.preventDefault();
  });
})();
