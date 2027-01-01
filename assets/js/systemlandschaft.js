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
let stelle = 0;

function taste(text, richtung) {
  const knopf = document.createElement("button");
  knopf.type = "button";
  knopf.className = "button";
  knopf.textContent = text;
  knopf.addEventListener("click", () => zeigen(stelle + richtung));
  return knopf;
}

const zurueck = taste("Zurück", -1);
zurueck.classList.add("secondary");
const weiter = taste("Weiter", 1);
const zaehler = document.createElement("span");
const tasten = document.createElement("div");
tasten.className = "tasten";
tasten.append(zurueck, zaehler, weiter);

function zeigen(neu) {
  // Nach dem letzten Schritt beginnt "Von vorn" wieder beim ersten.
  stelle = neu % liste.length;
  const { aktiv, marken, bruch } = liste[stelle].dataset;
  const aktive = aktiv.split(" ").map((id) => (id.startsWith("p-") ? id : `f-${id}`));
  liste.forEach((schritt, i) => schritt.classList.toggle("jetzt", i === stelle));
  for (const teil of buehne.querySelectorAll(".station, .pfad")) teil.classList.toggle("aktiv", aktive.includes(teil.id));
  for (const marke of buehne.querySelectorAll("em")) marke.remove();
  for (const eintrag of marken.split(" ")) {
    const [station, text] = eintrag.split(":");
    const marke = document.createElement("em");
    marke.className = text;
    marke.textContent = text;
    document.getElementById(`f-${station}`).append(marke);
  }
  buehne.querySelector("#p-bruch").classList.toggle("bruch", bruch !== undefined);
  riss.hidden = bruch === undefined;
  zaehler.textContent = `${stelle + 1} von ${liste.length}`;
  zurueck.disabled = stelle === 0;
  weiter.textContent = stelle === liste.length - 1 ? "Von vorn" : "Weiter";
}

schritte.prepend(tasten);
schritte.querySelector("ol").setAttribute("aria-live", "polite");
schritte.classList.add("einzeln");
buehne.classList.add("hervor");
zeigen(0);
