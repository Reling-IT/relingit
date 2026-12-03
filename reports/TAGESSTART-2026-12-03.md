# Tagesstart 03.12.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main b5d5bb6), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-02.md` (mit Nachträgen).

Wochenstart: In KW 49 liegt noch keiner vor. Der Product Owner wurde gefragt und hat sich für den Tagesstart entschieden; der Wochenstart ist für KW 50 vorgesehen.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0. Die Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` sind vorhanden. Skillvergleich mit ADG `vorlagen/skills/` (main b5d5bb6, kein Pin im Profil): `tagesstart` und `tagesabschluss` sind gleich, `wochenstart` weicht ab (installiert ist der Stand 2b17ada). Nur gemeldet.

## TS-02 Aufgaben (`origin/ops/queue` 807a5d4, INDEX-Stand 02.12. 10:35, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 90 | 14 | 3 | 3 | 1 | 1 | 1 | 1 |

Bereit: R29 (wiederkehrend), R98, R114 (neu). In Arbeit: R53, R107, R111. Wartet: R113 (Abstimmung mit der Reportfamilie, wartet auf `relingit-intern#2`).

Nächste drei: R114 (Pflichtprüfung in `relingit-intern` auch auf `main`), R107 v1.43, R111 (Abgleich nach G-K0-Protokoll).

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` c4b697d gleich `origin/main`, sauber |
| Worktrees | `rep` gleich Remote; `queue` 08d20bb, 2 Commits hinter `origin/ops/queue` (807a5d4); `r112`, `pdftag`, `pilot`: Branches gemergt, Remote gelöscht, Entfernen beim Product Owner (Entscheidung 02.12.) |
| Gemergte Remote-Branches | keine auf GitHub; lokale Verweise `pr/63`, `pr/64` nur gemeldet |
| Weitere Klone desselben Remotes | keine (zwei Ebenen unter `C:\dev` geprüft) |

## TS-04 Plan und Doku

- `reports/STATUS.yaml`: letzter Commit 02.12. 07:39, letzter Produkt-Commit auf `main` 02.12. 06:55. Nicht veraltet.
- `docs/PILOT.md` ist vorhanden (Eintrag 02.12. über #65).
- `docs/ZIELE.yaml` ist auf `main`, Status `entwurf`, Kriterium G-K1a enthalten (#63).

## TS-05 Zielbezug

- R114: Verlässliche Freigabe; macht PRs ohne Buchänderung in `relingit-intern` mergebar, darunter das G-K0-Protokoll (Voraussetzung G-K1a).
- R107 v1.43: Meilenstein P1 „Nora I“; danach sind alle Episoden für P1 eingebaut.
- R111: Nebenziel Agenten, Kriterium G-K1a (Abgleich Kennzeichnungstext, Prüfvermerk AGT-44 nach dem G-K0-Protokoll).
- R98: Nebenziel Agenten (Erfahrungsblatt im Standard).
- R29: Wartung, sichert die Verlässliche Freigabe.

Ein bestätigtes Wochenziel für KW 49 gibt es nicht (kein Wochenstart).

## TS-06 Offene Merges und Fragen

| PR | Head | CI | Stand | Empfehlung |
| --- | --- | --- | --- | --- |
| `relingit-intern#2` (v1.41, v1.42, seit 01.12.) | d692063 | grün | Entwurf, BEHIND | überarbeiten: v1.43 einbauen; Merge erst nach G8 |
| `relingit-agenten#1` (R111, seit 02.12.) | cb22fb4 | grün | Entwurf, CLEAN | weiter offen bis Abnahme G-K1a |
| `relingit-intern#4` (G-K0-Protokoll, seit 02.12.) | 9d08e64 | keine Prüfung gelaufen | BLOCKED: Pflichtprüfung startet bei PRs ohne Buchänderung nicht | erst R114, dann Zweitprüfung und Merge durch den Product Owner |

`Reling-IT/relingit`: 0 offene PRs, CI auf `main` c4b697d erfolgreich (Lauf 46824156921). Offene Agenten-PRs je Repository: `relingit` 0, `relingit-intern` 2, `relingit-agenten` 1. Die Grenze von 3 ist nirgends erreicht.

