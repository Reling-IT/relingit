---
titel: 'R107: Arbeitsfassung v1.41, 01.12.2026'
datum: 2026-12-01
auftrag: R107
---

# R107: Bericht (Arbeitsfassung v1.41)

Rolle: KI-Sitzung. Start durch den Product Owner am 01.12.2026. Arbeitsfassung nur im privaten Repository `Reling-IT/relingit-intern`, Zweig `release/p1`, Entwurfs-PR #2, Head 8b2730c. Im öffentlichen Repository ist nichts geändert; keine Texte, Entwürfe oder PDFs der Arbeitsfassung hier.

| Schritt | Stand | Beleg |
|---|---|---|
| Kopie der Buchquelle in `buch/` | erledigt | aus `Reling-IT/relingit` main 6e68e5a, byte-gleich |
| Episode 1 eingebaut (nur Erzähltext) | erledigt | wortgleich mit dem freigegebenen Entwurf (Wortvergleich, von der Zweitprüfung wiederholt) |
| Version, Datum, Inhaltsverzeichnis, Personenliste, Versionshistorie | erledigt | Pflichtstellen nach Einbau-Checkliste |
| `render_story_pdf.py`, `verify_layout.py` | ok | 84 Seiten (v1.40: 80) |
| `publish-release.ps1 -OhneAudio` (mit `ci-check.ps1`) | Exit 0 | lokal in einem temporären Worktree, nicht committet |
| Zweitprüfung | ohne Muss, fünf Soll | PR-Kommentar an `relingit-intern#2` (Unteragent mit eigenem Kontext) |

## Offen (Entscheidung Product Owner)

- Szenen-Illustration für das neue Kapitel (Blocker vor P1/G8).
- Wortlaut für die Rolle Ausbilder in der Personenliste.
- Berufsbezeichnung im Kapitel „Kaffeeecke“ angleichen.
- Vermerk „Arbeitsfassung, nicht veröffentlicht“ auf Deckblatt und PDF; überholte Workshop-Zeile.
- Lokaler Prüf-Worktree `C:\dev\wt\relingit\p1-pruef` mit der Arbeitsfassung (nicht committet): entfernen nach R13.

## Vorschläge und Ideen (Claude)

- `.gitattributes` in `relingit-intern` (`buch/*.html text eol=lf`, `*.pdf binary`), damit der spätere Rücktransfer nach `Reling-IT/relingit` ohne Zeilenende-Abweichung bleibt.
- Für v1.42 und v1.43 dasselbe Einbauskript nutzen und den Wortvergleich als festen Prüfschritt führen.
