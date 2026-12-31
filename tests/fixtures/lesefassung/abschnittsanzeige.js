// Prüft Anzeige „Abschnitt … von …“ (R82), Tastaturfokus und externe Links der Lesefassung ohne Browser.
// Aufruf: node abschnittsanzeige.js <Pfad zu story-viewer.js> <Fall>
// Der Viewer läuft in einer vm mit nachgebautem Fenster. Sprünge, Scroll-Schritte
// und Zeit steuert der Test selbst; es gibt kein Netz und keine echte Wartezeit.
"use strict";
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");

const KAPITEL = [["kap-a", "A", 1000], ["kap-b", "B", 2000], ["kap-c", "C", 3000], ["kap-d", "D", 4000]];
const ANZEIGE = {
  __top: "Anfang", "kap-a": "Abschnitt 1 von 4: A", "kap-b": "Abschnitt 2 von 4: B",
  "kap-c": "Abschnitt 3 von 4: C", "kap-d": "Abschnitt 4 von 4: D",
};

function knoten(mehr = {}) {
  const hoerer = {};
  return {
    dataset: {}, style: {}, value: "", textContent: "",
    addEventListener(typ, f) { (hoerer[typ] ??= []).push(f); },
    ausloesen(typ, ereignis = { type: typ, preventDefault() {} }) { (hoerer[typ] ?? []).forEach((f) => f(ereignis)); },
    setAttribute() {}, replaceChildren() {}, add() {},
    ...mehr,
  };
}

// Wie in älteren Browsern ohne URL.canParse.
class AeltereURL extends URL {}
AeltereURL.canParse = undefined;

function starten(datei, hash = "") {
  let zeit = 0;
  let naechste = 1;
  const uhren = new Map();
  const setTimeout = (f, ms = 0) => { uhren.set(naechste, { f, ab: zeit + ms }); return naechste++; };
  const clearTimeout = (id) => uhren.delete(id);

  const buch = knoten({ scrollY: 0 });
  buch.scrollTo = ({ top }) => { buch.ziel = top; };
  const fokus = [];
  const fokusziel = (name) => {
    const attribute = {};
    const hoerer = {};
    return {
      get tabIndex() { return Number(attribute.tabindex ?? -1); },
      hasAttribute: (n) => n in attribute,
      setAttribute(n, wert) { attribute[n] = wert; },
      removeAttribute(n) { delete attribute[n]; },
      addEventListener(typ, f) { hoerer[typ] = f; },
      focus(optionen) { fokus.push({ name, tabindex: attribute.tabindex, preventScroll: optionen?.preventScroll }); },
      verlassen() { hoerer.blur?.(); },
    };
  };
  const titelseite = fokusziel("titel");
  const kapitel = KAPITEL.map(([id, titel, oben]) => Object.assign(fokusziel(id), {
    id, textContent: titel, closest: () => null, matches: () => true, querySelector: () => null,
    getBoundingClientRect: () => ({ top: oben - buch.scrollY }),
    // Weich: der Test scrollt selbst. Sonst: sofort am Ziel, wie im Browser.
    scrollIntoView({ behavior }) {
      if (behavior === "smooth") { buch.ziel = oben; return; }
      buch.scrollY = oben;
      buch.ausloesen("scroll");
    },
  }));
  const link = knoten({ getAttribute: () => "#kap-d" });
  const verweise = Object.fromEntries(["http://", "https://n8n.io/", "http://localhost/ueber.html", "mailto:a@example.org"]
    .map((href) => [href, knoten({ href, getAttribute: () => href })]));
  const buchDokument = {
    documentElement: { style: {} },
    body: fokusziel("body"),
    querySelector: (s) => (s === "h1" ? titelseite : null),
    querySelectorAll: (s) => (s === "h2" ? kapitel : s === 'a[href^="#"]' ? [link] : s === "a[href]" ? [link, ...Object.values(verweise)] : []),
    // Wie im Buch: Bei „C“ trägt der Abschnitt die id, die Überschrift steht darin.
    getElementById: (id) => {
      const k = kapitel.find((eintrag) => eintrag.id === id);
      if (id !== "kap-c") return k ?? null;
      return Object.assign(fokusziel("abschnitt-c"), {
        matches: () => false, querySelector: () => k,
        getBoundingClientRect: k.getBoundingClientRect, scrollIntoView: k.scrollIntoView,
      });
    },
  };

  const elemente = {};
  const document = {
    baseURI: "http://localhost/lesen.html",
    querySelector: (s) => (elemente[s] ??= s === "#story-frame"
      ? knoten({ contentWindow: buch, contentDocument: buchDokument }) : knoten()),
  };
  const geoeffnet = [];
  const window = {
    SUPABASE_CONFIG: {}, location: { hash, origin: "http://localhost" }, setTimeout, clearTimeout,
    open: (...angaben) => { geoeffnet.push(angaben); return null; },
  };
  vm.runInNewContext(fs.readFileSync(datei, "utf8"), {
    window, document, console, URL: AeltereURL, AbortController,
    fetch: () => new Promise(() => {}),
    Option: function Option() {},
  }, { filename: datei });
  elemente["#story-frame"].ausloesen("load");

  const auswahl = elemente["#chapter-select"];
  return {
    buch, link, verweise, geoeffnet, fokus, kapitel,
    taste(key, mehr = {}) { auswahl.ausloesen("keydown", { type: "keydown", key, preventDefault() {}, ...mehr }); },
    waehlen(id) { auswahl.value = id; auswahl.ausloesen("change"); },
    zoomen() { elemente["#zoom-in"].ausloesen("click"); },
    scrollen(y) { buch.scrollY = y; buch.ausloesen("scroll"); },
    warten(ms) {
      zeit += ms;
      for (const [id, u] of [...uhren]) if (u.ab <= zeit && uhren.delete(id)) u.f();
    },
    zeigt(id, wann) {
      assert.equal(elemente["#current-section"].textContent, ANZEIGE[id], `Anzeige ${wann}`);
      assert.equal(auswahl.value, id, `Auswahlfeld ${wann}`);
    },
  };
}

