---
titel: 'Rückfallpaket v1.40 vor dem Upload v1.43 (R122, Phase A)'
datum: 2026-12-18
auftrag: R122 (ops/queue, queue/R122.yaml)
---

# Rückfallpaket v1.40 (R122, Phase A)

Rolle: KI-Sitzung, Auftrag des Product Owners im Chat vom 18.12.2026 (Arbeitspaket aus dem Tagesabschluss 17.12.). Ich habe nur gelesen und per HTTPS GET abgerufen. Ich habe nichts per FTP übertragen, den Admin-Bereich nicht benutzt und nichts in Supabase geschrieben.

## Ergebnis

- Abruf am 18.12.2026, 03:24:58Z: Alle zehn Dateien des Live-Stands sind gesichert.
- Die Sicherung liegt lokal außerhalb aller Repositorys in `C:\dev\relingit-rueckfall\v1.40-live-2026-12-18\` und enthält `SHA256SUMS.txt`.
- Alle zehn Dateien stimmen, LF-normalisiert, mit Tag v1.40 (84ae342) überein. Es gibt keine Abweichung.
- `scripts/live-pruefen.ps1 -Projekt <Worktree Tag v1.40>` (Abruf 03:25:08Z) endete mit Exit 0 („Live-Stand entspricht dem Sollstand“). Das Skript stammt aus `main` c4c22fa, weil es am Tag v1.40 noch nicht existierte. Der Auftrag nennt `-NurSollwerte`. Ich habe zusätzlich den vollen Abgleich laufen lassen, der den Live-Stand gegen die Sollwerte prüft und deshalb der stärkere Beleg ist. Auch `-NurSollwerte` endete mit Exit 0.
- `story_release` (id=current, Abruf 03:25:08Z): version `1.40`, display_date `16. November 2026`, page_count `80`.

## Dateien und Prüfsummen (SHA-256)

Bei den Textdateien ist zusätzlich der Hash nach LF-Normalisierung angegeben, berechnet wie in `live-pruefen.ps1`. Bei den PDF-Dateien gilt nur der Hash über die Bytes. Die Hashes stehen groß geschrieben, `live-pruefen.ps1` gibt sie klein aus. Inhaltlich sind sie gleich.

| Datei | Größe (Byte) | SHA-256 Bytes | SHA-256 LF-normalisiert |
| --- | ---: | --- | --- |
| Webspace `index.html` | 12868 | `5F01013B77F7B25DE03C9573FF16F744474021FB0EF0E160ED7E9EFE9478743F` | gleich |
| Webspace `lesen.html` | 2160 | `FF2DA79C7DD7223F95D8B47883FDBA4C31CDD1BA4CB97273F9F3A0E8D8C8E4D3` | gleich |
| Webspace `anhang.html` | 2507 | `DF9BFA629D3AB4FCA50F5EFE8BDF9676299A13BEC8CFC3B627C4049AB4AA432B` | gleich |
| Webspace `datenschutz.html` | 6711 | `A451AAC17FAF35A366D35C60E80A302CEBDACA6BC68328C9659B3D14168A0DF4` | gleich |
| Webspace `assets/js/app.js` | 4511 | `DCF5E96A4A59AEF5876FC626FE60E02BB1FEFFF0624979D2EE02FBB1915464C6` | `E3D40D1810911EA23AC178B30189B6F6B7E77EEA11E784BBD00C7F8E16353C0C` |
| Webspace `assets/css/styles.css` | 14313 | `A4F2AF98BCE0E68A8799B4C343258404F9F8C0D45E7343DE252CACB645EDD038` | gleich |
| Speicher `story/current/geschichte.pdf` | 2080126 | `C421ED717551F688CC26647B4A883AB973FD7C085CEC665EC3CC0B5792526AE1` | – |
| Speicher `story/current/fahrt-zum-kunden.html` | 1622808 | `EF71AB34FB0E27C87656DD7B95D816837F9DAFAC65F6D9965C0D96B788E05E31` | gleich |
| Speicher `story/current/workshop-handout.pdf` | 217169 | `1ED0758B7D9D9FB9EA39201F50D3212B0C068ECC4C86E8AFF5F53CC9328A0700` | – |
| Speicher `story/current/workshop-handout.html` | 7054 | `A75C8E4C859FF2BCA0106B617C90F267E64BBBFCD47AC2974FEC6D1485946A63` | gleich |

## Ergänzung vom 21.12.2026 (Paket `5871730D…`)

Das neue Paket v1.43 (`main` edd4db3, SHA-256 `5871730D…C78F`) ersetzt `92667C01…` und bringt mehr Dateien mit. Upload am Mo 28.12.2026. Für den Rückfall heißt das:

- **`story/current` auf dem Webspace** wird diesmal überschrieben. Die Kopien dort sind heute gleich Tag v1.40 (Abruf 21.12.2026, Text ohne Unterschied der Zeilenenden). Rückfall mit denselben Dateien aus der Sicherung.
- **`.htaccess`** ist in der Sicherung nicht enthalten, weil der Server sie per HTTPS sperrt (403). Vor dem Upload per FTP herunterladen (Upload-Checkliste, Schritt 3). Ersatz ist die Fassung am Tag v1.40; ob sie gleich der Live-Fassung ist, ist nicht geprüft.
- **Alte Podcastfolgen:** Die Startseite v1.40 bindet die vier alten MP3 ein. Sie bleiben deshalb auf dem Server, bis kein Rückfall mehr nötig ist. Sicherung: Release `podcast-2026-10`.
- **Neue Dateien ohne Gegenstück in v1.40** (drei MP3, `geschichten/`, `buch.html`, `ueber.html`, `llms.txt`, `sitemap.xml`, `assets/css/buch.css`, `assets/img/buch/`, Trailer und Poster) bleiben liegen. Die statischen Seiten zeigen dann weiter v1.43; ob sie bei einem längeren Rückfall entfernt werden, entscheidet der Product Owner.

## Reihenfolge bei einem Rückfall

Der Rückfall wird nur auf Entscheidung des Product Owners ausgeführt, und zwar vom Product Owner selbst.

Lädt die Seite direkt nach dem Upload der `.htaccess` nicht mehr, zuerst nur die gesicherte `.htaccess` per FTP zurückspielen und erneut prüfen. Oft ist danach kein weiterer Rückfall nötig. Sonst:

1. `assets/js/app.js` in der Fassung v1.40 per FTP hochladen. Damit verschwindet die Hinweiskarte.
2. Die übrigen Webspace-Dateien aus der Sicherung per FTP hochladen: `index.html`, `lesen.html`, `anhang.html`, `datenschutz.html`, `assets/css/styles.css`, dazu `story/current/fahrt-zum-kunden.html` und `story/current/geschichte.pdf` und die `.htaccess` der v1.40 (einzeln, danach sofort die Startseite aufrufen).
3. Im Admin-Bereich in einem Formular die Werte von v1.40 eintragen (1.40, 16. November 2026, 80), dazu `source/fahrt-zum-kunden.html` und `source/Die-Fahrt-zum-Kunden.pdf` vom Tag v1.40 auswählen (Worktree des Tags) und einmal veröffentlichen. Der Admin-Bereich nimmt die PDF nur unter diesem Namen an; die Datei `geschichte.pdf` aus der Sicherung wird abgelehnt. Beide Dateien sind am Tag gleich denen in `story/current`. Das Handout ist unverändert und bleibt.
4. `./scripts/live-pruefen.ps1 -Projekt <Worktree Tag v1.40>` mit Exit 0, danach Sichtung im privaten Fenster.

Video und Poster v1.43 (`assets/video/reling-it-dezember-2026-trailer.mp4`, `assets/img/trailer-dezember-2026-poster.jpg`) bleiben bei einem Rückfall auf dem Webspace liegen. Sie werden nicht gelöscht.

## Abbruchkriterien (Rückfall erwägen)

- `publish-release.ps1 -NurPruefen` ist nach einer Wiederholung nicht Exit 0.
- In Phase B zeigt sich eine Abweichung, die ein zweiter FTP-Lauf nicht behebt.
- Startseite, Lesefassung oder Datenschutzseite laden nicht.

## Offen

- Phase B (28.12.2026, direkt nach dem Upload, auf Zuruf des Product Owners): alle Dateien der FTP-Liste in `reports/UPLOAD-CHECKLISTE-v1.43.md` gegen `UPLOAD-MANIFEST.txt` des Pakets `5871730D…C78F`, `.htaccess` an der Wirkung. Die Tabelle mit Zeitstempel kommt in den R09-Bericht.
