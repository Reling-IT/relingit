# Tagesstart 04.12.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main 3efa99e), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-03.md` (mit Nachtrag). Nach AGT-44 steht zu Arbeit in privaten Repositories hier nur ein Kurzverweis.

Wochenstart: In KW 49 liegt keiner vor. Der Product Owner hat ihn am 03.12.2026 auf KW 50 verschoben; deshalb läuft heute der Tagesstart.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0. Die Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` sind vorhanden. Skillvergleich mit ADG `vorlagen/skills/` (main 3efa99e, kein Pin im Profil): `tagesstart`, `tagesabschluss` und `wochenstart` sind gleich.

## TS-02 Aufgaben (`origin/ops/queue` ab21943, INDEX-Stand 03.12. 07:35, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 91 | 14 | 3 | 3 | 1 | 1 | 1 |

Bereit: R29 (wiederkehrend), R98, R113. In Arbeit: R53, R107, R111. R113 ist seit 03.12. bereit (Voraussetzung erfüllt).

Nächste drei: R111 (Abnahme G-K1a, Termin 07.12.), R113 (Abstimmung P1 mit der Reportfamilie), R98 (Erfahrungsblatt).

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` 8ff9eca gleich `origin/main`, sauber |
| Worktrees | `rep` gleich Remote; `queue` 3 Commits hinter `origin/ops/queue`; `pv` (Branch `pruefung-private-verweise`): gemergt über #66, Remote gelöscht, sauber, keine ignorierten Dateien. Entfernen beim Product Owner |
| Gemergte Remote-Branches | keine auf GitHub |
| Weitere Klone desselben Remotes | keine; keine losen Dateien in `C:\dev` |

## TS-04 Plan und Doku

- `reports/STATUS.yaml`: letzter Commit 03.12. 07:11, letzter Produkt-Commit auf `main` 03.12. 10:31 (#66, Prüfskript). Nicht veraltet.
- `docs/PILOT.md` ist vorhanden.
- `docs/ZIELE.yaml` auf `main`, Status `entwurf`.

## TS-05 Zielbezug

- R111: Nebenziel Agenten, Kriterium G-K1a (Abnahme am 07.12.).
- R113: Meilenstein P1 „Nora I“ (Abstimmung der Buchfassung und Belege).
- R107: Meilenstein P1 „Nora I“ (Freigabe nach G1 bis G8).
- R98: Nebenziel Agenten (Erfahrungsblatt im Standard).
- R29: Wartung, sichert die Verlässliche Freigabe.

Ein bestätigtes Wochenziel für KW 49 gibt es nicht (kein Wochenstart).

## TS-06 Offene Merges und Fragen

`Reling-IT/relingit`: 0 offene PRs, CI auf `main` 8ff9eca erfolgreich (Lauf 47076840161). Offene Agenten-PRs in den privaten Repositories: `relingit-intern` 1, `relingit-agenten` 1, beide Entwürfe mit grüner CI. Die Grenze von 3 ist nirgends erreicht. Einzelheiten privat.

## TS-08 Termine

- Abnahme G-K1a am 07.12.2026 (Entscheidung des Product Owners, bei offenem Muss am nächsten Tag). Rechenweg: Offen sind laut Arbeitspaket vom 03.12. vier Schritte (Nachprüfung, Entscheidungen zum Kennzeichnungstext, Schlüsselsuche am Abnahmestand, Prüfvermerk bereitstellen), zusammen ein Arbeitspaket von etwa 2 Stunden laut Plan. Belegter Fortschritt am 03.12.: R114, Merge des G-K0-Protokolls und vorbereiteter Abgleich in einer Sitzung. Ergebnis: erreichbar, sofern der G-K0-Wortlaut des Kennzeichnungstexts vom Product Owner vorliegt.
- Zielrahmen: `termin: offen`, nicht berechenbar.

Heute dran (Vorschlag): Arbeitspaket R111 (abnahmebereit für G-K1a); danach R113; R29 beim Tagesabschluss.

```yaml
Reifegrad: v1.40 auf main, CI gruen; v1.41 bis v1.43 als Arbeitsfassungen privat; Agentenkern S1 als Entwurf
Projektstatus: relingit ohne offene PRs; privat je ein Entwurfs-PR in relingit-intern und relingit-agenten
Offene_Fragen:
  - G-K0-Wortlaut des Kennzeichnungstexts fuer R111
  - Entfernen des Worktrees pv
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```
