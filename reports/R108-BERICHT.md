---
titel: 'R108: Buchtext für die Agenten per Skript, 01.12.2026'
datum: 2026-12-01
auftrag: R108
---

# R108: Bericht (Buchtext und Katalog für die Agenten)

Rolle: KI-Sitzung. Start nach Vorgabe des Product Owners vom 01.12.2026, sobald wieder PR-Platz frei war (nach dem Merge von `relingit-intern#1`). Umsetzung nur im privaten Repository `Reling-IT/relingit-intern`, Entwurfs-PR #3, Head 8e3355a. Im öffentlichen Repository ist nichts geändert.

| Schritt | Stand | Beleg |
|---|---|---|
| Ist-Stand Buchquelle und alter Buchtext | erledigt | PR-Text: v1.40 mit 19 Szenen, 6 Abschnitten Realer Bezug, 7 Anhängen; alte `buch.json` mit 36 Abschnitten, von Hand |
| Skript `agenten-demo/werkzeuge/buchindex.py` | erledigt | nur Python-Standardbibliothek, kein externer Dienst, kein Sprachmodell, deterministisch |
| Buchtext v1.40 | erledigt | **143 Abschnitte, 113 402 Zeichen, 148 207 Bytes**; Quelle SHA-256 `ef71ab34…`, 1 622 808 Bytes (gleich dem Blob auf `main` c3d29a6) |
| Katalog v1.40 | leer, `freigabe: offen` | 143 Einträge ohne Inhalte, Register leer; Inhalte nur nach Freigabe |
| Testfragen | 15 (12 mit Fundstelle, 3 nicht im Buch) | `prueffragen.py`: 15 ok auf v1.40 und auf der Arbeitsfassung v1.41 |
| Tests | 9 OK | ohne Quelle und mit Arbeitskopie (CRLF), Git-Blob (LF) und v1.41; Ausgabe byte-gleich aus Arbeitskopie und Blob |
| Gegenprobe Arbeitsfassung v1.41 | ok | 148 Abschnitte, neues Kapitel als Szene mit zwei Stimmen und Codebox; nicht abgelegt |
| Zweitprüfung | Runde 6 ohne Muss, ohne Soll | sechs Runden, je PR-Kommentar an `relingit-intern#3` (Unteragent mit eigenem Kontext) |
| CI | keine | `relingit-intern` hat keine CI; belegt sind nur die lokalen Läufe |

## Entscheidung des Product Owners

- 01.12.2026: Der Name des Autors wird im Buchtext durch die Rolle „Autor“ ersetzt. Umgesetzt für die vier Formen, die im Buch vorkommen; jede andere Form bricht das Skript ab (Test mit elf Fällen). Im Buch selbst ist nichts geändert.

## Verlauf der Zweitprüfung

| Runde | Head | Urteil | Wichtigster Befund |
|---|---|---|---|
| 1 | b9ba478 | mit Muss | Prüfsumme der Quelle hing vom Checkout ab (Zeilenenden) |
| 2 | cb293b5 | ohne Muss | Name des Autors im Buchtext (Entscheidung Product Owner) |
| 3 | 644dad4 | ohne Muss | Genitiv holprig; Namensprüfung ohne Autor im Deckblatt wirkungslos |
| 4 | 5c53535 | ohne Muss | Genitivregel zu weit |
| 5 | 166455d | ohne Muss | Ersetzung ohne Wortgrenze |
| 6 | 8e3355a | ohne Muss, ohne Soll | nur Hinweise ohne Auswirkung auf v1.40 und v1.41 |

## Offen (Entscheidung Product Owner)

- Merge von `relingit-intern#3`. Empfehlung: Squash-Merge, damit Python-Cache und ältere Stände des Buchtexts aus der Zweighistorie nicht auf `main` kommen.
- Ob die lokalen Läufe ohne CI als Nachweis genügen (R108 nennt grüne CI).
- Inhalte des Katalogs (Kurzfassungen, Stichwörter, Register): erst nach Freigabe.
- Umstellung der Demo-Seite auf den neuen Buchtext und Einbindung in `scripts/publish-release.ps1`: eigene Schritte, nicht Teil von R108.

## Vorschläge und Ideen (Claude)

- Hinweise H1 und H2 der Runde 6 bei der nächsten Änderung am Skript mitnehmen: Wortgrenze auch gegen Bindestrich und Apostroph, README-Satz zu kurzen Namensteilen.
- Eine kleine CI in `relingit-intern` (nur `unittest` und `prueffragen.py`), damit künftige Änderungen nicht allein auf lokalen Läufen beruhen.
- Nach jedem Einbau auf `release/p1` (v1.42, v1.43) den Buchtext neu erzeugen und die Testfragen um eine Frage je neuem Kapitel ergänzen.
- Die Zweitprüfung brauchte sechs Runden, fünf davon für die Namensersetzung. Bei Regeln mit Abbruchprüfung die Randfälle vor der ersten Prüfung selbst durchspielen.

## Nachtrag: Merge (01.12.2026)

Der Product Owner hat `relingit-intern#3` als Squash-Merge mit `--match-head-commit 8e3355a` gemergt. Merge-Commit b1e3f45 auf `main` (Elternteil 18e6350); der Baum ist gleich dem geprüften Head, Python-Cache liegt nicht auf `main`. Offen bleiben der Zweig `r108-buchindex` auf GitHub und der lokale Worktree `C:\dev\wt\relingit-intern\r108` (Entfernen nur nach Freigabe).
