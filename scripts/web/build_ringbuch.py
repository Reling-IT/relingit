#!/usr/bin/env python3
"""Erzeugt ringbuch/index.html, das Ringbuch zum Umblättern für das Handy, aus der Buchfassung.

Die Seite enthält den Text aller Geschichten aus Teil 1 wortgleich; in Seiten
teilt ihn erst ringbuch/ringbuch.js, passend zum Bildschirm. Von Hand gepflegt
werden nur ringbuch/ringbuch.js, ringbuch.css, manifest.json und die Symbole,
dazu die Vorlage und die Szenenbilder unter scripts/web/ringbuch/.
Ablauf und Regeln: docs/RINGBUCH.md.

Aufruf:  python scripts/web/build_ringbuch.py               (schreiben)
         python scripts/web/build_ringbuch.py --pruefen     (nur vergleichen)
         python scripts/web/build_ringbuch.py --nur-quelle --quelle source/fahrt-zum-kunden.html
                                                            (nur Buchfassung prüfen)
Exit 0 = in Ordnung, 1 = Befund, 2 = Fehler in der Eingabe.
Nur Standardbibliothek.
"""
from __future__ import annotations

import argparse
import html
import json
import re
import sys
from pathlib import Path

SOURCE = "story/current/fahrt-zum-kunden.html"
ZIEL = "ringbuch/index.html"
WERKZEUG = "scripts/web/ringbuch"
KOPF = "Erzeugt von scripts/web/build_ringbuch.py, nicht von Hand ändern (docs/RINGBUCH.md)"

# Register und feste Nummern (Register.Geschichte). Eine vergebene Nummer bleibt;
# eine neue Geschichte bekommt die nächste freie Nummer am Ende ihres Registers.
REGISTER = [
    ("Vor der Fahrt", ["kaffeeecke", "umweg", "reiner-voss", "freigabegrenze", "vor-reling-it"]),
    ("Unterwegs", ["aufbruch", "navis-meldet-sich", "frage-an-lumen", "horst-avkk", "kunde-der-ging", "zwischenfall"]),
    ("Am Ziel", ["ankunft", "konferenztisch", "warum-navis-lumen"]),
    ("Danach", ["kurz-vor-neun", "erster-knoten", "haengen-bleibt", "veraltete-daten", "andere-fahrten"]),
    ("Noras Abschlussprojekt", ["der-antrag", "zurueckspielen", "die-uebung", "kundentext-als-befehl", "finns-abkuerzung"]),
]
# Passende Abschnitte aus „Realer Bezug“ und Anhang; ihr Verweis steht am Ende der Geschichte.
# Grundlage: Der Abschnitt nennt die Geschichte, oder er erklärt den Gegenstand, um den sie sich dreht.
BEZUG = {
    "umweg": ["architektur-exkurs", "standard"],
    "navis-meldet-sich": ["sysingboard-architektur"],
    "frage-an-lumen": ["reportfamilie-architektur"],
    "horst-avkk": ["so-ist-es-gedacht", "avkk-quelle"],
    "kunde-der-ging": ["so-ist-es-gedacht", "avkk-quelle"],
    "ankunft": ["infos"],
    "konferenztisch": ["so-ist-es-gedacht"],
    "warum-navis-lumen": ["so-ist-es-gedacht"],
    "erster-knoten": ["n8n"],
    "veraltete-daten": ["datenstand"],
    "der-antrag": ["projektarbeit", "notfallhandbuch"],
    "zurueckspielen": ["notfallhandbuch"],
    "die-uebung": ["notfallhandbuch"],
    "kundentext-als-befehl": ["fehlerklassen", "beitrag-agenten"],
    "finns-abkuerzung": ["n8n", "fehlerklassen"],
}
# Dazu Verweise auf die Systemlandschaft (systemlandschaft.html): Stelle der Seite und Text.
LANDSCHAFT = {"veraltete-daten": ("#fluss", "Der Weg einer Nachricht, Schritt für Schritt zum Durchklicken")}
# Im Inhaltsverzeichnis des Ringbuchs nicht aufgeführt.
OHNE_ANHANG = {"versionen"}
# Ohne eigene Handyfassung: Farben des dunklen Szenenbilds für helles Papier umsetzen.
FARBEN = {
    "#0e1728": "#eaf2f5", "#4fd1c5": "#0c756e", "#e8b34c": "#8f6100", "#8098ff": "#3f55bd",
    "#243254": "#ffffff", "#12292a": "#ffffff", "#2c2311": "#ffffff",
}


class Eingabefehler(Exception):
    """Buchfassung, Vorlage oder Szenenbild passt nicht."""


def klartext(markup: str) -> str:
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<.*?>", " ", markup, flags=re.S))).strip()


def ohne_bilder(markup: str) -> str:
    return re.sub(r"<svg.*?</svg>", "", markup, flags=re.S)


