// Prüft die Anzeige „Abschnitt … von …“ der Lesefassung ohne Browser (R82).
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

function starten(datei, hash = "") {
  let zeit = 0;
  let naechste = 1;
  const uhren = new Map();
  const setTimeout = (f, ms = 0) => { uhren.set(naechste, { f, ab: zeit + ms }); return naechste++; };
  const clearTimeout = (id) => uhren.delete(id);

  const buch = knoten({ scrollY: 0 });
  buch.scrollTo = ({ top }) => { buch.ziel = top; };
  const kapitel = KAPITEL.map(([id, titel, oben]) => ({
    id, textContent: titel, closest: () => null,
    getBoundingClientRect: () => ({ top: oben - buch.scrollY }),
    // Weich: der Test scrollt selbst. Sonst: sofort am Ziel, wie im Browser.
    scrollIntoView({ behavior }) {
      if (behavior === "smooth") { buch.ziel = oben; return; }
      buch.scrollY = oben;
      buch.ausloesen("scroll");
    },
  }));
  const link = knoten({ getAttribute: () => "#kap-d" });
  const buchDokument = {
    documentElement: { style: {} },
    querySelectorAll: (s) => (s === "h2" ? kapitel : s.startsWith("a[") ? [link] : []),
    getElementById: (id) => kapitel.find((k) => k.id === id) ?? null,
  };

  const elemente = {};
  const document = {
    baseURI: "http://localhost/lesen.html",
    querySelector: (s) => (elemente[s] ??= s === "#story-frame"
      ? knoten({ contentWindow: buch, contentDocument: buchDokument }) : knoten()),
  };
  const window = { SUPABASE_CONFIG: {}, location: { hash }, setTimeout, clearTimeout };
  vm.runInNewContext(fs.readFileSync(datei, "utf8"), {
    window, document, console, URL, AbortController,
    fetch: () => new Promise(() => {}),
    Option: function Option() {},
  }, { filename: datei });
  elemente["#story-frame"].ausloesen("load");

  const auswahl = elemente["#chapter-select"];
  return {
    buch, link,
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
