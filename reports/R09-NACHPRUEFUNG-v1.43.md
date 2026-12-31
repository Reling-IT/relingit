---
titel: 'R09 und R122 Phase B: Live-Prüfung v1.43 nach dem Upload (nur lesend)'
datum: 2026-12-31
auftrag: R09, R122 (Phase B)
paket: 5871730DF214E86BA9FD2432C9A989D2C901A0DFE8EAF77CD15FEC49CC05C78F
paket_commit: edd4db3
pruefstand_main: 679e6ec
ergebnis: technisch bestanden, Sichtung und Tag offen
---

# Live-Prüfung v1.43

Rolle: KI-Sitzung, Auftrag des Product Owners im Chat vom 31.12.2026. Nur gelesen und per HTTPS abgerufen; kein FTP, kein Admin-Bereich, nichts in Supabase geschrieben.

Den Upload hat der Product Owner am 29.12.2026 von Hand ausgeführt und als abgeschlossen gemeldet (Admin-Bereich und Dateien). Der Webspace nennt als Änderungszeit 29.12.2026, 16:43:12 GMT, für `robots.txt` im Stamm 16:49:52 GMT.

## Ergebnis

| Checkliste | Prüfung | Abruf (MEZ) | Ergebnis |
|---|---|---|---|
| 9 | `./scripts/publish-release.ps1 -NurPruefen` auf `main` 679e6ec | 31.12.2026, 05:20 (Wiederholung; zuerst 05:10) | Exit 0, „Live-Stand entspricht dem Sollstand“; `story_release` 1.43, 9. Dezember 2026, 96 Seiten; vier Dateien im Speicher gleich; 39 von 39 Einzelseiten gleich |
| 10 | `./scripts/pruefe-podcast-live.ps1` | 31.12.2026, 05:20 | Exit 0, 3 von 3 MP3 in der erwarteten Größe |
| 11 | 64 abrufbare Upload-Dateien gegen das Paket, `.htaccess` an der Wirkung | 31.12.2026, 05:09 | Exit 0, 64 von 64 gleich, Wirkung OK |
| 12 | `robots.txt` im Stamm, „Kaffeeecke“ in `buch.html` | 31.12.2026, 05:10 | 200, nennt die Sitemap und sperrt nichts; Text enthalten |
| 13 | Sichtung im privaten Fenster | offen | nimmt der Product Owner vor |

- Prüfsumme des ZIP am 31.12.2026 nachgerechnet: gleich.
- `git diff --name-only edd4db3 origin/main` zeigt keine Paketdatei. Der Sollstand `main` 679e6ec ist deshalb für v1.43 gültig.
- Schritt 11 lief mit dem lokalen Prüfskript aus R122, das noch nicht im Repository liegt. Es vergleicht mit den Bytes im ZIP, Text ohne Unterschied der Zeilenenden. Bei sieben Dateien (`styles.css`, `app.js`, `story/current/fahrt-zum-kunden.html`, `anhang.html`, `datenschutz.html`, `index.html`, `lesen.html`) steht in der Tabelle deshalb der Hash nach Umwandlung in LF; er weicht vom Wert in `UPLOAD-MANIFEST.txt` ab.

## Abweichung

- `UPLOAD-MANIFEST.txt` ist auf der Website abrufbar (200). Laut Checkliste, Schritt 7, wird die Datei nicht hochgeladen. Sie enthält Version, Datum, Dateinamen und Prüfsummen des Pakets. Empfehlung (KI): bei Gelegenheit auf dem Server löschen, durch den Product Owner. Kein Anlass für einen Rückfall.

## Offen

- Schritt 13: Sichtung durch den Product Owner.
- Schritt 14: vier alte MP3 auf dem Server löschen (Product Owner), erst nach bestandener Sichtung und wenn kein Rückfall auf v1.40 mehr nötig ist.
- Schritt 15: Tag v1.43. Empfehlung edd4db3, aus diesem Commit ist das Paket gebaut.
- Schritt 16: Google Search Console (Product Owner).

## Vorschläge und Ideen (Claude)

- Der Upload hat laut Product Owner zwei Stufen: Nach dem FTP kopiert der Product Owner die Dateien in der Verwaltung des Webspace in den Ordner der Domain. Erst danach ist die Fassung online. Der Schritt gehört ab v1.45 in die Upload-Checkliste und in jedes Rückfallblatt.
- Abrufe gegen die Website nacheinander und mit Pause ausführen.

## Ausgabe zu Schritt 9

Leerzeichen zwischen den Spalten gekürzt.

