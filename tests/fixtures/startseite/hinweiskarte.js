// Prüft ohne Browser, dass die Hinweiskarte der Startseite keine fokussierten Elemente verdeckt.
// Aufruf: node hinweiskarte.js <Pfad zu app.js>
// app.js läuft in einer vm mit nachgebautem Fenster; es gibt kein Netz und keine echte Wartezeit.
"use strict";
const fs = require("node:fs");
const vm = require("node:vm");
const assert = require("node:assert/strict");

function knoten(mehr = {}) {
  const hoerer = {};
  return {
    style: {}, isConnected: false, offsetHeight: 180,
    addEventListener(typ, f) { (hoerer[typ] ??= []).push(f); },
    removeEventListener(typ, f) { hoerer[typ] = (hoerer[typ] ?? []).filter((g) => g !== f); },
    ausloesen(typ, ereignis = {}) { (hoerer[typ] ?? []).forEach((f) => f({ type: typ, ...ereignis })); },
    setAttribute() {}, append() {}, contains: () => false,
    remove() { this.isConnected = false; },
    ...mehr,
  };
}

function starten(gesehen, fokus = null) {
  let karte = null;
  let zeitgeber = null;
  const schliessen = knoten();
  const fusszeile = knoten({ before(k) { karte = k; k.isConnected = true; } });
  const document = knoten({
    body: knoten(), documentElement: knoten(), activeElement: null,
    createElement: () => knoten({
      querySelector: () => schliessen,
      getBoundingClientRect: () => ({ left: 300, right: 640, top: 380, bottom: 560 }),
    }),
    querySelector: (s) => ({ "body > footer": fusszeile, ":focus-visible": fokus })[s] ?? null,
    querySelectorAll: () => [],
  });
  const window = knoten({
    SUPABASE_CONFIG: {}, matchMedia: () => ({ matches: true }),
    localStorage: { getItem: () => gesehen, setItem() {} },
    setTimeout(f) { zeitgeber = f; return 1; }, clearTimeout() {},
  });
  vm.runInNewContext(fs.readFileSync(process.argv[2], "utf8"), { window, document, console });
  return {
    document, window, schliessen,
    zeigen() { zeitgeber(); return karte; },
    wartet: () => zeitgeber !== null,
    abstand: () => document.documentElement.style.scrollPaddingBottom ?? "",
    platz: () => document.body.style.paddingBottom ?? "",
  };
}

// Vor dem Erscheinen kein Abstand, danach Kartenhöhe plus Rand, nach Größenänderung neu berechnet.
for (const weg of ["Escape", "Klick"]) {
  const seite = starten(null);
  assert.equal(seite.abstand(), "", "Abstand, bevor die Karte da ist");
  const karte = seite.zeigen();
  assert.equal(seite.abstand(), "212px", "Abstand mit sichtbarer Karte");
  assert.equal(seite.platz(), "212px", "Platz am Seitenende mit sichtbarer Karte");
  karte.offsetHeight = 250;
  seite.window.ausloesen("resize");
  assert.equal(seite.abstand(), "282px", "Abstand nach Größenänderung");
  if (weg === "Escape") seite.document.ausloesen("keydown", { key: "Escape" });
  else seite.schliessen.ausloesen("click", { detail: 1 });
  assert.equal(seite.abstand(), "", `Abstand nach dem Schließen mit ${weg}`);
  assert.equal(seite.platz(), "", `Platz am Seitenende nach dem Schließen mit ${weg}`);
}

// Erscheint die Karte über dem Element mit Tastaturfokus, rückt die Seite nach; sonst bleibt sie stehen.
for (const [lage, rechteck, erwartet] of [
  ["unter der Karte", { left: 20, right: 400, top: 400, bottom: 450 }, 1],
  ["über der Karte", { left: 20, right: 400, top: 200, bottom: 250 }, 0],
  ["neben der Karte", { left: 20, right: 280, top: 400, bottom: 450 }, 0],
]) {
  const spruenge = [];
  const seite = starten(null, {
    getBoundingClientRect: () => rechteck,
    scrollIntoView: (angaben) => spruenge.push([angaben.block, seite.abstand()]),
  });
  seite.zeigen();
  assert.equal(spruenge.length, erwartet, `Fokus ${lage}`);
  if (erwartet) assert.deepEqual(spruenge[0], ["nearest", "212px"], "Nachrücken mit gesetztem Abstand");
}

// Schon geschlossen beim letzten Besuch: keine Karte, kein Abstand.
const fassung = /fassung: "([^"]+)"/.exec(fs.readFileSync(process.argv[2], "utf8"))[1];
const wieder = starten(fassung);
assert.equal(wieder.wartet(), false, "Karte erscheint trotz Merker");
assert.equal(wieder.abstand(), "", "Abstand ohne Karte");