## TS-08 Termine

Nicht berechenbar: Zielrahmen (`termin: offen`) und Warteschlange führen keine Termine.

Heute dran (Vorschlag): R114 als Entwurfs-PR in `relingit-intern`; danach `relingit-intern#4` prüfen; R107 v1.43 „Die Übung“ (Arbeitspaket vom 02.12.); R29 beim Tagesabschluss.

```yaml
Reifegrad: v1.40 auf main, CI gruen; v1.41 und v1.42 als Arbeitsfassungen privat; Agentenkern S1 als Entwurf
Projektstatus: 3 offene Agenten-PRs (relingit-intern 2 und 4, relingit-agenten 1), relingit ohne offene PRs
Offene_Fragen:
  - Reihenfolge R114 vor v1.43
  - Wortlaut Kasten Aufbau in zwei Teilen (v1.43)
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```

## Nachtrag: Arbeit nach dem Tagesstart (03.12.2026)

- Der Product Owner hat sich für die Reihenfolge R114, dann v1.43 entschieden und den Satz im Kasten „Aufbau in zwei Teilen“ freigegeben (Vorschlag A).
- R114: Entwurfs-PR `relingit-intern#5`, Head 6e02667, CI grün. Die Zweitprüfung fand kein Muss und kein Soll. Bericht `reports/R114-BERICHT.md`.
- R107 v1.43 „Die Übung“: `relingit-intern#2`, Head 480460d, CI grün, 94 Seiten. Die Zweitprüfung an f3e22f1 fand ein Soll; es ist behoben. Die Nachprüfung an 480460d fand kein Muss und kein Soll. Nachtrag in `reports/R107-BERICHT.md`.
- Offene Agenten-PRs: `relingit-intern` 3 (#2, #4, #5), damit ist die Grenze erreicht. `relingit-agenten` 1, `relingit` 0.

## Nachtrag: Merges und Nachzug (03.12.2026)

- Der Product Owner hat selbst gemergt (Projektregel), jeweils mit `--match-head-commit` am geprüften Head:
  - `relingit-intern#5` (R114), Head 6e02667, Merge fbd3b99.
  - `relingit-intern#4` (G-K0-Protokoll), Head 487a772, Merge 9aae770.
- `relingit-intern#4` wurde vor dem Merge per update-branch nachgezogen; die Pflichtprüfung war danach grün. Die Zweitprüfung durch einen Unteragenten mit eigenem Kontext fand kein Muss und zwei Soll; das Ergebnis steht als PR-Kommentar. Entscheidung des Product Owners: Merge jetzt, S1 (G-K0-Wortlaut des Kennzeichnungstexts in Git), S2 (R100 Datum und Einordnung) und H1 (Groß- und Kleinschreibung im Verweis aus `S1-planung`) kommen in den Abgleich-PR vor G-K1a.
- `relingit-intern#2`: `main` mit signiertem Merge-Commit f7e910a nachgezogen. Den Add/Add-Konflikt in `ci.yml` hat die Sitzung mit der Fassung von `main` aufgelöst. Buch und Werkzeuge sind unverändert. CI grün, 94 Seiten gerendert. Durch den Merge von #4 liegt der Zweig wieder hinter `main`; das wird vor dem Merge nach G8 nachgezogen.
- Aufräumen auf Auftrag des Product Owners: npm-Cache geleert. Die Worktrees `r112`, `pdftag` und `pilot` samt lokalen Branches sind nach Einzelfreigabe entfernt; vorher war geprüft, dass keine ungesicherten oder ignorierten Dateien da sind und alle Branches in `origin/main` enthalten sind. Docker hat die Sitzung nicht angefasst, weil laut Product Owner eine andere Sitzung dafür zuständig ist.
- Offene Agenten-PRs: `relingit-intern` 1 (#2), `relingit-agenten` 1 (#1), `relingit` 0.
- Nächster Schritt R111: Abgleich-PR vor G-K1a (Kennzeichnungstext, Prüfvermerk AGT-44, S1/S2/H1 aus der Prüfung von #4). Dafür wird der G-K0-Wortlaut aus dem S0-Paket gebraucht; er liegt beim Product Owner.
