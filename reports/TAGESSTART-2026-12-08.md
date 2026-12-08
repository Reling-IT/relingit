# Tagesstart 08.12.2026 (Claude Code)

Rolle: KI-Sitzung. Der Tagesstart hat nur gelesen. Diese Datei hat der Product Owner nachträglich im Chat freigegeben. Grundlage: ADG `SITZUNGSROUTINE.md` und `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-07.md` mit Nachträgen. Nach AGT-44 steht zu Arbeit in privaten Repositories hier nur ein Kurzverweis.

Wochenstart: Nicht Teil dieses Tagesstarts. Nach der Festlegung des Product Owners vom 05.12.2026 läuft er nur aus Claude Chat.

## TS-01 Umgebung

Umgebung: ok. gh ist angemeldet, die CI auf `main` b2e8a3b ist grün ([Lauf 47755301205](https://github.com/Reling-IT/relingit/actions/runs/47755301205)). Ein Skillvergleich mit ADG `vorlagen/skills/` lief heute nicht.

## TS-02 Aufgaben (`origin/ops/queue` a65b244, INDEX-Stand 06.12. 05:45, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 93 | 14 | 4 | 2 | 1 | 1 | 1 |

Die Warteschlange ist hinter dem Stand zurück: R115 und R116 stehen dort noch auf `bereit`. Laut `TAGESBERICHT-2026-12-07.md` ist R115 eingebaut und geprüft und R116 erledigt. Nachziehen über die Planer-Session.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` b2e8a3b gleich `origin/main`, sauber |
| Worktrees | `queue` und `rep` gleich Remote |
| Gemergte Remote-Branches | keine auf GitHub; lokale Verweise `pr/63`, `pr/64` nur gemeldet |
| Offene PRs beim Start | 0 |

## TS-04 Plan und Doku

- `reports/STATUS.yaml`: Stand 07.12.
- Projektseite: Stand 06.12., einen Tag hinter dem Repository.
- `docs/PILOT.md` ist vorhanden. `docs/ZIELE.yaml` steht auf `entwurf`, ohne Termine.

## TS-05 Zielbezug (Arbeitspaket vom 07.12.)

1. Zweitprüfung des Berichtsnachtrags, privat, danach Merge durch den Product Owner. Bezug: Vorbedingung für P1.
2. Probelauf der Freigabeprüfung mit der Sichtungsliste v1.43. Bezug: Meilenstein P1 „Nora I“ und Wochenziel KW 50.
3. Sichtung G3 bis G5 durch den Product Owner. Bezug: P1 und Nebenziel „Verlässliche Freigabe“, Kriterium 2.

## TS-06 Offene Merges und Fragen

Beim Start waren in `Reling-IT/relingit` keine PRs offen. Danach sind zwei Meta-Aufträge bearbeitet worden:

| PR | Head | CI | Zweitprüfung |
| --- | --- | --- | --- |
| [#70 CLAUDE.md: Regel anklickbare Links mit Titel](https://github.com/Reling-IT/relingit/pull/70) | dafd3bc | grün | 2 Runden, kein Muss, kein Soll |
| [#71 Zielrahmen: Richttermine P1 bis P4 (Vorschlag)](https://github.com/Reling-IT/relingit/pull/71) | 02c01c7 | grün | 2 Runden, kein Muss, kein Soll |

Entscheidungen des Product Owners im Chat vom 08.12.2026:

- Weitergabe an Dritte (Einsatzstufe E2): Option A. Sie bleibt ohne Termin gesperrt, bis die Voraussetzungen erfüllt sind. Die Entwicklung läuft weiter.
- Merge-Freigabe für #70 und #71. Gemergt hat bisher keiner der beiden. Nach der Projektregel mergt der Product Owner.
- Dieses Protokoll ablegen: ja.

## TS-08 Termine

Bisher nicht berechenbar, weil der Zielrahmen keine Termine führt. #71 schlägt Richttermine vor: P1 spätestens 17.01.2027 laut Acht-Wochen-Plan. Für P2 bis P4 sind die Termine eine Annahme aus dem Umfang laut Plan, nicht aus gemessenem Fortschritt.