def szenenbild(figur: str, kennung: str, bilder: Path, hinweise: list[str]) -> str:
    """Setzt die Handyfassung des Szenenbilds ein; Beschriftungen müssen im Buchbild stehen."""
    treffer = re.search(r"<svg.*?</svg>", figur, re.S)
    if not treffer:
        return figur
    original = treffer[0]
    datei = bilder / f"kap-{kennung}.svg"
    if datei.is_file():
        neu = datei.read_text(encoding="utf-8").strip()
        for beschriftung in re.findall(r"<text.*?</text>", neu, re.S):
            if klartext(beschriftung).rstrip(":").lower() not in klartext(original).lower():
                raise Eingabefehler(f"{datei.name}: Beschriftung „{klartext(beschriftung)}“ steht nicht im Szenenbild der Buchfassung")
        label = re.search(r'aria-label="([^"]*)"', original)
        if not label:
            raise Eingabefehler(f"kap-{kennung}: Szenenbild der Buchfassung ohne aria-label")
        neu = neu.replace("<svg ", f'<svg role="img" aria-label="{label[1]}" ', 1)
    else:
        neu = original
        for dunkel, hell in FARBEN.items():
            neu = re.sub(re.escape(dunkel), hell, neu, flags=re.I)
        hinweise.append(f"keine Handyfassung des Szenenbilds: kap-{kennung}")
    return figur.replace(original, neu)


def abschnittstitel(buch: str, ziel: str) -> str:
    """Überschrift eines Abschnitts aus Teil 2 oder Anhang."""
    stelle = buch.find(f'id="kap-{ziel}"')   # an der Überschrift oder am Abschnitt davor
    kopf = re.compile(r"<h2[^>]*>(.*?)</h2>", re.S).search(buch, buch.rfind("<", 0, stelle)) if stelle >= 0 else None
    if not kopf:
        raise Eingabefehler(f"Abschnitt kap-{ziel} fehlt in der Buchfassung")
    return html.escape(klartext(kopf[1]), quote=False)


def anhang(buch: str) -> str:
    """Zeilen für alle Abschnitte aus Teil 2 und Anhang; ringbuch.js öffnet sie im Fenster."""
    ziele = re.findall(r'\bid="kap-([\w-]+)"', buch[buch.find('class="part-divider"'):])
    return "".join(
        f'<a class="zeile" data-fenster href="../geschichten/{ziel}.html"><span>{abschnittstitel(buch, ziel)}</span></a>'
        for ziel in ziele if ziel not in OHNE_ANHANG
    )


def bezug(buch: str, kennung: str) -> str:
    """Verweise auf die passenden Abschnitte (Einzelseiten unter geschichten/)."""
    verweise = [
        f'<a data-fenster href="../geschichten/{ziel}.html">{abschnittstitel(buch, ziel)}</a>'
        for ziel in BEZUG.get(kennung, [])
    ]
    if kennung in LANDSCHAFT:
        anker, beschriftung = LANDSCHAFT[kennung]
        verweise.append(f'<a data-fenster href="../systemlandschaft.html{anker}">{beschriftung}</a>')
    return f'<div class="bezug"><p class="reg">Realer Bezug dazu</p>{"".join(f"<p>{v}</p>" for v in verweise)}</div>' if verweise else ""


def artikel(szene: str, kennung: str, nummer: str, register: str, verweise: str, bilder: Path, hinweise: list[str]) -> tuple[str, str]:
    """Liefert Titel und <article> einer Geschichte."""
    kopf = re.search(r"<h2.*?</h2>", szene, re.S)[0]
    titel = klartext(kopf)
    rumpf = re.sub(r'^<section class="scene">|</section>$', "", szene).replace(kopf, "")
    innen = re.sub(r"<figure.*?</figure>", lambda m: szenenbild(m[0], kennung, bilder, hinweise), rumpf, flags=re.S)
    innen = innen.replace('<div class="box-shell">', "<div>")
    # Codeboxen: Zeilenumbrüche schützen, je Zeile ein Element (Seitenwechsel nur zwischen Zeilen).
    codes = re.findall(r"<pre>(.*?)</pre>", innen, re.S)
    innen = re.sub(r"<pre>.*?</pre>", "<pre></pre>", innen, flags=re.S)
    innen = re.sub(r">\s*\n\s*<", "><", innen).strip()
    for code in codes:
        zeilen = code.split("\n")
        if any(zeile.count("<span") != zeile.count("</span>") for zeile in zeilen):
            raise Eingabefehler(f"kap-{kennung}: Auszeichnung in einer Codebox geht über mehrere Zeilen")
        block = "".join(f'<span class="zl">{zeile}\n</span>' for zeile in zeilen)
        innen = innen.replace("<pre></pre>", f"<pre>{block}</pre>", 1)
    if klartext(ohne_bilder(innen)) != klartext(ohne_bilder(rumpf)):
        raise Eingabefehler(f"kap-{kennung}: Text weicht von der Buchfassung ab")
    seite = (
        f'<article id="{kennung}"><p class="reg">{nummer} · {html.escape(register, quote=False)}</p>'
        f"<h2>{html.escape(titel, quote=False)}</h2>{innen}{verweise}</article>"
    )
    return titel, seite


