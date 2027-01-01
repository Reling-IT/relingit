/**
 * Public landing-page behavior.
 *
 * Supabase supplies the current release and stores optional reader feedback.
 * Local story files remain available as an offline and failure fallback.
 */
const fallbackRelease = {
  version: "1.43",
  date: "9. Dezember 2026",
  pageCount: 96,
};

/* ===== PFLEGESTELLE Hinweiskarte „Neu bei Reling IT“ =====
 * Einzige Stelle für Inhalt und Fassungskennung der Karte auf der Startseite.
 * Je Veröffentlichung: fassung auf die neue Version setzen (z. B. "v1.44"),
 * dann erscheint die Karte auch bei allen wieder, die sie geschlossen haben.
 * Ablauf: docs/NEUE-GESCHICHTE.md, Abschnitt „Hinweiskarte auf der Startseite“.
 */
const neuigkeiten = {
  fassung: "v1.43",
  titel: "Neu bei Reling IT",
  neu: {
    teil: "Nora I",
    geschichten: ["Der Antrag", "Zurückspielen", "Die Übung"],
    link: "lesen.html#kap-der-antrag",
    linkText: "Jetzt lesen",
  },
  demnaechst: { teil: "Fehler", wann: "voraussichtlich Januar 2027" },
};
/* ===== Ende PFLEGESTELLE ===== */

let release = fallbackRelease;

function hasSupabaseConfig(config) {
  return Boolean(
    config.url &&
      config.publishableKey &&
      !config.publishableKey.includes("HIER_"),
  );
}

function showRelease(current) {
  document.querySelectorAll("[data-version]").forEach((node) => {
    node.textContent = current.version;
  });

  document.querySelectorAll("[data-date]").forEach((node) => {
    node.textContent = current.date;
  });

  document.querySelectorAll("[data-page-count]").forEach((node) => {
    node.textContent = String(current.pageCount);
  });
}

function setStoryLinks(baseUrl) {
  document.querySelector("#pdf-link").href = `${baseUrl}/geschichte.pdf`;
  document.querySelector("#handout-download").href =
    `${baseUrl}/workshop-handout.pdf`;
}

async function loadRelease() {
  const config = window.SUPABASE_CONFIG ?? {};

  if (!hasSupabaseConfig(config)) {
    showRelease(release);
    return;
  }

  try {
    const endpoint =
      `${config.url}/rest/v1/story_release` +
      "?id=eq.current&select=version,display_date,page_count";
    const response = await fetch(endpoint, {
      headers: { apikey: config.publishableKey },
    });

    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    const [current] = await response.json();
    if (current) {
      release = {
        version: current.version,
        date: current.display_date,
        pageCount: current.page_count,
      };
    }

    setStoryLinks(
      `${config.url}/storage/v1/object/public/story/current`,
    );
  } catch (error) {
    console.warn(
      "Aktuelle Version konnte nicht geladen werden; lokale Fassung wird verwendet.",
      error,
    );
  }

  showRelease(release);
}

async function submitFeedback(form, statusNode) {
  const config = window.SUPABASE_CONFIG ?? {};

  if (!hasSupabaseConfig(config)) {
    statusNode.textContent =
      "Das Formular ist noch nicht mit Supabase verbunden.";
    return;
  }

  const submitButton = form.querySelector("button[type='submit']");
  const payload = {
    category: document.querySelector("#kind").value,
    message: document.querySelector("#message").value.trim(),
    story_version: release.version,
    website: document.querySelector("#website").value,
  };

  submitButton.disabled = true;
  statusNode.textContent = "Rückmeldung wird gesendet …";

  try {
    const response = await fetch(
      `${config.url}/functions/v1/submit-feedback`,
      {
        method: "POST",
        headers: {
          apikey: config.publishableKey,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(payload),
      },
    );

    if (response.status === 429) {
      throw new Error("RATE_LIMIT");
    }
    if (!response.ok) {
      throw new Error(`HTTP ${response.status}`);
    }

    form.reset();
    statusNode.textContent =
      "Vielen Dank. Ihre Rückmeldung wurde gespeichert.";
  } catch (error) {
    statusNode.textContent = error.message === "RATE_LIMIT"
      ? "Bitte warten Sie etwas, bevor Sie eine weitere Rückmeldung senden."
      : "Das Senden hat nicht funktioniert. Bitte versuchen Sie es später erneut.";
    console.error("Feedback submission failed", error);
  } finally {
    submitButton.disabled = false;
  }
}

const feedbackForm = document.querySelector("#feedback-form");
const feedbackStatus = document.querySelector("#form-status");

feedbackForm?.addEventListener("submit", async (event) => {
  event.preventDefault();

  if (!feedbackForm.reportValidity()) return;

  // A filled honeypot strongly indicates an automated submission.
  if (document.querySelector("#website").value) return;

  await submitFeedback(feedbackForm, feedbackStatus);
});

// Hero-Trailer: läuft stumm in Schleife. Wer im System "Bewegung reduzieren"
// eingestellt hat, sieht nur das Standbild (poster).
const heroVideo = document.querySelector(".hero-video");
if (
  heroVideo &&
  !window.matchMedia("(prefers-reduced-motion: reduce)").matches
) {
  heroVideo.play().catch(() => {});
}

// Hinweiskarte „Neu bei Reling IT“. Einziger Speicherzugriff: nach dem
// Schließen der Merker HINWEIS_SCHLUESSEL mit der Fassungskennung als Wert.
const HINWEIS_SCHLUESSEL = "relingit-hinweis-gesehen";

function hinweisGesehen() {
  try {
    return window.localStorage.getItem(HINWEIS_SCHLUESSEL) === neuigkeiten.fassung;
  } catch {
    return false;
  }
}

function hinweisMerken() {
  try {
    window.localStorage.setItem(HINWEIS_SCHLUESSEL, neuigkeiten.fassung);
  } catch {
    // Ohne Speicher erscheint die Karte beim nächsten Besuch wieder.
  }
}

function element(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text) node.textContent = text;
  return node;
}

