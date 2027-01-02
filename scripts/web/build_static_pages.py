#!/usr/bin/env python3
"""Erzeugt aus der veröffentlichten Buchfassung statische, maschinenlesbare Seiten.

Warum: lesen.html lädt den Buchtext per JavaScript nach. Suchmaschinen und
KI-Abrufer ohne JavaScript sehen dort nur „Geschichte wird geladen …“
(Befund 19.12.2026, docs/AUFFINDBARKEIT.md). Dieses Skript schreibt deshalb:

  buch.html                    ganze Geschichte als einfache HTML-Seite
  ueber.html                   Über das Buch: Einordnung, Aufbau, Figuren, Film, Podcast
  geschichten/index.html       Übersicht aller Geschichten mit Kurztext
  geschichten/<kennung>.html   eine Seite je Geschichte (stabile Adresse)
  geschichten/kennungen.txt    vergebene Kennungen; keine darf entfallen
  assets/img/buch/*            eingebettete Bilder als eigene Dateien
  assets/css/buch.css          Gestaltung der Buchfassung für diese Seiten
  sitemap.xml                  Wegweiser für Suchmaschinen
  llms.txt                     Einstieg für KI-Assistenten und andere Projekte

Kurztexte (Teaser) stehen in geschichten/teaser.json. Fehlt einer, wird der
erste Absatz der Geschichte verwendet.

Aufruf:  python scripts/web/build_static_pages.py            (schreiben)
         python scripts/web/build_static_pages.py --pruefen  (nur vergleichen)
Exit 0 = in Ordnung, 1 = Befund, 2 = Fehler in der Eingabe.
Nur Standardbibliothek, damit lokal (Windows) und in der CI nichts
nachinstalliert werden muss.
"""
from __future__ import annotations

import argparse
import base64
import datetime
import hashlib
import html
import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

BASE_URL = "https://berndmarnau.de/relingit/"
SOURCE = "story/current/fahrt-zum-kunden.html"
TEASER_FILE = "geschichten/teaser.json"
KENNUNGEN_FILE = "geschichten/kennungen.txt"
IMG_DIR = "assets/img/buch"
CSS_FILE = "assets/css/buch.css"
AUTHOR = "Bernd Marnau"
BOOK_TITLE = "Die Fahrt zum Kunden"
BOOK_TEASER = (
    "Mira fährt zu einem Kunden, und zwei KI-Assistenten fahren mit: Navis "
    "kennt die offenen Aufgaben, Lumen findet Antworten in Berichten, entscheiden darf nur sie. Frei erfundene "
    "Geschichten aus dem Alltag des Systemhauses Reling IT, mit echtem Bezug "
    "zur Technik dahinter."
)
# Einordnung für Unbekannte: Worum geht es, was ist erfunden, wofür ist es gedacht?
EINORDNUNG = (
    "Frei erfundene Kurzgeschichten von Bernd Marnau über Reling IT, ein fiktives "
    "kleines IT-Systemhaus, in dem zwei KI-Assistenten mitarbeiten, aber nie "
    "entscheiden. Geschrieben als Begleitmaterial für Workshops zu KI im Arbeitsalltag; "
    "ein zweiter Teil zeigt die reale Technik dahinter."
)
# Datum des Dezember-Trailers für VideoObject.uploadDate (docs/TRAILER.md: Abschnitt seit 16.12.2026).
TRAILER_DATUM = "2026-12-16"
KI_VERMERK = "Mit KI-gestützter Unterstützung (Claude, Anthropic) geschrieben; verantwortlich: Bernd Marnau."
GERMAN_NUMBERS = {1: "einer Folge", 2: "zwei Folgen", 3: "drei Folgen", 4: "vier Folgen", 5: "fünf Folgen"}


def fragen(episoden: int) -> list[tuple[str, str]]:
    """FRAGEN mit der Zahl der Podcastfolgen aus index.html."""
    folgen = f" mit {GERMAN_NUMBERS.get(episoden, f'{episoden} Folgen')}" if episoden else ""
    return [(frage, antwort.replace("{folgen}", folgen)) for frage, antwort in FRAGEN]


# Antwort auf die Abnahmefrage „Worum geht es bei Reling IT (relingit)?“ (Bernd 19.12.2026).
FRAGEN = [
    ("Worum geht es bei Reling IT (relingit)?",
     "Reling IT, kurz relingit, ist das Projekt hinter „Die Fahrt zum Kunden“, einer Reihe frei "
     "erfundener Kurzgeschichten von Bernd Marnau. Erzählt wird vom Alltag in einem fiktiven "
     "kleinen IT-Systemhaus, in dem die KI-Assistenten Navis und Lumen mitarbeiten: Sie "
     "bereiten Kundentermine vor, finden Antworten in Berichten und weisen auf offene Punkte hin, "
     "doch entscheiden dürfen nur die Menschen. Die Geschichten sind Begleitmaterial für Workshops "
     "zu KI im Arbeitsalltag; ein zweiter Teil erklärt die reale Technik dahinter. Dazu gibt es einen "
     "Trailer, einen Podcast{folgen}, ein PDF und ein Workshop-Handout."),
    ("Ist Reling IT eine echte Firma?",
     "Nein. Reling IT, die Kunden und alle Personen sind frei erfunden. Real sind die Konzepte "
     "Navis, Lumen und die KI-Zentrale aus einer laufenden KI-Strategie sowie das "
     "AVKK-Delegationsmodell, das im Buch als Coaching-Thema vorkommt."),
    ("Wo kann ich die Geschichten lesen?",
     "Kostenlos auf berndmarnau.de/relingit: als ganze Geschichte im Browser, als PDF oder "
     "jede Geschichte einzeln unter berndmarnau.de/relingit/geschichten/."),
]
VOID = {"img", "br", "hr", "meta", "link", "input", "source", "wbr", "col",
        "area", "base", "embed", "param", "track"}
PART_LABEL = {"geschichte": "Die Geschichten", "bezug": "Realer Bezug", "anhang": "Anhang"}


