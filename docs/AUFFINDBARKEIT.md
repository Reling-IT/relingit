# Auffindbarkeit: Buch für Suchmaschinen und KI lesbar

Stand 19.12.2026. Entscheidung des Product Owners (19.12.2026): Das Buch soll bei Suchmaschinen auffindbar und für KI-Abrufer lesbar sein. Ziel: Leserinnen und Leser finden das Buch, und aus anderen Projekten lässt sich auf einzelne Geschichten verweisen.

## Warum es das braucht

`lesen.html` und `anhang.html` laden den Buchtext per JavaScript von Supabase in ein abgeschottetes iframe. Wer eine Seite ohne JavaScript abruft (KI-Assistenten, viele Suchmaschinen), sieht dort nur „Geschichte wird geladen …“. Die Leseansicht bleibt für Menschen unverändert; daneben gibt es statische Seiten.

## Was erzeugt wird

`scripts/web/build_static_pages.py` (nur Python-Standardbibliothek) erzeugt aus `story/current/fahrt-zum-kunden.html`:

| Datei | Zweck |
|---|---|
| `buch.html` | ganze Geschichte als einfache HTML-Seite, Bilder als eigene Dateien |
| `ueber.html` | Über das Buch: „Worum geht es bei Reling IT?“ (Antwort zum Übernehmen), was erfunden und was real ist, Ausgangslage, Aufbau, Figuren, Trailer, Podcast, PDF und Handout; strukturierte Daten `Book` mit Figuren, `VideoObject`, `PodcastSeries`/`PodcastEpisode`, `FAQPage` |
| `geschichten/index.html` | Übersicht mit Kurztext je Geschichte |
| `geschichten/<kennung>.html` | eine Seite je Geschichte, Kasten oder Anhang (stabile Adresse) |
| `assets/css/buch.css` | Gestaltung der Buchfassung für diese Seiten |
| `assets/img/buch/*` | Bilder aus der Buchfassung, Name = Prüfsumme |
| `sitemap.xml` | Liste aller Adressen für Suchmaschinen mit Änderungsdatum je Seite |
| `llms.txt` | Einstieg für KI-Assistenten und andere Projekte (Format nach llmstxt.org), mit Website- und Repository-Adressen |
| `geschichten/kennungen.txt` | vergebene Kennungen, nicht auf den Webspace |

Jede Seite trägt Titel, Beschreibung (`meta description`), kanonische Adresse, Open-Graph-Angaben und strukturierte Daten (schema.org `Book` und `Chapter`). Skripte enthalten die Seiten nicht; die strukturierten Daten sind ein nicht ausführbarer `application/ld+json`-Block.

Trailer und Podcastfolgen liest der Generator aus `index.html` (einzige Pflegestelle). Ändert sich dort eine Folge, `ueber.html` neu erzeugen; `ci-check.ps1` meldet sonst „veraltet: ueber.html“. Die Antworten unter „Kurz erklärt“ stehen als `FRAGEN` im Generator.

Abnahmefrage des Owners (19.12.2026): „Worum geht es bei relingit?“ muss sich aus `ueber.html` in einem Absatz beantworten lassen.

## Stabile Adressen

Die Kennung ist die Kapitel-ID der Buchquelle ohne `kap-` (Beispiel: `kap-veraltete-daten` → `geschichten/veraltete-daten.html`). Einmal vergebene Kennungen stehen in `geschichten/kennungen.txt`. Fehlt eine davon in einer neuen Buchfassung, bricht der Generator ab („Kennung entfallen“); dann die Kapitel-ID in der Buchquelle wiederherstellen. Kapitel umbenennen heißt also: Titel ändern, ID behalten.

Zum Verweisen aus anderen Projekten immer die Einzelseite nehmen, zum Beispiel `https://berndmarnau.de/relingit/geschichten/veraltete-daten.html`. `lesen.html#kap-…` funktioniert nur für Menschen mit JavaScript.

## Zugriff aus anderen Projekten

Cloud-Sitzungen erreichen berndmarnau.de nicht immer. Sie lesen dieselben Dateien aus dem öffentlichen Repository, zum Beispiel `https://raw.githubusercontent.com/Reling-IT/relingit/main/llms.txt`, dann `ueber.html`, `buch.html` oder `geschichten/<kennung>.html`.

## Kurztexte (Teaser)

`geschichten/teaser.json` enthält je Kennung einen Kurztext. Er steht in der Suchmaschinen-Beschreibung, in der Übersicht und über der Geschichte. Er soll zum Lesen einladen und nichts vorwegnehmen. Fehlt ein Eintrag, nimmt der Generator den ersten Absatz. Nach einer Änderung neu erzeugen.

## Ablauf

- Neu erzeugen: `python scripts/web/build_static_pages.py` (unter Windows auch `py -3 …`).
- `scripts/publish-release.ps1` erzeugt die Seiten nach dem Kopieren der neuen Buchfassung automatisch und meldet sie als „FTP-Upload nötig“: Die statischen Seiten kommen nur per FTP auf den Webspace und veralten sonst gegenüber der Fassung in Supabase.
- Änderungsdatum (`lastmod`) in `sitemap.xml`: Eine erzeugte Seite behält ihr bisheriges Datum, solange ihr Inhalt gleich ist. Versionsnummer, Datum, Kopf, Navigation, Fuß und `buch.css` zählen nicht. Geänderte und neue Seiten erhalten das Buchdatum; bei einer Korrektur ohne neues Buchdatum gilt das Tagesdatum. Alle nicht erzeugten Adressen (Startseite, PDF, Handout) tragen immer das Buchdatum.
  - Vergleichsstand sind die vorhandenen Seiten und die vorhandene `sitemap.xml`. Deshalb im Arbeitsklon erzeugen und alles zusammen einchecken. Fehlt `sitemap.xml` oder ist sie beschädigt, zuerst aus Git wiederherstellen; sonst erhalten alle Seiten ohne Meldung das Buchdatum. Nach Probeläufen mit einem Entwurf die erzeugten Dateien vor dem endgültigen Lauf auf den eingecheckten Stand zurücksetzen.
  - `--pruefen` erkennt ungültige Daten, aber kein zu altes. Bei einem Merge-Konflikt `sitemap.xml` und alle erzeugten Seiten vom selben Zweig nehmen und danach neu erzeugen.
- `scripts/ci-check.ps1` prüft mit `--pruefen`, dass alle Dateien zur Buchfassung passen; `tests/statische-seiten.Tests.ps1` prüft Kennungen, Beschreibungen und Sitemap.
- `scripts/build-upload.ps1` nimmt die Seiten ins FTP-Paket auf (ohne `kennungen.txt` und `teaser.json`).

## Einmalig durch den Owner

1. `docs/vorlagen/robots.txt` einmalig in den Stamm des Webspace laden (`https://berndmarnau.de/robots.txt`, eine Ebene über `relingit`). Stand 19.12.2026: Live gibt es dort keine Datei (404), der Abruf als Googlebot und GoogleOther liefert 200; die Vorlage ergänzt nur den Verweis auf die Sitemap.
2. In der Google Search Console die Domain bestätigen, `sitemap.xml` einreichen und `buch.html` per URL-Prüfung zur Indexierung anmelden.
3. Nach dem Upload prüfen: `curl -s https://berndmarnau.de/relingit/buch.html | grep -c "Kaffeeecke"` liefert mindestens 1.