function anzahlText(anzahl) {
  if (anzahl === 1) return " mit einer Geschichte";
  const wort = ["", "", "zwei", "drei", "vier", "fünf", "sechs"][anzahl] ?? String(anzahl);
  return wort ? ` mit ${wort} Geschichten` : "";
}

function baueHinweiskarte() {
  const karte = element("aside", "hinweiskarte");
  karte.id = "hinweiskarte";
  karte.setAttribute("aria-labelledby", "hinweiskarte-titel");

  const titel = element("h2", "", neuigkeiten.titel);
  titel.id = "hinweiskarte-titel";

  const schliessen = element("button", "hinweiskarte-schliessen", "×");
  schliessen.type = "button";
  schliessen.setAttribute("aria-label", "Hinweis schließen");

  const neu = element("p");
  neu.append(
    element("span", "hinweiskarte-label", "Neu"),
    ` Teil „${neuigkeiten.neu.teil}“${anzahlText(neuigkeiten.neu.geschichten.length)}:`,
  );
  const liste = element("ul");
  neuigkeiten.neu.geschichten.forEach((name) => {
    liste.append(element("li", "", name));
  });
  const link = element("a", "hinweiskarte-link", neuigkeiten.neu.linkText);
  link.href = neuigkeiten.neu.link;

  const demnaechst = element("p", "hinweiskarte-demnaechst");
  demnaechst.append(
    element("span", "hinweiskarte-label", "Demnächst"),
    ` Teil „${neuigkeiten.demnaechst.teil}“, ${neuigkeiten.demnaechst.wann}.`,
  );

  karte.append(titel, schliessen, neu, liste, link, demnaechst);
  return karte;
}

function zeigeHinweiskarte() {
  if (hinweisGesehen()) return;

  const karte = baueHinweiskarte();
  const fusszeile = document.querySelector("body > footer");
  let gezeigt = false;
  let zeitgeber;

  // Platz am Seitenende, damit die feste Karte keine Fußzeilenlinks verdeckt.
  // Derselbe Abstand beim Scrollen hält Elemente, die per Tastatur den Fokus
  // bekommen, über der Karte. Ohne Karte gilt beides nicht.
  function platzSchaffen() {
    const platz = karte.isConnected ? `${karte.offsetHeight + 32}px` : "";
    document.body.style.paddingBottom = platz;
    document.documentElement.style.scrollPaddingBottom = platz;
  }

  // Lag der Tastaturfokus schon dort, wo die Karte erscheint, rückt die Seite nach.
  function fokusFreihalten() {
    const fokus = document.querySelector(":focus-visible");
    if (!fokus) return;
    const ziel = fokus.getBoundingClientRect();
    const flaeche = karte.getBoundingClientRect();
    if (ziel.bottom > flaeche.top && ziel.right > flaeche.left) {
      fokus.scrollIntoView({ block: "nearest" });
    }
  }

  function schliessen(event) {
    // Bei Bedienung per Tastatur (Enter, Leertaste, Escape) geht der Fokus,
    // wenn er in der Karte lag, an die Fußzeile weiter: Dort stand die Karte
    // in der Tab-Reihenfolge. Nach einem Mausklick (detail > 0) bleibt der
    // Fokus beim Dokument und die Seite, wo sie ist.
    const perMaus = event?.type === "click" && event.detail > 0;
    const fokusInKarte = !perMaus && karte.contains(document.activeElement);
    karte.remove();
    document.removeEventListener("keydown", beiTaste);
    window.removeEventListener("resize", platzSchaffen);
    platzSchaffen();
    hinweisMerken();
    // Fokus dort fortsetzen, wo die Karte in der Tab-Reihenfolge stand.
    if (fokusInKarte) fusszeile?.querySelector("a")?.focus();
  }

  function beiTaste(event) {
    if (event.key === "Escape" && !event.isComposing) schliessen(event);
  }

  function zeigen() {
    if (gezeigt) return;
    gezeigt = true;
    window.clearTimeout(zeitgeber);
    window.removeEventListener("scroll", zeigen);
    if (fusszeile) fusszeile.before(karte);
    else document.body.append(karte);
    platzSchaffen();
    fokusFreihalten();
    document.addEventListener("keydown", beiTaste);
    window.addEventListener("resize", platzSchaffen, { passive: true });
  }

  karte
    .querySelector(".hinweiskarte-schliessen")
    .addEventListener("click", schliessen);
  zeitgeber = window.setTimeout(zeigen, 3000);
  window.addEventListener("scroll", zeigen, { passive: true });
}

loadRelease();

try {
  zeigeHinweiskarte();
} catch (error) {
  console.warn("Hinweiskarte konnte nicht angezeigt werden.", error);
}