class Befund(Exception):
    pass


class Unit:
    def __init__(self, kind: str, start: int, end: int):
        self.kind = kind
        self.start = start
        self.end = end
        self.id = ""
        self.title = ""
        self.slug = ""
        self.markup = ""


class Scanner(HTMLParser):
    """Findet Geschichten (section.scene in div.road) und Kästen (direkte
    Kinder von div.wrap mit Überschrift) samt Zeichenpositionen."""

    def __init__(self, text: str):
        super().__init__(convert_charrefs=True)
        self.text = text
        self.line_starts = [0]
        for match in re.finditer("\n", text):
            self.line_starts.append(match.end())
        self.stack: list[tuple[str, dict, int]] = []
        self.wrap_depth: int | None = None
        self.units: list[Unit] = []
        self.untitled: list[Unit] = []
        self.open_units: dict[int, Unit] = {}
        self.h2_unit: Unit | None = None
        self.h2_depth: int | None = None
        self.h2_text: list[str] = []

    def absolute_pos(self) -> int:
        line, col = self.getpos()
        return self.line_starts[line - 1] + col

    def handle_starttag(self, tag, attrs):
        attributes = {k: (v or "") for k, v in attrs}
        start = self.absolute_pos()
        depth = len(self.stack)
        classes = attributes.get("class", "").split()
        parent = self.stack[-1] if self.stack else None
        unit = None
        if tag == "section" and "scene" in classes and parent and "road" in parent[1].get("class", "").split():
            unit = Unit("geschichte", start, -1)
        elif self.wrap_depth is not None and depth == self.wrap_depth + 1 and tag in ("div", "section"):
            if "cover" not in classes:
                unit = Unit("bezug", start, -1)
        if unit is not None:
            self.open_units[depth] = unit
        innermost = self.open_units[max(self.open_units)] if self.open_units else None
        if innermost is not None:
            if tag == "section" and "appendix" in classes:
                innermost.kind = "anhang"
                if attributes.get("id") and not innermost.id:
                    innermost.id = attributes["id"]
            if tag == "h2" and not innermost.title and self.h2_unit is None:
                self.h2_unit = innermost
                self.h2_depth = depth
                self.h2_text = []
                if attributes.get("id") and not innermost.id:
                    innermost.id = attributes["id"]
        if tag == "div" and "wrap" in classes and self.wrap_depth is None:
            self.wrap_depth = depth
        if tag not in VOID:
            self.stack.append((tag, attributes, start))

    def handle_startendtag(self, tag, attrs):
        if tag not in VOID:
            self.handle_starttag(tag, attrs)
            self.handle_endtag(tag)
        else:
            self.handle_starttag(tag, attrs)

    def handle_data(self, data):
        if self.h2_unit is not None:
            self.h2_text.append(data)

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        start = self.absolute_pos()
        end = self.text.find(">", start) + 1
        while self.stack:
            open_tag, _attributes, _start = self.stack.pop()
            depth = len(self.stack)
            if self.h2_unit is not None and self.h2_depth == depth:
                self.h2_unit.title = " ".join("".join(self.h2_text).split())
                self.h2_unit = None
                self.h2_depth = None
            if depth in self.open_units:
                unit = self.open_units.pop(depth)
                unit.end = end
                if unit.title and not unit.id:
                    raise Befund(f"Abschnitt ohne feste ID (Kapitel-ID fehlt): „{unit.title}“. "
                                 "Ohne ID gibt es keine stabile Adresse.")
                if unit.title and unit.id:
                    self.units.append(unit)
                elif not unit.title:
                    self.untitled.append(unit)
            if open_tag == tag:
                break


def slug_for(identifier: str) -> str:
    return identifier[4:] if identifier.startswith("kap-") else identifier


def read_release(text: str) -> tuple[str, str, str]:
    meta = re.search(r'<div\s+class="cover-meta">([\s\S]*?)</div>', text)
    if not meta:
        raise Befund("Deckblatt (cover-meta) nicht lesbar")
    version = re.search(r"<span>\s*Version\s+(\d+\.\d+)\s*</span>", meta.group(1))
    date = re.search(r"<span>\s*(\d{2})\.(\d{2})\.(\d{4})\s*</span>", meta.group(1))
    if not version or not date:
        raise Befund("Version oder Datum im Deckblatt nicht lesbar")
    day, month, year = date.groups()
    return version.group(1), f"{day}.{month}.{year}", f"{year}-{month}-{day}"


def extract_images(text: str, images: dict[str, bytes], prefix: str) -> str:
    def replace(match: re.Match) -> str:
        mime, payload = match.group(2), match.group(3)
        data = base64.b64decode("".join(payload.split()))
        extension = {"image/svg+xml": "svg", "image/jpeg": "jpg", "image/png": "png",
                     "image/webp": "webp", "image/gif": "gif"}.get(mime)
        if extension is None:
            return match.group(0)
        name = f"{IMG_DIR}/{hashlib.sha256(data).hexdigest()[:16]}.{extension}"
        images[name] = data
        return f'{match.group(1)}{prefix}{name}{match.group(4)}'

    return re.sub(r'(\bsrc\s*=\s*["\'])data:(image/[a-z+]+);base64,([A-Za-z0-9+/=\s]+)(["\'])',
                  replace, text)


def rewrite_fonts(css: str, font_dir: str) -> str:
    """Schriftpfade der Buchquelle (../assets/fonts/ und ../../assets/fonts/)
    auf den Ordner relativ zur erzeugten CSS-Datei abbilden."""
    return re.sub(r'url\((["\']?)(?:\.\./)+assets/fonts/', lambda m: f"url({m.group(1)}{font_dir}", css)


def plain_text(markup: str) -> str:
    markup = re.sub(r"<(script|style|svg|figure|table)\b[\s\S]*?</\1>", " ", markup)
    return " ".join(html.unescape(re.sub(r"<[^>]+>", " ", markup)).split())


