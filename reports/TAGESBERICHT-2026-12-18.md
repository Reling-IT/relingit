---
titel: 'Tagesabschluss 18.12.2026'
datum: 2026-12-18
protokoll: Tagesabschluss
---

# Tagesabschluss 18.12.2026 (Claude Code)

Rolle: KI-Sitzung. Grundlagen: ADG `SITZUNGSROUTINE.md`, das Projektprofil in `CLAUDE.md` und der Skill `tagesabschluss-reling-it`. Aufträge kamen vom Product Owner im Chat am 18.12.2026: Tagesstart nur lesend, danach das Arbeitspaket aus `reports/TAGESBERICHT-2026-12-17.md` ausführen. Ein Protokoll `TAGESSTART-2026-12-18.md` gibt es nicht, das Ergebnis des Tagesstarts steht im Chat. Die Zweitprüfungen haben Unteragenten mit eigenem Kontext gemacht. Ihre Ergebnisse stehen als Kommentare in den PRs. Parallel hat eine weitere KI-Sitzung am Zweig von PR #103 gearbeitet.

Zielbezug der Sitzung: Meilenstein M-1 (P1 „Nora I“ live am 22.12.2026), Wochenziel 2026-KW52 und Nebenziel „Verlässliche Freigabe“.
Technische Schulden, neu erkannt:
1. `freigabe-pruefen.ps1` behandelt einen Stand nur dann wie `main`, wenn er gleich `origin/main` ist. Ein Paket aus einem älteren Commit auf `main` erhält deshalb G7 „nicht bestanden“, und G8 öffnet sich nie.
2. Am Tag v1.40 gibt es `live-pruefen.ps1` noch nicht. Ich habe es aus `main` verwendet.
3. `pruefe-private-verweise.ps1 -Zeilen` lässt sich mit `pwsh -File` nicht als Liste aufrufen, nur im selben PowerShell-Prozess.

## Erreicht

- **R122 Phase A (Rückfallpaket v1.40):** Zehn Live-Dateien sind lokal außerhalb aller Repositorys gesichert. Alle stimmen LF-normalisiert mit Tag v1.40 überein. `live-pruefen.ps1` gegen v1.40 endete mit Exit 0, `story_release` steht auf 1.40, 16. November 2026, 80 Seiten. Beleg: `reports/RUECKFALL-v1.40.md`.
- **R123 (Freigabenachweis Paket `92667C01…E9D9`, f7baa7f):**
  - G1 und G6 bestanden.
  - G2 und G7 sind auf `main` nicht zutreffend (Auslegung).
  - Die Sichtungsliste ist um W19 bis W21 (Trailer) ergänzt und vollständig: 29 von 29 Ja.
  - Beleg: `reports/R123-BERICHT.md`.
