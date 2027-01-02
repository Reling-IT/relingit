/**
 * Systemlandschaft für Leser (systemlandschaft.html).
 *
 * Alle Texte und Wege stehen im HTML. Dieses Skript zeigt zur gewählten Station
 * nur ihre Erklärung und blättert durch den Weg der Nachricht. Ohne JavaScript
 * sind alle Erklärungen und Schritte untereinander zu lesen.
 * Es speichert nichts und ruft keine anderen Server auf.
 */

// --- Landschaft: Station antippen ---
const karte = document.querySelector("#karte");
const tafeln = document.querySelector("#tafeln");
const stationen = [...karte.querySelectorAll(".station")];
const ausAdresse = () => stationen.find((station) => station.hash === location.hash)?.hash.slice(1);

function waehlen(id, springen) {
  for (const tafel of tafeln.children) tafel.hidden = tafel.id !== id;
  for (const station of stationen) {
    const gewaehlt = station.hash === `#${id}`;
    station.classList.toggle("gewaehlt", gewaehlt);
    if (gewaehlt) station.setAttribute("aria-current", "true");
    else station.removeAttribute("aria-current");
  }
  for (const pfad of karte.querySelectorAll(".pfad")) {
    pfad.classList.toggle("aktiv", pfad.dataset.weg.split(" ").includes(id));
  }
  if (!springen) return;
  const tafel = document.getElementById(id);
  tafel.querySelector("h3").focus({ preventScroll: true });
  tafel.scrollIntoView({ block: "nearest" });
}

for (const ueberschrift of tafeln.querySelectorAll("h3")) ueberschrift.tabIndex = -1;
for (const station of stationen) {
  station.addEventListener("click", (ereignis) => {
    ereignis.preventDefault();
    history.replaceState(null, "", station.hash);
    waehlen(station.hash.slice(1), true);
  });
}
karte.classList.add("hervor");
tafeln.classList.add("einzeln");
waehlen(ausAdresse() ?? "navis", Boolean(ausAdresse()));
window.addEventListener("hashchange", () => ausAdresse() && waehlen(ausAdresse(), true));

// --- Der Weg einer Nachricht: Schritt für Schritt ---
const buehne = document.querySelector("#buehne");
const schritte = document.querySelector("#schritte");
const liste = [...schritte.querySelectorAll("li")];
const riss = buehne.querySelector(".riss");
const haengt = document.querySelector("#haengt");
const ohneBewegung = window.matchMedia("(prefers-reduced-motion: reduce)");
const LESEZEIT = 5000; // ms je Schritt beim Abspielen, nach der Bewegung
let stelle = 0;
let lauf = 0; // zählt jeden Schrittwechsel; ältere Bewegungen brechen daran ab
let spielt = false;
let spiel = 0; // zählt jedes Abspielen und Anhalten, damit nie zwei Abläufe zugleich laufen
let wecker = 0;

function taste(text, klasse, tun) {
  const knopf = document.createElement("button");
  knopf.type = "button";
  knopf.className = klasse;
  knopf.textContent = text;
  knopf.addEventListener("click", tun);
  return knopf;
}

const zurueck = taste("Zurück", "button secondary", () => {
  anhalten();
  zeigen(stelle - 1);
  // Auf Schritt 1 verschwindet die Taste, der Fokus geht auf "Weiter".
  if (stelle === 0) weiter.focus({ preventScroll: true });
});
const weiter = taste("Weiter", "button", () => { anhalten(); zeigen(stelle + 1); });
const abspielen = taste("Abspielen", "abspielen", () => (spielt ? anhalten() : starten()));
const zaehler = document.createElement("span");
const tasten = document.createElement("div");
tasten.className = "tasten";
tasten.append(zurueck, zaehler, weiter);

/** Beendet eine laufende Bewegung: Die Nachricht ist sofort am Ziel. */
function ankommen() {
  lauf += 1;
  for (const bote of buehne.querySelectorAll(".reist")) bote.remove();
  for (const marke of buehne.querySelectorAll("em")) marke.hidden = false;
  haengt.hidden = riss.hidden;
}