def shorten(text: str, limit: int = 160) -> str:
    if len(text) <= limit:
        return text
    cut = text[:limit].rsplit(" ", 1)[0].rstrip(",;:–-")
    return cut + " …"


def first_paragraph(markup: str) -> str:
    for match in re.finditer(r"<p\b[^>]*>([\s\S]*?)</p>", markup):
        text = plain_text(match.group(1))
        if len(text) > 40:
            return text
    return ""


def attr(value: str) -> str:
    return html.escape(value, quote=True)


def json_ld(data: dict) -> str:
    payload = json.dumps(data, ensure_ascii=False, indent=1).replace("</", "<\\/")
    return f'<script type="application/ld+json">\n{payload}\n</script>'


NAV_CSS = """
  .statisch-nav{max-width:860px;margin:0 auto;padding:14px 24px;font:15px/1.5 "Work Sans",system-ui,sans-serif;display:flex;flex-wrap:wrap;gap:6px 18px;align-items:center}
  .statisch-nav a{color:inherit}
  .statisch-kopf{font:14px/1.5 "Work Sans",system-ui,sans-serif;opacity:.75;margin:0 0 8px}
  h1.statisch-kopf{font-weight:600;letter-spacing:0;text-transform:none}
  .statisch-fuss{font-size:13px;opacity:.8}
  .statisch-teaser{font-size:1.08em;font-style:italic;margin:0 0 24px}
  .statisch-liste{list-style:none;padding:0}
  .statisch-liste li{margin:0 0 18px}
  .statisch-liste a{font-weight:600}
  @media print{.statisch-nav{display:none}}
  /* Handybreiten bis 480 px, Umbruch bis 320 px (WCAG 2.2, 1.4.10): lange Wörter und Adressen umbrechen, Versionstabelle enger setzen. */
  @media (max-width:480px){
    .wrap{overflow-wrap:break-word}
    .voice .say, .draftitem, .vtable td:last-child{overflow-wrap:anywhere; hyphens:auto}
    .appendix{padding:24px 12px}
    .vtable th, .vtable td{padding:8px 4px}
  }
"""


def page_footer(prefix: str) -> str:
    """Fuß aller erzeugten Seiten: KI-Vermerk, Impressum und Datenschutz."""
    return (f'<footer class="statisch-nav statisch-fuss"><span>{html.escape(KI_VERMERK)}</span>'
            f'<a href="{prefix}impressum.html">Impressum</a>'
            f'<a href="{prefix}datenschutz.html">Datenschutz</a></footer>\n')


def page_head(title: str, description: str, canonical: str, css: str, icon: str,
              og_type: str, ld: dict) -> str:
    return (
        "<!doctype html>\n<html lang=\"de\">\n<head>\n<meta charset=\"utf-8\">\n"
        "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
        f"<title>{html.escape(title)}</title>\n"
        f"<meta name=\"description\" content=\"{attr(description)}\">\n"
        f"<meta name=\"author\" content=\"{AUTHOR}\">\n"
        f"<link rel=\"canonical\" href=\"{canonical}\">\n"
        f"<meta property=\"og:type\" content=\"{og_type}\">\n"
        f"<meta property=\"og:title\" content=\"{attr(title)}\">\n"
        f"<meta property=\"og:description\" content=\"{attr(description)}\">\n"
        f"<meta property=\"og:url\" content=\"{canonical}\">\n"
        "<meta property=\"og:locale\" content=\"de_DE\">\n"
        f"<link rel=\"icon\" href=\"{icon}\" type=\"image/png\">\n"
        f"<link rel=\"stylesheet\" href=\"{css}\">\n"
        f"{json_ld(ld)}\n</head>\n"
    )


def page_content(page: str) -> str:
    """Inhalt einer erzeugten Seite ohne Seitenrahmen, Versionsnummer und Datum.

    Kopf, Navigation und Fuß liegen außerhalb von <main>. Die Kopfzeile
    „Version … vom …“ und die beiden Angaben im Deckblatt zählen nicht als Inhalt.
    """
    page = page.replace("\r\n", "\n")
    main_part = re.search(r"<main\b[^>]*>([\s\S]*)</main>", page)
    content = main_part.group(1) if main_part else page
    content = re.sub(r'<p class="statisch-kopf">[\s\S]*?</p>\n?', "", content)

    def neutral_cover(match: re.Match) -> str:
        cover = re.sub(r"<span>\s*Version\s+\d+\.\d+\s*</span>", "<span>Version</span>", match.group(0))
        return re.sub(r"<span>\s*\d{2}\.\d{2}\.\d{4}\s*</span>", "<span>Datum</span>", cover)

    return re.sub(r'<div\s+class="cover-meta">[\s\S]*?</div>', neutral_cover, content)


def valid_date(value: str, latest: str) -> bool:
    try:
        return datetime.date.fromisoformat(value).isoformat() == value and value <= latest
    except ValueError:
        return False


def lastmod_for(root: Path, path: str, out: dict[str, bytes], known: dict[str, str], date_iso: str) -> str:
    """Änderungsdatum für die Sitemap: bisheriges Datum, solange der Inhalt gleich ist.

    Vergleichsstand sind die vorhandenen Seiten und die vorhandene sitemap.xml.
    Seiten ohne Vergleichsstand (neu, oder nicht von diesem Skript erzeugt wie
    Startseite und PDF) erhalten das Buchdatum. Geänderte Seiten ebenso; ist das
    Buchdatum nicht neuer als das bisherige (Korrektur ohne neue Fassung), gilt das
    Tagesdatum. Das bisherige Buchdatum steht am Eintrag der Startseite, denn die
    Seite selbst kann ein älteres Datum tragen.
    """
    today = datetime.date.today()
    # Ein Tag Spielraum: Die CI rechnet in UTC, lokal kann schon der nächste Tag sein.
    latest = max(date_iso, (today + datetime.timedelta(days=1)).isoformat())
    old_date = known.get(path, "")
    old_page = root / path
    if not valid_date(old_date, latest) or path not in out or not old_page.is_file():
        return date_iso
    old_text = old_page.read_text(encoding="utf-8", errors="replace")
    if page_content(old_text) == page_content(out[path].decode("utf-8")):
        return old_date
    old_book_date = known.get("", "")
    if not valid_date(old_book_date, latest):
        old_book_date = old_date
    if date_iso > max(old_date, old_book_date):
        return date_iso
    return max(date_iso, old_date, today.isoformat())