def erzeuge(buch: str, werkzeug: Path) -> tuple[str, str, int, list[str]]:
    """Liefert Seite, Version, Zahl der Geschichten und Hinweise."""
    version = re.search(r"<span>Version ([\d.]+)</span>", buch)
    teil2 = buch.find('class="part-divider"')
    deckblatt = buch.find('<section class="cover">')
    if not version or teil2 < 0 or deckblatt < 0:
        raise Eingabefehler("Buchfassung ohne Version, Deckblatt oder Trennblatt zwischen Teil 1 und Teil 2")
    szenen: dict[str, str] = {}
    for treffer in re.finditer(r'<section class="scene">.*?</section>', buch[:teil2], re.S):
        kennung = re.search(r'<h2 id="kap-([\w-]+)"', treffer[0])
        if kennung:
            szenen[kennung[1]] = treffer[0]
    vergeben = [k for _, kennungen in REGISTER for k in kennungen]
    neu = [k for k in szenen if k not in vergeben]
    fehlt = [k for k in vergeben if k not in szenen]
    if neu:
        raise Eingabefehler(f"Geschichte ohne Nummer, in REGISTER (scripts/web/build_ringbuch.py) ergänzen: {', '.join(neu)}")
    if fehlt:
        raise Eingabefehler(f"Geschichte aus REGISTER fehlt in der Buchfassung: {', '.join(fehlt)}")
    grafiken = re.findall(r"<svg.*?</svg>", buch[deckblatt:], re.S)
    hinweise: list[str] = []
    plan, seiten = [], []
    for r, (name, kennungen) in enumerate(REGISTER, 1):
        eintraege = []
        for g, kennung in enumerate(kennungen, 1):
            titel, seite = artikel(szenen[kennung], kennung, f"{r}.{g}", name, bezug(buch, kennung), werkzeug / "bilder", hinweise)
            eintraege.append({"id": kennung, "nr": f"{r}.{g}", "titel": titel})
            seiten.append(seite)
        plan.append({"nr": str(r), "name": name, "geschichten": eintraege})
    werte = {
        "KOPF": KOPF, "VERSION": version[1], "LOGO": grafiken[0], "TITELBILD": grafiken[1],
        "ARTIKEL": "\n".join(seiten), "ANHANG": anhang(buch),
        "PLAN": json.dumps(plan, ensure_ascii=False).replace("<", "\\u003c"),
    }
    vorlage = (werkzeug / "vorlage.html.txt").read_text(encoding="utf-8")
    ergebnis = re.sub(r"\{\{(\w+)\}\}", lambda m: werte[m[1]], vorlage)
    # Leerraum am Zeilenende stammt aus der Buchfassung und ist ohne Bedeutung.
    return re.sub(r"[ \t]+\n", "\n", ergebnis), version[1], len(seiten), hinweise


def main() -> int:
    parser = argparse.ArgumentParser(description="Ringbuch für das Handy aus der Buchfassung erzeugen")
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--quelle", type=Path, help=f"andere Buchfassung statt {SOURCE}")
    parser.add_argument("--pruefen", action="store_true", help=f"nur vergleichen, ob {ZIEL} zur Buchfassung passt")
    parser.add_argument("--nur-quelle", action="store_true", help="nur prüfen, ob sich die Buchfassung umsetzen lässt")
    args = parser.parse_args()
    quelle = args.quelle or args.root / SOURCE
    ziel = args.root / ZIEL
    try:
        seite, version, zahl, hinweise = erzeuge(quelle.read_text(encoding="utf-8"), args.root / WERKZEUG)
    except (Eingabefehler, OSError) as fehler:
        print(f"Ringbuch: {fehler}", file=sys.stderr)
        return 2
    for hinweis in hinweise:
        print(f"Hinweis Ringbuch: {hinweis}")
    if args.nur_quelle:
        print(f"OK: Ringbuch, Buchfassung v{version} mit {zahl} Geschichten lässt sich umsetzen.")
        return 0
    if args.pruefen:
        # read_text wandelt CRLF in LF um: ein Windows-Klon mit core.autocrlf ist kein Befund.
        if not ziel.is_file() or ziel.read_text(encoding="utf-8") != seite:
            print(f"veraltet oder fehlt: {ZIEL} (python scripts/web/build_ringbuch.py)", file=sys.stderr)
            return 1
        print(f"OK: Ringbuch passt zur Buchfassung v{version} ({zahl} Geschichten).")
        return 0
    ziel.parent.mkdir(parents=True, exist_ok=True)
    with ziel.open("w", encoding="utf-8", newline="\n") as datei:
        datei.write(seite)
    print(f"OK: {ZIEL} aus v{version} erzeugt, {zahl} Geschichten.")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    sys.exit(main())
