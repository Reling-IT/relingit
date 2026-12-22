# Tagesstart 22.12.2026 (Claude Code)

Rolle: KI-Sitzung. Der Tagesstart hat nur gelesen. Diese Datei hat der Product Owner nachträglich im Chat freigegeben (Entscheidungsrunde, Frage 4). Grundlage: ADG `SITZUNGSROUTINE.md` und `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-12-21.md` mit Nachtrag.

Wochenstart: Nicht Teil dieses Tagesstarts. Nach der Festlegung des Product Owners vom 05.12.2026 läuft er nur aus Claude Chat.

## Wochenziel 2026-KW52

P1 „Nora I“ (v1.43) ist bis Mi 23.12. bereit zum Hochladen. Hochladen am Mo 28.12.2026 (Status `bestaetigt`, Planänderungen vom 18.12. und 21.12.).

## TS-01 Umgebung

gh ist angemeldet. Die Profilpfade auf `main`, `ops/queue` und `ops/reports` sind vorhanden. Ein Skillvergleich mit ADG `vorlagen/skills/` lief heute nicht.

## TS-02 Aufgaben (`origin/ops/queue` 854c47f, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung |
| --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 98 | 18 | 3 | 2 | 1 | 1 |

Führend ist das Arbeitspaket aus dem Nachtrag vom 21.12.2026 in `queue/INDEX.yaml`: Sichtung des Pakets 5871730D mit Anhören, Freigabeprüfung mit allen Tests, danach G8.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` a1da404 gleich `origin/main`, sauber |
| Worktrees | `queue` und `rep` gleich Remote; `f7baa7f` und `tag-v140` bleiben bis nach dem Hochladen am 28.12. (Antwort Frage 2) |
| Gemergte Remote-Branches | keine |
| Weitere Klone | keine |

## TS-04 Plan und Doku

- `reports/STATUS.yaml`: Stand 18.12. Nennt noch das Paket 92667C01, ist also teilweise veraltet, liegt aber unter 14 Tagen.
- Projektseite: im Repository ohne Ort, deshalb nicht geprüft.
- `docs/PILOT.md` und `docs/ZIELE.yaml` sind vorhanden.

## TS-05 Zielbezug

1. Die Sichtungsliste wird um Trailer, Folgen und statische Seiten ergänzt. Danach sichtet der Product Owner und hört die Folgen an. Bezug: M-1 (P1) und Wochenziel KW 52.
2. `freigabe-pruefen.ps1` läuft mit allen Tests, danach G8 für 5871730D. Bezug: M-1.
3. Änderungsvorschlag 103 wird aufgeteilt. Bezug: Abnahme Wochenziel KW 52 (Vorrat bis 23.12.).

## TS-06 Offene Merges und Fragen

| PR | Head | CI | Stand | Empfehlung |
| --- | --- | --- | --- | --- |
| [#103 Übergabenotiz und Vorrat Feiertage](https://github.com/Reling-IT/relingit/pull/103) | 370526e | grün | Entwurf, hinter `main` | aufteilen (Antwort Frage 3) |
| [#109 Tägliche Live-Prüfung](https://github.com/Reling-IT/relingit/pull/109) | e8acaa9 | grün | Entwurf, hinter `main` | bis nach Tag v1.43 liegen lassen |
| [#131 CLAUDE.md Weg D: Übergabeordner](https://github.com/Reling-IT/relingit/pull/131) | 4ae07b3 | grün | Entwurf, Zweitprüfung bestanden | nach Freigabe zusammenführen |

Damit sind 3 Änderungsvorschläge aus KI-Sitzungen offen; die Grenze ist erreicht.

Meta-Aufträge beim Start: 2 offen (`kunden-id-2027-info`, `uebergabe`). Beide wurden nach dem Bericht bearbeitet und nach `erledigt\` verschoben. Daraus entstand #131.

## TS-08 Termine

„Bereit zum Hochladen bis 23.12.“ und „Hochladen 28.12.“ sind nicht berechenbar, weil die Dauer der Sichtung durch den Product Owner nicht festgelegt ist. Kein Termin geändert.

## Antworten des Product Owners (Entscheidungsrunde, 22.12.2026, im Chat)

1. G8-Vermerk für 5871730D: als Kommentar mit Prüfsumme in einem Änderungsvorschlag.
2. Die Hilfs-Worktrees `f7baa7f` und `tag-v140` bleiben bis nach dem Hochladen am 28.12.
3. Änderungsvorschlag 103 wird aufgeteilt: Vorrat bis 23.12. auf `main`, Übergabenotiz nach dem 28.12.
4. Dieses Protokoll wird nachgetragen.
