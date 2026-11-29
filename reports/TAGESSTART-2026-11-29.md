# Tagesstart 29.11.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main 9fbc9dd), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-11-27.md`.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0, Pester 3.4.0, Poppler, `venv-pdf`. Wiederanlauf gelesen. Profilpfade vorhanden. Skills `tagesstart` und `tagesabschluss` gleich ADG `vorlagen/skills/` (main 9fbc9dd).

## TS-02 Aufgaben (`origin/ops/queue` 15da724 vom 28.11., nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 80 | 18 | 5 | 2 | 1 | 1 | 1 |

Bereit: R29, R93, R96, R98, R100. R93 ist laut `R95-R93-BERICHT.md` ausgeführt (heute erneut geprüft), steht aber noch auf bereit. Nächste drei damit: R29, R96, R98 (Start R98 nur durch den Product Owner). In Arbeit: R53, R94.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` 653585d, 6 hinter `origin/main` 438134d (#49, #50), sauber |
| Worktrees | `r78-r68`, `pilot-2711` (gemergt, Branch auf GitHub gelöscht, sauber), `queue` (10 hinter), `rep` aktuell, `paket-v139` (ignorierter Ordner `output/`, wartet auf Entscheidung, R53) |
| Lokale Branches mit gelöschtem Upstream | `auftrag-R78-R68`, `pilot-2026-11-27` |
| Gemergte Remote-Branches | keine |
| Weitere Klone desselben Remotes | keine (`relingit-intern` ist ein anderes Repository) |
| Lose Dateien in `C:\dev` | keine |

## TS-04 Plan und Doku

- `reports/STATUS.yaml` Stand 27.11. 07:10: R68 und R78 dort `in_arbeit`, Warteschlange und Git: erledigt (#49). R96, R98, R100, R94 fehlen. Nicht mehr als 14 Tage zurück. Nachzug ist Teil von R94.
- Nacharbeit S1 und S2 aus der Zweitprüfung zu #49 (PR-Kommentare) ist auf `main` nicht umgesetzt: keine Änderung an Skript, Doku und Tests nach 7338b18. R68 und R78 stehen auf erledigt; ein Folgeauftrag fehlt; Berichte R68/R78 fehlen.
- `TAGESBERICHT-2026-11-27.md` entstand vor den Merges von #49 und #50; sein Arbeitspaket („#49 merge-reif“) ist so überholt.
- `docs/TAGESSTART.md` Zeile 13: zwei Windows-Pfade sind durch ein Steuerzeichen zerstört.
- `docs/PILOT.md` vorhanden, Stunden bis 27.11.

## TS-05 Zielbezug

Kein Zielrahmen (`ziel: offen`). S1/S2: Freigabetore sperren zuverlässig. R29: Wartung. R100: Vorarbeit für die Agenten (R97). R96 und R98: anderes Repository, kein Bezug zum Produkt dieses Projekts.

## TS-06 Offene Merges und Fragen

Offene PRs: keine (0 von 3); CI auf `main` grün. Fragen: Folgeauftrag S1/S2; Nachzug Status in Warteschlange und `STATUS.yaml`; Worktrees und Branches entfernen; Workshop (laut Handout Ende November 2026) gewesen? Davon hängen R53, R91 und R107 ab.

## TS-08 Termine

Nicht berechenbar: Die Warteschlange führt keine Termine für offene Aufträge; zum Workshop steht nur „Ende November 2026“ (Handout).

Heute dran (Vorschlag): Nacharbeit S1/S2 als Entwurfs-PR, danach R29.
