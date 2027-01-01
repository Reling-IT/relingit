---
titel: 'Tagesabschluss 01.01.2027'
datum: 2027-01-01
protokoll: Tagesabschluss
---

# Tagesabschluss 01.01.2027 (Claude Code)

- **Wochenziel 2026-KW53 (bestätigt):** v1.43 ist live, geprüft und getaggt. Offen ist die Standortbestimmung am So 03.01.2027. Wochenziel 2027-KW01 liegt als Vorschlag auf `main`.
- **Heute zusammengeführt** (Head → Merge), nach Einzelfreigabe in dieser Sitzung: [Leseansicht (#160)](https://github.com/Reling-IT/relingit/pull/160) 3199ec8 → 4beda6d, [Auftrag holen (#161)](https://github.com/Reling-IT/relingit/pull/161) f617e87 → 4add546, [Prüfskript für die Upload-Dateien (#169)](https://github.com/Reling-IT/relingit/pull/169) 81dbbb8 → 60603ab. Außerhalb dieser Sitzung: [Tägliche Live-Prüfung (#109)](https://github.com/Reling-IT/relingit/pull/109) 37b20f4, [Datenschutz (#162)](https://github.com/Reling-IT/relingit/pull/162) 5caeef4, [Wochenplanung (#163)](https://github.com/Reling-IT/relingit/pull/163) 8956ed7, [Warteschlange (#164)](https://github.com/Reling-IT/relingit/pull/164) 7fb9206, [Ringbuch für das Handy (#165)](https://github.com/Reling-IT/relingit/pull/165) 844dc89, [Statusbericht (#166)](https://github.com/Reling-IT/relingit/pull/166) 7b4ff30.
- **Offen, Grenze von drei erreicht:** [Anhang-Prüfung (#167)](https://github.com/Reling-IT/relingit/pull/167) b0a14bc, bereit, wartet auf die Freigabe; [Paketbau-Sperre (#170)](https://github.com/Reling-IT/relingit/pull/170) f67dc92, nach #167 angleichen und nachprüfen; [Systemlandschaft (#168)](https://github.com/Reling-IT/relingit/pull/168) 8292a21, Entscheidung am 03.01. Alle drei: CI grün, konfliktfrei gegen `main`, zweitgeprüft ohne offenes Muss.
- **v1.45:** Der dritte Probelauf ist technisch bestanden (70 hochzuladende Dateien, 81 mit Systemlandschaft). Noch nicht veröffentlichungsreif: Es fehlen Entscheidungen zum Buchtext, endgültiges PDF, Paket, Sichtung und G8. Entscheidungsblatt, Sichtungsliste und Upload-Checkliste liegen gegengelesen bereit.
- **Podcast (N3-K2):** Rohentwürfe der Transkripte für alle drei Folgen lokal erstellt, rund 46,5 Minuten Ton. Nicht gegengehört, Sprecher nicht getrennt.
- **Prüfung Reling IT (Teil C):** `ci-check.ps1` auf `main` 60603ab Exit 0, CI grün. Kein Muss-Befund. Die inhaltliche Prüfung der neuen Buchfassung liegt beim Entscheidungsblatt.
- **Termine (TS-08):** v1.45 spätestens 14.02.2027: erreichbar. Offen sind drei Änderungsvorschläge, Textentscheidungen, PDF, Paket, Sichtung, G8 und Upload in gut sechs Wochen; belegt sind heute sieben zusammengeführte Änderungen auf `main`. Den Upload-Tag legt der Product Owner am 03.01. fest.
- **Git:** `main` gleich `origin/main` 60603ab. Lokale Löschkandidaten, in `main` enthalten und ohne Zweig auf GitHub: `auftrag-holen-regeln`, `leseansicht-links`, `lesefassung-abschnittsanzeige`, `pruefe-upload-https`, `schmale-bildschirme`, `werkstatt-seite`, `zielbild-verweis`, je mit Worktree. Dazu `ops/reports-live-v1.43` und `ops/queue-tagesabschluss-2026-12-26`. Nichts gelöscht, Freigabe je Zweig offen. Auf GitHub keine gemergten Zweige.
- **Zielbezug der Sitzung:** M-2 (P2, v1.45), N1-K2 (Verlässliche Freigabe), N3-K2 (Transkripte).
- **Technische Schulden:** neu: `live-pruefen.ps1` prüft nur drei von sechs Dateien des Ringbuchs. Bekannt: `admin.html` läuft bei 320 px seitlich über.
- **Nächstes Arbeitspaket (So 03.01.2027, etwa 2 Stunden), Vorschlag:** 1. Buchtext, Datum, Systemlandschaft und Upload-Tag einzeln entscheiden. 2. #167 freigeben, danach #170 angleichen und freigeben. 3. Entscheidungen einbauen, PDF neu erzeugen, Zweitprüfung. Abnahme: alle Textfragen beantwortet, #167 und #170 auf `main`, neuer Buchstand zweitgeprüft. Es geht dem Paket für Mo 04.01. in `queue/INDEX.yaml` voraus; der Nachtrag in der Warteschlange folgt, sobald ein Platz frei ist.
- **Nachtrag Stunden:** 2 Stunden am 01.01.2027 (Angabe des Product Owners im Chat). Der Eintrag in `docs/PILOT.md` folgt, sobald ein Platz für einen Änderungsvorschlag frei ist.
- **Vorschläge und Ideen (Claude):** Live-Prüfung nach v1.45 auf alle neuen Dateien erweitern. Das Upload-Prüfskript soll bei einem Probepaket warnen. Transkripte als eigene Seite je Folge, verlinkt unter dem Player.

```yaml
tagesabschluss_bericht:
  projekt: Reling IT (Reling-IT/relingit)
  datum: 2027-01-01
  stand: 2027-01-01T12:58+01:00
  auftrag: 'Chat des Product Owners, 01.01.2027: Tagesstart, Auftrag holen, Podcastfolgen lokal abschreiben, Tagesabschluss'
  soll_ist:
    - block: Werkzeuge fuer den Upload v1.45 (Upload-Pruefung, Paketbau-Sperre)
      stand: teilweise
      beleg: 'PR 169 auf main (60603ab); PR 170 f67dc92, CI gruen, zweitgeprueft'
      rest: 'PR 170 nach PR 167 angleichen, nachpruefen, freigeben'
    - block: Dritter Probelauf v1.45
      stand: erfuellt
      beleg: 'Bericht 2027-01-01-12 im Uebergabeordner (ausserhalb von Git)'
    - block: Entscheidungsblatt, Sichtungsliste und Upload-Checkliste
      stand: erfuellt
      beleg: 'Uebergabeordner, Vorgaenge 2027-01-01-12 und 2027-01-01-29, gegengelesen ohne Muss'
    - block: Transkripte der drei Podcastfolgen
      stand: teilweise
      beleg: 'Rohentwuerfe im Uebergabeordner, Vorgang 2026-12-22-13'
      rest: 'Gegenhoeren durch den Product Owner, Sprecher trennen, Anzeige festlegen; Plan KW 4 und KW 5'
    - block: Paketbau v1.45
      stand: offen
      beleg: 'main 60603ab, kein Paket gebaut'
      rest: 'wartet auf PR 167, PR 170 und die Entscheidungen am 03.01.2027'
  ungeplant:
    - 'Statuswechsel zu zwei Planungsauftraegen nachgemeldet'
  zielcheck_eingehalten: ja
  offene_fragen:
    - 'PR 167 zusammenfuehren? (Empfehlung ja, am Head b0a14bc)'
    - 'Textfragen, Datum, Systemlandschaft und Upload-Tag fuer v1.45 (am 03.01.2027)'
    - 'Lokale gemergte Zweige und Worktrees loeschen? (Annahme: bleiben liegen)'
  zielbezug: 'M-2 P2 Unterwegs (v1.45), N1-K2 Verlaessliche Freigabe, N3-K2 Transkripte'
  technische_schulden: 'live-pruefen.ps1 prueft drei von sechs Ringbuch-Dateien; admin.html bei 320 px'
  stunden_product_owner: 2
  arbeitspaket: 'dieser Bericht, Abschnitt Naechstes Arbeitspaket; Nachtrag in queue/INDEX.yaml folgt'
  protokoll: reports/TAGESBERICHT-2027-01-01.md auf ops/reports
```

```yaml
Reifegrad: Entwurf (v1.45), v1.43 live
Projektstatus: gelb; v1.45 technisch erprobt, Entscheidungen am 03.01.2027 offen
Offene_Fragen:
  - PR 167 zusammenführen (Empfehlung ja)
  - Entscheidungen zu v1.45 am 03.01.2027
  - Lokale gemergte Zweige löschen (Annahme - bleiben liegen)
Roadmap:
  Sprints_bis_BSF: nicht berechenbar (kein Sprintplan für BSF im Repository)
  Sprints_bis_MVP: nicht berechenbar (kein Sprintplan für MVP im Repository)
  naechste: [03.01. Entscheidungen zu v1.45, 04.01. Wochenstart KW 1, danach Paket und Sichtung v1.45]
```

## Nachtrag, zweiter Tagesabschluss (13:26 Uhr)

Geht dem ersten Teil bei Abweichungen vor.

- **Zusammengeführt nach Freigabe des Product Owners im Chat:** [Anhang-Prüfung (#167)](https://github.com/Reling-IT/relingit/pull/167) b0a14bc → edf6345, [Paketbau-Sperre (#170)](https://github.com/Reling-IT/relingit/pull/170) a19b3d4 → de96df8. Die Freigabe für #170 wurde vor dem letzten Push erteilt und galt dem angekündigten angeglichenen Stand; neu darin ist nur das Einholen von `main`. Zweitprüfung am Head ohne Muss und Soll, 359 Tests bestanden, CI grün.
- **Offen:** [Systemlandschaft (#168)](https://github.com/Reling-IT/relingit/pull/168) 8292a21, Entscheidung am 03.01.; [Warteschlange: Prüfung des Anhangs (#171)](https://github.com/Reling-IT/relingit/pull/171) 64aac6d auf `ops/queue`, nicht aus dieser Sitzung, Zweitprüfung fehlt noch. Ein Platz ist frei.
- **Technische Werkzeuge für v1.45** sind damit vollständig auf `main`. Vor dem Paketbau muss die Faktenliste `docs/anhang-fakten.json` auf 1.45 stehen.
- **Nächstes Arbeitspaket (So 03.01.2027), ersetzt das im ersten Teil:** 1. Textfragen, Zeile 1.44, Datum, Systemlandschaft und Upload-Tag entscheiden. 2. Entscheidungen einbauen, PDF neu erzeugen, Zweitprüfung. 3. Vorschauen für die Sichtung erproben. Abnahme: alle Textfragen beantwortet, neuer Buchstand zweitgeprüft.

```yaml
tagesabschluss_bericht:
  projekt: Reling IT (Reling-IT/relingit)
  datum: 2027-01-01
  stand: 2027-01-01T13:26+01:00
  auftrag: 'Chat des Product Owners, 01.01.2027: 167 und 170 zusammenfuehren, danach Tagesabschluss'
  soll_ist:
    - block: Werkzeuge fuer den Upload v1.45
      stand: erfuellt
      beleg: 'PR 167 (edf6345), PR 169 (60603ab), PR 170 (de96df8) auf main'
    - block: Dritter Probelauf, Entscheidungsblatt und Listen v1.45
      stand: erfuellt
      beleg: 'Uebergabeordner, Vorgaenge 2027-01-01-12 und 2027-01-01-29'
    - block: Transkripte der drei Podcastfolgen
      stand: teilweise
      beleg: 'Rohentwuerfe im Uebergabeordner, Vorgang 2026-12-22-13'
      rest: 'Gegenhoeren, Sprecher trennen, Anzeige festlegen'
    - block: Paketbau v1.45
      stand: offen
      beleg: 'main de96df8, kein Paket gebaut'
      rest: 'wartet auf die Entscheidungen am 03.01.2027 und die Rechtstexte'
  ungeplant: []
  zielcheck_eingehalten: ja
  offene_fragen:
    - 'Textfragen, Datum, Systemlandschaft und Upload-Tag fuer v1.45 (am 03.01.2027)'
    - 'PR 171 auf ops/queue zusammenfuehren? (nach Zweitpruefung)'
    - 'Lokale gemergte Zweige und Worktrees loeschen? (Annahme: bleiben liegen)'
  zielbezug: 'M-2 P2 Unterwegs (v1.45), N1-K2 Verlaessliche Freigabe, N3-K2 Transkripte'
  technische_schulden: 'live-pruefen.ps1 prueft drei von sechs Ringbuch-Dateien; admin.html bei 320 px; Hinweis zu Probepaketen fehlt in README und Einbau-Checkliste'
  stunden_product_owner: 2
  arbeitspaket: 'dieser Nachtrag'
  protokoll: reports/TAGESBERICHT-2027-01-01.md auf ops/reports
```
