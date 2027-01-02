// Handy-Ringbuch: teilt den Buchtext in Seiten für diesen Bildschirm und blättert sie um.
// Die Seite index.html daneben erzeugt scripts/web/build_ringbuch.py aus der Buchfassung (docs/RINGBUCH.md).
// Keine Bibliothek, keine fremden Server. Im Browser gemerkt: Ton, Lautstärke, Schriftgröße und, wenn eingeschaltet, die Lesestelle.
document.documentElement.classList.add('js');
document.addEventListener('DOMContentLoaded', () => {
const $ = i => document.getElementById(i), view = $('view'), book = $('book'), still = matchMedia('(prefers-reduced-motion: reduce)');
const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };
const merk = { get(k) { try { return localStorage.getItem('ringbuch-' + k); } catch { return null; } }, set(k, v) { try { localStorage.setItem('ringbuch-' + k, v); } catch {} }, weg(k) { try { localStorage.removeItem('ringbuch-' + k); } catch {} } };
const plan = JSON.parse($('plan').textContent);
const FARBE = ['#1d6f8c', '#2b7f8f', '#0c756e', '#8f6100', '#3f55bd'], PAPIER = ['#eaf3f7', '#e9f4f5', '#e8f5f3', '#fbf4e4', '#eceffa'], LINIE = ['#b3cfdb', '#b2d3d8', '#b0d6d1', '#d9c79c', '#bcc5e6'];
const PFEIL = '<svg viewBox="0 0 20 20" aria-hidden="true"><path d="m7.500 4 6 6-6 6"/></svg>';

// ---- Kapitel: Deckel, Registerblätter, Geschichten, Schlussblatt. Seiten entstehen erst bei Bedarf.
const kapitel = [{ art: 'deckel', id: 'deckel', name: 'Antippen oder wischen' }];
plan.forEach((r, i) => {
  kapitel.push({ art: 'register', id: 'register-' + r.nr, reg: i, name: `Register ${r.nr}: ${r.name}` });
  for (const g of r.geschichten) kapitel.push({ art: 'geschichte', id: g.id, reg: i, nr: g.nr, name: g.titel, quelle: $(g.id) });
});
kapitel.push({ art: 'ende', id: 'ende', name: 'Letztes Blatt' });
const deckelblatt = $('deckel');
const wo = id => kapitel.findIndex(k => k.id === id);
$('quelle').remove(); // Text steckt jetzt in kapitel[].quelle

function zeile(g) {
  const b = el('button', 'zeile'); b.append(el('span', '', g.nr), el('span', '', g.titel));
  b.insertAdjacentHTML('beforeend', PFEIL); b.dataset.ziel = g.id;
  return b;
}
function blatt(links, rechts, papier) {
  const b = el('section', 'blatt'), t = el('div', 'text'), f = el('div', 'fuss'); if (papier) b.style.setProperty('--papier', papier);
  f.append(el('span', '', links), el('b', '', rechts)); b.append(t, f); return b;
}
// Verteilt einen Knoten auf Seiten. Liefert den Rest, der nicht mehr passt, sonst null.
const GANZ = '.bezug,figure,svg,h2,h3,.who,.reg,img,.n,.codebox-head,.drafttasks-head,.scene-time,.zl';
function fuelle(ziel, k, passt) {
  ziel.append(k); if (passt()) return null;
  if (k.nodeType === 3) {
    const w = k.data.match(/\s*\S+(?:\s+$)?/g) || []; let a = 0, z = w.length - 1;
    while (a < z) { const m = (a + z + 1) >> 1; k.data = w.slice(0, m).join(''); if (passt()) a = m; else z = m - 1; }
    // keine einzelnen Wörter auf der nächsten Seite
    while (a > 14 && !k.nextSibling && w.slice(a).join('').length < 45) a--;
    if (a < 5 && w.length > 5) a = 0;
    const rest = document.createTextNode(w.slice(a).join('').trimStart());
    if (a) k.data = w.slice(0, a).join(''); else k.remove();
    return rest;
  }
  if (k.nodeName === 'BR') { k.remove(); return null; } // der Seitenwechsel ersetzt den Umbruch
  if (k.nodeType !== 1 || k.matches(GANZ)) { k.remove(); return k; }
  const kinder = [...k.childNodes]; k.replaceChildren();
  for (let i = 0; i < kinder.length; i++) {
    const r = fuelle(k, kinder[i], passt); if (!r) continue;
    const rest = k.cloneNode(false); rest.removeAttribute('id'); rest.append(r, ...kinder.slice(i + 1));
    const last = k.lastElementChild;
    if (!k.textContent.trim() || (last && last === k.lastChild && last.matches('.who,.n,.codebox-head,.drafttasks-head'))) { rest.prepend(...k.childNodes); k.remove(); return rest; }
    rest.classList.add('cont'); return rest;
  }
  return null;
}
const laenge = e => e.textContent.replace(/\s+/g, '').length; // ohne Leerraum, der am Seitenwechsel entfällt
let schrift = +merk.get('schrift') || 17, bau = 0;
function seiten(ki) {
  const k = kapitel[ki]; if (k.bau === bau) return k.seiten; k.bau = bau;
  if (k.art === 'deckel') return k.seiten = [{ e: deckelblatt, a: 0 }];
  if (k.art === 'register') {
    const r = plan[k.reg], b = blatt('Die Fahrt zum Kunden', 'Register ' + r.nr, PAPIER[k.reg]), t = b.firstChild;
    b.classList.add('register'); b.style.setProperty('--f', FARBE[k.reg]); b.style.setProperty('--l', LINIE[k.reg]); t.classList.add('roll');
    t.append(el('div', 'nr serif', r.nr), el('h2', '', r.name), ...r.geschichten.map(zeile)); return k.seiten = [{ e: b, a: 0 }];
  }
  if (k.art === 'ende') {
    const b = blatt('Die Fahrt zum Kunden', 'Stand v' + document.body.dataset.version, '#eef3f5'), t = b.firstChild; t.classList.add('roll');
    const p = el('p'), a = el('a', '', 'Das ganze Buch auf der Webseite lesen'); a.href = '../buch.html'; p.append(a);
    t.append(el('h2', '', 'Ende von Teil 1'), el('p', '', 'Realer Bezug und Anhang stehen im Inhalt, unten nach den Geschichten.'), p);
    return k.seiten = [{ e: b, a: 0 }];
  }
  const aus = [], teile = [...k.quelle.cloneNode(true).childNodes].flatMap(n => n.nodeName === 'DIV' && !n.className ? [...n.childNodes] : [n]); let zeichen = 0, b, t;
  const neu = () => { b = blatt('Die Fahrt zum Kunden', ''); b.style.visibility = 'hidden'; book.append(b); t = b.firstChild; aus.push({ e: b, a: zeichen }); };
  const passt = () => t.scrollHeight <= t.clientHeight + 1; neu();
  while (teile.length) {
    const r = fuelle(t, teile.shift(), passt); if (!r) continue;
    if (r.matches?.('figure') && t.lastElementChild?.matches('h2')) { // Bild bleibt bei der Überschrift: kleiner, notfalls Unterschrift auf die nächste Seite
      t.append(r); const svg = r.querySelector('svg'), cap = r.querySelector('figcaption');
      const kleiner = () => { const h = svg.getBoundingClientRect().height - (t.scrollHeight - t.clientHeight) - 1; if (h < 96) return false; svg.style.height = h + 'px'; return passt(); };
      if (kleiner()) continue;
      if (cap) { cap.remove(); if (passt() || kleiner()) { const f = r.cloneNode(false); f.classList.add('cont'); f.append(cap); teile.unshift(f); zeichen += laenge(t); neu(); continue; } r.append(cap); }
      r.remove();
    }
    if (!t.childNodes.length) { t.append(r); t.classList.add('roll'); if (!teile.length) break; zeichen += laenge(t); neu(); continue; }
    const mit = []; while (t.lastElementChild?.matches('h2,h3,.reg') && t.children.length > 1) { mit.unshift(t.lastElementChild); t.lastElementChild.remove(); }
    zeichen += laenge(t); teile.unshift(...mit, r); neu();
  }
  aus.forEach((s, i) => { s.e.lastChild.lastChild.textContent = `${k.nr} · ${i + 1}/${aus.length}`; s.e.remove(); s.e.style.visibility = ''; });
  return k.seiten = aus;
}

// ---- Feste Teile: Papierstapel, Registerreiter, Ringe, bewegtes Blatt aus Streifen
const stapel = el('div', 'stapel'), schatten = el('div', 'schatten'), ringe = el('div', 'ringe'), dreh = el('div', 'dreh'); let reiter = [];
reiter = plan.map((r, i) => { const b = el('button', 'tab', r.nr); b.style.cssText = `background:${FARBE[i]};top:calc(${i} * 19% + 2%);height:18%`; b.dataset.ziel = 'register-' + r.nr; b.tabIndex = -1; b.setAttribute('aria-hidden', 'true'); return b; });
ringe.innerHTML = [30, 70].map(p => `<svg style="position:absolute;left:0;top:calc(${p}% - 22px);width:50px;height:30px" viewBox="0 0 50 30" aria-hidden="true"><path d="M2 22C8 2 28 2 33 22" fill="none" stroke="#5b6b73" stroke-width="7" stroke-linecap="round"/><path d="M2 21.500C8 1.500 28 1.500 33 21.500" fill="none" stroke="#d5dee2" stroke-width="4" stroke-linecap="round"/></svg>`).join('');
const NS = 8, streifen = []; dreh.style.display = 'none';
{ let h = dreh; for (let i = 0; i < NS; i++) { const d = el('div', 'streif'), v = el('div', 'vorn'), r = el('div', 'hinten'), dv = el('div', 'dunkel'), dr = el('div', 'dunkel'); r.append(dr); d.append(v, r); h.append(d); h = d; streifen.push({ d, v, r, dv, dr }); } }

let ort = { k: 0, s: 0 }, W = 0, lauf = 0, zug = null, bereit = false, geladen = null;
const S = o => seiten(o.k)[o.s].e;
function nachbar(o, dir) {
  if (dir > 0) return o.s + 1 < seiten(o.k).length ? { k: o.k, s: o.s + 1 } : o.k + 1 < kapitel.length ? { k: o.k + 1, s: 0 } : null;
  return o.s ? { k: o.k, s: o.s - 1 } : o.k ? { k: o.k - 1, s: seiten(o.k - 1).length - 1 } : null;
}
function zeige(o) { // ein ruhendes Blatt
  dreh.style.display = 'none'; geladen = null; schatten.style.opacity = 0; for (const s of streifen) s.v.replaceChildren();
  const deckel = kapitel[o.k].art === 'deckel', e = S(o);
  book.replaceChildren(...deckel ? [e] : [stapel, ...reiter, e, schatten, ringe, dreh]);
  reiter.forEach((b, i) => b.classList.toggle('an', kapitel[o.k].reg === i));
}
function lade(oben, unten) { // oben wird bewegt, unten liegt
  geladen = [oben, unten]; const e = S(oben), u = S(unten), karton = kapitel[oben.k].art === 'deckel';
  book.replaceChildren(stapel, ...reiter, u, schatten, ringe, dreh);
  const l = karton ? 0 : 4, w = (W - (karton ? 8 : 22)) / NS; dreh.style.cssText = `left:${l}px;top:0;height:100%;width:${w * NS}px`;
  streifen.forEach((s, i) => {
    s.d.style.width = w + 'px'; s.d.style.left = i ? w + 'px' : 0; const c = e.cloneNode(true); c.removeAttribute('id'); if (karton) c.id = 'deckel';
    c.style.width = w * NS + 'px'; c.style.setProperty('left', -i * w + 'px', 'important'); c.setAttribute('aria-hidden', 'true');
    s.v.replaceChildren(c, s.dv); s.r.classList.toggle('karton', karton); s.r.style.background = karton ? '#123b4e' : '';
  });
  dreh.karton = karton; ringe.style.zIndex = karton ? 1 : '';
}
function male(p) { // p: 0 liegt rechts, 1 ist umgeblättert
  const c = dreh.karton ? 0 : 58 * Math.sin(Math.PI * p), g = -180 * p + c * .5, d = -c / (NS - 1);
  dreh.style.transform = `perspective(1500px) rotateY(${g}deg)`;
  streifen.forEach((s, i) => { if (i) s.d.style.transform = `rotateY(${d}deg)`; s.dv.style.opacity = s.dr.style.opacity = .34 * Math.abs(Math.sin((g + d * i) * Math.PI / 180)); });
  schatten.style.opacity = Math.sin(Math.PI * Math.min(1, p * 1.0)) * (p < .5 ? 1 : .6);
}
function beschrifte() {
  const k = kapitel[ort.k], n = seiten(ort.k).length;
  $('where').replaceChildren(...k.art === 'geschichte' ? [el('b', '', k.name + ' '), el('span', '', `Seite ${ort.s + 1} von ${n}`)] : k.art === 'register' ? [el('b', '', plan[k.reg].name + ' '), el('span', '', 'Register ' + plan[k.reg].nr)] : [el('span', '', k.name)]);
  $('prev').disabled = !nachbar(ort, -1); $('next').disabled = !nachbar(ort, 1);
  if ($('stelle').checked) merkeStelle();
  if (location.hash.slice(1) !== k.id) try { history.replaceState(null, '', '#' + k.id); } catch {}
}
// Die Lesestelle wird nur gemerkt, wenn der Schalter im Menü an ist; ohne Eintrag ist er aus.
const stelle = () => ort.a ?? seiten(ort.k)[ort.s].a; // ort.a: Stelle vor einem neuen Umbruch, gilt bis zum nächsten Blättern
const merkeStelle = () => merk.set('stelle', JSON.stringify([kapitel[ort.k].id, stelle()]));
$('stelle').checked = merk.get('stelle') !== null;
$('stelle').addEventListener('change', () => { if ($('stelle').checked) merkeStelle(); else merk.weg('stelle'); });
const ease = x => x < .5 ? 2 * x * x : 1 - (2 - 2 * x) ** 2 / 2;
function gleite(von, bis, fertig) {
  if (still.matches) { fertig(); return; }
  const ms = Math.max(160, (dreh.karton ? 900 : 720) * Math.abs(bis - von)), f = von > 0 && von < 1 ? x => 1 - (1 - x) ** 2 : ease; let t0;
  const schritt = t => { t0 ??= t; const x = Math.min(1, (t - t0) / ms); male(von + (bis - von) * f(x)); if (x < 1) lauf = requestAnimationFrame(schritt); else { lauf = 0; fertig(); } };
  lauf = requestAnimationFrame(schritt);
}
function nach(z) { // zu einem beliebigen Blatt, mit einer Bewegung
  if (!bereit || lauf || zug || !z || (z.k === ort.k && z.s === ort.s)) return;
  const vor = z.k > ort.k || (z.k === ort.k && z.s > ort.s), alt = ort; ort = z; beschrifte(); klang(1, !alt.k || !z.k);
  if (still.matches) { zeige(z); return; }
  vor ? lade(alt, z) : lade(z, alt); male(vor ? 0 : 1); gleite(vor ? 0 : 1, vor ? 1 : 0, () => zeige(z));
}
const geh = dir => nach(nachbar(ort, dir));
function zu(id) { const k = wo(id); if (k >= 0) nach({ k, s: 0 }); }

function aufbau() {
  const w = view.clientWidth, h = view.clientHeight; if (!w || !h || !bereit) return;
  cancelAnimationFrame(lauf); lauf = 0; zug = null;
  const a = ort.a ?? kapitel[ort.k].seiten?.[ort.s]?.a ?? 0;
  W = Math.min(w - 10, 640); book.style.width = W + 'px'; book.style.left = (w - W) / 2 + 'px';
  document.documentElement.style.setProperty('--fs', schrift + 'px'); book.style.setProperty('--bild', Math.round(h * (h < 480 ? .3 : .46)) + 'px');
  bau++; book.replaceChildren(); const s = seiten(ort.k); let i = s.length - 1; while (i && s[i].a > a) i--;
  ort = { k: ort.k, s: i, a }; zeige(ort); beschrifte();
}

// ---- Geräusch: im Browser erzeugt, keine Tondatei
let ctx = null, ton = merk.get('ton') !== 'aus', laut = +(merk.get('laut') ?? 50) || 50; // laut: 5 bis 100, 50 = normal
const zeigTon = () => { $('ton').setAttribute('aria-pressed', ton); $('laut').value = ton ? laut : 0; $('lautwert').textContent = ton ? laut + ' %' : 'aus'; $('laut').setAttribute('aria-valuetext', $('lautwert').textContent); }; zeigTon();
const staerke = () => (laut / 50) ** 1.2;
function wecke() { try { ctx ??= new (window.AudioContext || window.webkitAudioContext)(); if (ctx.state === 'suspended') ctx.resume().catch(() => {}); } catch {} }
function rascheln(c, wann, len, karton) {
  const n = Math.ceil(c.sampleRate * len), buf = c.createBuffer(1, n, c.sampleRate), x = buf.getChannelData(0); let g = 0, glatt = 0;
  for (let i = 0; i < n; i++) {
    const u = i / n, env = Math.sin(Math.PI * Math.min(1, u * 1.05)) ** 1.4 * (.55 + .45 * Math.sin(u * 9 + 1) ** 2);
    if (Math.random() < 140 * (.4 + env) / c.sampleRate) g = .35 + Math.random() * .65;
    g *= 1 - 190 / c.sampleRate; glatt += (g - glatt) * .02; x[i] = (Math.random() * 2 - 1) * env * (.22 + glatt);
  }
  const s = c.createBufferSource(), hp = c.createBiquadFilter(), bp = c.createBiquadFilter(), v = c.createGain(); s.buffer = buf;
  hp.type = 'highpass'; hp.frequency.value = karton ? 250 : 750; bp.type = 'bandpass'; bp.Q.value = .6;
  const lo = karton ? 500 : 1700, hi = karton ? 1100 : 4300; bp.frequency.setValueAtTime(lo, wann); bp.frequency.linearRampToValueAtTime(hi, wann + len * .5); bp.frequency.linearRampToValueAtTime(lo * .9, wann + len);
  v.gain.value = (karton ? .7 : .5) * staerke(); s.connect(hp).connect(bp).connect(v).connect(c.destination); s.start(wann);
}
function klang(teil, karton) { if (!ton) return; wecke(); if (ctx) rascheln(ctx, ctx.currentTime + .02, Math.max(.22, .65 * teil), karton); }
$('ton').addEventListener('click', () => { ton = !ton; zeigTon(); merk.set('ton', ton ? 'an' : 'aus'); if (ton) klang(.7, false); else if (ctx) { ctx.close(); ctx = null; } });

$('laut').addEventListener('input', () => { const v = +$('laut').value; ton = v > 0; if (ton) { laut = v; merk.set('laut', v); } merk.set('ton', ton ? 'an' : 'aus'); zeigTon(); });
$('laut').addEventListener('change', () => klang(.7, false)); // Hörprobe beim Loslassen

// ---- Bedienung: Wischen mit dem Finger, Tippen am Rand, Tasten, Knöpfe
view.addEventListener('pointerdown', e => { if (!bereit || lauf || zug || !e.isPrimary || e.button) return; zug = { id: e.pointerId, x: e.clientX, y: e.clientY, t: 0, dir: 0, wann: e.timeStamp, maus: e.pointerType === 'mouse', ziel: e.target }; });
view.addEventListener('pointermove', e => {
  if (!zug || e.pointerId !== zug.id || zug.maus) return; const dx = e.clientX - zug.x;
  if (!zug.dir) { if (Math.abs(dx) < 9 || Math.abs(dx) < Math.abs(e.clientY - zug.y)) return; const d = dx < 0 ? 1 : -1, z = nachbar(ort, d); if (!z) return; zug.dir = d; zug.z = z; try { view.setPointerCapture(e.pointerId); } catch {} if (!still.matches) d > 0 ? lade(ort, z) : lade(z, ort); }
  zug.t = Math.min(.98, Math.max(0, -dx * zug.dir / (W * .85))); if (!still.matches) male(zug.dir > 0 ? zug.t : 1 - zug.t);
});
function los(e, abbruch) {
  if (!zug || e.pointerId !== zug.id) return; const z = zug; zug = null;
  if (!z.dir) {
    if (abbruch || Math.hypot(e.clientX - z.x, e.clientY - z.y) > 8 || z.ziel.closest('button,a') || String(getSelection())) return;
    geh(e.clientX < view.clientWidth * .35 ? -1 : 1); return;
  }
  const vor = z.dir > 0, stand = vor ? z.t : 1 - z.t, schnell = z.t > .05 && e.timeStamp - z.wann < 350;
  if (!abbruch && (z.t > .3 || schnell)) { const alt = ort; ort = z.z; beschrifte(); klang(1 - z.t, !alt.k || !ort.k); gleite(stand, vor ? 1 : 0, () => zeige(ort)); }
  else gleite(stand, vor ? 0 : 1, () => zeige(ort));
}
view.addEventListener('pointerup', e => los(e, false)); view.addEventListener('pointercancel', e => los(e, true));
view.addEventListener('click', e => { const b = e.target.closest('[data-ziel]'); if (b) zu(b.dataset.ziel); });
$('prev').addEventListener('click', () => geh(-1)); $('next').addEventListener('click', () => geh(1));
addEventListener('keydown', e => {
  if ($('inhalt').open || $('fenster').open || e.altKey || e.ctrlKey || e.metaKey) return;
  const d = { ArrowRight: 1, PageDown: 1, ArrowLeft: -1, PageUp: -1 }[e.key]; if (d) { e.preventDefault(); geh(d); }
});
addEventListener('hashchange', () => { const id = location.hash.slice(1); if (!imVerlauf() && id !== kapitel[ort.k].id) zu(id); }); // nicht beim Eintrag eines geschlossenen Fensters

// ---- Inhalt und Einstellungen
const dlg = $('inhalt');
plan.forEach((r, i) => { const h = el('h3', '', `${r.nr} ${r.name}`); $('liste').append(h, ...r.geschichten.map(zeile)); });
$('menue').addEventListener('click', () => dlg.showModal()); $('zu').addEventListener('click', () => dlg.close());
dlg.addEventListener('click', e => { const b = e.target.closest('[data-ziel]'); if (b) { dlg.close(); zu(b.dataset.ziel); } else if (e.target === dlg && e.clientY < dlg.getBoundingClientRect().top) dlg.close(); });
for (const i of document.querySelectorAll('[name=schrift]')) { i.checked = +i.value === schrift; i.addEventListener('change', () => { schrift = +i.value; merk.set('schrift', schrift); aufbau(); }); }

// ---- Fenster über dem Ringbuch: Systemlandschaft und Abschnitte aus dem Anhang sind Seiten der Webseite. Ohne JavaScript ein normaler Link.
// Beim Öffnen entsteht ein Eintrag im Verlauf, damit die Zurück-Taste das Fenster schließt. Links im Fenster ersetzen die Seite ohne eigenen Eintrag.
const fenster = $('fenster'), hinweis = $('fenster-hinweis'), imVerlauf = () => history.state?.fenster === true;
let danach = null; // was nach dem Schließen folgt, zum Beispiel der Sprung in eine Geschichte
if (imVerlauf()) history.back(); // neu geladen, während das Fenster offen war
const abgeschlossen = () => { const f = danach; danach = null; f?.(); };
const titel = d => d.querySelector('main.landschaft') ? 'Systemlandschaft' : d.querySelector('main h2')?.textContent.trim();
const decodiert = t => { try { return decodeURIComponent(t); } catch { return t; } };
function eingerichtet(f) { // nach jedem Laden: ohne Kopf und Fuß der Webseite; false, wenn nicht die erwartete Seite kam
  try {
    const w = f.contentWindow, d = f.contentDocument; if (!d.querySelector('main')) return false;
    const s = d.createElement('style'); s.textContent = '.site-header,.statisch-nav,.statisch-kopf,body>footer{display:none}'; d.head.append(s);
    f.title = $('ft').textContent = titel(d) || 'Anhang';
    d.addEventListener('keydown', e => { if (e.key === 'Escape' && !e.defaultPrevented) { e.preventDefault(); fenster.close(); } });
    d.addEventListener('click', e => {
      const l = e.target.closest('a[href]'); if (!l || e.defaultPrevented || e.ctrlKey || e.metaKey || e.shiftKey) return;
      const g = l.pathname.match(/\/geschichten\/([\w-]+)\.html$/), selbst = l.origin === location.origin, k = g ? wo(g[1]) : -1;
      if (k >= 0 && (selbst || l.hostname === 'berndmarnau.de')) { e.preventDefault(); if (k !== ort.k) danach = () => zu(g[1]); fenster.close(); } // Geschichten im Ringbuch
      else if (selbst && (g || l.pathname === w.location.pathname)) { e.preventDefault(); hinweis.querySelector('a').href = l.href; w.location.replace(l.href); } // Anhang und Landschaft im Fenster
      else { l.target = '_blank'; l.rel = 'noopener'; } // alles andere in einem neuen Tab
    });
    d.getElementById(decodiert(w.location.hash.slice(1)))?.scrollIntoView();
    return true;
  } catch { return false; } // kein Netz: der Browser zeigt seine eigene Fehlerseite
}
document.addEventListener('click', e => {
  const a = e.target.closest('a[data-fenster]'); if (!a || e.ctrlKey || e.metaKey || e.shiftKey) return;
  e.preventDefault(); dlg.close(); const f = el('iframe');
  f.title = $('ft').textContent = a.pathname.includes('/geschichten/') ? a.textContent : 'Systemlandschaft'; f.src = a.href;
  hinweis.hidden = true; hinweis.querySelector('a').href = a.href;
  f.addEventListener('load', () => { const gut = eingerichtet(f); f.hidden = !gut; hinweis.hidden = gut; if (!gut) f.title = $('ft').textContent = 'Seite nicht geladen'; });
  fenster.append(f); try { history.pushState({ fenster: true }, ''); } catch {} fenster.showModal();
});
$('fenster-zu').addEventListener('click', () => fenster.close());
fenster.addEventListener('close', () => { fenster.querySelector('iframe')?.remove(); if (imVerlauf()) history.back(); else abgeschlossen(); });
addEventListener('popstate', () => {
  if (imVerlauf()) { if (!fenster.open) history.back(); return; } // Vorwärts nach dem Schließen: Eintrag ohne Fenster wieder verlassen
  if (fenster.open) fenster.close(); else abgeschlossen();
});

// ---- Start: gemerkte Stelle oder Adresse öffnen, sobald die Schriften da sind
let start = null; try { start = JSON.parse(merk.get('stelle')); } catch {}
if (location.hash.length > 1 && wo(location.hash.slice(1)) >= 0 && start?.[0] !== location.hash.slice(1)) start = [location.hash.slice(1), 0];
if (start && wo(start[0]) >= 0) ort = { k: wo(start[0]), s: 0, a: +start[1] || 0 };
const schriften = ['700 20px Fraunces', '400 16px "Work Sans"', '700 16px "Work Sans"', '400 16px "IBM Plex Mono"', '500 16px "IBM Plex Mono"'].map(f => document.fonts.load(f));
const fertig = Promise.all(schriften).catch(() => {}); let spaet = false;
Promise.race([fertig, new Promise(r => setTimeout(() => { spaet = true; r(); }, 3000))]).then(() => {
  $('warten').remove(); bereit = true; aufbau(); if (spaet) fertig.then(aufbau); const beob = new ResizeObserver(aufbau); beob.observe(view);
});
});
