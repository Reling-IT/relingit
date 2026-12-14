# Hinweise für KI-Sitzungen (Claude Code)

Diese Datei ist knapp und verweist auf die vorhandenen Regeln. Sie ersetzt keine davon.

## Maßgebliche Regeln

- [README.md](README.md): Projektstruktur, Veröffentlichung, CI und lokale Arbeitskopie.
- [docs/FREIGABE.md](docs/FREIGABE.md): Freigabetore G1 bis G8. Ohne bestandene Tore kein Merge, kein Tag, kein Upload.
- [docs/SICHERHEIT.md](docs/SICHERHEIT.md): Supabase, Schlüssel und Restrisiken. Das Repository ist öffentlich: keine Zugangsdaten, keine Secret- oder Service-Role-Keys.
- Aufträge und gemeinsame Regeln: `queue/INDEX.yaml` auf dem Branch `ops/queue`. Berichte und Status: `reports/` auf dem Branch `ops/reports`.
- `main` wird nur über einen Pull Request mit grüner CI geändert. Eine KI-Sitzung führt einen Pull Request nur zusammen, wenn der Product Owner ihn im Chat dieser Sitzung für einen genannten Head freigegeben hat, die CI an diesem Head grün ist und der Head sich seit der Freigabe nicht geändert hat; sonst führt der Product Owner selbst zusammen (Entscheidung Product Owner 11.12.2026). Das gilt auch für `ops/queue` und `ops/reports`.

## Berichte und Meldungen

- Jede Meldung zu einem Thread, einer Sitzung, einem PR oder einem Issue nennt einen anklickbaren Link mit Titel, besonders wenn eine Freigabe oder Entscheidung des Product Owners nötig ist. Beispiel: `[PR #68 Zielrahmen G-K1a](https://github.com/Reling-IT/relingit/pull/68)`.
- Ist keine URL bekannt: Titel und ID nennen und dazuschreiben, dass der Link fehlt.
- Das gilt auch für Tagesstart, Tagesabschluss und die Protokolle auf `ops/reports`. Herkunft: Regel des Product Owners für alle Projekte vom 07.12.2026.
- In öffentlichen Protokollen geht TP-09 vor: Links auf private Ziele (private Repositories, Sitzungen, E-Mail) nicht setzen, dort nur Titel und ID.

## Tagesstart und Tagesabschluss

Die Sitzungsroutine folgt ADG `SITZUNGSROUTINE.md` (bmarnau-standards/ai-development-governance, Entwurf). Der Tagesstart ist in [docs/TAGESSTART.md](docs/TAGESSTART.md) beschrieben, der Tagesabschluss im claude.ai-Skill `tagesabschluss-reling-it`. Die Protokolle liegen als signierte Commits auf `ops/reports`. Weil dieses Repository öffentlich ist, gilt TP-09: im Protokoll nur Rollen, keine Kosten, Vertrags- oder Entscheidungsinterna und keine Hinweise auf Sicherheitslücken.

```yaml
sitzungsroutine:
  standard: bmarnau-standards/ai-development-governance, SITZUNGSROUTINE.md
  repos: [Reling-IT/relingit]
  arbeitsklon: C:\dev\relingit
  aufgaben: ops/queue, queue/INDEX.yaml (vorher git fetch)
  plan: ops/reports, reports/STATUS.yaml
  wiederanlauf:
    - README.md
    - scripts/publish-release.ps1
    - scripts/ci-check.ps1
    - ops/reports, reports/STATUS.yaml
    - ops/reports, letzter reports/TAGESBERICHT-JJJJ-MM-TT.md
  ziel: docs/ZIELE.yaml   # Zielrahmen; Status steht in der Datei
  steckbrief: docs/PILOT.md
  geschuetzt: [main, ops/queue, ops/reports]
  protokoll:
    repo: Reling-IT/relingit
    branch: ops/reports
    ort: reports/
    weg: direkt          # signierter Commit auf ops/reports
    sichtbarkeit: oeffentlich
    datei_start: TAGESSTART-JJJJ-MM-TT.md       # Ausnahme nach TP-01
    datei_abschluss: TAGESBERICHT-JJJJ-MM-TT.md # vorhandene Ablage, künftig mit TA-01 bis TA-07
  zusatz:
    - docs/TAGESSTART.md (Runbook Tagesstart)
    - claude.ai-Skill tagesabschluss-reling-it (Tagesabschluss, Teile A bis D)
    - claude/tagesabschluss.md (Langfassung im Claude-Projekt, nicht im Repository)
    - Auftrag R29 in ops/queue (Tagesabschluss-Prüfung); lokale Löschungen nur über Auftrag R13 (OneDrive-Ordner) bzw. R118 (Git-Branches)
    - repo-aktualisieren.ps1 (Arbeitskopie per Fast-Forward aktualisieren, siehe README.md)
```

