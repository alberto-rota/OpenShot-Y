// The feature rail on the left: shows which feature is on screen, how far through them you are,
// and jumps to any of them. Built from the sections marked with data-nav in index.html.
(() => {
  const secs = [...document.querySelectorAll('.feature[data-nav]')];
  if (!secs.length) return;
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const p2 = n => String(n).padStart(2, '0');

  const nav = document.createElement('nav');
  nav.className = 'fnav';
  nav.setAttribute('aria-label', 'Features');
  nav.innerHTML = `<p class="fnav-count" aria-hidden="true"><b>01</b><span>/ ${p2(secs.length)}</span></p>
    <div class="fnav-body"><div class="fnav-track"><i class="fnav-fill"></i></div><i class="fnav-sel" aria-hidden="true"></i>
      <ol>${secs.map((s, i) => `<li><a href="#${s.id}"><span class="fnav-n">${p2(i + 1)}</span><span class="fnav-l">${s.dataset.nav}</span></a></li>`).join('')}</ol></div>`;
  document.body.append(nav);
  const items = [...nav.querySelectorAll('li')], links = items.map(li => li.querySelector('a'));
  const count = nav.querySelector('.fnav-count b'), sel = nav.querySelector('.fnav-sel'), fill = nav.querySelector('.fnav-fill');

  // Below the sticky top bar, so a feature's screen lands fully in view.
  const topGap = () => (document.querySelector('.topbar')?.getBoundingClientRect().bottom || 0) + 10;

  let current = -1;
  function setCurrent(i) {
    if (i === current) return;
    current = i;
    items.forEach((li, j) => li.classList.toggle('on', j === i));
    links.forEach((a, j) => (j === i ? a.setAttribute('aria-current', 'true') : a.removeAttribute('aria-current')));
    count.textContent = p2(i + 1);
    count.classList.remove('flip'); void count.offsetWidth; count.classList.add('flip');
    placeSel();
  }
  // Hug the cards: the same gap from their left edge whatever the window width.
  const GAP = 32;
  function placeNav() {
    const card = secs[0].querySelector('.feature-in');
    if (!card || !nav.offsetWidth) return;
    nav.style.left = Math.max(16, Math.round(card.getBoundingClientRect().left - nav.offsetWidth - GAP)) + 'px';
  }
  function placeSel() {
    const a = links[current];
    if (!a) return;
    sel.style.transform = `translateY(${a.offsetTop}px)`;
    sel.style.width = a.offsetWidth + 'px';
  }

  let raf = 0;
  function update() {
    raf = 0;
    const vh = innerHeight, mid = vh * 0.5;
    const rects = secs.map(s => s.getBoundingClientRect());
    const first = rects[0], last = rects[rects.length - 1];
    // Shown while a feature fills the middle of the window.
    nav.classList.toggle('on', first.top < vh * 0.55 && last.bottom > vh * 0.45);
    // Current: the section that holds the middle of the window, or the nearest one to it.
    let best = 0, bestD = Infinity;
    rects.forEach((r, i) => { const d = r.top <= mid && r.bottom >= mid ? 0 : Math.min(Math.abs(r.top - mid), Math.abs(r.bottom - mid)); if (d < bestD) { bestD = d; best = i; } });
    setCurrent(best);
    // The track fills from the first feature's middle to the last one's.
    const a = first.top + first.height / 2, b = last.top + last.height / 2;
    fill.style.setProperty('--p', Math.min(1, Math.max(0, (mid - a) / (b - a))).toFixed(4));
  }
  const soon = () => { if (!raf) raf = requestAnimationFrame(update); };
  addEventListener('scroll', soon, { passive: true });
  addEventListener('resize', () => { soon(); placeSel(); placeNav(); });
  document.fonts?.ready.then(() => { placeSel(); placeNav(); });
  update();
  placeNav();

  nav.addEventListener('click', e => {
    const a = e.target.closest('a');
    if (!a) return;
    e.preventDefault();
    const s = document.getElementById(a.hash.slice(1));
    const y = scrollY + s.getBoundingClientRect().top - topGap();
    scrollTo({ top: y, behavior: reduce ? 'auto' : 'smooth' });
    history.replaceState(null, '', a.hash);
    // Keyboard users carry on from the section they jumped to.
    s.setAttribute('tabindex', '-1');
    s.focus({ preventScroll: true });
  });
})();
