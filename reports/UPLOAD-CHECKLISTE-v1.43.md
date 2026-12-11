---
titel: 'Upload-Checkliste v1.43'
datum: 2026-12-11
---

# Upload-Checkliste v1.43

Meilenstein P1 „Nora I“, Auftrag R107. Upload geplant am **Donnerstag, 17.12.2026** (Richttermin P1: 20.12.2026). Stand dieser Checkliste: `main` **8e8d9d6** (nach #81, #82, #84 und [PR #83 Hinweiskarte „Neu bei Reling IT“](https://github.com/Reling-IT/relingit/pull/83)). Die erste Fassung vom 11.12.2026 (Commit 9c711d5, Stand cba7b08, Paket `DDCB377B…`) ist damit überholt.

Erstellt von einer KI-Sitzung auf Auftrag des Product Owners im Chat. Upload, Admin-Bereich und Tag macht bzw. gibt der Product Owner frei.

## FTP-Paket

| Feld | Wert |
|---|---|
| Datei | `output/ftp/relingit-upload-v1.43-2026-12-09-ohne-audio.zip` im Arbeitsklon `C:\dev\relingit` (nicht in Git) |
| SHA-256 | `42A8BE0B7B07F5F5B286711805AABA187AC74BAF9D3D000BBF72BD25CB4B6D73` |
| Größe | 7045273 Byte, 41 Einträge (40 Nutzdateien + Manifest) |
| Gebaut aus | `main` 8e8d9d6 (Merge #83); `./scripts/publish-release.ps1 -OhneAudio -VergleichMit v1.40`, Exit 0; Archiv `archive/ftp-packages/20261211-070518-565` (enthält das überholte Paket `DDCB377B…`) |
| Prüfung | `pruefe-paket.ps1 -ErwartetHash 42A8BE0B… -Vorgaenger <Paket v1.40 C4107586…>`, Exit 0: 40 von 40 Prüfsummen gleich Manifest; gegenüber v1.40 8 Nutzdateien geändert, 32 unverändert, 0 neu, 0 entfallen |
| Vorher | `scripts/ci-check.ps1` Exit 0; `Invoke-Pester -Path tests` 112 von 112 bestanden (11.12.2026, `main` 8e8d9d6) |
| Freigabe | Sichtung G3 bis G5 vollständig Ja (privat), G8 im [PR #77 Geschichte v1.43](https://github.com/Reling-IT/relingit/pull/77) durch den Product Owner; Hinweiskarte und Datenschutzsatz in PR #83 (Wortlaut vom Product Owner bestätigt) |

Gegenüber v1.40 geändert (8): `datenschutz.html`, `index.html`, `lesen.html`, `anhang.html`, `assets/css/styles.css`, `assets/js/app.js`, `story/current/fahrt-zum-kunden.html`, `story/current/geschichte.pdf`.

**FTP-Upload nötig: ja** (`publish-release.ps1`, Vergleich mit Tag v1.40):

| Datei | Grund |
|---|---|
| `assets/js/app.js` | Hinweiskarte „Neu bei Reling IT“ und Rückfallwerte v1.43 |
| `assets/css/styles.css` | Stil der Hinweiskarte (vom Skript als „weitere öffentliche Datei geändert“ gemeldet) |
| `datenschutz.html` | Abschnitt 5: Satz zum Merker der Hinweiskarte, Stand 11. Dezember 2026 |
| `index.html`, `lesen.html`, `anhang.html` | nur Rückfallwerte (Version, Datum, Seitenzahl); mit hochladen, damit die Rückfallwerte stimmen |

- `story/current/*` im ZIP nicht per FTP hochladen; die Buchfassung geht über den Admin-Bereich (Supabase). `story/current/fahrt-zum-kunden.html` im ZIP hat CRLF (`main`-Checkout); maßgeblich ist die LF-Fassung mit dem Sollwert unten.
- Handout geändert: nein. Im Admin-Bereich kein Handout auswählen.
- Beim Upload die Live-MP3 nicht löschen (Paket ohne Audio).

## Supabase und Speicher

Sollwerte aus `scripts/live-pruefen.ps1 -NurSollwerte`, Stand 8e8d9d6 (unverändert gegenüber cba7b08; #83 ändert die Buchfassung nicht).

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

Live-Stand vor dem Upload (`publish-release.ps1 -NurPruefen`, Abruf 2026-12-11T06:05:47Z, Exit 1 wie erwartet): 6 Abweichungen. `story_release` steht auf 1.40, 16. November 2026, 80 Seiten; `geschichte.pdf` und `fahrt-zum-kunden.html` im Speicher sind alt; `assets/js/app.js` auf dem Webspace ist alt. Handout (beide Dateien) und `index.html` (ohne Rückfallwerte) sind bereits gleich Soll.

## Reihenfolge

Abweichend von der allgemeinen Reihenfolge in der Ausgabe von `live-pruefen.ps1` (FTP zuerst) gilt für diese Veröffentlichung `docs/NEUE-GESCHICHTE.md`, Abschnitt „Hinweiskarte auf der Startseite“: **`assets/js/app.js` erst hochladen, wenn v1.43 über den Admin-Bereich veröffentlicht ist.** Sonst kündigt die Karte Geschichten an, die live noch fehlen. Deshalb zuerst Admin-Bereich, dann FTP.

## Vor dem Upload

- [ ] 1. **Am 15. oder 16.12.2026:** Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“ neu abrufen (nur lesend). Bei Abweichung erst entscheiden (ggf. Textänderung mit neuer Sichtung und neuem Paket), dann hochladen.
- [ ] 2. Am Upload-Tag: `git fetch`; `main` noch 8e8d9d6? Sonst Paket neu bauen und diese Checkliste nachziehen. Prüfsumme des ZIP mit `42A8BE0B…6D73` vergleichen.

## Upload am 17.12.2026

- [ ] 3. Admin-Bereich: Eintrag `story_release` (Version, Datum, Seitenzahl wie oben)
- [ ] 4. Admin-Bereich: Dateien in `story/current` (Buchfassung HTML und PDF; Handout nicht)
- [ ] 5. FTP: `assets/js/app.js`, `assets/css/styles.css`, `datenschutz.html`, `index.html`, `lesen.html`, `anhang.html` aus dem Paket
- [ ] 6. `./scripts/publish-release.ps1 -NurPruefen` mit Exit 0, Ausgabe mit Zeitstempel im R09-Bericht
- [ ] 7. Startseite im privaten Fenster gesichtet (hartes Neuladen: `app.js` wird ohne Versionskennung geladen); Hinweiskarte erscheint, „Jetzt lesen“ führt zu „Der Antrag“; `datenschutz.html` zeigt den neuen Absatz
- [ ] 8. Danach Tag v1.43 auf den Commit, aus dem das Paket gebaut wurde (8e8d9d6; nur mit Freigabe)

## Offen

- Die vierte Zweitprüfung von PR #83 (Head 9d6406a, ohne Muss) nennt zwei Soll-Befunde in `assets/js/app.js`: Unter Safari vor 15.4 lässt sich die Karte nicht schließen; nach dem Schließen per Maus springt die Tab-Reihenfolge an die Fußzeile. Eine Korrektur wäre ein eigener PR; danach müssten Paket und Checkliste erneut nachgezogen werden. Entscheidung beim Product Owner.
