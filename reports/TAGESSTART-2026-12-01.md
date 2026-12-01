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

## Nachtrag: Arbeit nach dem Tagesstart (01.12.2026)

Merges durch den Product Owner (`--match-head-commit`), jeweils nach Zweitprüfung durch einen Unteragenten mit eigenem Kontext (Ergebnis als PR-Kommentar):

| PR | Inhalt | Geprüfter Head | Gemergter Head | Merge-Commit |
| --- | --- | --- | --- | --- |
| #59 | R109 Kriterium Hauptziel | 949ebd4 | 949ebd4 | ef6b8a0 |
| #60 | Meilensteine P2 bis P4 (Zustimmung Product Owner im Chat) | 551c0b0 | 551c0b0 | 6e68e5a |

Danach Arbeitsauftrag des Product Owners nach `ops/queue` 06afe7a:

| Auftrag | Stand | PR | Zweitprüfung |
| --- | --- | --- | --- |
| R110 Kurznamen P1 bis P4 | Entwurf, CI grün | #61 (neu, weil #60 schon gemergt war), Head 81434a1 | ohne Muss |
| R101 Agenten-Demo AGT-13, AGT-33 | Entwurf | `relingit-intern#1`, Head 0230ad2 | zwei Runden ohne Muss |
| R107 Arbeitsfassung v1.41 | Entwurf | `relingit-intern#2`, Head 8b2730c | ohne Muss, fünf Soll (Entscheidungen) |

Offene Agenten-PRs: 3 (Grenze erreicht). R108 und R111 beginnen erst, wenn wieder Platz ist; das Repository für R111 wird nur nach Bestätigung angelegt. Worktrees `p2p4` (gemergt; `r109` entfernt), `r110`, `relingit-intern/r101`, `relingit-intern/p1` sowie der temporäre Prüf-Worktree `p1-pruef` (Entfernen nach R13). Berichte: `R109`, `R110`, `R101`, `R107`. Die Chrome-Erweiterung war nicht verbunden; der Browserlauf für R101 lief in headless Chrome.
