# Übergabenotiz Dezember 2026 (Entwurf)

Stand: 18.12.2026 (Entwurf der KI, Draft-PR). Wird am 22.12.2026 nach Upload, Live-Prüfung und Tag v1.43 fortgeschrieben und dann zusammengeführt (Wochenziel 2026-KW52, Zielbezug M-1). Der Nachweis zu R91 (Export am 23.12.) kommt danach als eigener kleiner Nachtrag.
Öffentliches Repository: nur Rollen (TP-09), keine Verweise auf private Ziele mit Nummer oder Commit.

Zweck: Wer am 04.01.2027 weitermacht, soll ohne Rückfrage wissen, was erledigt ist, was geparkt ist und womit es weitergeht.

## 1. Erledigt (bis 17.12.2026)

| Punkt | Beleg |
|---|---|
| Zielrahmen bestätigt, mit Kennungen K-n, N<n>-K<n>, M-n | `docs/ZIELE.yaml`, PR #91 |
| Wochenziele KW 51 bis KW 53 als Dateien | `wochenziele/`, PR #90, PR #99, PR #104 |
| Termine P1 live 22.12.2026, P2 14.02.2027 (Richttermine) | PR #93, PR #97 |
| Dezember-Trailer auf der Startseite (eigener Abschnitt mit Player) | PR #100, main f7baa7f |
| Paket v1.43 aus f7baa7f neu gebaut, Upload-Checkliste nachgezogen | ops/reports, PR #102 |
| Kammerseiten der Anhang-Box „Projektarbeit in Zahlen“ am 17.12. neu abgerufen (nur lesend) | Upload-Checkliste v1.43 auf ops/reports (PR #105), Punkt 1 und Abschnitt „Offen“ |
| R118 lokale Branches und Worktrees aufgeräumt | Tagesbericht 17.12. auf ops/reports |

## 2. Erledigt vom 18. bis 23.12.2026 (wird am 22.12. ausgefüllt, R91 als Nachtrag nach dem 23.12.)

| Punkt | Beleg |
|---|---|
| R122 Rückfallpaket v1.40 vor dem Upload, erweiterte Live-Prüfung aller acht Upload-Dateien danach | offen |
| R123 Freigabenachweis für das Paket 92667C01 (Stand f7baa7f) vervollständigt | offen |
| Upload v1.43 nach `docs/vorlagen/UPLOAD-CHECKLISTE.md` (Mo 21.12.) | offen |
| Live-Prüfung (Startseite, Lesefassung, PDF, Podcast, Hinweiskarte) | offen |
| Tag v1.43 auf dem Paket-Commit f7baa7f (nur mit Freigabe des Product Owners) | offen |
| Transkript der neuen Folge (N3-K2) oder Termin dafür; ohne Transkript bleibt N3-K2 für P1 bis zu diesem Termin offen | offen |
| R91 Export reader_feedback durch den Product Owner (Mi 23.12., Rückfall 18.12.); Nachweis nur Datum, Zeilenzahl, SHA-256 | offen (Nachtrag nach dem 23.12.) |

Klappt der Upload bis 21.12. nicht: P1 ab KW 2 2027 als Richtwert (Puffer bis 31.01.2027), Wochenziel KW 52 mit `art: planaenderung` anpassen.

## 3. Geparkt (bewusst nicht vor dem 04.01.2027)

| Punkt | Grund | Wieder aufnehmen |
|---|---|---|
| Neue Terminplanung | Feiertage 24.12.2026 bis 03.01.2027 (Entscheidung Product Owner 14.12.2026) | Wochenstart 04.01.2027 |
| R119 Betriebsweg der Agenten | vor G-K2, nicht vor P1 | nach P1 |
| R120, R121 (CI-Prüfung Hinweiskarte, Pester-Test) | erst nach bestätigtem Upload v1.43 | Vorrat Feiertage oder KW 2; Status in der Warteschlange am 04.01. nachziehen |
| Quellenangabe IHK Hannover in Box „Projektarbeit in Zahlen“: Seite nennt seit dem Abruf 17.12. „Stand 11.12.2026“ (Buch: 16.09.2026), Inhalt unverändert; Quelle: Abruf am 17.12. (Chat des Product Owners), Upload-Checkliste v1.43 „Offen“ | P1 bleibt wie gebaut (Entscheidung Product Owner 17.12.2026) | mit P2: Stand und Abrufdatum nachziehen |
| Arbeit an S2, Veröffentlichung P2 | P1 zuerst; P2 ist Ziel des nächsten Acht-Wochen-Plans | Planung nach P1 |

## 4. Erster Schritt am Montag, 04.01.2027

1. Wochenstart 2027-KW01 auf Aufruf des Product Owners nach ADG `SITZUNGSROUTINE.md`: `git fetch`, offene PRs, Rückblick KW 52 und KW 53 in `wochenziele/` füllen.
2. Wochenziel 2027-KW01 festlegen (Datei fehlt bisher; Vorschlag im Tagesabschluss vor den Feiertagen oder spätestens am 04.01.).
3. Vorrat aus `docs/vorrat-feiertage.yaml` sichten: was erledigt ist, was in KW 1 weiterläuft.
4. Acht-Wochen-Ziel bis 24.01.2027 prüfen (Entscheidung Product Owner 16.12.2026, ops/queue `queue/INDEX.yaml`, `nachtraege`): P1 live; S1 abgenommen ist laut `docs/ZIELE.yaml` (N2-K2) seit 06.12.2026 erfüllt.
5. Löschung des R91-Exports bis 10.01.2027, vorher prüfen, dass das reguläre Datenbank-Backup läuft (Entscheidung Product Owner 17.12.2026).
