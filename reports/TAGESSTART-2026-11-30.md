# Tagesstart 30.11.2026 (Claude Code)

Rolle: KI-Sitzung. Nur gelesen; einzige Schreibaktion ist diese Datei. Grundlage: ADG `SITZUNGSROUTINE.md` (main 8989a8a), `docs/TAGESSTART.md`. Letztes Protokoll: `TAGESBERICHT-2026-11-29.md`.

## TS-01 Umgebung

Umgebung: ok. Git 2.55.0, gh angemeldet, PowerShell 7.7.0. Profilpfade auf `origin/main`, `origin/ops/queue` und `origin/ops/reports` vorhanden. Skills `tagesstart` und `tagesabschluss` gleich ADG `vorlagen/skills/` (main 8989a8a). Pester und Poppler heute nicht geprüft (kein Testlauf geplant).

## TS-02 Aufgaben (`origin/ops/queue` 365005f, INDEX-Stand 28.11. 10:10, nach `git fetch`)

| Status | erledigt | geplant | bereit | in_arbeit | blockiert | wartet_auf_voraussetzung | wartet_auf_entscheidung |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Anzahl | 80 | 18 | 5 | 2 | 1 | 1 | 1 |

Bereit laut Warteschlange: R29, R93, R96, R98, R100. Davon laut `STATUS.yaml` und Berichten ausgeführt: R93, R96 (identity-rbac-standard #17), R100; R29 ist wiederkehrend. Effektiv offen: R29, R98 (Start nur durch den Product Owner). In Arbeit: R53, R94. Neu geplant: R108.

## TS-03 Git und lokal (nach `git fetch --prune`)

| Prüfung | Ergebnis |
| --- | --- |
| Arbeitsklon | `main` 653585d, 6 hinter `origin/main` 438134d, sauber |
| Worktrees | `r78-r68`, `pilot-2711` (Branch auf GitHub gelöscht, sauber); `paket-v139` (2 vor, 27 hinter `origin/main`, Entscheidung in R53); `queue` 11 hinter; `rep` aktuell; `r68-nacharbeit`, `r94-podcast`, `pilot-2911` gehören zu offenen PRs |
| Gemergte Remote-Branches | keine |
| Weitere Klone desselben Remotes | keine (`relingit-intern` ist ein anderes Repository) |

## TS-04 Plan und Doku

- `reports/STATUS.yaml` Stand 29.11. 07:54, nicht mehr als 14 Tage hinter `main`.
- Abweichung: Warteschlange führt R93, R96, R100 noch als `bereit`, `STATUS.yaml` als `erledigt`. Nachzug durch die Planer-Session.
- `docs/PILOT.md` vorhanden; Eintrag 29.11. liegt in PR #53.

## TS-05 Zielbezug

Kein Zielrahmen (`ziel: offen`). #52: Freigabetore sperren zuverlässig. #51: Doku stimmt mit der Ablage. #53: Pilot-Steckbrief aktuell. R29: Wartung. R98: anderes Repository, kein Bezug zum Produkt dieses Projekts.

## TS-06 Offene Merges und Fragen

Offene PRs: 3 von 3 (Grenze erreicht). Keine neuen Aufträge in diesem Repository bis zur Entscheidung.

| PR | Head | CI | Zustand | Zweitprüfung | Empfehlung |
| --- | --- | --- | --- | --- | --- |
| #51 | 03c3583 | erfolgreich | Entwurf, CLEAN | vorhanden | mergen |
| #52 | e5e40e0 | erfolgreich | Entwurf, CLEAN | vorhanden (4 Runden) | mergen |
| #53 | d795499 | erfolgreich | Entwurf, CLEAN | keine | Zweitprüfung, dann mergen |

CI auf `main` 438134d grün. Offene Fragen aus dem Tagesbericht: Merges, Aufräumen der Worktrees (R13), Workshop-Stand, Zielrahmen.

## TS-08 Termine

Nicht berechenbar: Die Warteschlange führt keine Termine für offene Aufträge; zum Workshop steht nur „Ende November 2026“ (Handout).

Heute dran (Vorschlag): Entscheidung zu #51 bis #53; danach `main` lokal nachziehen, Aufräumen über R13, R29.

```yaml
Reifegrad: v1.40 auf main, CI gruen; drei Entwurfs-PRs offen
Projektstatus: PR-Grenze erreicht, wartet auf Merge-Entscheidung
Offene_Fragen:
  - Merge von 51, 52, 53
  - Aufraeumen der gemergten Worktrees
  - Workshop-Stand
  - Zielrahmen
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```

## Nachtrag: Entscheidungen des Product Owners (Chat, 30.11.2026)

1. Merges #51, #52, #53: freigegeben; Merge durch den Product Owner (Projektregel: keine KI-Merges nach `main`). Vorbereitung: Zweitprüfung #53 am Head d795499 ohne Muss und Soll (PR-Kommentar); Probemerge #51 + #52 + #53 auf `origin/main` 438134d ohne Konflikt, `ci-check.ps1` Exit 0, Pester nicht ausgeführt.
2. Aufräumen nach R13: Worktrees `r78-r68`, `pilot-2711` und lokale Branches `auftrag-R78-R68` (7338b18), `pilot-2026-11-27` (0c11cee) entfernt; vorher keine ignorierten Dateien, beide in `origin/main` enthalten.
3. Arbeitsklon `main` per Fast-Forward auf 438134d.
4. Workshop hat stattgefunden. Keine Pause: R91 bleibt `wartet_auf_entscheidung`; R107 kann von der Planer-Session auf `bereit` gesetzt werden.
5. Zielrahmen: Entwurf nach `vorlagen/zielrahmen.md` als Entwurfs-PR, nach den Merges (PR-Grenze).

Für die Planer-Session: R93, R96, R100 auf `erledigt` setzen; R107 nach Entscheidung 4.

## Nachtrag: Merges (30.11.2026)

Merge durch den Product Owner per `gh pr merge --match-head-commit`, Befehle von der KI-Sitzung vorbereitet (Projektregel: KI mergt nicht). Nach jedem Merge `gh pr update-branch` (strikte Statuschecks), Änderungszeilen (`git diff -U0`) gegen den geprüften Head verglichen: gleich; Head-Wechsel je PR als Kommentar.

| PR | Geprüfter Head | Gemergter Head | Merge-Commit | CI |
| --- | --- | --- | --- | --- |
| #51 | 03c3583 | 03c3583 | ee171d0 | bestanden |
| #52 | e5e40e0 | 8d7978c | e3a15ca | bestanden |
| #53 | d795499 | 3da1b46 | 6935f32 | bestanden |

Am neuen Head von #52 und #53 keine neue inhaltliche Zweitprüfung (eigene Änderungen unverändert). CI auf `main` 6935f32 bestanden. Offene PRs: 0. Remote-Branches von GitHub gelöscht.

Aufräumen nach R13 (Freigabe im Chat): Worktrees `r68-nacharbeit`, `r94-podcast`, `pilot-2911` und lokale Branches entfernt; vorher keine ungesicherten oder ignorierten Dateien, Branches in `origin/main` enthalten. Arbeitsklon `main` auf 6935f32. Verbleibend: `paket-v139` (R53), `queue`, `rep`.

## Nachtrag: Zielrahmen (30.11.2026)

Festlegungen des Product Owners im Chat: Hauptziel „Die Geschichte fortsetzen“, Kriterium des Hauptziels offen; erster Meilenstein „Erste Veröffentlichung nach v1.40 (P1, R107)“ live mit G1 bis G8 und getaggt; Nebenziele Verlässliche Freigabe, Agenten Navis und Lumen, Barrierefreiheit Podcast; Nichtziele keine genannt.

Umsetzung: `docs/ZIELE.yaml` (Status `entwurf`), Profilfeld `ziel: docs/ZIELE.yaml`, `docs/TAGESSTART.md` Schritt 5, `docs/PILOT.md`. PR #54, Zweitprüfung in drei Runden durch Unteragenten mit eigenem Kontext (Runde 3 am Head adc2b0f: kein Muss, kein Soll; Ergebnisse als PR-Kommentare). Merge durch den Product Owner mit `--match-head-commit adc2b0f`, Merge-Commit 4fe5d0f. Arbeitsklon `main` auf 4fe5d0f. Offene PRs: 0.

Ziel-Stand: Hauptziel offen (Kriterium offen). Meilenstein P1 offen. Verlässliche Freigabe teilweise (Tests für G2, G7, Nein und unlesbar vorhanden; Test für leere Punkte und Pester in der CI fehlen). Agenten offen. Podcast offen.

## Nachtrag: offene Fragen (30.11.2026)

1. R53, `paket-v139` (Entscheidung Product Owner): Inhalt geprüft (alle 23 hinzugefügten Zeilen der beiden Merges vom 16.11. auf `origin/main`, Branches auf GitHub gelöscht; `output/` nur Upload-Paket v1.39 mit Trailer, überholt). ZIP nach `archive/_gesichert-2026-11-30` kopiert (lokal, nicht in Git), SHA-256 CDF23C5F…9218 gleich. Danach Worktree (159 Dateien) in den Papierkorb, lokaler Branch `paket-v139` (a39d2a1) entfernt. Offen in R53: Papierkorb leeren (Entscheidung Product Owner).
2. R80 (Pester in der CI): freigegeben als Entwurfs-PR.
3. Test „leerer Sichtungspunkt sperrt G8“: freigegeben als eigener kleiner Entwurfs-PR.
4. R98: später.
5. Hinweise der Zweitprüfung zu `docs/ZIELE.yaml`: nach R80 und Test in einem kleinen PR nachziehen.
6. Skill `tagesabschluss-reling-it` (claude.ai): Ergänzung Ziel-Stand (TA-10) als Text an den Product Owner geliefert; Einfügen durch den Product Owner.

Worktrees jetzt: `queue`, `rep`.