def build(root: Path, source_override: Path | None = None) -> dict[str, bytes]:
    source_path = source_override if source_override is not None else root / SOURCE
    if not source_path.is_absolute():
        source_path = root / source_path
    if not source_path.is_file():
        raise Befund(f"Buchfassung fehlt: {source_path}")
    text = source_path.read_text(encoding="utf-8").replace("\r\n", "\n")
    version, date_de, date_iso = read_release(text)

    head_end = text.find("</head>")
    body_start_tag = re.search(r"<body\b[^>]*>", text)
    body_end = text.rfind("</body>")
    if head_end < 0 or not body_start_tag or body_end < 0:
        raise Befund("Kopf oder Rumpf der Buchfassung nicht lesbar")
    css_raw = "\n".join(re.findall(r"<style\b[^>]*>([\s\S]*?)</style>", text[:head_end]))

    scanner = Scanner(text)
    scanner.feed(text)
    scanner.close()
    units = sorted(scanner.units, key=lambda u: u.start)
    if not units:
        raise Befund("Keine Geschichten in der Buchfassung gefunden")
    seen: set[str] = set()
    for unit in units:
        unit.slug = slug_for(unit.id)
        if not re.fullmatch(r"[a-z0-9][a-z0-9-]*", unit.slug):
            raise Befund(f"Kennung nicht als Adresse geeignet: {unit.id}")
        if unit.slug in seen:
            raise Befund(f"Kennung doppelt: {unit.slug}")
        seen.add(unit.slug)

    # Stabile Adressen: einmal vergebene Kennungen dürfen nicht entfallen.
    kennungen_path = root / KENNUNGEN_FILE
    known: list[str] = []
    if kennungen_path.is_file():
        known = [line.strip() for line in kennungen_path.read_text(encoding="utf-8").splitlines()
                 if line.strip() and not line.startswith("#")]
    missing = [slug for slug in known if slug not in seen]
    if missing:
        raise Befund("Kennung entfallen (veröffentlichte Adresse ginge kaputt): "
                     + ", ".join(f"geschichten/{s}.html" for s in missing)
                     + ". Kapitel-ID in der Buchquelle wiederherstellen.")
    kennungen = known + [u.slug for u in units if u.slug not in known]
    teaser_path = root / TEASER_FILE
    teasers: dict = {}
    if teaser_path.is_file():
        teasers = json.loads(teaser_path.read_text(encoding="utf-8"))
    unknown = sorted(set(k for k in teasers if not k.startswith("_")) - seen)
    if unknown:
        raise Befund(f"Teaser ohne Geschichte in {TEASER_FILE}: {', '.join(unknown)}")


    id_to_unit: dict[str, Unit] = {}
    for unit in units:
        unit.markup = text[unit.start:unit.end]
        for identifier in re.findall(r'\bid\s*=\s*["\']([^"\']+)["\']', unit.markup):
            id_to_unit.setdefault(identifier, unit)
        id_to_unit[unit.id] = unit

    images: dict[str, bytes] = {}
    out: dict[str, bytes] = {}

    def teaser_of(unit: Unit) -> str:
        entry = teasers.get(unit.slug)
        if isinstance(entry, dict) and entry.get("teaser"):
            return " ".join(entry["teaser"].split())
        return shorten(first_paragraph(unit.markup))

    book_url = BASE_URL + "buch.html"
    book_ld_base = {"@type": "Book", "name": BOOK_TITLE, "url": book_url,
                    "author": {"@type": "Person", "name": AUTHOR},
                    "inLanguage": "de", "bookEdition": f"Version {version}",
                    "genre": "Kurzgeschichten", "isAccessibleForFree": True}

    # --- Gestaltung: Die Kennung folgt dem Inhalt. Sonst zeigt der Browser nach einem
    # Upload neue Seiten mit gespeicherter alter Gestaltung.
    out[CSS_FILE] = ("/* Erzeugt von scripts/web/build_static_pages.py aus der Buchfassung. Nicht von Hand ändern. */\n"
                     + rewrite_fonts(css_raw, "../fonts/") + "\n" + NAV_CSS).encode("utf-8")
    css_href = f"{CSS_FILE}?v={hashlib.sha256(out[CSS_FILE]).hexdigest()[:8]}"

    # --- buch.html -------------------------------------------------------
    body = text[body_start_tag.end():body_end]
    body = extract_images(body, images, "")
    book_nav = ('<nav class="statisch-nav" aria-label="Navigation">'
                '<a href="index.html">Startseite Reling IT</a>'
                '<a href="geschichten/index.html">Alle Geschichten einzeln</a>'
                '<a href="ueber.html">Über das Buch</a>'
                '<a href="story/current/geschichte.pdf">PDF</a></nav>')
    book_ld = dict(book_ld_base, **{"@context": "https://schema.org", "datePublished": date_iso,
                                    "description": f"{EINORDNUNG} {BOOK_TEASER}",
                                    "hasPart": [{"@type": "Chapter", "name": u.title,
                                                 "url": f"{BASE_URL}geschichten/{u.slug}.html"}
                                                for u in units]})
    book = (page_head(f"{BOOK_TITLE} – die ganze Geschichte | Reling IT", shorten(EINORDNUNG, 200), book_url,
                      css_href, "assets/img/favicon.png", "book", book_ld)
            + f"<body>\n{book_nav}\n<main>\n{body}\n</main>\n{book_nav}\n{page_footer('')}</body>\n</html>\n")
    out["buch.html"] = book.encode("utf-8")

    # --- Einzelseiten ------------------------------------------------------
    css_sub = f"../{css_href}"

    def rewrite_links(markup: str, unit: Unit | None, pages: str = "", book: str = "../buch.html") -> str:
        def replace(match: re.Match) -> str:
            target = match.group(2)
            owner = id_to_unit.get(target)
            if owner is not None and owner is unit:
                return match.group(0)
            if owner is not None:
                anchor = "" if target == owner.id else f"#{target}"
                return f'{match.group(1)}{pages}{owner.slug}.html{anchor}{match.group(3)}'
            return f'{match.group(1)}{book}#{target}{match.group(3)}'
        return re.sub(r'(\bhref\s*=\s*["\'])#([^"\']+)(["\'])', replace, markup)

    for index, unit in enumerate(units):
        markup = extract_images(rewrite_links(unit.markup, unit), images, "../")
        if unit.kind == "geschichte":
            markup = f'<div class="road">\n{markup}\n</div>'
        teaser = teaser_of(unit)
        url = f"{BASE_URL}geschichten/{unit.slug}.html"
        prev_link = (f'<a href="{units[index - 1].slug}.html" rel="prev">← {html.escape(units[index - 1].title)}</a>'
                     if index > 0 else "")
        next_link = (f'<a href="{units[index + 1].slug}.html" rel="next">{html.escape(units[index + 1].title)} →</a>'
                     if index + 1 < len(units) else "")
        ld = {"@context": "https://schema.org", "@type": "Chapter", "name": unit.title,
              "url": url, "description": teaser, "inLanguage": "de",
              "author": {"@type": "Person", "name": AUTHOR}, "datePublished": date_iso,
              "position": index + 1, "isPartOf": book_ld_base}
        top_nav = ('<nav class="statisch-nav" aria-label="Navigation">'
                   '<a href="index.html">Alle Geschichten</a>'
                   f'<a href="../buch.html#{unit.id}">An dieser Stelle im ganzen Buch</a>'
                   '<a href="../index.html">Startseite Reling IT</a></nav>')
        # „frei erfunden“ nur bei Geschichten; „Realer Bezug“ und „Anhang“ sind Sachtexte (ueber.html).
        fiktion = " · frei erfunden" if unit.kind == "geschichte" else ""
        page = (page_head(f"{unit.title} | {BOOK_TITLE}", teaser, url, css_sub,
                          "../assets/img/favicon.png", "article", ld)
                + "<body>\n" + top_nav + '\n<main class="wrap">\n'
                + f'<h1 class="statisch-kopf">{BOOK_TITLE} · {PART_LABEL[unit.kind]}</h1>\n'
                + f'<p class="statisch-kopf">Version {version} vom {date_de} · {AUTHOR}{fiktion}</p>\n'
                + f'<p class="statisch-teaser">{html.escape(teaser)}</p>\n'
                + markup + "\n</main>\n"
                + f'<nav class="statisch-nav" aria-label="Weiterlesen">{prev_link}{next_link}</nav>\n'
                + f'<p class="statisch-nav statisch-einordnung">{html.escape(EINORDNUNG)} '
                  '<a href="../ueber.html">Über das Buch</a></p>\n'
                + page_footer("../")
                + "</body>\n</html>\n")
        out[f"geschichten/{unit.slug}.html"] = page.encode("utf-8")

    # --- Übersicht ---------------------------------------------------------
    sections = []
    for kind in ("geschichte", "bezug", "anhang"):
        items = [u for u in units if u.kind == kind]
        if not items:
            continue
        lines = "\n".join(
            f'<li><a href="{u.slug}.html">{html.escape(u.title)}</a><br>{html.escape(teaser_of(u))}</li>'
            for u in items)
        sections.append(f'<h2 id="{kind}">{PART_LABEL[kind]}</h2>\n<ul class="statisch-liste">\n{lines}\n</ul>')
    overview_url = f"{BASE_URL}geschichten/index.html"
    overview_ld = dict(book_ld, url=overview_url)
    overview = (page_head(f"Alle Geschichten | {BOOK_TITLE}", shorten(EINORDNUNG, 200), overview_url, css_sub,
                          "../assets/img/favicon.png", "website", overview_ld)
                + "<body>\n<nav class=\"statisch-nav\" aria-label=\"Navigation\">"
                  "<a href=\"../index.html\">Startseite Reling IT</a>"
                  "<a href=\"../buch.html\">Die ganze Geschichte</a>"
                  "<a href=\"../story/current/geschichte.pdf\">PDF</a></nav>\n"
                + '<main class="wrap">\n'
                + f"<h1>{BOOK_TITLE}</h1>\n"
                + f'<p class="statisch-kopf">Version {version} vom {date_de} · {AUTHOR}</p>\n'
                + f'<p class="statisch-teaser">{html.escape(BOOK_TEASER)}</p>\n'
                + f'<p>{html.escape(EINORDNUNG)} <a href="../ueber.html">Mehr über das Buch, die Figuren, Film und Podcast</a>.</p>\n'
                + "\n".join(sections) + "\n</main>\n" + page_footer("../") + "</body>\n</html>\n")
    out["geschichten/index.html"] = overview.encode("utf-8")

    # --- Über das Buch: Einordnung, Aufbau, Figuren, Film, Podcast ---------
    landing_path = root / "index.html"
    landing = landing_path.read_text(encoding="utf-8") if landing_path.is_file() else ""
    out["ueber.html"] = build_about(text, landing, scanner.untitled, units, version, date_de, date_iso,
                                    book_ld_base, images, rewrite_links, css_href).encode("utf-8")

    # --- Kennungen, Bilder, Sitemap ---------------------------------------
    out[KENNUNGEN_FILE] = ("# Vergebene Kennungen = stabile Adressen geschichten/<kennung>.html.\n"
                           "# Wird von scripts/web/build_static_pages.py fortgeschrieben; keine Zeile löschen.\n"
                           + "\n".join(kennungen) + "\n").encode("utf-8")
    for name, data in images.items():
        out[name] = data
    urls = ["", "ueber.html", "werkstatt.html", "systemlandschaft.html", "buch.html", "geschichten/index.html"]
    urls += [f"geschichten/{u.slug}.html" for u in units]
    urls += ["story/current/geschichte.pdf", "story/current/workshop-handout.html",
             "story/current/workshop-handout.pdf"]
    sitemap = ['<?xml version="1.0" encoding="UTF-8"?>',
               '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    sitemap_path = root / "sitemap.xml"
    old_sitemap = sitemap_path.read_text(encoding="utf-8", errors="replace") if sitemap_path.is_file() else ""
    known = dict(re.findall(r"<loc>" + re.escape(BASE_URL) + r"([^<]*)</loc><lastmod>(\d{4}-\d{2}-\d{2})</lastmod>",
                            old_sitemap))
    for path in urls:
        lastmod = lastmod_for(root, path, out, known, date_iso)
        sitemap.append(f"  <url><loc>{BASE_URL}{path}</loc><lastmod>{lastmod}</lastmod></url>")
    sitemap.append("</urlset>")
    out["sitemap.xml"] = ("\n".join(sitemap) + "\n").encode("utf-8")

    # llms.txt: Einstieg für KI-Assistenten und andere Projekte (Format nach llmstxt.org).
    raw = "https://raw.githubusercontent.com/Reling-IT/relingit/main/"
    llms_fragen = fragen(len(landing_media(landing)[1]))
    lines = [f"# {BOOK_TITLE} (Reling IT, relingit)", "", f"> {EINORDNUNG}", "",
             f"Stand: Version {version} vom {date_de}. Autor: {AUTHOR}. Sprache: Deutsch.", "",
             llms_fragen[0][1], "", f"{llms_fragen[1][0]} {llms_fragen[1][1]}", "",
             "Für einen Überblick zuerst ueber.html lesen, für den ganzen Text buch.html. "
             "Jede Geschichte hat eine feste Adresse unter geschichten/<kennung>.html; Kennungen "
             "werden nie entfernt. Dieselben Dateien liegen öffentlich im Repository Reling-IT/relingit "
             "(Zweig main), falls die Website nicht erreichbar ist.", "",
             "## Einstieg", "",
             f"- [Über das Buch]({BASE_URL}ueber.html): Worum es geht, was erfunden und was real ist, Figuren, Aufbau, Film, Podcast ([Repository]({raw}ueber.html))",
             f"- [Die ganze Geschichte]({BASE_URL}buch.html): vollständiger Text als einfache HTML-Seite ([Repository]({raw}buch.html))",
             f"- [Alle Geschichten einzeln]({BASE_URL}geschichten/index.html): Übersicht mit Kurztext ([Repository]({raw}geschichten/index.html))",
             f"- [PDF]({BASE_URL}story/current/geschichte.pdf): Buchfassung zum Herunterladen",
             f"- [Aus der Werkstatt]({BASE_URL}werkstatt.html): Wie eine Geschichte entsteht, von der Idee über den Entwurf mit KI und die Prüfung bis zur Freigabe durch den Autor ([Repository]({raw}werkstatt.html))",
             f"- [Systemlandschaft]({BASE_URL}systemlandschaft.html): Wer weiß was bei Reling IT, was läuft heute und was ist geplant; dazu der Weg einer Nachricht aus „Die veralteten Daten“ in sechs Schritten ([Repository]({raw}systemlandschaft.html))",
             ""]
    for kind in ("geschichte", "bezug", "anhang"):
        items = [u for u in units if u.kind == kind]
        if not items:
            continue
        lines += [f"## {PART_LABEL[kind]}", ""]
        lines += [f"- [{u.title}]({BASE_URL}geschichten/{u.slug}.html): {teaser_of(u)}" for u in items]
        lines.append("")
    lines += ["## Optional", "",
              f"- [Startseite]({BASE_URL}): Trailer, Podcast und Rückmeldung",
              f"- [Workshop-Handout]({BASE_URL}story/current/workshop-handout.html)",
              "- [Quellcode und Ablauf](https://github.com/Reling-IT/relingit): README.md, docs/AUFFINDBARKEIT.md", ""]
    out["llms.txt"] = "\n".join(lines).encode("utf-8")
    return out


def iso_duration(text: str) -> str:
    minutes = re.search(r"(\d+)\s*Minuten?", text)
    seconds = re.search(r"(\d+)\s*Sekunden?", text)
    return f"PT{int(minutes.group(1)) if minutes else 0}M{int(seconds.group(1)) if seconds else 0}S"


def landing_media(landing: str) -> tuple[list[dict], list[dict], dict]:
    """Liest Trailer und Podcastfolgen aus index.html (einzige Pflegestelle)."""
    videos = []
    trailer = re.search(r'<section class="trailer"[\s\S]*?</section>', landing)
    if trailer:
        block = trailer.group(0)
        title = re.search(r"<h2[^>]*>([\s\S]*?)</h2>", block)
        intro = re.search(r"<h2[\s\S]*?</h2>\s*<p>([\s\S]*?)</p>", block)
        src = re.search(r'<video[^>]*controls[\s\S]*?<source src="([^"]+)"', block)
        poster = re.search(r'<video[^>]*controls[^>]*poster="([^"]+)"', block)
        caption = re.search(r"<figcaption>([\s\S]*?)</figcaption>", block)
        if title and src:
            videos.append({"name": plain_text(title.group(1)), "description": plain_text(intro.group(1)) if intro else "",
                           "src": src.group(1), "poster": poster.group(1) if poster else "",
                           "caption": plain_text(caption.group(1)) if caption else "",
                           "duration": iso_duration(caption.group(1)) if caption else ""})
    episodes = []
    for card in re.finditer(r'<article class="audio-card">([\s\S]*?)</article>', landing):
        block = card.group(1)
        number = re.search(r'<span class="episode-number">(\d+)</span>', block)
        title = re.search(r"<strong>([\s\S]*?)</strong><span>([^<]+)</span>", block)
        summary = re.search(r'<p class="episode-summary">([\s\S]*?)</p>', block)
        src = re.search(r'<source src="([^"]+)"', block)
        size = re.search(r"<span>(MP3 · [^<]+)</span>", block)
        if number and title and src:
            episodes.append({"number": int(number.group(1)), "name": plain_text(title.group(1)),
                             "length": plain_text(title.group(2)), "duration": iso_duration(title.group(2)),
                             "description": plain_text(summary.group(1)) if summary else "",
                             "src": src.group(1), "size": plain_text(size.group(1)) if size else ""})
    podcast = {}
    intro = re.search(r'<p class="podcast-intro">([\s\S]*?)</p>', landing)
    note = re.search(r'<p class="source-note">([\s\S]*?)</p>', landing)
    cover = re.search(r'<figure class="podcast-visual">\s*<img src="([^"]+)"', landing)
    if intro:
        podcast = {"description": plain_text(intro.group(1)), "note": plain_text(note.group(1)) if note else "",
                   "cover": cover.group(1) if cover else ""}
    return videos, episodes, podcast


def build_about(text, landing, untitled, units, version, date_de, date_iso, book_ld_base,
                images, rewrite_links, css_href) -> str:
    def box(marker: str) -> str:
        for unit in untitled:
            markup = text[unit.start:unit.end]
            if marker in markup:
                return extract_images(rewrite_links(markup, None, "geschichten/", "buch.html"), images, "")
        return ""

    einordnung_box = box("Zur Einordnung:")
    aufbau_box = box("Aufbau in zwei Teilen:")
    ausgangslage_box = box("Ausgangslage:")
    personen_box = box('id="kap-personen"')
    fehlend = [name for name, inhalt in (("Zur Einordnung", einordnung_box), ("Aufbau in zwei Teilen", aufbau_box),
                                          ("Ausgangslage", ausgangslage_box), ("Personenliste kap-personen", personen_box))
               if not inhalt]
    if fehlend:
        raise Befund(f"ueber.html: Kasten in der Buchfassung nicht gefunden: {', '.join(fehlend)}")
    people = []
    for match in re.finditer(r'<div class="name">([^<]+)</div>\s*<div class="role">([^<]+)</div>', personen_box):
        people.append((html.unescape(match.group(1)).strip(), html.unescape(match.group(2)).strip()))
    videos, episodes, podcast = landing_media(landing)
    if not videos or not episodes:
        raise Befund("ueber.html: Trailer oder Podcastfolgen in index.html nicht gefunden")
    fragen_liste = fragen(len(episodes))
    url = BASE_URL + "ueber.html"

    parts = []
    for kind in ("geschichte", "bezug", "anhang"):
        items = [u for u in units if u.kind == kind]
        if items:
            links = ", ".join(f'<a href="geschichten/{u.slug}.html">{html.escape(u.title)}</a>' for u in items)
            parts.append(f"<li><b>{PART_LABEL[kind]}</b> ({len(items)}): {links}</li>")

    media = []
    for video in videos:
        media.append(f'<h3>{html.escape(video["name"])}</h3>\n<p>{html.escape(video["description"])}</p>\n'
                     f'<p><a href="{video["src"]}">Film ansehen (MP4)</a> · {html.escape(video["caption"])}. '
                     'Die Texte im Film stehen zum Nachlesen auf der <a href="index.html#trailer">Startseite</a>.</p>')
    if episodes:
        rows = "\n".join(
            f'<li><b>Folge {e["number"]:02d}: {html.escape(e["name"])}</b> ({html.escape(e["length"])}). '
            f'{html.escape(e["description"])} <a href="{e["src"]}">Anhören (MP3)</a></li>' for e in episodes)
        media.append(f'<h3>Podcast: {len(episodes)} Folgen</h3>\n<p>{html.escape(podcast.get("description", ""))}</p>\n'
                     f'<ul class="statisch-liste">\n{rows}\n</ul>\n<p>{html.escape(podcast.get("note", ""))}</p>')
    media.append('<h3>Zum Lesen und Mitnehmen</h3>\n<ul class="statisch-liste">'
                 '<li><a href="buch.html">Die ganze Geschichte als Webseite</a></li>'
                 '<li><a href="story/current/geschichte.pdf">Die ganze Geschichte als PDF</a></li>'
                 '<li><a href="story/current/workshop-handout.html">Workshop-Handout</a> '
                 '(<a href="story/current/workshop-handout.pdf">PDF</a>)</li>'
                 '<li><a href="lesen.html">Leseansicht mit Inhaltsverzeichnis</a></li></ul>')

    characters = [{"@type": "Person", "name": name, "description": f"Fiktive Figur: {role}"}
                  for name, role in people if name not in ("Navis", "Lumen")]
    concepts = [{"@type": "Thing", "name": name, "description": f"{role}; reales Konzept aus der KI-Strategie, im Buch als Figur"}
                for name, role in people if name in ("Navis", "Lumen")]
    graph = [dict(book_ld_base, **{"@id": BASE_URL + "buch.html#buch", "datePublished": date_iso,
                                   "description": EINORDNUNG, "character": characters, "about": concepts,
                                   "workExample": [{"@type": "Book", "bookFormat": "https://schema.org/EBook",
                                                    "url": BASE_URL + "buch.html"},
                                                   {"@type": "DigitalDocument", "encodingFormat": "application/pdf",
                                                    "url": BASE_URL + "story/current/geschichte.pdf"}]})]
    for video in videos:
        entry = {"@type": "VideoObject", "name": video["name"], "description": video["description"],
                 "contentUrl": BASE_URL + video["src"], "uploadDate": TRAILER_DATUM, "inLanguage": "de"}
        if video["poster"]:
            entry["thumbnailUrl"] = BASE_URL + video["poster"]
        if video["duration"]:
            entry["duration"] = video["duration"]
        graph.append(entry)
    if episodes:
        series = {"@type": "PodcastSeries", "@id": url + "#podcast", "name": f"{BOOK_TITLE} – Podcast",
                  "description": podcast.get("description", ""), "url": BASE_URL + "index.html#podcast",
                  "inLanguage": "de"}
        if podcast.get("cover"):
            series["image"] = BASE_URL + podcast["cover"]
        graph.append(series)
        for e in episodes:
            graph.append({"@type": "PodcastEpisode", "name": e["name"], "episodeNumber": e["number"],
                          "description": e["description"], "timeRequired": e["duration"],
                          "partOfSeries": {"@id": url + "#podcast"}, "inLanguage": "de",
                          "associatedMedia": {"@type": "MediaObject", "contentUrl": BASE_URL + e["src"],
                                              "encodingFormat": "audio/mpeg"}})
    graph.append({"@type": "FAQPage", "mainEntity": [
        {"@type": "Question", "name": frage, "acceptedAnswer": {"@type": "Answer", "text": antwort}}
        for frage, antwort in fragen_liste]})
    ld = {"@context": "https://schema.org", "@graph": graph}
    faq = "\n".join(f"<h3>{html.escape(frage)}</h3>\n<p>{html.escape(antwort)}</p>" for frage, antwort in fragen_liste)

    nav = ('<nav class="statisch-nav" aria-label="Navigation"><a href="index.html">Startseite Reling IT</a>'
           '<a href="buch.html">Die ganze Geschichte</a><a href="geschichten/index.html">Alle Geschichten einzeln</a></nav>')
    return (page_head(f"Über das Buch: {BOOK_TITLE} – Figuren, Aufbau, Film und Podcast", shorten(EINORDNUNG, 200),
                      url, css_href, "assets/img/favicon.png", "website", ld)
            + "<body>\n" + nav + '\n<main class="wrap">\n'
            + f"<h1>Über das Buch: {BOOK_TITLE}</h1>\n"
            + f'<p class="statisch-kopf">Version {version} vom {date_de} · {AUTHOR}</p>\n'
            + f'<p class="statisch-teaser">{html.escape(EINORDNUNG)}</p>\n'
            + f"<p>{html.escape(BOOK_TEASER)}</p>\n"
            + '<h2 id="kurz-erklaert">Kurz erklärt</h2>\n' + faq + "\n"
            + '<h2 id="einordnung">Was erfunden ist und was real</h2>\n' + einordnung_box + "\n"
            + '<h2 id="ausgangslage">Ausgangslage</h2>\n' + ausgangslage_box + "\n"
            + '<h2 id="aufbau">Aufbau</h2>\n' + aufbau_box + "\n"
            + f'<ul class="statisch-liste">\n{"".join(parts)}\n</ul>\n'
            + '<h2 id="figuren">Wer vorkommt</h2>\n' + personen_box + "\n"
            + '<h2 id="medien">Film, Podcast und Downloads</h2>\n' + "\n".join(media) + "\n"
            + "</main>\n" + nav + "\n" + page_footer("") + "</body>\n</html>\n")


def normalized(data: bytes, name: str) -> bytes:
    if name.endswith((".html", ".xml", ".txt", ".svg", ".css", ".json", ".md")):
        return data.replace(b"\r\n", b"\n")
    return data


def main() -> int:
    # Umlaute in der Windows-Konsole lesbar ausgeben.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--pruefen", action="store_true", help="nur vergleichen, nichts schreiben")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]))
    parser.add_argument("--quelle", help="andere Buchfassung prüfen (z. B. source/fahrt-zum-kunden.html)")
    parser.add_argument("--nur-kennungen", action="store_true",
                        help="nur prüfen, ob die Quelle lesbar ist und keine Kennung entfällt; nichts schreiben")
    args = parser.parse_args()
    root = Path(args.root)
    try:
        out = build(root, Path(args.quelle) if args.quelle else None)
        if args.nur_kennungen:
            print(f"OK: Buchfassung lesbar, keine veröffentlichte Kennung entfällt ({args.quelle or SOURCE}).")
            return 0
    except Befund as error:
        print(f"FEHLER: {error}", file=sys.stderr)
        return 1
    except (OSError, ValueError) as error:
        print(f"FEHLER: Eingabe nicht lesbar: {error}", file=sys.stderr)
        return 2

    managed = {p.relative_to(root).as_posix() for d in ("geschichten", IMG_DIR)
               if (root / d).is_dir() for p in (root / d).iterdir() if p.is_file()}
    managed.discard(TEASER_FILE)
    stale = sorted(managed - set(out))
    if args.pruefen:
        findings = []
        for name, data in sorted(out.items()):
            path = root / name
            if not path.is_file():
                findings.append(f"fehlt: {name}")
            elif normalized(path.read_bytes(), name) != normalized(data, name):
                findings.append(f"veraltet: {name}")
        findings += [f"überzählig: {name}" for name in stale]
        if findings:
            print("FEHLER: Statische Seiten passen nicht zur Buchfassung. "
                  "Neu erzeugen mit: python scripts/web/build_static_pages.py", file=sys.stderr)
            for finding in findings:
                print(f"  {finding}", file=sys.stderr)
            return 1
        print(f"OK: {len(out)} statische Dateien passen zur Buchfassung "
              f"({sum(1 for n in out if n.startswith('geschichten/') and n.endswith('.html')) - 1} Einzelseiten).")
        return 0

    # sitemap.xml zuerst: Bricht der Lauf danach ab, gelten die noch alten Seiten beim
    # nächsten Lauf weiter als geändert (dann mit Tagesdatum), und keine Änderung bleibt unsichtbar.
    for name, data in sorted(out.items(), key=lambda item: item[0] != "sitemap.xml"):
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.is_file() or path.read_bytes() != data:
            path.write_bytes(data)
    for name in stale:
        (root / name).unlink()
        print(f"  entfernt: {name}")
    print(f"OK: {len(out)} statische Dateien geschrieben, {len(stale)} veraltete entfernt.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
