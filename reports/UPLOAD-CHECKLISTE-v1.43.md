---
titel: 'Upload-Checkliste v1.43'
datum: 2026-12-21
---

# Upload-Checkliste v1.43

Meilenstein P1 „Nora I“, Auftrag R107. **Ausgeführt am Dienstag, 29.12.2026**, durch den Product Owner von Hand. Geplant war Montag, 28.12.2026 (Entscheidung Product Owner 21.12.2026, `wochenziele/2026-KW53.yaml`); der Puffer bis 31.01.2027 wurde nicht gebraucht. Diese Fassung gilt für das Paket `5871730D…` aus `main` **edd4db3** und ersetzt alle früheren Fassungen, zuletzt die vom 17.12.2026 zum Paket `92667C01…`. Dessen Sichtung und G8 gelten nicht für das neue Paket.

Erstellt von einer KI-Sitzung auf Auftrag des Product Owners im Chat. Upload, Admin-Bereich und Tag macht bzw. gibt der Product Owner frei.

## FTP-Paket

| Feld | Wert |
|---|---|
| Datei | `output/ftp/relingit-upload-v1.43-2026-12-09-edd4db3.zip` im Arbeitsklon (nicht in Git) |
| SHA-256 | `5871730DF214E86BA9FD2432C9A989D2C901A0DFE8EAF77CD15FEC49CC05C78F` |
| Größe | 59891435 Byte, 97 Einträge (96 Nutzdateien + Manifest), mit den drei Podcastfolgen |
| Gebaut aus | `main` edd4db3 ([PR #123](https://github.com/Reling-IT/relingit/pull/123)), `./scripts/build-upload.ps1 -Suffix edd4db3`, Exit 0, Manifest vom 2026-12-21 06:16:26 +01:00 |
| Prüfung | `pruefe-paket.ps1` Exit 0, MP3 3 von 3 gleich `SHA256SUMS.txt`; CI auf `main` edd4db3 grün ([Lauf 50733887424](https://github.com/Reling-IT/relingit/actions/runs/50733887424)) |
| Freigabe | **erteilt am 22.12.2026:** Sichtung 40 von 40 Ja (G3 bis G5, mit Anhören der drei Folgen), `freigabe-pruefen.ps1` mit allen Tests Exit 0 (G1, 135 Tests grün; Lauf auf `main` ffc6030, 22.12.2026 05:59), G8 durch den Product Owner im [Kommentar in PR #123](https://github.com/Reling-IT/relingit/pull/123#issuecomment-7938203347) mit der Prüfsumme des ZIP |

Stand 22.12.2026: `main` ffc6030 ändert seit edd4db3 nur `CLAUDE.md`, `docs/PILOT.md` und `docs/vorrat-feiertage.yaml`, keine Paketdatei.

## Was per FTP hochgeladen wird

**FTP-Upload nötig: ja, 65 Dateien** (56 neu, 9 geändert; Vergleich des Pakets mit Tag v1.40, Textdateien ohne Unterschied der Zeilenenden). Die übrigen 31 Dateien sind unverändert. Sie mit hochzuladen schadet nicht. Binär übertragen.

| Schritt | Dateien | Anzahl | Art |
|---|---|---|---|
| A | `assets/audio/v1-43-01-ki-praxis-statt-hype.mp3`, `v1-43-02-vergessener-klick.mp3`, `v1-43-03-gruene-haken.mp3` | 3 | neu |
| A | `assets/video/reling-it-dezember-2026-trailer.mp4`, `assets/img/trailer-dezember-2026-poster.jpg` | 2 | neu |
| A | Ordner `assets/img/buch/` | 7 | neu |
| A | `assets/css/buch.css` | 1 | neu |
| B | `story/current/fahrt-zum-kunden.html`, `story/current/geschichte.pdf` | 2 | geändert |
| C | Ordner `geschichten/` | 39 | neu |
| C | `buch.html`, `ueber.html`, `llms.txt`, `sitemap.xml` | 4 | neu |
| D | `assets/css/styles.css`, `datenschutz.html`, `lesen.html`, `anhang.html`, `index.html` | 5 | geändert |
| E | `assets/js/app.js` | 1 | geändert |
| F | `.htaccess` | 1 | geändert |

- **`story/current` diesmal auch per FTP.** Die früheren Fassungen schlossen das aus. Auf dem Webspace liegen dort Kopien der v1.40 (Abruf 21.12.2026). `index.html`, `buch.html`, `ueber.html`, `llms.txt`, `sitemap.xml` und die Übersicht der Geschichten verlinken `story/current/geschichte.pdf` direkt; ohne den Upload führt der Link zum alten PDF.
- `app.js` nach allen Seiten: Sonst kündigt die Hinweiskarte Geschichten an, die noch fehlen (`docs/NEUE-GESCHICHTE.md`).
- `.htaccess` zuletzt und einzeln: Ein Fehler darin träfe die ganze Seite. Danach sofort die Startseite aufrufen. Lädt sie nicht: nur die in Schritt 3 gesicherte `.htaccess` zurückspielen und erneut prüfen.
- Handout geändert: nein. Im Admin-Bereich kein Handout auswählen.
- Die vier alten MP3 auf dem Server zunächst liegen lassen, sie werden für einen Rückfall gebraucht (Schritt 14).

## Supabase und Speicher

Sollwerte aus `scripts/live-pruefen.ps1 -NurSollwerte`, Stand `main` a1da404 (21.12.2026), Buchfassung unverändert seit edd4db3.

| Feld in `story_release` (id=current) | Sollwert |
|---|---|
| version | 1.43 |
| display_date | 9. Dezember 2026 |
| page_count | 96 (Quelle: pdfinfo story/current/geschichte.pdf) |

| Datei in `story/current` | Größe (Byte) | SHA-256 |
|---|---|---|
| geschichte.pdf | 2527294 | `dc45791e85507c78a5c406a8a5661a5b31d584e41d32d394f01aca4c64985af4` |
| fahrt-zum-kunden.html | 1673310 (Zeilenenden LF) | `4d794258a604b5cda422129442eed05f8f3051fc940a6661f7c03f75b1215655` |
| workshop-handout.pdf | 217169 | `1ed0758b7d9d9fb9ea39201f50d3212b0c068ecc4c86e8aff5f53cc9328a0700` |
| workshop-handout.html | 7054 (Zeilenenden LF) | `a75c8e4c859ff2bca0106b617c90f267e64bbbfcd47ac2974fec6d1485946a63` |

Größe und Prüfsumme der HTML-Dateien gelten für LF-Zeilenenden; `story/current/fahrt-zum-kunden.html` im ZIP hat CRLF. `live-pruefen.ps1` gleicht die Zeilenenden vor dem Vergleich an, beide Fassungen sind verwendbar. Die Anzeige von Version, Datum und Seitenzahl auf der Startseite kommt aus Supabase, nicht aus dem FTP-Upload.

## Vor dem Upload

- [x] 1. Sichtung ohne offenen Punkt, alle Tests grün, G8 für `5871730D…` erteilt (bis Mi 23.12.); erledigt am 22.12.2026, G8 im [Kommentar des Product Owners in PR #123](https://github.com/Reling-IT/relingit/pull/123#issuecomment-7938203347) (Ort: Entscheidung Product Owner 22.12.2026). `freigabe-pruefen.ps1` meldet G8 auf `main` immer als gesperrt, das ist erwartet (`docs/FREIGABE.md`)
- [x] 2. Am Upload-Tag: `git fetch`; Arbeitsklon auf `main`, sauber und gleich `origin/main`; `git diff --name-only edd4db3 origin/main` zeigt keine Paketdatei, sonst neu bauen und neu sichten. Prüfsumme des ZIP vergleichen. **Erledigt am 29.12.2026** laut Sitzungsnotiz (Prüfsumme gleich, keine Paketdatei geändert); am 31.12.2026 erneut bestätigt.
- [ ] 3. Die `.htaccess` vom Server per FTP herunterladen und zur Rückfallsicherung legen; im FTP-Programm versteckte Dateien anzeigen (per HTTPS gesperrt, deshalb bisher nicht gesichert). **Nicht belegt:** Ob die Datei am Upload-Tag gesichert wurde, bestätigt nur der Product Owner.
- [ ] 4. Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“: am 17.12.2026 bestätigt; erneuter Blick nur, wenn der Product Owner es wünscht

## Upload (geplant Mo 28.12.2026, ausgeführt Di 29.12.2026)

Zuerst Admin-Bereich, dann FTP. Das weicht wegen der Hinweiskarte bewusst von der allgemeinen Reihenfolge (FTP zuerst) ab, siehe `docs/NEUE-GESCHICHTE.md`.

- [x] 5. Admin-Bereich, ein Formular, Teil 1: Version, Datum und Seitenzahl wie oben eintragen, noch nicht absenden. **Erledigt am 29.12.2026** (Meldung des Product Owners, Ergebnis am 31.12.2026 live geprüft).
- [x] 6. Teil 2: `source/fahrt-zum-kunden.html` und `source/Die-Fahrt-zum-Kunden.pdf` aus dem Arbeitsklon (`main`, Schritt 2) auswählen, kein Handout, dann einmal veröffentlichen. Der Admin-Bereich nimmt die PDF nur unter diesem Namen an, nicht als `geschichte.pdf`. Beide Dateien sind in Git gleich denen in `story/current`. **Erledigt am 29.12.2026** (Meldung des Product Owners, Ergebnis am 31.12.2026 live geprüft).
- [x] 7. FTP in der Reihenfolge A bis F, versteckte Dateien anzeigen (`.htaccess`). `UPLOAD-MANIFEST.txt` nicht hochladen. **Erledigt am 29.12.2026** (Meldung des Product Owners, Ergebnis am 31.12.2026 live geprüft). Abweichung: `UPLOAD-MANIFEST.txt` wurde mit hochgeladen.
- [x] 8. `docs/vorlagen/robots.txt` in den Stamm der Domain laden (`https://berndmarnau.de/robots.txt`, eine Ebene über `relingit`; nicht im Paket). **Erledigt am 29.12.2026** (Meldung des Product Owners, Ergebnis am 31.12.2026 live geprüft).

## Nach dem Upload

- [x] 9. `./scripts/publish-release.ps1 -NurPruefen` mit Exit 0, Ausgabe mit Zeitstempel im R09-Bericht. **Bestanden am 31.12.2026** (`reports/R09-NACHPRUEFUNG-v1.43.md`).
- [x] 10. `./scripts/pruefe-podcast-live.ps1` mit Exit 0. **Bestanden am 31.12.2026** (`reports/R09-NACHPRUEFUNG-v1.43.md`).
- [x] 11. R122 Phase B: 64 der 65 Dateien per HTTPS gegen `UPLOAD-MANIFEST.txt` (Text ohne Unterschied der Zeilenenden). `.htaccess` ist per HTTPS gesperrt (403) und wird an der Wirkung geprüft: `llms.txt` und `sitemap.xml` mit `charset=utf-8`, `story/current/fahrt-zum-kunden.html` mit `X-Robots-Tag: noindex`, Startseite 200. **Bestanden am 31.12.2026** (`reports/R09-NACHPRUEFUNG-v1.43.md`).
- [x] 12. `robots.txt` im Stamm liefert 200 und nennt die Sitemap; `buch.html` enthält „Kaffeeecke“. **Bestanden am 31.12.2026** (`reports/R09-NACHPRUEFUNG-v1.43.md`).
- [ ] 13. Sichtung im privaten Fenster mit hartem Neuladen: Startseite, Hinweiskarte („Jetzt lesen“ führt zu „Der Antrag“, Karte lässt sich schließen), Trailer nach Klick, drei Podcastfolgen, PDF mit 96 Seiten, `ueber.html`, eine Seite unter `geschichten/`, `datenschutz.html`
- [ ] 14. Erst wenn 9 bis 13 bestanden sind und kein Rückfall mehr nötig ist: die vier alten MP3 auf dem Server löschen (`ki-als-beifahrer-im-it-systemhaus.mp3`, `vom-logbuch-zum-ki-ticketsystem.mp3`, `warum-ki-nicht-lenken-darf.mp3`, `roman-als-ki-blaupause.mp3`). Danach `./scripts/pruefe-podcast-live.ps1` noch einmal mit Exit 0. Das spätere Löschen weicht bewusst von `docs/PODCAST.md` ab, weil ein Rückfall auf v1.40 die alten Folgen braucht. Gesichert im Release `podcast-2026-10`. Entscheidung und Ausführung: Product Owner
- [ ] 15. Tag v1.43 auf edd4db3 (nur mit Freigabe)
- [ ] 16. Google Search Console: Domain bestätigen, Sitemap einreichen, `buch.html` anmelden (`docs/AUFFINDBARKEIT.md`)

Bei Abweichungen: `reports/RUECKFALL-v1.40.md`, Entscheidung beim Product Owner.

## Offen

- Mit P2: Stand der IHK Hannover in der Anhang-Box „Projektarbeit in Zahlen“ nachziehen (Product Owner, 17.12.2026).
- Nach dem Upload: R120 (Lücken in `ci-check.ps1` bei der Hinweiskarte). Betrifft nur das Prüfskript.
- Vorschlag (Claude): `story/current` und `.htaccess` in die Vorlage `docs/vorlagen/UPLOAD-CHECKLISTE.md` aufnehmen.
