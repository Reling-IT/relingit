# Tagesstart 02.12.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main d3d63c8), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-01.md` (mit Nachträgen).

Wochenstart: In KW 49 liegt noch keiner vor. Der Product Owner wurde gefragt und hat sich für den Tagesstart entschieden.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0. Die Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` sind vorhanden. Skillvergleich mit ADG `vorlagen/skills/` (main d3d63c8): `tagesabschluss` ist gleich. `tagesstart` weicht ab, weil die installierte Fassung die Wochenstart-Ergänzungen schon enthält (Schritt 0.5, TS-01, TS-05). `wochenstart` gibt es auf ADG `main` noch nicht. Beides passt dazu, dass ADG-PR 68 noch offen ist. Nur gemeldet.

## TS-02 Aufgaben (`origin/ops/queue` afc36be, INDEX-Stand 01.12. 10:15, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 89 | 14 | 3 | 2 | 1 | 1 | 1 |

Bereit: R29 (wiederkehrend), R98, R111. In Arbeit: R53 (offen ist nur noch der Papierkorb, liegt beim Product Owner) und R107. Die Nachzüge aus dem Tagesbericht vom 01.12. (R101, R108, R110 erledigt) sind in der Warteschlange erledigt.

Nächste drei: R107 (v1.41 abschließen), R111 (Sprint S1, Agentenkern), R29.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` cd123fd gleich `origin/main`, sauber |
| Worktrees | `rep` 60d0e90 gleich Remote; `queue` 06afe7a, 1 Commit hinter `origin/ops/queue` (afc36be) |
| Gemergte Remote-Branches | keine |
| Weitere Klone desselben Remotes | keine (zwei Ebenen unter `C:\dev` geprüft) |

## TS-04 Plan und Doku

- `reports/STATUS.yaml` hat den Stand 01.12. 07:35 und liegt damit nicht hinter dem letzten Produkt-Commit (`main` cd123fd vom 01.12.). Abweichung: R111 steht dort auf `geplant`, in der Warteschlange auf `bereit` (Startsignal S1, afc36be). Das wird beim nächsten Statusnachzug angeglichen.
- `docs/PILOT.md` ist vorhanden, der Eintrag vom 01.12. ist auf `main` (#62).
- `docs/ZIELE.yaml` ist auf `main`, Status `entwurf`.

## TS-05 Zielbezug

- R107: Meilenstein P1 „Nora I“ und Rest von Kriterium 2 der Verlässlichen Freigabe (Freigabebericht).
- R111: Nebenziel Agenten Navis und Lumen (Agentenkern).
- R29: Wartung, sichert die Verlässliche Freigabe.
- R98: Nebenziel Agenten Navis und Lumen (Erfahrungsblatt im Standard).

Ein bestätigtes Wochenziel für KW 49 gibt es nicht (kein Wochenstart).

## TS-06 Offene Merges und Fragen

| PR | Head | CI | Stand | Empfehlung |
| --- | --- | --- | --- | --- |
| `relingit-intern#2` (v1.41, seit 01.12.) | dabcd82 | keine CI im Repository | Entwurf, mergeable; Zweitprüfung am Head ohne Muss, ohne Soll | überarbeiten (Versionshistorie, „Neu in v1.41“) nach Freigabe der Illustration, dann neu prüfen |

`Reling-IT/relingit`: 0 offene PRs, CI auf `main` cd123fd erfolgreich (Lauf 46591230795). `relingit-agenten`: 0. Offene Agenten-PRs: 1, die Grenze von 3 ist nicht erreicht.

Offene Fragen aus dem Tagesbericht: Freigabe des Illustrationsentwurfs für „Der Antrag“. Der Merge von #62 ist erledigt.

## TS-08 Termine

Nicht berechenbar: Zielrahmen (`termin: offen`) und Warteschlange führen keine Termine.

Heute dran (Vorschlag): R107 nach Freigabe der Illustration abschließen und neu prüfen; R111 als Entwurfs-PR in `relingit-agenten` beginnen; R29 beim Tagesabschluss.

```yaml
Reifegrad: v1.40 auf main, CI gruen mit Pester; v1.41 als Arbeitsfassung privat
Projektstatus: keine offenen PRs in relingit, relingit-intern#2 Entwurf, R111 bereit
Offene_Fragen:
  - Freigabe Illustration v1.41
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```

## Nachtrag: Arbeit nach dem Tagesstart (02.12.2026)

- Der Product Owner hat den Illustrationsentwurf für „Der Antrag“ im Chat freigegeben.
- R107: Commit 3e56d5c auf `release/p1` in `relingit-intern`. „Neu in v1.41“ und die Versionshistorie sind um die Illustration und die Entscheidungen vom 01.12. ergänzt. Das PDF ist mit Schriften neu gerendert (84 Seiten), `verify_layout.py` ist OK.
- Zweitprüfung durch einen Unteragenten mit eigenem Kontext am Head 3e56d5c: kein Muss, kein Soll, vier Hinweise. Das Ergebnis steht als Kommentar in `relingit-intern#2`.
- Datum der Arbeitsfassung (Hinweis H3): Der Product Owner hat entschieden, dass es beim 01.12.2026 bleibt. Offen ist noch die Klärung der Workshop-Bezüge im Fließtext vor G8 (Hinweis H4).
- R111 ist noch nicht begonnen. Der Product Owner hat am 02.12. entschieden, ihn in einer eigenen Sitzung zu beginnen.
- Offene Agenten-PRs: 1 (`relingit-intern#2`, Entwurf).

## Nachtrag: autonomer Block (02.12.2026, ab etwa 05:05)

Die Ergebnisse stehen in `TAGESBERICHT-2026-12-02.md` sowie in `R107-BERICHT.md`, `R111-BERICHT.md` und `R112-BERICHT.md`. Die Abstimmung mit der Reportfamilie (Nachricht des Product Owners) wird laut Product Owner erst nach PR #2 eingearbeitet.