// Fährt in Schritten von 16 ms zum Ziel; die Anzeige muss durchgehend das Ziel nennen.
function fahren(v, id) {
  v.zeigt(id, "direkt nach dem Sprung");
  const start = v.buch.scrollY;
  for (let i = 1; i <= 40; i++) {
    v.warten(16);
    v.scrollen(start + ((v.buch.ziel - start) * i) / 40);
    v.zeigt(id, `unterwegs bei ${Math.round(v.buch.scrollY)} px`);
  }
  v.warten(5000);
  v.zeigt(id, "nach dem Sprung");
}

const FAELLE = {
  auswahl(datei) {
    const v = starten(datei);
    v.waehlen("kap-d");
    fahren(v, "kap-d");
    v.waehlen("kap-b");
    fahren(v, "kap-b");
    v.waehlen("__top");
    fahren(v, "__top");
  },
  link(datei) {
    const v = starten(datei);
    v.link.ausloesen("click");
    fahren(v, "kap-d");
  },
  doppelt(datei) {
    const v = starten(datei);
    v.waehlen("kap-d");
    v.scrollen(1100);
    v.warten(100);
    v.waehlen("kap-b");
    fahren(v, "kap-b");
  },
  zoom(datei) {
    const v = starten(datei);
    v.waehlen("kap-d");
    v.scrollen(1100);
    v.zoomen();
    fahren(v, "kap-d");
  },
  eingriff(datei) {
    for (const typ of ["wheel", "touchstart", "pointerdown", "keydown"]) {
      const v = starten(datei);
      v.waehlen("kap-d");
      v.scrollen(1100);
      v.buch.ausloesen(typ);
      v.zeigt("kap-a", `nach ${typ}`);
      v.scrollen(2100);
      v.zeigt("kap-b", `beim Scrollen nach ${typ}`);
    }
  },
  scrollen(datei) {
    const v = starten(datei);
    v.zeigt("__top", "am Anfang");
    const pruefen = () => [[859, "__top"], [860, "kap-a"], [1860, "kap-b"], [3900, "kap-d"], [2900, "kap-c"], [0, "__top"]]
      .forEach(([y, id]) => { v.scrollen(y); v.zeigt(id, `sofort bei ${y} px`); });
    pruefen();
    v.waehlen("kap-c");
    v.scrollen(3000);
    v.warten(400);
    pruefen();
  },
  fokus(datei) {
    const v = starten(datei);
    v.waehlen("kap-d");
    assert.deepEqual(v.fokus, [{ name: "kap-d", tabindex: "-1", preventScroll: true }], "Fokus nach der Auswahl");
    fahren(v, "kap-d");
    v.kapitel[3].verlassen();
    assert.equal(v.kapitel[3].hasAttribute("tabindex"), false, "tabindex nach dem Verlassen");
    v.waehlen("__top");
    assert.equal(v.fokus.at(-1).name, "titel", "Fokus am Anfang");
    fahren(v, "__top");
    v.link.ausloesen("click");
    assert.equal(v.fokus.at(-1).name, "kap-d", "Fokus nach einem Link im Buch");
    fahren(v, "kap-d");
  },
  pfeiltasten(datei) {
    const v = starten(datei);
    for (const id of ["kap-a", "kap-b"]) {
      v.taste("ArrowDown");
      v.waehlen(id);
      assert.equal(v.fokus.length, 0, `Fokus bleibt beim Durchblättern in der Liste (${id})`);
    }
    v.taste("Enter");
    assert.deepEqual(v.fokus.map((f) => f.name), ["kap-b"], "Eingabetaste setzt den Fokus auf das Kapitel");
    fahren(v, "kap-b");
    v.taste("Enter");
    assert.equal(v.fokus.length, 1, "Eingabetaste ohne neue Wahl ändert nichts");
    v.taste("ArrowUp");
    v.waehlen("kap-a");
    fahren(v, "kap-a");
    v.scrollen(4000);
    v.zeigt("kap-d", "nach dem Weiterscrollen");
    v.taste("Enter");
    assert.equal(v.fokus.at(-1).name, "kap-a", "Fokus auf dem gewählten Kapitel");
    assert.equal(v.buch.ziel, 1000, "Eingabetaste bringt das gewählte Kapitel wieder in den Blick");
    fahren(v, "kap-a");
    v.taste("ArrowDown", { altKey: true });
    v.taste("ArrowDown");
    v.taste("Enter");
    v.waehlen("kap-c");
    assert.equal(v.fokus.at(-1).name, "kap-c", "Fokus nach der Wahl in der aufgeklappten Liste");
  },
  extern(datei) {
    const v = starten(datei);
    const klick = (href) => {
      let verhindert = false;
      v.verweise[href].ausloesen("click", { type: "click", preventDefault() { verhindert = true; } });
      return verhindert;
    };
    assert.equal(klick("https://n8n.io/"), true, "Der Rahmen lädt die fremde Seite nicht");
    assert.deepEqual(v.geoeffnet, [["https://n8n.io/", "_blank", "noopener"]], "neuer Tab mit noopener");
    assert.equal(klick("http://localhost/ueber.html"), false, "eigene Seite unverändert");
    assert.equal(klick("mailto:a@example.org"), false, "E-Mail-Adresse unverändert");
    v.link.ausloesen("click");
    assert.equal(v.geoeffnet.length, 1, "nur der externe Link öffnet einen Tab");
    fahren(v, "kap-d");
  },
  sprungmarke(datei) {
    const v = starten(datei, "#kap-c");
    v.zeigt("kap-c", "nach dem Laden mit Sprungmarke");
  },
};

const [datei, fall] = process.argv.slice(2);
if (!datei || !Object.hasOwn(FAELLE, fall)) {
  console.error(`Aufruf: node abschnittsanzeige.js <story-viewer.js> <${Object.keys(FAELLE).join("|")}>`);
  process.exit(2);
}
try {
  FAELLE[fall](datei);
  console.log(`OK: ${fall}`);
} catch (fehler) {
  console.error(`FEHLER ${fall}: ${fehler.stack}`);
  process.exit(1);
}
