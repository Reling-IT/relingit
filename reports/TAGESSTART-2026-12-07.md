# Tagesstart 07.12.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main 1ebffb8), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-04.md` (mit Nachtrag). Nach AGT-44 steht zu Arbeit in privaten Repositories hier nur ein Kurzverweis.

Wochenstart: In KW 50 liegt noch keiner vor. Der Product Owner wurde gefragt und hat den Tagesstart aufgerufen; deshalb läuft heute der Tagesstart. Die Frage bleibt offen.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet. Die Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` sind vorhanden. Skillvergleich mit ADG `vorlagen/skills/` (main 1ebffb8, kein Pin im Profil): `tagesstart`, `tagesabschluss` und `wochenstart` sind gleich.

## TS-02 Aufgaben (`origin/ops/queue` a65b244, INDEX-Stand 06.12. 05:45, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 93 | 14 | 4 | 2 | 1 | 1 | 1 |

Bereit: R29 (wiederkehrend), R98, R115, R116. In Arbeit: R53, R107. Seit dem 04.12. erledigt: R111 (G-K1a abgenommen am 06.12.2026) und R113.

Nächste drei: R115 (Korrekturen aus R113 in P1), R116 (Browserlauf gegen absichtliches Ausblenden härten), R107 (Sichtung P1 nach G1 bis G7).

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` a5185bb gleich `origin/main`, sauber |
| Worktrees | `rep` gleich Remote; `queue` 3 Commits hinter `origin/ops/queue` (nur gemeldet) |
| Gemergte Remote-Branches | keine auf GitHub |
| Weitere Klone desselben Remotes | keine |

## TS-04 Plan und Doku

- `reports/STATUS.yaml`: Stand 04.12. Nicht älter als 14 Tage, aber inhaltlich hinter der Warteschlange: R111 ist dort nicht als erledigt geführt, R115 und R116 fehlen. Nachziehen beim Tagesabschluss oder Wochenstart.
- Letzter Produkt-Commit auf `main` ohne Steckbrief: 03.12. (#66).
- `docs/PILOT.md` ist vorhanden.
- `docs/ZIELE.yaml` auf `main`, Status `entwurf`.

## TS-05 Zielbezug

- R115: Meilenstein P1 „Nora I“ (Korrekturen aus dem Abgleich einbauen).
- R116: Nebenziel Agenten (Folgeauftrag nach G-K1a).
- R107: Meilenstein P1 „Nora I“ (Freigabe nach G1 bis G8).
- R98: Nebenziel Agenten (Erfahrungsblatt im Standard).
- R29: Wartung, sichert die Verlässliche Freigabe.

Wochenziel KW 50 laut `ops/queue` (Entscheidung des Product Owners vom 04.12.2026): S1 abgenommen (erreicht am 06.12.), R113 fertig (erreicht), Sichtung P1 mit G1 bis G7 begonnen (offen). Ein Wochenstart mit bestätigtem Wochenziel liegt nicht vor.

## TS-06 Offene Merges und Fragen

`Reling-IT/relingit`: 0 offene PRs, CI auf `main` a5185bb erfolgreich (Lauf 47271973153). Offene Agenten-PRs in den privaten Repositories: `relingit-intern` 1 (Entwurf), `relingit-agenten` 0. Die Grenze von 3 ist nirgends erreicht. Einzelheiten privat.

Offene Fragen:

- Wochenstart KW 50 aufrufen?

## TS-08 Termine

- Die Abnahme G-K1a (Termin 07.12.2026) ist schon am 06.12. erfolgt.
- Zielrahmen: `termin: offen`, nicht berechenbar.

Heute dran (Vorschlag): Wochenstart KW 50, falls aufgerufen; sonst R115, danach R116; R29 beim Tagesabschluss.

```yaml
Reifegrad: v1.40 auf main, CI gruen; v1.41 bis v1.43 als Arbeitsfassungen privat; Agentenkern S1 abgenommen (G-K1a)
Projektstatus: relingit ohne offene PRs; privat ein Entwurfs-PR in relingit-intern
Offene_Fragen:
  - Wochenstart KW 50 aufrufen
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```
