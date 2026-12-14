---
titel: 'Upload-Checkliste v1.43'
datum: 2026-12-11
---

# Upload-Checkliste v1.43

Meilenstein P1 „Nora I“, Auftrag R107. Upload geplant am **Donnerstag, 17.12.2026** (Richttermin P1: 20.12.2026). **Nachtrag 14.12.2026:** Planänderung wegen der Pause vom 15. bis 17.12. ([PR #93](https://github.com/Reling-IT/relingit/pull/93)): Kammerseiten am 18.12., Upload in KW 52, Richttermin P1 23.12.2026 (Puffer bis 31.01.2027). Die Daten unten gelten entsprechend. Stand dieser Checkliste: `main` **a74dd7d** (nach #81, #82, #84, [PR #83 Hinweiskarte „Neu bei Reling IT“](https://github.com/Reling-IT/relingit/pull/83) und [PR #85 Hinweiskarte: Schließen unter älterem Safari, Fokus nach Mausklick](https://github.com/Reling-IT/relingit/pull/85)). Überholt sind die Fassungen 9c711d5 (Stand cba7b08, Paket `DDCB377B…`) und 927242d (Stand 8e8d9d6, Paket `42A8BE0B…`).

Erstellt von einer KI-Sitzung auf Auftrag des Product Owners im Chat. Upload, Admin-Bereich und Tag macht bzw. gibt der Product Owner frei.

## FTP-Paket

| Feld | Wert |
|---|---|
| Datei | `output/ftp/relingit-upload-v1.43-2026-12-09-ohne-audio.zip` im Arbeitsklon `C:\dev\relingit` (nicht in Git) |
| SHA-256 | `0F7AE0D1EC4B32156A0932AE20251B2514AB76F4C58D48607FECBEED8FA7C32C` |
| Größe | 7045293 Byte, 41 Einträge (40 Nutzdateien + Manifest) |
| Gebaut aus | `main` a74dd7d (Merge #85); `./scripts/publish-release.ps1 -OhneAudio -VergleichMit v1.40`, Exit 0; Archiv `archive/ftp-packages/20261211-075158-618` (enthält das überholte Paket `42A8BE0B…`) |
| Prüfung | `pruefe-paket.ps1 -ErwartetHash 0F7AE0D1…`, Exit 0: 40 von 40 Prüfsummen gleich Manifest. Gegen Paket v1.40 (`C4107586…`): 8 Nutzdateien geändert, 32 unverändert, 0 neu, 0 entfallen. Gegen das überholte Paket `42A8BE0B…`: nur `assets/js/app.js` geändert |
| Vorher | `scripts/ci-check.ps1` Exit 0; `Invoke-Pester -Path tests` 113 von 113 bestanden; CI auf `main` grün ([Lauf 48730899757](https://github.com/Reling-IT/relingit/actions/runs/48730899757)) (11.12.2026, `main` a74dd7d) |
| Freigabe | Sichtung G3 bis G5 vollständig Ja (privat), G8 im [PR #77 Geschichte v1.43](https://github.com/Reling-IT/relingit/pull/77) durch den Product Owner; Hinweiskarte und Datenschutzsatz in PR #83 (Wortlaut vom Product Owner bestätigt), Nacharbeit in PR #85 (vom Product Owner am geprüften Head 6795b6c zusammengeführt) |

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

Sollwerte aus `scripts/live-pruefen.ps1 -NurSollwerte`, Stand a74dd7d (unverändert gegenüber cba7b08; #83 und #85 ändern die Buchfassung nicht).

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

Live-Stand vor dem Upload (`publish-release.ps1 -NurPruefen`, Abruf 2026-12-11T06:52:16Z, Sollstand a74dd7d, Exit 1 wie erwartet): 6 Abweichungen. `story_release` steht auf 1.40, 16. November 2026, 80 Seiten; `geschichte.pdf` und `fahrt-zum-kunden.html` im Speicher sind alt; `assets/js/app.js` auf dem Webspace ist alt. Handout (beide Dateien) und `index.html` (ohne Rückfallwerte) sind bereits gleich Soll.

## Reihenfolge

Abweichend von der allgemeinen Reihenfolge in der Ausgabe von `live-pruefen.ps1` (FTP zuerst) gilt für diese Veröffentlichung `docs/NEUE-GESCHICHTE.md`, Abschnitt „Hinweiskarte auf der Startseite“: **`assets/js/app.js` erst hochladen, wenn v1.43 über den Admin-Bereich veröffentlicht ist.** Sonst kündigt die Karte Geschichten an, die live noch fehlen. Deshalb zuerst Admin-Bereich, dann FTP.

## Vor dem Upload

- [ ] 1. **Am 15. oder 16.12.2026:** Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“ neu abrufen (nur lesend). Bei Abweichung erst entscheiden (ggf. Textänderung mit neuer Sichtung und neuem Paket), dann hochladen.
- [ ] 2. Am Upload-Tag: `git fetch`; `main` noch a74dd7d? Sonst Paket neu bauen und diese Checkliste nachziehen. Prüfsumme des ZIP mit `0F7AE0D1…C32C` vergleichen.

## Upload (geplant 17.12.2026, neu KW 52)

- [ ] 3. Admin-Bereich: Eintrag `story_release` (Version, Datum, Seitenzahl wie oben)
- [ ] 4. Admin-Bereich: Dateien in `story/current` (Buchfassung HTML und PDF; Handout nicht)
- [ ] 5. FTP: `assets/js/app.js`, `assets/css/styles.css`, `datenschutz.html`, `index.html`, `lesen.html`, `anhang.html` aus dem Paket
- [ ] 6. `./scripts/publish-release.ps1 -NurPruefen` mit Exit 0, Ausgabe mit Zeitstempel im R09-Bericht
- [ ] 7. Startseite im privaten Fenster gesichtet (hartes Neuladen: `app.js` wird ohne Versionskennung geladen); Hinweiskarte erscheint, „Jetzt lesen“ führt zu „Der Antrag“; `datenschutz.html` zeigt den neuen Absatz. Wenn möglich auch unter Safari: Karte lässt sich schließen
- [ ] 8. Danach Tag v1.43 auf den Commit, aus dem das Paket gebaut wurde (a74dd7d; nur mit Freigabe)

## Offen

- Erledigt: Die zwei Soll-Befunde der vierten Zweitprüfung zu PR #83 (Safari vor 15.4, Fokus nach Mausklick) sind mit PR #85 behoben.
- Folgeauftrag (Vorschlag, nach dem Upload): `scripts/ci-check.ps1` meldet nichts, wenn `link:` im Block der Hinweiskarte fehlt; die Fassung in einfachen Anführungszeichen hat keinen eigenen Test (Zweitprüfung zu PR #85, Soll 1 und 2). Betrifft nur das Prüfskript, nicht das Paket.
