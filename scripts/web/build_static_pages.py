#!/usr/bin/env python3
"""Erzeugt aus der veröffentlichten Buchfassung statische, maschinenlesbare Seiten.

Warum: lesen.html lädt den Buchtext per JavaScript nach. Suchmaschinen und
KI-Abrufer ohne JavaScript sehen dort nur „Geschichte wird geladen …“
(Befund 19.12.2026, docs/AUFFINDBARKEIT.md). Dieses Skript schreibt deshalb:

  buch.html                    ganze Geschichte als einfache HTML-Seite
  geschichten/index.html       Übersicht aller Geschichten mit Kurztext
  geschichten/<kennung>.html   eine Seite je Geschichte (stabile Adresse)
  geschichten/kennungen.txt    vergebene Kennungen; keine darf entfallen
  assets/img/buch/*            eingebettete Bilder als eigene Dateien
  assets/css/buch.css          Gestaltung der Buchfassung für diese Seiten
  sitemap.xml                  Wegweiser für Suchmaschinen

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
    "bereitet vor, Lumen fragt nach, entscheiden darf nur sie. Frei erfundene "
    "Geschichten aus dem Alltag des Systemhauses Reling IT, mit echtem Bezug "
    "zur Technik dahinter."
)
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
                if unit.title and unit.id:
                    self.units.append(unit)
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
  .statisch-teaser{font-size:1.08em;font-style:italic;margin:0 0 24px}
  .statisch-liste{list-style:none;padding:0}
  .statisch-liste li{margin:0 0 18px}
  .statisch-liste a{font-weight:600}
  @media print{.statisch-nav{display:none}}
"""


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


def build(root: Path) -> dict[str, bytes]:
    source_path = root / SOURCE
    if not source_path.is_file():
        raise Befund(f"Buchfassung fehlt: {SOURCE}")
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

    # --- buch.html -------------------------------------------------------
    body = text[body_start_tag.end():body_end]
    body = extract_images(body, images, "")
    book_nav = ('<nav class="statisch-nav" aria-label="Navigation">'
                '<a href="index.html">Startseite Reling IT</a>'
                '<a href="geschichten/index.html">Alle Geschichten einzeln</a>'
                '<a href="story/current/geschichte.pdf">PDF</a></nav>')
    book_ld = dict(book_ld_base, **{"@context": "https://schema.org", "datePublished": date_iso,
                                    "description": BOOK_TEASER,
                                    "hasPart": [{"@type": "Chapter", "name": u.title,
                                                 "url": f"{BASE_URL}geschichten/{u.slug}.html"}
                                                for u in units]})
    book = (page_head(f"{BOOK_TITLE} – die ganze Geschichte | Reling IT", BOOK_TEASER, book_url,
                      "assets/css/buch.css", "assets/img/favicon.png", "book", book_ld)
            + f"<body>\n{book_nav}\n{body}\n{book_nav}\n</body>\n</html>\n")
    out["buch.html"] = book.encode("utf-8")

    # --- Einzelseiten ------------------------------------------------------
    css_sub = "../assets/css/buch.css"
    out[CSS_FILE] = ("/* Erzeugt von scripts/web/build_static_pages.py aus der Buchfassung. Nicht von Hand ändern. */\n"
                     + rewrite_fonts(css_raw, "../fonts/") + "\n" + NAV_CSS).encode("utf-8")

    def rewrite_links(markup: str, unit: Unit) -> str:
        def replace(match: re.Match) -> str:
            target = match.group(2)
            owner = id_to_unit.get(target)
            if owner is unit:
                return match.group(0)
            if owner is not None:
                anchor = "" if target == owner.id else f"#{target}"
                return f'{match.group(1)}{owner.slug}.html{anchor}{match.group(3)}'
            return f'{match.group(1)}../buch.html#{target}{match.group(3)}'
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
        page = (page_head(f"{unit.title} | {BOOK_TITLE}", teaser, url, css_sub,
                          "../assets/img/favicon.png", "article", ld)
                + "<body>\n" + top_nav + '\n<div class="wrap">\n'
                + f'<p class="statisch-kopf">{BOOK_TITLE} · {PART_LABEL[unit.kind]} · '
                  f'Version {version} vom {date_de} · {AUTHOR} · frei erfunden</p>\n'
                + f'<p class="statisch-teaser">{html.escape(teaser)}</p>\n'
                + markup + "\n</div>\n"
                + f'<nav class="statisch-nav" aria-label="Weiterlesen">{prev_link}{next_link}</nav>\n'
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
    overview = (page_head(f"Alle Geschichten | {BOOK_TITLE}", BOOK_TEASER, overview_url, css_sub,
                          "../assets/img/favicon.png", "website", overview_ld)
                + "<body>\n<nav class=\"statisch-nav\" aria-label=\"Navigation\">"
                  "<a href=\"../index.html\">Startseite Reling IT</a>"
                  "<a href=\"../buch.html\">Die ganze Geschichte</a>"
                  "<a href=\"../story/current/geschichte.pdf\">PDF</a></nav>\n"
                + '<div class="wrap">\n'
                + f"<h1>{BOOK_TITLE}</h1>\n"
                + f'<p class="statisch-kopf">Version {version} vom {date_de} · {AUTHOR}</p>\n'
                + f'<p class="statisch-teaser">{html.escape(BOOK_TEASER)}</p>\n'
                + "\n".join(sections) + "\n</div>\n</body>\n</html>\n")
    out["geschichten/index.html"] = overview.encode("utf-8")

    # --- Kennungen, Bilder, Sitemap ---------------------------------------
    out[KENNUNGEN_FILE] = ("# Vergebene Kennungen = stabile Adressen geschichten/<kennung>.html.\n"
                           "# Wird von scripts/web/build_static_pages.py fortgeschrieben; keine Zeile löschen.\n"
                           + "\n".join(kennungen) + "\n").encode("utf-8")
    for name, data in images.items():
        out[name] = data
    urls = ["index.html", "buch.html", "geschichten/index.html"]
    urls += [f"geschichten/{u.slug}.html" for u in units]
    urls += ["story/current/geschichte.pdf"]
    sitemap = ['<?xml version="1.0" encoding="UTF-8"?>',
               '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    for path in urls:
        sitemap.append(f"  <url><loc>{BASE_URL}{path}</loc><lastmod>{date_iso}</lastmod></url>")
    sitemap.append("</urlset>")
    out["sitemap.xml"] = ("\n".join(sitemap) + "\n").encode("utf-8")
    return out


def normalized(data: bytes, name: str) -> bytes:
    if name.endswith((".html", ".xml", ".txt", ".svg")):
        return data.replace(b"\r\n", b"\n")
    return data


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--pruefen", action="store_true", help="nur vergleichen, nichts schreiben")
    parser.add_argument("--root", default=str(Path(__file__).resolve().parents[2]))
    args = parser.parse_args()
    root = Path(args.root)
    try:
        out = build(root)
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

    for name, data in out.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.is_file() or path.read_bytes() != data:
            path.write_bytes(data)
    for name in stale:
        (root / name).unlink()
    print(f"OK: {len(out)} statische Dateien geschrieben, {len(stale)} veraltete entfernt.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
