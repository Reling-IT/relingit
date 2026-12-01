# Tagesstart 01.12.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main 8989a8a), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-11-30.md` (mit Nachträgen).

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0. Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` vorhanden. Skills `tagesstart` und `tagesabschluss` gleich ADG `vorlagen/skills/` (main 8989a8a). Kein Testlauf geplant; die CI ist seit #55 maßgeblich (inklusive Pester).

## TS-02 Aufgaben (`origin/ops/queue` fc54ad9, INDEX-Stand 30.11. 07:45, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 84 | 16 | 4 | 2 | 1 | 1 | 1 |

Bereit: R29 (wiederkehrend), R98, R107, R109. In Arbeit: R53 (offen nur Papierkorb, Product Owner), R80. Abweichung: R80 ist laut Tagesbericht 30.11. mit #55 erledigt, in der Warteschlange noch `in_arbeit`; Nachzug durch die Planer-Session.

Nächste drei: R109 (Start laut Antwort des Product Owners vom 30.11.), R107 (Texte vom Product Owner), R29.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` 0d41947 gleich `origin/main`, sauber |
| Worktrees | `queue` fc54ad9 und `rep` 13e9528, beide gleich ihrem Remote |
| Gemergte Remote-Branches | keine |
| Weitere Klone desselben Remotes | keine (zwei Ebenen unter `C:\dev` geprüft) |

## TS-04 Plan und Doku

- `reports/STATUS.yaml` Stand 30.11. 07:55, nicht hinter dem letzten Produkt-Commit (`main` 0d41947 vom 30.11.).
- `docs/PILOT.md` vorhanden, Eintrag 30.11. auf `main`.
- `docs/ZIELE.yaml` auf `main`, Status `entwurf`.

## TS-05 Zielbezug

- R109: macht das Hauptziel „Die Geschichte fortsetzen“ messbar.
- R107: Meilenstein P1 (nächste Veröffentlichung) und Rest von Kriterium 2 der Verlässlichen Freigabe (Freigabebericht).
- R29: Wartung, sichert die Verlässliche Freigabe.
- R98: Nebenziel Agenten Navis und Lumen (anderes Repository, Start durch den Product Owner später).

## TS-06 Offene Merges und Fragen

Offene PRs: 0 (Grenze 3 nicht erreicht). CI auf `main` 0d41947 erfolgreich. Offene Fragen aus dem Tagesbericht: keine mehr; R53 (Papierkorb) liegt beim Product Owner.

## TS-08 Termine

Nicht berechenbar: Zielrahmen (`termin: offen`) und Warteschlange führen keine Termine.

Heute dran (Vorschlag): R109 als Entwurfs-PR mit Zweitprüfung; R107 vorbereiten, sobald Texte vorliegen; R29 beim Tagesabschluss.

```yaml
Reifegrad: v1.40 auf main, CI gruen mit Pester; Zielrahmen als Entwurf
Projektstatus: keine offenen PRs, R109 startbereit
Offene_Fragen:
  - Texte fuer R107
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```