Entscheidungsrunde (Product Owner, 10.12.2026; Vorschlag ADG TS-09): Offene Fragen sammle ich während des Tagesstarts und arbeite mit der Empfehlung als Annahme weiter. Am Ende zeige ich zuerst eine Übersicht „Offene Fragen“ (Nr., Frage im Klartext, Empfehlung, Annahme), danach jede Frage einzeln als Entscheidung mit Optionen, Empfehlung zuerst; jede Merge-Freigabe ist eine eigene Entscheidung. Letzte Zeile: „Bereit für neue Aufgaben“ (Blockiertes in derselben Zeile).

Leerlaufmeldung (Product Owner, 10.12.2026; Vorschlag ADG #90, Grundsätze): Nach jeder abgeschlossenen Aufgabe und immer, wenn ich auf Aufträge warte, melde ich das aktiv. Letzte Zeile wörtlich: „Bereit für neue Aufgaben“, Blockiertes in derselben Zeile („blockiert: \<Titel> (wartet auf \<Freigabe/Antwort>)“). Kann ich ohne eine Entscheidung nichts anderes tun: „Wartet auf Entscheidung: \<Titel>“. Arbeite ich weiter, entfällt die Zeile.

Verständliche Fragen (Product Owner, 10.12.2026; Vorschlag ADG #90): Jede Frage an den Nutzer und jede Meldung, die eine Benachrichtigung auslöst, hat die Form „\<Projekt> (\<Rechner>): \<Frage im Klartext mit Verb>? Empfehlung: \<Antwort>“ (Rechner = $env:COMPUTERNAME). Höchstens zwei Zeilen, Einzelheiten (Head-SHA, CI, Fundstellen) erst danach. Keine Kürzel und keine bloßen Nummern: „Änderungsvorschlag“ statt „PR“, „zusammenführen“ statt „mergen“, Nummer nur hinter dem Klartext-Titel, Repository im Klartext. Beispiel statt „Merge #20“: „Reling IT (HUGOSURF2023): Änderungsvorschlag 20 ‚Sichtungsliste erste Veröffentlichung‘ im internen Repository zusammenführen? Empfehlung: ja“. Bei Auswahlfragen steht in der kurzen Überschrift der Projektname, nicht der Gegenstand.

Tagesabschluss-Ergänzung (Product Owner, 07.12.2026; ADG #85, Übernahme offen): Nach git fetch --prune den Standardzweig des eigenen Arbeitsklons mit git pull --ff-only nachziehen, wenn der Arbeitsbaum sauber ist, sonst nur melden (nie mergen oder rebasen). Gemergte Branches nur lokal löschen (über Auftrag R118). Im Bericht je eine Zeile „Zielbezug der Sitzung“ (welches Ziel, oder „keiner“ mit Grund; „keiner“ ohne Wartung/Sicherheit als Grund steht an erster Stelle und wird als Frage gestellt) und „Technische Schulden“ (neu entstanden mit Ort, oder „keine bekannt“). Bericht höchstens 15 Zeilen vor dem YAML-Block.

Wochenziel (Product Owner, 13.12.2026; Vorgriff auf ADG #91, Übernahme offen): Es gibt immer ein Wochenziel. Je ISO-Kalenderwoche liegt genau eine Datei `wochenziele/JJJJ-KWnn.yaml` (Format `adg-wochenziel/v1`, Beispiel `wochenziele/2026-KW51.yaml`) auf `main` oder im Kopfzweig eines offenen Pull Requests. Der Zielbezug nennt einen Meilenstein oder ein Kriterium aus `docs/ZIELE.yaml`. Fehlt die Datei der Folgewoche, schlägt der Tagesabschluss am letzten Arbeitstag der Woche sie mit Status `vorgeschlagen` vor, spätestens der Tagesstart am Montag. Der Tagesstart nennt als ersten Punkt „Wochenziel JJJJ-KWnn: <Ziel> (<Status>)“ oder „Wochenziel JJJJ-KWnn fehlt“ und stellt dann genau eine Frage „Wochenziel JJJJ-KWnn festlegen“ mit Empfehlung. Den Status `bestaetigt` oder `bewusst_keines` (mit Grund) setzt nur die Antwort des Product Owners. Den Rückblick (`rueckblick`) füllt der Wochenstart der Folgewoche.
