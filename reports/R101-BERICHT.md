---
titel: 'R101: Agenten-Demo AGT-13 und AGT-33, 01.12.2026'
datum: 2026-12-01
auftrag: R101
---

# R101: Bericht

Rolle: KI-Sitzung. Start durch den Product Owner am 01.12.2026. Arbeit nur im privaten Repository `Reling-IT/relingit-intern` (Ordner `agenten-demo/`), Entwurfs-PR #1, Head 0230ad2.

| Schritt | Stand | Beleg |
|---|---|---|
| AGT-13: Wechsel der Bauweise sichtbar melden (EA-04) | erledigt | Hinweis in der Antwort, „(Rückfall)“ in Dialogliste und Status, Hinweis unter der Auswahl; Auftrag und Quelle unverändert |
| AGT-33: Browserlauf | teilweise | Lokal in headless Chrome 158 mit einer Attrappe der Plattform, fünf Fälle bestanden; Gegenprobe gegen die Fassung vorher: vier Abweichungen, Exit 1 |
| Eintrag für das Erfahrungsblatt (R98) | Vorschlag unten | Das Blatt liegt im Standard-Repository und gehört zu R98 |
| Zweitprüfung | zwei Runden ohne Muss | PR-Kommentare an `relingit-intern#1` (je ein Unteragent mit eigenem Kontext) |

**Nicht geprüft:** Lauf als Artifact in Claude mit echtem Modell, Vorlesen, Darstellung und Bedienung durch einen Menschen. Die Chrome-Erweiterung war in der Sitzung nicht verbunden. Bis dahin gilt für AGT-33 im Bericht: nur für die Seitenlogik belegt.

## Vorschlag für das Erfahrungsblatt (R98, Entwurf der KI)

- EA-04: behoben am 01.12.2026 (R101). Ein Rückfall auf „ganze Quelle“ wird in der Antwort, in der Dialogliste und im Status gemeldet; bietet die Plattform kein Nachschlagen an oder scheitert die Abfrage, steht der Grund unter der Auswahl.
- EA-21 und AGT-33: lokaler Browserlauf mit Attrappe der Plattform als Skript beim Code (wiederholbar, mit Erwartung je Fall und Gegenprobe). Ein Lauf als Artifact mit echtem Modell steht aus; bis dahin „teilweise“.
- Neue Erfahrung: Erst die Gegenprobe gegen die alte Fassung zeigt, dass der Test den Mangel überhaupt erkennt.

## Offen

- Merge von `relingit-intern#1` durch den Product Owner.
- Lauf als Artifact in Claude (Product Owner oder eine Sitzung mit verbundenem Browser).

## Vorschläge und Ideen (Claude)

- Hinweise der Zweitprüfung als kleine Nacharbeit: Live-Region für die Meldung (Barrierefreiheit), Zusatz „statt Nachschlagen“ nur bei echtem Wechsel, Anzeige „Gewählt“ mit tatsächlicher Bauweise.

## Nachtrag: Merge (01.12.2026)

Merge durch den Product Owner, versehentlich ohne `--match-head-commit`. Nachgeprüft: Der zweite Elternteil des Merge-Commits 18e6350 ist der geprüfte Head 0230ad2; `agenten-demo/` ist nach dem Merge gleich dem geprüften Stand. Das private Repository hat keine CI. Der Branch `r101-agt13-agt33` besteht auf GitHub weiter (Löschen nur nach Freigabe). Offen bleibt der Lauf als Artifact in Claude.
