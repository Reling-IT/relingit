---
titel: 'Upload-Checkliste v1.43'
datum: 2026-12-11
---

# Upload-Checkliste v1.43

Meilenstein P1 „Nora I“, Auftrag R107. Erstellt am 11.12.2026 von einer KI-Sitzung auf Auftrag des Product Owners im Chat. Upload, Admin-Bereich und Tag macht bzw. gibt der Product Owner frei.

## FTP-Paket

| Feld | Wert |
|---|---|
| Datei | `output/ftp/relingit-upload-v1.43-2026-12-09-ohne-audio.zip` im Arbeitsklon `C:\dev\relingit` (nicht in Git) |
| SHA-256 | `DDCB377B8AF6CEF0D11C04E06A8F7DB89042F1C5167DF65CDE3B9A777CB87354` |
| Größe | 7042572 Byte, 41 Einträge (40 Nutzdateien + Manifest) |
| Gebaut aus | `main` cba7b08 (Merge #80); `./scripts/publish-release.ps1 -OhneAudio -VergleichMit v1.40`, Exit 0; Archiv `archive/ftp-packages/20261211-051642-300` |
| Prüfung | `pruefe-paket.ps1 -ErwartetHash DDCB377B…`, Exit 0: 40 von 40 Prüfsummen gleich Manifest, 0 fehlend, 0 zusätzlich. Ein Vorgängerpaket v1.40 liegt lokal nicht vor; Vergleich gegen den Vorgänger deshalb nicht gelaufen |
| Freigabe | Sichtung G3 bis G5 vollständig Ja (privat), G8 im [PR #77](https://github.com/Reling-IT/relingit/pull/77) durch den Product Owner |

- FTP-Upload nötig laut `publish-release.ps1` (Vergleich mit Tag v1.40): **nein**. Geändert sind nur Rückfallwerte (Version, Datum, Seitenzahl) in `index.html`, `assets/js/app.js`, `lesen.html`, `anhang.html`. Die Live-Seite liest diese Werte aus Supabase; ein FTP-Upload hält nur die Rückfallwerte aktuell (Empfehlung der KI: mit hochladen).
- Handout geändert: nein. Im Admin-Bereich kein Handout auswählen.
- `story/current/fahrt-zum-kunden.html` im ZIP hat Zeilenenden CRLF (`main`-Checkout, 1661926 Byte); die Datei für den Admin-Bereich hat LF (Sollwert unten). Bekannt seit v1.40, nur Zeilenenden.
- Beim Upload die Live-MP3 nicht löschen (Paket ohne Audio).

## Supabase und Speicher

Sollwerte abgeleitet aus Stand cba7b08 (2026-12-10), Branch main mit `scripts/live-pruefen.ps1 -NurSollwerte`.

Reihenfolge: 1. FTP-Paket (falls nötig), 2. Admin-Bereich: Eintrag `story_release`, 3. Admin-Bereich: Dateien in `story/current`, 4. Live-Prüfung mit `./scripts/publish-release.ps1 -NurPruefen` (Exit 0).

Ein FTP-Upload ändert die Startseitenzeile (Version, Seiten, Datum) und die Links zu PDF, Handout und Lesefassung nicht: Sie kommen aus Supabase. Zeigt die Seite Altes, zuerst privates Fenster oder hartes Neuladen, dann Supabase prüfen.

| Feld in `story_release` (id=current) | Sollwert |
|---|---|
| version | 1.43 |
| display_date | 9. Dezember 2026 |
| page_count | 94 (Quelle: pdfinfo story/current/geschichte.pdf) |

| Datei in `story/current` | Größe (Byte) | SHA-256 |
|---|---|---|
| geschichte.pdf | 2471136 | `6923f2d6f33c6478ca12f734c364bea6e54e0a133c9f54bad43b451fdbc384c0` |
| fahrt-zum-kunden.html | 1659260 (Zeilenenden LF) | `fe421de1ff6cc5c100506d2ce1a4956e58d593191e45e816f378034866941bbe` |
| workshop-handout.pdf | 217169 | `1ed0758b7d9d9fb9ea39201f50d3212b0c068ecc4c86e8aff5f53cc9328a0700` |
| workshop-handout.html | 7054 (Zeilenenden LF) | `a75c8e4c859ff2bca0106b617c90f267e64bbbfcd47ac2974fec6d1485946a63` |

Live-Stand vor dem Upload (`live-pruefen.ps1`, 2026-12-11T04:01:37Z, Exit 1 wie erwartet): v1.40, 16. November 2026, 80 Seiten; Handout und Webspace (ohne Rückfallwerte) bereits gleich Soll.

## Vor dem Upload

- [ ] Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“ am 15. oder 16.12. neu abgerufen (nur lesend); bei Abweichung erst entscheiden, dann hochladen

## Nach dem Upload

- [ ] 1. FTP-Paket hochgeladen (falls gewünscht, siehe oben)
- [ ] 2. Admin-Bereich: Eintrag `story_release` (Version, Datum, Seitenzahl wie oben)
- [ ] 3. Admin-Bereich: Dateien in `story/current` (Buchfassung HTML und PDF; Handout nicht)
- [ ] 4. `./scripts/publish-release.ps1 -NurPruefen` mit Exit 0, Ausgabe mit Zeitstempel im R09-Bericht
- [ ] 5. Startseite im privaten Fenster gesichtet
- [ ] 6. Danach Tag v1.43 auf den Commit, aus dem das Paket gebaut wurde (cba7b08; nur mit Freigabe)
