---
titel: 'Upload-Checkliste v1.43'
datum: 2026-12-17
---

# Upload-Checkliste v1.43

Meilenstein P1 „Nora I“, Auftrag R107. Upload geplant am **Montag, 21.12.2026**, P1 live am Dienstag, 22.12.2026 (Richttermin seit [PR #97 Termine: P1 live auf 22.12.2026](https://github.com/Reling-IT/relingit/pull/97); klappt der Upload bis 21.12. nicht, P1 ab KW 2 2027 als Richtwert, Puffer bis 31.01.2027). Stand dieser Checkliste: `main` **f7baa7f** (Merge von [PR #100 Startseite: Dezember-Trailer mit Player im eigenen Abschnitt](https://github.com/Reling-IT/relingit/pull/100)). Überholt sind die Fassungen vom 11.12.2026 (Stand a74dd7d, Paket `0F7AE0D1…`), 9c711d5 (Stand cba7b08, Paket `DDCB377B…`) und 927242d (Stand 8e8d9d6, Paket `42A8BE0B…`).

Erstellt von einer KI-Sitzung auf Auftrag des Product Owners im Chat. Upload, Admin-Bereich und Tag macht bzw. gibt der Product Owner frei.

## FTP-Paket

| Feld | Wert |
|---|---|
| Datei | `output/ftp/relingit-upload-v1.43-2026-12-09-f7baa7f-ohne-audio.zip` im Arbeitsklon `C:\dev\relingit` (nicht in Git) |
| SHA-256 | `92667C011BE97F2DF1F8A74D6072F644979BFC7B4F3A4FDD61A27E5C8F43E9D9` |
| Größe | 14191777 Byte, 43 Einträge (42 Nutzdateien + Manifest) |
| Gebaut aus | `main` f7baa7f; `./scripts/build-upload.ps1 -OhneAudio -Suffix f7baa7f`, ohne Fehler beendet („42 aktuelle Quelldateien bytegenau im ZIP bestätigt“); Manifest erstellt 2026-12-17 05:43:22 +01:00 |
| Prüfung | `pruefe-paket.ps1 -ErwartetHash 92667C01… -Vorgaenger <Paket 0F7AE0D1…>`, Exit 0: 42 von 42 Prüfsummen gleich Manifest, ZIP-Hash gleich Erwartung. Gegen das Vorgängerpaket `0F7AE0D1…`: 2 geändert (`index.html`, `assets/css/styles.css`), 2 neu (`assets/video/reling-it-dezember-2026-trailer.mp4`, `assets/img/trailer-dezember-2026-poster.jpg`), 38 unverändert, 0 entfallen |
| Vorher | `Invoke-Pester -Path tests` 113 von 113 bestanden (Pester 6.3.0); `scripts/ci-check.ps1` Exit 0; CI auf `main` f7baa7f grün ([Lauf 49976317053](https://github.com/Reling-IT/relingit/actions/runs/49976317053)) (17.12.2026) |
| Freigabe | Sichtung G3 bis G5 vollständig Ja (privat), G8 im [PR #77 Geschichte v1.43](https://github.com/Reling-IT/relingit/pull/77) durch den Product Owner; Hinweiskarte in PR #83 und #85; Dezember-Trailer in PR #100 (vom Product Owner am 17.12.2026 zusammengeführt) |

Im Paket weiterhin enthalten: Hero-Trailer `assets/video/fahrt-zum-kunden-trailer.mp4` mit Poster `assets/img/trailer-poster.jpg`, Avatare `assets/img/avatare/navis.svg` und `assets/img/avatare/lumen.svg`. Keine MP3 im Paket (gebaut mit `-OhneAudio`, `docs/PODCAST.md`).

**FTP-Upload nötig: ja.** Gegenüber dem Live-Stand v1.40 hochzuladen:

| Datei | Grund |
|---|---|
| `assets/js/app.js` | Hinweiskarte „Neu bei Reling IT“ und Rückfallwerte v1.43 |
| `assets/css/styles.css` | Stil der Hinweiskarte und des Abschnitts „Der Trailer“ |
| `datenschutz.html` | Abschnitt 5: Satz zum Merker der Hinweiskarte, Stand 11. Dezember 2026 |
| `index.html` | Abschnitt „Der Trailer“ (`#trailer`) und Rückfallwerte |
| `lesen.html`, `anhang.html` | nur Rückfallwerte (Version, Datum, Seitenzahl); mit hochladen, damit die Rückfallwerte stimmen |
| `assets/video/reling-it-dezember-2026-trailer.mp4`, `assets/img/trailer-dezember-2026-poster.jpg` | neu, Dezember-Trailer mit Poster (PR #100) |

- `story/current/*` im ZIP nicht per FTP hochladen; die Buchfassung geht über den Admin-Bereich (Supabase). `story/current/fahrt-zum-kunden.html` im ZIP hat CRLF (`main`-Checkout); maßgeblich ist die LF-Fassung mit dem Sollwert unten.
- Handout geändert: nein. Im Admin-Bereich kein Handout auswählen.
- Beim Upload die Live-MP3 nicht löschen (Paket ohne Audio).

## Supabase und Speicher

Sollwerte abgeleitet aus Stand f7baa7f (2026-12-17), Branch main mit `scripts/live-pruefen.ps1 -NurSollwerte` (Exit 0; unverändert gegenüber a74dd7d).

Reihenfolge laut Skript: 1. FTP-Paket (falls nötig), 2. Admin-Bereich: Eintrag `story_release`, 3. Admin-Bereich: Dateien in `story/current`, 4. Live-Prüfung mit `./scripts/publish-release.ps1 -NurPruefen` (Exit 0). Für diese Veröffentlichung gilt abweichend der Abschnitt „Reihenfolge“ unten.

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

Live-Stand vor dem Upload: zuletzt am 2026-12-11T06:52:16Z mit `publish-release.ps1 -NurPruefen` abgerufen (Sollstand a74dd7d, 6 Abweichungen wie erwartet; `story_release` auf 1.40). Am Upload-Tag erneut abrufen.

## Reihenfolge

Abweichend von der allgemeinen Reihenfolge (FTP zuerst) gilt für diese Veröffentlichung `docs/NEUE-GESCHICHTE.md`, Abschnitt „Hinweiskarte auf der Startseite“: **`assets/js/app.js` erst hochladen, wenn v1.43 über den Admin-Bereich veröffentlicht ist.** Sonst kündigt die Karte Geschichten an, die live noch fehlen. Deshalb zuerst Admin-Bereich, dann FTP.

## Vor dem Upload

- [x] 1. Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“ am **17.12.2026** neu abgerufen (nur lesend; vorgezogen vom 18.12., Entscheidung Product Owner): alle Fakten unverändert. Einzige Abweichung: die Seite der IHK Hannover nennt jetzt „Stand 11.12.2026“ (Buch: 16.09.2026, Abruf 07.12.). Entscheidung Product Owner 17.12.2026: P1 bleibt wie gebaut, Angabe wird mit P2 nachgezogen (vorgemerkt in der Übergabenotiz).
- [ ] 2. Am Upload-Tag: `git fetch`; Prüfsumme des ZIP mit `92667C01…E9D9` vergleichen. Steht `main` nicht mehr auf f7baa7f, mit `git diff --stat f7baa7f origin/main` und `pruefe-paket.ps1` prüfen, ob eine Paketdatei (Liste `$publicFiles` in `scripts/build-upload.ps1`) geändert ist; nur dann Paket neu bauen und diese Checkliste nachziehen (Entscheidung Product Owner 17.12.2026). Stand 17.12.: `main` f920dfd, seit f7baa7f nur `wochenziele/` geändert, Paket gültig.

## Upload (geplant Mo 21.12.2026)

- [ ] 3. Admin-Bereich: Eintrag `story_release` (Version, Datum, Seitenzahl wie oben)
- [ ] 4. Admin-Bereich: Dateien in `story/current` (Buchfassung HTML und PDF; Handout nicht)
- [ ] 5. FTP: `assets/js/app.js`, `assets/css/styles.css`, `datenschutz.html`, `index.html`, `lesen.html`, `anhang.html`, `assets/video/reling-it-dezember-2026-trailer.mp4`, `assets/img/trailer-dezember-2026-poster.jpg` aus dem Paket
- [ ] 6. `./scripts/publish-release.ps1 -NurPruefen` mit Exit 0, Ausgabe mit Zeitstempel im R09-Bericht
- [ ] 7. Startseite im privaten Fenster gesichtet (hartes Neuladen: `app.js` wird ohne Versionskennung geladen); Hinweiskarte erscheint, „Jetzt lesen“ führt zu „Der Antrag“; Abschnitt „Der Trailer“ zeigt das Poster und spielt nach Klick ab; `datenschutz.html` zeigt den neuen Absatz. Wenn möglich auch unter Safari: Karte lässt sich schließen
- [ ] 8. Danach Tag v1.43 auf den Commit, aus dem das Paket gebaut wurde (f7baa7f; nur mit Freigabe)

## Offen

- Folgeauftrag (Vorschlag, nach dem Upload): `scripts/ci-check.ps1` meldet nichts, wenn `link:` im Block der Hinweiskarte fehlt; die Fassung in einfachen Anführungszeichen hat keinen eigenen Test (Zweitprüfung zu PR #85, Soll 1 und 2). Betrifft nur das Prüfskript, nicht das Paket.