function anhalten() {
  spielt = false;
  spiel += 1;
  clearTimeout(wecker);
  ankommen();
  abspielen.textContent = "Abspielen";
}

function starten() {
  spielt = true;
  spiel += 1;
  const dieses = spiel;
  abspielen.textContent = "Pause";
  // Am Ende oder am Anfang läuft die Geschichte von vorn, sonst geht es weiter.
  let naechste = stelle === liste.length - 1 ? 0 : stelle + (stelle > 0);
  const schritt = async () => {
    await zeigen(naechste);
    if (dieses !== spiel) return;
    if (naechste === liste.length - 1) return anhalten();
    naechste += 1;
    wecker = setTimeout(schritt, LESEZEIT);
  };
  schritt();
}

/** Mitte einer Station (ihr Bild) oder eines Weges, gemessen in der Bühne. */
function mitte(id) {
  const teil = document.getElementById(id);
  const kasten = (teil.querySelector("img") ?? teil).getBoundingClientRect();
  const rahmen = buehne.getBoundingClientRect();
  return [kasten.left - rahmen.left + kasten.width / 2, kasten.top - rahmen.top + kasten.height / 2];
}

/** Lässt die Nachricht von Station zu Station wandern und dort ankommen. */
async function reisen([text, ...orte], dieser) {
  const ziele = orte.slice(1).map((ort) => (ort === "p-bruch" ? haengt : document.querySelector(`#${ort} em`)));
  for (const ziel of ziele) ziel.hidden = true;
  const bote = document.createElement("b");
  bote.className = `nachricht reist ${text}`;
  bote.textContent = text;
  bote.setAttribute("aria-hidden", "true");
  buehne.append(bote);
  const lage = (ort) => `translate(${mitte(ort).map((wert) => `${wert}px`).join(", ")}) translate(-50%, -50%)`;
  for (let i = 1; i < orte.length && dieser === lauf; i += 1) {
    await bote.animate({ transform: [lage(orte[i - 1]), lage(orte[i])] }, { duration: 1500, easing: "ease-in-out", fill: "forwards" }).finished.catch(() => {});
    if (dieser === lauf) ziele[i - 1].hidden = false;
  }
  bote.remove();
}

async function zeigen(neu, still = false) {
  // Nach dem letzten Schritt beginnt "Von vorn" wieder beim ersten.
  stelle = neu % liste.length;
  lauf += 1;
  const { aktiv, marken, bruch, reise } = liste[stelle].dataset;
  const aktive = aktiv.split(" ").map((id) => (id.startsWith("p-") ? id : `f-${id}`));
  liste.forEach((schritt, i) => schritt.classList.toggle("jetzt", i === stelle));
  for (const teil of buehne.querySelectorAll(".station, .pfad")) teil.classList.toggle("aktiv", aktive.includes(teil.id));
  for (const alt of buehne.querySelectorAll("em, .reist")) alt.remove();
  for (const eintrag of marken.split(" ")) {
    const [station, text] = eintrag.split(":");
    const marke = document.createElement("em");
    marke.className = text;
    marke.textContent = text;
    document.getElementById(`f-${station}`).append(marke);
  }
  document.querySelector("#p-bruch").classList.toggle("bruch", bruch !== undefined);
  riss.hidden = haengt.hidden = bruch === undefined;
  zaehler.textContent = `${stelle + 1} von ${liste.length}`;
  zurueck.disabled = stelle === 0;
  weiter.textContent = stelle === liste.length - 1 ? "Von vorn" : "Weiter";
  if (reise && !still && !ohneBewegung.matches) await reisen(reise.split(" "), lauf);
}

schritte.prepend(tasten);
schritte.querySelector("ol").setAttribute("aria-live", "polite");
schritte.classList.add("einzeln");
buehne.classList.add("hervor");
buehne.append(abspielen);
const bewegungPruefen = () => {
  abspielen.hidden = ohneBewegung.matches;
  if (ohneBewegung.matches) anhalten();
};
ohneBewegung.addEventListener("change", bewegungPruefen);
bewegungPruefen();
zeigen(0, true);