```text
Live-Prüfung (nur lesend), Abruf 2026-12-31T04:20:23Z, Sollstand 679e6ec (2026-12-28), Branch main
Pruefpunkt  Soll  Ist  Ergebnis
----------  ----  ---  --------
story_release version  1.43  1.43  OK
story_release display_date  9. Dezember 2026  9. Dezember 2026  OK
story_release page_count  96  96  OK
Speicher story/current/geschichte.pdf  dc45791e85507c78a5c406a8a5661a5b31d584e41d32d394f01aca4c64985af4 dc45791e85507c78a5c406a8a5661a5b31d584e41d32d394f01aca4c64985af4 OK
Speicher story/current/fahrt-zum-kunden.html  4d794258a604b5cda422129442eed05f8f3051fc940a6661f7c03f75b1215655 4d794258a604b5cda422129442eed05f8f3051fc940a6661f7c03f75b1215655 OK
Speicher story/current/workshop-handout.pdf  1ed0758b7d9d9fb9ea39201f50d3212b0c068ecc4c86e8aff5f53cc9328a0700 1ed0758b7d9d9fb9ea39201f50d3212b0c068ecc4c86e8aff5f53cc9328a0700 OK
Speicher story/current/workshop-handout.html  a75c8e4c859ff2bca0106b617c90f267e64bbbfcd47ac2974fec6d1485946a63 a75c8e4c859ff2bca0106b617c90f267e64bbbfcd47ac2974fec6d1485946a63 OK
Webspace index.html (ohne Rückfallwerte)  d81a008c63175cb70b9155684cb41dc24f73ea95e8fa84a0e912819a5319fcc9 d81a008c63175cb70b9155684cb41dc24f73ea95e8fa84a0e912819a5319fcc9 OK
Webspace assets/js/app.js (ohne Rückfallwerte)  970dd5fa1c5d22995d7feb1e3cb459888933498a13ebb61dfc3fd741307515ef 970dd5fa1c5d22995d7feb1e3cb459888933498a13ebb61dfc3fd741307515ef OK
Webspace buch.html (ohne Rückfallwerte)  741534800f55577c583a227d76d4585662d6d29f87328c306a5d815f1eb9aba9 741534800f55577c583a227d76d4585662d6d29f87328c306a5d815f1eb9aba9 OK
Webspace ueber.html (ohne Rückfallwerte)  501d1651db470e7490da2a0a09bf94f522c5872c465887ad07ae99bb4c69032a 501d1651db470e7490da2a0a09bf94f522c5872c465887ad07ae99bb4c69032a OK
Webspace llms.txt (ohne Rückfallwerte)  dc62ca360f2752fd73a4ac3636a015987fcfb6df1de942ae398a99fa7ad4d61c dc62ca360f2752fd73a4ac3636a015987fcfb6df1de942ae398a99fa7ad4d61c OK
Webspace sitemap.xml (ohne Rückfallwerte)  023924ba8784aacd270890832629bc263413e1ebe0eb50dd3ebe35ac2cc0231b 023924ba8784aacd270890832629bc263413e1ebe0eb50dd3ebe35ac2cc0231b OK
Webspace geschichten/*.html (ohne Rückfallwerte) 39 von 39 Seiten gleich  39 von 39 Seiten gleich  OK
OK: Live-Stand entspricht dem Sollstand.
```

## Tabelle zu Schritt 11