- [PR #115 Berichte R122 Phase A (Rückfallpaket v1.40) und R123 (Freigabenachweis Paket v1.43)](https://github.com/Reling-IT/relingit/pull/115):
  - Die Zweitprüfung lief in drei Runden. Am Head 999d014 fand sie ein Muss: Der Weg zu G8 war falsch beschrieben. Am Head c09baa2 blieb ein Soll. Am Head 301acb6 bestand sie.
  - Nach Freigabe im Chat habe ich am Head 301acb6 zusammengeführt (Merge 3cd405c).
- **G8:** Entscheidung des Product Owners im Chat: G8 wird per Kommentar in [PR #100 Startseite: Dezember-Trailer mit Player im eigenen Abschnitt](https://github.com/Reling-IT/relingit/pull/100) erteilt, als benannte Abweichung von `docs/FREIGABE.md`. Der Product Owner hat den Kommentar am 18.12.2026 um 05:12 UTC gesetzt.
- **Sichtungsliste v1.43:** Die 29 Ja-Werte hat die KI-Sitzung auf ausdrückliche Anweisung des Product Owners eingetragen, je Zeile mit Bemerkung. Das weicht von `docs/FREIGABE.md` (Rollen) ab. Grundlage sind die Sichtungen des Product Owners vom 09.12. und 17.12. Den Trailer (W19 bis W21) hat die KI zusätzlich in 390, 768 und 1280 px geprüft: Poster geladen, kein Autoplay, kein Überlauf. Der Product Owner hat den Test bestätigt.
- [PR #103 Entwurf Übergabenotiz Dezember 2026 und Gerüst Vorrat Feiertage](https://github.com/Reling-IT/relingit/pull/103):
  - Zweitprüfung am Head 7c3e93e: bestanden mit Soll.
  - Die parallele Sitzung hat die Befunde nachgearbeitet (Head 370526e).
  - Delta-Prüfung: bestanden. Das Soll in der PR-Beschreibung ist nach Freigabe im Chat bereinigt.
  - Der Vorschlag bleibt Entwurf bis zum 22.12.
- **Paket gegen `main`:** Seit f7baa7f hat `main` c4c22fa keine Datei des Pakets geändert (`git diff --name-only`).
- **R29:** `ci-check.ps1` auf `main` c4c22fa endete mit Exit 0, die CI ist grün ([Lauf 49995852766](https://github.com/Reling-IT/relingit/actions/runs/49995852766)).

## Nachtrag: Planänderung am 18.12.2026 (Entscheidung des Product Owners)

Nach dem Zusammenführen von #116 hat der Product Owner in einer anderen Sitzung entschieden, die drei Podcastfolgen noch in v1.43 aufzunehmen. Belege:
- [PR #117 Wochenziel KW 52: Planänderung 18.12.](https://github.com/Reling-IT/relingit/pull/117), `aenderungen` in `wochenziele/2026-KW52.yaml`;
- [PR #118 Podcast: drei Folgen zu v1.43 einbauen](https://github.com/Reling-IT/relingit/pull/118), `main` b4f8668.

Folgen daraus:
- **Paket:** `92667C01…` (f7baa7f) gilt nicht mehr. `main` b4f8668 ändert gegenüber f7baa7f unter anderem `index.html` und `assets/css/styles.css`. Das Paket wird neu gebaut, mit Audio.
- **Freigabe:** G8 vom 18.12. (PR #100) und die Sichtungsliste gelten nur für `92667C01…`. Für das neue Paket braucht es neue Sichtung, neuen Freigabenachweis und neues G8.
- **Rückfall:** R122 Phase A bleibt gültig, denn der Rückfall auf v1.40 hängt nicht am neuen Paket.
- **Termin:** Der Upload am Mo 21.12. entfällt. Hochgeladen wird, sobald Folgen, Neubau und Sichtung fertig sind, frühestens am Di 22.12.2026, sonst in KW 2 2027 (11. bis 17.01.2027), mit Puffer bis 31.01.2027.
- **Warteschlange:** Das Arbeitspaket vom 21.12. in ops/queue (#116, Nachtrag vom 18.12.) ist überholt. Die Korrektur folgt als eigener PR auf ops/queue, sobald dieser PR zusammengeführt ist (Grenze von 3 offenen PRs).

## Laufend und offen (TA-01)

| Auftrag | Stand | Nächster Schritt |
| --- | --- | --- |
| R107 | Podcastfolgen auf `main` (b4f8668); Paket `92667C01…` überholt | Paket neu bauen (mit Audio), prüfen, neue Sichtung, Freigabenachweis und G8; Upload frühestens Di 22.12., sonst KW 2 2027 |
| R122 | Phase A erledigt (gilt weiter) | Phase B nach dem Upload, auf Zuruf; dann gegen das neue Manifest |
| R123 | erledigt für `92667C01…` | für das neue Paket wiederholen (neuer Auftrag oder Nachtrag, Planer) |
| R91 | geplant | Mi 23.12. Export durch den Product Owner |
| R53 | in Arbeit (unverändert) | – |

## Git-Hygiene

| Prüfung | Ergebnis |
| --- | --- |
| `git fetch --prune` | erledigt; `main` c4c22fa, gleich `origin/main` |
| Worktrees | `C:\dev\relingit` (main), `queue`, `rep`, `rueckfall` (Zweig von #115, zusammengeführt), `q1812` und `r1812` (offene Tagesabschluss-PRs), `tag-v140` und `f7baa7f` (bleiben bis 22.12., Entscheidung des Product Owners) |
| Lokale zusammengeführte Zweige | `ops/rueckfall-v1.40` (Remote-Zweig nach dem Merge entfernt). Lokal wird nur über R118 gelöscht, mit Freigabe |
| Klon hinter `origin` oder nicht auf dem Standardzweig | nein |
| Weitere Klone desselben Remotes unter `C:\dev` | keine gefunden |
| Offene PRs aus KI-Sitzungen | 3 (#103, #109, #116), das ist die Grenze. Den PR zu diesem Bericht öffne ich erst nach dem Zusammenführen von #116. |

## Termine (TS-08)

P1 live: Laut Planänderung vom 18.12. (#117) hochladen, sobald Folgen, Neubau und Sichtung fertig sind, frühestens Di 22.12.2026; sonst KW 2 2027, Puffer bis 31.01.2027. Ob der 22.12. erreichbar ist, lässt sich nicht berechnen: Dauer von Neubau, Sichtung und Freigabe ist im Plan nicht festgelegt.

## Arbeitspaket nächste Sitzung (ca. 2 Stunden)

Ersetzt das Paket vom 17.12. und den Nachtrag „Arbeitspaket Mo 21.12.“ vom 18.12. in ops/queue. Führend wird es erst mit dem Korrektur-PR auf ops/queue; bis dahin ist dies ein Vorschlag.

- Ziel: Paket v1.43 mit Podcastfolgen gebaut, geprüft und zur Sichtung bereit.
- Zielbezug: M-1, Wochenziel 2026-KW52 (Planänderung vom 18.12.).
- Blöcke:
  1. (30 min) `git fetch`; Paket aus `main` b4f8668 oder dem dann aktuellen Stand mit `build-upload.ps1` bauen, mit Audio aus der Projektablage (`docs/PODCAST.md`); `pruefe-paket.ps1` mit Exit 0.
  2. (30 min) Upload-Checkliste v1.43 auf das neue Paket umstellen (Sollwerte, Dateiliste FTP, Prüfsumme), per PR auf ops/reports.
  3. (30 min) Sichtung vorbereiten: lokale Vorschau aus dem Paket, neue Sichtungsliste mit den Podcastpunkten; Ja oder Nein trägt der Product Owner ein.
  4. (30 min) Freigabenachweis für das neue Paket (`freigabe-pruefen.ps1`), Textvorschlag für G8.
- Abnahmekriterium: neues Paket mit Prüfsumme und `pruefe-paket` Exit 0, Checkliste per PR, Sichtung bereit, Bericht zum Freigabenachweis.
- Vorbedingungen: Die MP3-Dateien liegen in der Projektablage (Prüfsummen laut `assets/audio/SHA256SUMS.txt`). Korrektur der Warteschlange zusammengeführt.
- Risiken: Prüfsummen der MP3 weichen ab; Neubau ändert weitere Dateien; Termin 22.12. nicht haltbar (dann KW 2 2027, ohne Druck).

## Offene Fragen

- Stunden des Product Owners für den 18.12.2026 (TA-09): Die Frage ist gestellt. Die Antwort kommt als Nachtrag in `docs/PILOT.md`.
- Lokalen Zweig `ops/rueckfall-v1.40` und Worktree `rueckfall` entfernen (R118)? Empfehlung: ja. Annahme bis zur Antwort: bleiben stehen.
- Hilfs-Worktree `f7baa7f` (Stand des alten Pakets) noch bis 22.12. behalten? Empfehlung: ja, bis das neue Paket freigegeben ist. Annahme: bleibt.

```yaml
tagesabschluss_bericht:
  projekt: Reling IT (Reling-IT/relingit)
  datum: 2026-12-18
  stand: 2026-12-18T08:20+01:00
  auftrag: 'Chat des Product Owners, 18.12.2026: Tagesstart nur lesend, danach Arbeitspaket aus reports/TAGESBERICHT-2026-12-17.md (Commit b0578a1) ausführen, Tagesabschluss'
  soll_ist:
    - block: R122 Rückfallpaket v1.40 (Paket 17.12., Block 1)
      stand: erfuellt
      beleg: 'reports/RUECKFALL-v1.40.md, PR #115, Merge 3cd405c'
    - block: R123 Freigabenachweis (Paket 17.12., Block 2)
      stand: erfuellt
      beleg: 'reports/R123-BERICHT.md, PR #115; G8-Kommentar des Product Owners in PR #100 (18.12., 05:12 UTC)'
    - block: Zweitprüfung PR #103 am aktuellen Head (Paket 17.12., Block 3)
      stand: erfuellt
      beleg: 'PR #103, Kommentare zur Zweitprüfung an 7c3e93e und Delta an 370526e'
    - block: Paket gegen main (Paket 17.12., Block 4)
      stand: erfuellt
      beleg: 'git diff --name-only f7baa7f origin/main: keine Paketdatei'
  ungeplant:
    - 'Sichtungsliste v1.43 auf Anweisung des Product Owners durch die KI ausgefüllt (29/29 Ja), Trailer W19 bis W21 durch die KI geprüft'
    - 'Entscheidung zu G8 (Kommentar in PR #100) und G8 durch den Product Owner'
    - 'Beschreibung von PR #103 nach TP-09 bereinigt (Freigabe im Chat)'
    - 'Planänderung des Product Owners (PR #117, #118): Podcastfolgen in v1.43, Paket 92667C01 überholt, Upload 21.12. entfällt'
  zielcheck_eingehalten: ja
  offene_fragen:
    - 'Stunden des Product Owners für den 18.12.2026'
    - 'Lokalen Zweig ops/rueckfall-v1.40 und Worktree rueckfall entfernen (Empfehlung ja; Annahme: bleiben)'
  zielbezug: 'M-1 P1 Nora I (Wochenziel 2026-KW52): Rückfall v1.40 gesichert; Paket 92667C01 freigegeben, durch die Planänderung vom 18.12. überholt'
  technische_schulden: 'neu erkannt: freigabe-pruefen.ps1 öffnet G8 für Pakete aus älteren Commits auf main nie (Regel Lauf auf main nur bei HEAD gleich origin/main); live-pruefen.ps1 fehlt am Tag v1.40; pruefe-private-verweise.ps1 -Zeilen nicht per pwsh -File nutzbar'
  wartet_auf_po:
    - 'neue Sichtung und G8 für das neue Paket v1.43'
    - 'Stunden 18.12.'
  arbeitspaket: 'Vorschlag hier, Abschnitt Arbeitspaket; Korrektur in ops/queue folgt (Nachtrag 21.12. überholt)'
  protokoll: reports/TAGESBERICHT-2026-12-18.md auf ops/reports
```

```yaml
Reifegrad: Pilot, P1 v1.43 mit Podcastfolgen im Neubau
Projektstatus: grün; Planänderung 18.12. (Podcastfolgen in v1.43), Paket wird neu gebaut, Rückfall v1.40 gesichert; Upload frühestens Di 22.12.2026, sonst KW 2 2027
Offene_Fragen:
  - Stunden 18.12. (Annahme bis zur Antwort: keine Angabe im Steckbrief)
  - Lokalen Zweig und Worktree rueckfall entfernen (Annahme: bleiben)
  - Worktree f7baa7f bis zur neuen Freigabe behalten (Annahme: ja)
Roadmap:
  Sprints_bis_BSF: nicht berechenbar (kein Sprintplan für BSF im Repository)
  Sprints_bis_MVP: nicht berechenbar (kein Sprintplan für MVP im Repository)
  naechste: [Neubau Paket v1.43 mit Audio, Checkliste, Sichtung, Freigabenachweis und G8, Upload frühestens Di 22.12. sonst KW 2 2027, Mi 23.12. R91 Export, 04.01.2027 Wiedereinstieg, 14.02.2027 P2]
```
