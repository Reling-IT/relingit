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

## Nachtrag 02.12.2026: v1.41 abgeschlossen, v1.42 eingebaut

Rolle: KI-Sitzung, autonomer Block nach Auftrag des Product Owners. Arbeit nur im privaten Repository `Reling-IT/relingit-intern`, Branch `release/p1`, Entwurfs-PR #2. Jede Zweitprüfung lief über einen Unteragenten mit eigenem Kontext, das Ergebnis steht jeweils als PR-Kommentar.

| Schritt | Stand | Beleg |
|---|---|---|
| v1.41: Korrekturen an der Illustration (Freigabe Product Owner 02.12.) | erledigt | 5bdbce8, 74a39b1; Zweitprüfung an 74a39b1 ohne Muss und ohne Soll |
| v1.41: „Neu in“ und Versionshistorie | erledigt | 3e56d5c, 5bdbce8, 74a39b1 |
| v1.42: Kapitel „Zurückspielen“ (nur der Erzähltext) | erledigt | 2717a3d; Wortvergleich gleich, von der Zweitprüfung wiederholt |
| v1.42: Anhang-Box „Notfallhandbuch“ (Freigabe Product Owner 02.12.) | erledigt | e3ccde5; zuerst Platzhalter, dann der freigegebene Text mit Quellenzeile, ohne namentlich genannte Kammer |
| Nacharbeit aus den Zweitprüfungen | erledigt | bff9ea2, 9dc3af6 |
| `render_story_pdf.py`, `verify_layout.py` (mit Schriften) | ok | Head 9dc3af6: 88 Seiten (v1.41: 84) |
| Zweitprüfung am Head 9dc3af6 | ohne Muss, ohne Soll | PR-Kommentar an `relingit-intern#2` |

Kein Merge: `release/p1` bleibt bis G8 der Veröffentlichung P1 offen. Im öffentlichen Repository wurde nichts geändert.

### Offen (Entscheidung Product Owner)

- Ein Satz in der Anhang-Box ist ohne die Kammerquelle nur teilweise belegt. Zur Wahl stehen ein Beleg aus BSI-Standard 200-4 oder eine leichte Umformulierung. Der Wortlaut ist freigegeben, deshalb entscheidet der Product Owner.
- Die Abstimmung mit der Reportfamilie vom 02.12. kommt laut Product Owner erst nach PR #2. Gemeint sind der einheitliche Name „ISMS-Kurzhandbuch“, „Wiederanlauf“ nach 200-4, die Fassung von 200-4, die Übungen der Einstiegsstufe und die Berufsbezeichnung.
- `ci-check.ps1` und `publish-release.ps1` vor P1/G8 wiederholen.

### Vorschläge und Ideen (Claude)

- Das Einbauskript für die Episoden mit Wortvergleich und Codebox-Umsetzung als Werkzeug in `relingit-intern` ablegen. Dann bleibt v1.43 gleichförmig.
- Das PDF ist laut pdfinfo nicht getaggt, obwohl das Renderskript „getaggt“ verspricht. Das sollte getrennt geklärt werden, vor einer Veröffentlichung.