| Nr. | Datei | Soll (SHA-256, 16) | Ist (SHA-256, 16) | HTTP | Ergebnis | Zeitstempel |
|---|---|---|---|---|---|---|
| 1 | `assets/audio/v1-43-01-ki-praxis-statt-hype.mp3` | `55ad7d401c41c41f` | `55ad7d401c41c41f` | 200 | GLEICH | 2026-12-31T05:09:33.799+01:00 |
| 2 | `assets/audio/v1-43-02-vergessener-klick.mp3` | `595d3ea9967afe0a` | `595d3ea9967afe0a` | 200 | GLEICH | 2026-12-31T05:09:36.423+01:00 |
| 3 | `assets/audio/v1-43-03-gruene-haken.mp3` | `a0492bcce0845d82` | `a0492bcce0845d82` | 200 | GLEICH | 2026-12-31T05:09:37.156+01:00 |
| 4 | `assets/css/buch.css` | `2e1e6783421de90e` | `2e1e6783421de90e` | 200 | GLEICH | 2026-12-31T05:09:37.936+01:00 |
| 5 | `assets/css/styles.css` | `257bccbcaf228589` | `257bccbcaf228589` | 200 | GLEICH | 2026-12-31T05:09:38.292+01:00 |
| 6 | `assets/img/trailer-dezember-2026-poster.jpg` | `825446be0e5881e3` | `825446be0e5881e3` | 200 | GLEICH | 2026-12-31T05:09:38.601+01:00 |
| 7 | `assets/img/buch/310198a8e6317bdd.jpg` | `310198a8e6317bdd` | `310198a8e6317bdd` | 200 | GLEICH | 2026-12-31T05:09:38.910+01:00 |
| 8 | `assets/img/buch/61052b94c13256fc.jpg` | `61052b94c13256fc` | `61052b94c13256fc` | 200 | GLEICH | 2026-12-31T05:09:39.219+01:00 |
| 9 | `assets/img/buch/85d507343ca08461.svg` | `85d507343ca08461` | `85d507343ca08461` | 200 | GLEICH | 2026-12-31T05:09:39.535+01:00 |
| 10 | `assets/img/buch/878f4ed36ec262e0.svg` | `878f4ed36ec262e0` | `878f4ed36ec262e0` | 200 | GLEICH | 2026-12-31T05:09:39.830+01:00 |
| 11 | `assets/img/buch/9a1f582e53b3f2b4.jpg` | `9a1f582e53b3f2b4` | `9a1f582e53b3f2b4` | 200 | GLEICH | 2026-12-31T05:09:40.118+01:00 |
| 12 | `assets/img/buch/bc9049140f3ed18d.jpg` | `bc9049140f3ed18d` | `bc9049140f3ed18d` | 200 | GLEICH | 2026-12-31T05:09:40.414+01:00 |
| 13 | `assets/img/buch/f70167071fe90716.jpg` | `f70167071fe90716` | `f70167071fe90716` | 200 | GLEICH | 2026-12-31T05:09:40.707+01:00 |
| 14 | `assets/js/app.js` | `b414f5752124f0c1` | `b414f5752124f0c1` | 200 | GLEICH | 2026-12-31T05:09:41.008+01:00 |
| 15 | `assets/video/reling-it-dezember-2026-trailer.mp4` | `28ee25053efa1d0a` | `28ee25053efa1d0a` | 200 | GLEICH | 2026-12-31T05:09:41.310+01:00 |
| 16 | `geschichten/andere-fahrten.html` | `58c1e76c0c037e75` | `58c1e76c0c037e75` | 200 | GLEICH | 2026-12-31T05:09:41.825+01:00 |
| 17 | `geschichten/ankunft.html` | `2494d8465be66c93` | `2494d8465be66c93` | 200 | GLEICH | 2026-12-31T05:09:42.114+01:00 |
| 18 | `geschichten/architektur-exkurs.html` | `f87b453054db7d4c` | `f87b453054db7d4c` | 200 | GLEICH | 2026-12-31T05:09:42.414+01:00 |
| 19 | `geschichten/aufbruch.html` | `10233f16e735abdc` | `10233f16e735abdc` | 200 | GLEICH | 2026-12-31T05:09:42.735+01:00 |
| 20 | `geschichten/avkk-quelle.html` | `c68e9be061adf622` | `c68e9be061adf622` | 200 | GLEICH | 2026-12-31T05:09:43.042+01:00 |
| 21 | `geschichten/datenstand.html` | `ccae365e9dfcc024` | `ccae365e9dfcc024` | 200 | GLEICH | 2026-12-31T05:09:43.339+01:00 |
| 22 | `geschichten/der-antrag.html` | `2993862fee0aa818` | `2993862fee0aa818` | 200 | GLEICH | 2026-12-31T05:09:43.621+01:00 |
| 23 | `geschichten/die-uebung.html` | `037569e99e057a9f` | `037569e99e057a9f` | 200 | GLEICH | 2026-12-31T05:09:43.931+01:00 |
| 24 | `geschichten/erster-knoten.html` | `379d51222cfc90da` | `379d51222cfc90da` | 200 | GLEICH | 2026-12-31T05:09:44.216+01:00 |
| 25 | `geschichten/frage-an-lumen.html` | `3b4c4992b4c28cde` | `3b4c4992b4c28cde` | 200 | GLEICH | 2026-12-31T05:09:44.512+01:00 |
| 26 | `geschichten/freigabegrenze.html` | `68f83c42c46f2463` | `68f83c42c46f2463` | 200 | GLEICH | 2026-12-31T05:09:44.826+01:00 |
| 27 | `geschichten/haengen-bleibt.html` | `a324e7c3fcc22849` | `a324e7c3fcc22849` | 200 | GLEICH | 2026-12-31T05:09:45.121+01:00 |
| 28 | `geschichten/handout.html` | `169ce05bcec216e4` | `169ce05bcec216e4` | 200 | GLEICH | 2026-12-31T05:09:45.415+01:00 |
| 29 | `geschichten/horst-avkk.html` | `a44a64621c2457bd` | `a44a64621c2457bd` | 200 | GLEICH | 2026-12-31T05:09:45.698+01:00 |
| 30 | `geschichten/index.html` | `6f75630a0f0bea12` | `6f75630a0f0bea12` | 200 | GLEICH | 2026-12-31T05:09:45.996+01:00 |
| 31 | `geschichten/infos.html` | `5a2ac4a5be734f10` | `5a2ac4a5be734f10` | 200 | GLEICH | 2026-12-31T05:09:46.311+01:00 |
| 32 | `geschichten/isms.html` | `3fe0334f29bff1dd` | `3fe0334f29bff1dd` | 200 | GLEICH | 2026-12-31T05:09:46.626+01:00 |
| 33 | `geschichten/kaffeeecke.html` | `dc911ad47f7441a1` | `dc911ad47f7441a1` | 200 | GLEICH | 2026-12-31T05:09:46.928+01:00 |
| 34 | `geschichten/kommunikation.html` | `8efaf4ea052eb7c2` | `8efaf4ea052eb7c2` | 200 | GLEICH | 2026-12-31T05:09:47.220+01:00 |
| 35 | `geschichten/konferenztisch.html` | `fbab839e30c93f8f` | `fbab839e30c93f8f` | 200 | GLEICH | 2026-12-31T05:09:47.522+01:00 |
| 36 | `geschichten/kunde-der-ging.html` | `70f86f427f31f2de` | `70f86f427f31f2de` | 200 | GLEICH | 2026-12-31T05:09:47.830+01:00 |
| 37 | `geschichten/kurz-vor-neun.html` | `6428ceb6a9e3042a` | `6428ceb6a9e3042a` | 200 | GLEICH | 2026-12-31T05:09:48.127+01:00 |
| 38 | `geschichten/n8n.html` | `523b33b0b4600f01` | `523b33b0b4600f01` | 200 | GLEICH | 2026-12-31T05:09:48.416+01:00 |
| 39 | `geschichten/navis-meldet-sich.html` | `3ee5aa1d87c52b63` | `3ee5aa1d87c52b63` | 200 | GLEICH | 2026-12-31T05:09:48.711+01:00 |
| 40 | `geschichten/notfallhandbuch.html` | `819d966266fe3029` | `819d966266fe3029` | 200 | GLEICH | 2026-12-31T05:09:49.005+01:00 |
| 41 | `geschichten/projektarbeit.html` | `a25d7d3bcb1ed949` | `a25d7d3bcb1ed949` | 200 | GLEICH | 2026-12-31T05:09:49.303+01:00 |
| 42 | `geschichten/reiner-voss.html` | `54db5b82dcbe5380` | `54db5b82dcbe5380` | 200 | GLEICH | 2026-12-31T05:09:49.595+01:00 |
| 43 | `geschichten/reportfamilie-architektur.html` | `aebf533535235648` | `aebf533535235648` | 200 | GLEICH | 2026-12-31T05:09:49.888+01:00 |
| 44 | `geschichten/sieben-standards.html` | `0eb1c3e4418409c3` | `0eb1c3e4418409c3` | 200 | GLEICH | 2026-12-31T05:09:50.184+01:00 |
| 45 | `geschichten/so-ist-es-gedacht.html` | `0d20480ffad85d00` | `0d20480ffad85d00` | 200 | GLEICH | 2026-12-31T05:09:50.467+01:00 |
| 46 | `geschichten/standard.html` | `a8374f4016da6174` | `a8374f4016da6174` | 200 | GLEICH | 2026-12-31T05:09:50.760+01:00 |
| 47 | `geschichten/sysingboard-architektur.html` | `64ba9b1bf6aee7a4` | `64ba9b1bf6aee7a4` | 200 | GLEICH | 2026-12-31T05:09:51.054+01:00 |
| 48 | `geschichten/umweg.html` | `9304e88df78385cb` | `9304e88df78385cb` | 200 | GLEICH | 2026-12-31T05:09:51.352+01:00 |
| 49 | `geschichten/veraltete-daten.html` | `d8177ef6170a8d62` | `d8177ef6170a8d62` | 200 | GLEICH | 2026-12-31T05:09:51.642+01:00 |
| 50 | `geschichten/versionen.html` | `ee72e4b66d83e94b` | `ee72e4b66d83e94b` | 200 | GLEICH | 2026-12-31T05:09:51.947+01:00 |
| 51 | `geschichten/vor-reling-it.html` | `49efb35fd2fb932b` | `49efb35fd2fb932b` | 200 | GLEICH | 2026-12-31T05:09:52.239+01:00 |
| 52 | `geschichten/warum-navis-lumen.html` | `ed6a7ce94f5894bb` | `ed6a7ce94f5894bb` | 200 | GLEICH | 2026-12-31T05:09:52.547+01:00 |
| 53 | `geschichten/zurueckspielen.html` | `186d8cef9ca5341c` | `186d8cef9ca5341c` | 200 | GLEICH | 2026-12-31T05:09:52.846+01:00 |
| 54 | `geschichten/zwischenfall.html` | `786dedfa19fc26fa` | `786dedfa19fc26fa` | 200 | GLEICH | 2026-12-31T05:09:53.127+01:00 |
| 55 | `story/current/fahrt-zum-kunden.html` | `4d794258a604b5cd` | `4d794258a604b5cd` | 200 | GLEICH | 2026-12-31T05:09:53.850+01:00 |
| 56 | `story/current/geschichte.pdf` | `dc45791e85507c78` | `dc45791e85507c78` | 200 | GLEICH | 2026-12-31T05:09:54.638+01:00 |
| 57 | `anhang.html` | `2d90e764c00c8f55` | `2d90e764c00c8f55` | 200 | GLEICH | 2026-12-31T05:09:55.004+01:00 |
| 58 | `buch.html` | `741534800f55577c` | `741534800f55577c` | 200 | GLEICH | 2026-12-31T05:09:55.351+01:00 |
| 59 | `datenschutz.html` | `e97f60b1fb81bc5e` | `e97f60b1fb81bc5e` | 200 | GLEICH | 2026-12-31T05:09:55.758+01:00 |
| 60 | `index.html` | `8cc6b35dc69d022a` | `8cc6b35dc69d022a` | 200 | GLEICH | 2026-12-31T05:09:56.069+01:00 |
| 61 | `lesen.html` | `475cb7bb73e28fab` | `475cb7bb73e28fab` | 200 | GLEICH | 2026-12-31T05:09:56.377+01:00 |
| 62 | `llms.txt` | `dc62ca360f2752fd` | `dc62ca360f2752fd` | 200 | GLEICH | 2026-12-31T05:09:56.679+01:00 |
| 63 | `sitemap.xml` | `023924ba8784aacd` | `023924ba8784aacd` | 200 | GLEICH | 2026-12-31T05:09:56.968+01:00 |
| 64 | `ueber.html` | `501d1651db470e74` | `501d1651db470e74` | 200 | GLEICH | 2026-12-31T05:09:57.263+01:00 |

Wirkung der `.htaccess`:

| Prüfpunkt | Soll | Ist | Ergebnis | Zeitstempel |
|---|---|---|---|---|
| `llms.txt` content-type | enthält charset=utf-8, HTTP 200 | text/plain; charset=utf-8, HTTP 200 | OK | 2026-12-31T05:09:57.568+01:00 |
| `sitemap.xml` content-type | enthält charset=utf-8, HTTP 200 | application/xml; charset=utf-8, HTTP 200 | OK | 2026-12-31T05:09:57.862+01:00 |
| `story/current/fahrt-zum-kunden.html` x-robots-tag | enthält noindex, HTTP 200 | noindex, HTTP 200 | OK | 2026-12-31T05:09:58.151+01:00 |
| Startseite https://berndmarnau.de/relingit/ | HTTP 200 | HTTP 200 | OK | 2026-12-31T05:09:58.493+01:00 |
| `.htaccess` gesperrt (Hinweis) | HTTP 403 | HTTP 403 | OK | 2026-12-31T05:09:58.788+01:00 |

```yaml
Reifegrad: Pilot, v1.43 online und technisch geprüft
Projektstatus: grün; Schritte 9 bis 12 bestanden, Sichtung und Tag offen
Offene_Fragen:
  - Sichtung im privaten Fenster (Schritt 13)
  - Tag v1.43 auf edd4db3 (Empfehlung ja)
Roadmap:
  Sprints_bis_BSF: nicht berechenbar (kein Sprintplan im Repository)
  Sprints_bis_MVP: nicht berechenbar (kein Sprintplan im Repository)
  naechste: [Tag v1.43, danach PR 140 und Paket v1.45]
```
