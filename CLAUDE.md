# Hinweise für KI-Sitzungen (Claude Code)

Diese Datei ist knapp und verweist auf die vorhandenen Regeln. Sie ersetzt keine davon.

## Maßgebliche Regeln

- [README.md](README.md): Projektstruktur, Veröffentlichung, CI und lokale Arbeitskopie.
- [docs/FREIGABE.md](docs/FREIGABE.md): Freigabetore G1 bis G8. Ohne bestandene Tore kein Merge, kein Tag, kein Upload.
- [docs/SICHERHEIT.md](docs/SICHERHEIT.md): Supabase, Schlüssel und Restrisiken. Das Repository ist öffentlich: keine Zugangsdaten, keine Secret- oder Service-Role-Keys.
- Aufträge und gemeinsame Regeln: `queue/INDEX.yaml` auf dem Branch `ops/queue`. Berichte und Status: `reports/` auf dem Branch `ops/reports`.
- `main` wird nur über einen Pull Request mit grüner CI geändert. Eine KI-Sitzung führt einen Pull Request nur zusammen, wenn der Product Owner ihn im Chat dieser Sitzung für einen genannten Head freigegeben hat, die CI an diesem Head grün ist und der Head sich seit der Freigabe nicht geändert hat; sonst führt der Product Owner selbst zusammen (Entscheidung Product Owner 11.12.2026). Das gilt auch für `ops/queue` und `ops/reports`.
- Ausnahme für Berichte (Entscheidung Product Owner 26.12.2026): Für Pull Requests auf `ops/reports`, die nur Dateien unter `reports/` ändern, wird keine grüne CI verlangt, solange dort keine CI läuft. `scripts/pruefe-private-verweise.ps1` mit Exit 0 bleibt vor jedem Commit Pflicht, mit vorgemerkten Änderungen (siehe README.md). Die Freigabe des Product Owners für den genannten Pull Request und Head und der unveränderte Head bleiben Pflicht. Das gilt auch bei einer Merge-Freigabe im Projektchat. Für `main` und `ops/queue` ändert sich nichts.
- Merge-Freigabe im Projektchat (Entscheidung Product Owner 22.12.2026, ergänzt die Entscheidung vom 11.12.2026): Eine Freigabe des Product Owners im Projektchat für einen genannten Pull Request und Head zählt wie eine Freigabe im Chat dieser Sitzung, wenn die Plattform sie wörtlich, unverändert und mit Autor in den Thread überträgt. Die Wiedergabe oder Zusammenfassung durch eine andere KI-Sitzung zählt nicht. Grüne CI am freigegebenen Head und unveränderter Head bleiben Pflicht.
- Zweige für Pull Requests auf `ops/queue` oder `ops/reports` heißen `ops/<kurzname>` (zum Beispiel `ops/reports-checkliste-v1.43`), nie ohne das Präfix `ops/`. Grund: Die Geheimnissuche in der CI (`git log --all`) nimmt nur `refs/remotes/origin/ops/*` aus; ein Berichtszweig außerhalb von `ops/` macht die CI aller offenen Pull Requests rot (Fehlalarm). Der Workflow bleibt unverändert (Entscheidung Product Owner 17.12.2026).

## Berichte und Meldungen

- Jede Meldung zu einem Thread, einer Sitzung, einem PR oder einem Issue nennt einen anklickbaren Link mit Titel, besonders wenn eine Freigabe oder Entscheidung des Product Owners nötig ist. Zuerst der Klartext-Titel, dahinter die Nummer. Beispiel: `[Zielrahmen G-K1a (Änderungsvorschlag 68)](https://github.com/Reling-IT/relingit/pull/68)`.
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
  rueckmeldung: C:\Users\bmarn\Dropbox\tools\claude\surface\ideen\HUGOSURF2023_relingit.yaml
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

Verständliche Fragen (Product Owner, 10.12.2026; Vorschlag ADG #90): Jede Frage an den Nutzer und jede Meldung, die eine Benachrichtigung auslöst, hat die Form „\<Projekt> (\<Rechner>): \<Frage im Klartext mit Verb>? Empfehlung: \<Antwort>“ (Rechner = $env:COMPUTERNAME; Cloud-Sitzungen verwenden „Cloud“, in Dateinamen `CLOUD`). Höchstens zwei Zeilen, Einzelheiten (Head-SHA, CI, Fundstellen) erst danach. Keine Kürzel und keine bloßen Nummern: „Änderungsvorschlag“ statt „PR“, „zusammenführen“ statt „mergen“, Nummer nur hinter dem Klartext-Titel, Repository im Klartext. Beispiel statt „Merge #20“: „Reling IT (HUGOSURF2023): ‚Sichtungsliste erste Veröffentlichung‘ (Änderungsvorschlag 20) im internen Repository zusammenführen? Empfehlung: ja“. Bei Auswahlfragen steht in der kurzen Überschrift der Projektname, nicht der Gegenstand.

Tagesabschluss-Ergänzung (Product Owner, 07.12.2026; ADG #85, Übernahme offen): Nach git fetch --prune den Standardzweig des eigenen Arbeitsklons mit git pull --ff-only nachziehen, wenn der Arbeitsbaum sauber ist, sonst nur melden (nie mergen oder rebasen). Gemergte Branches, auch lokal, nur nach dem Ja des Product Owners löschen (über Auftrag R118); ohne Ja nur die Liste melden. Im Bericht je eine Zeile „Zielbezug der Sitzung“ (welches Ziel, oder „keiner“ mit Grund; „keiner“ ohne Wartung/Sicherheit als Grund steht an erster Stelle und wird als Frage gestellt) und „Technische Schulden“ (neu entstanden mit Ort, oder „keine bekannt“). Zusammenfassung im Chat höchstens 15 Zeilen; Tabellen stehen im Tagesprotokoll.

Planseiten (Meta-Auftrag „planpflege“ vom 27.12.2026): An Tagen mit Arbeit zieht der Tagesabschluss die Seite „Reling IT Abstimmung“ Reiter für Reiter nach (Teil B des Skills) und dazu die Whiteboards, deren Aussagen sich geändert haben („Acht Wochen zum Ziel“, Projekt-Whiteboard, „Reling IT 2027“). Neue Artefakte wie der Wochenplan bekommen dort einen Verweis. Führend ist Git, die Seiten zeigen nur an; ein bis zwei Tage Verzug sind in Ordnung.

Wochenziel (Product Owner, 13.12.2026; Vorgriff auf ADG #91, Übernahme offen): Es gibt immer ein Wochenziel. Je ISO-Kalenderwoche liegt genau eine Datei `wochenziele/JJJJ-KWnn.yaml` (Format `adg-wochenziel/v1`, Beispiel `wochenziele/2026-KW51.yaml`) auf `main` oder im Kopfzweig eines offenen Pull Requests. Der Zielbezug nennt einen Meilenstein oder ein Kriterium aus `docs/ZIELE.yaml`. Fehlt die Datei der Folgewoche, schlägt der Tagesabschluss am letzten Arbeitstag der Woche sie mit Status `vorgeschlagen` vor, spätestens der Tagesstart am Montag. Der Tagesstart nennt als ersten Punkt „Wochenziel JJJJ-KWnn: <Ziel> (<Status>)“ oder „Wochenziel JJJJ-KWnn fehlt“ und stellt dann genau eine Frage „Wochenziel JJJJ-KWnn festlegen“ mit Empfehlung. Den Status `bestaetigt` oder `bewusst_keines` (mit Grund) setzt nur die Antwort des Product Owners. Den Rückblick (`rueckblick`) füllt der Wochenstart der Folgewoche.

Tagesabschluss-Bericht TA-12 (Product Owner, 13.12.2026, Entscheidung F-030 der Planungssitzung Meta; Vorschlag ADG #85, Abschnitt 5, Übernahme in `SITZUNGSROUTINE.md` offen): Jeder Tagesabschluss legt am Ende des Protokolls `reports/TAGESBERICHT-JJJJ-MM-TT.md` auf `ops/reports` (Profil `protokoll`) zusätzlich einen YAML-Block `tagesabschluss_bericht` ab, damit die Planungssitzung und die projektübergreifende Übersicht ihn aus Git lesen. Pflichtfelder: `projekt`, `datum`, `stand` (ISO-8601 mit Zone), `auftrag` (Quelle des Auftrags: Arbeitspaket mit Pfad und Commit, sonst Datum und Ort des Auftrags im Chat, sonst `ohne Auftrag`), `soll_ist` (je Block oder Auftragspunkt: `block`, `stand` = erfuellt, teilweise, offen, verschoben oder entfallen, `beleg`, bei teilweise und offen `rest`), `ungeplant`, `zielcheck_eingehalten` (ja oder nein mit Grund), `offene_fragen`; außerdem `zielbezug` und `technische_schulden` (wie die gleichnamigen Zeilen im Bericht); weitere Felder nach ADG #85 dürfen folgen. Dieser Block steht zusätzlich zum YAML-Abschluss des Skills; die Grenze von 15 Zeilen gilt nur für die Zusammenfassung im Chat, nicht für das Protokoll. Ein Block ohne Beleg gilt nicht als erfüllt. Der Block enthält nur, was TP-09 und AGT-44 (Entscheidung Product Owner 03.12.2026) erlauben: Rollen, keine Kosten, zu privaten Repositories nur Kurzverweise ohne Nummer oder Commit; vor dem Commit, mit vorgemerkten Änderungen, `scripts/pruefe-private-verweise.ps1` mit Exit 0. Er muss als YAML lesbar sein. Bei mehreren Tagesabschlüssen am Tag je einer mit Uhrzeit (TP-02); es gilt der letzte. Bis der claude.ai-Skill `tagesabschluss-reling-it` den Block selbst nennt, gilt diese Regel zusätzlich zum Skill.

## Austausch mit Meta über Dropbox (Stand 02.01.2027)

Basis: `C:\Users\bmarn\Dropbox\tools\claude\surface\` („surface“ ist ein historischer Name und gilt für beide PCs).
Nur diese Ordner (Wege A bis E); `RECHNER` = `$env:COMPUTERNAME` (Cloud-Sitzungen: `CLOUD`), `projekt` = Ordnername des Hauptklons (Wege B, C und E), `key` = Kurzname des Projekts (Wege A und D).
Weg D für dieses Projekt: `uebergabe\reling\` (angelegt am 22.12.2026). Führend bleiben die Warteschlange `queue/INDEX.yaml` auf `ops/queue` und das Arbeitspaket dort.
Projektwerte: `key: reling`, `projekt: relingit`, Rechner `HUGOSURF2023` (auf einem anderen Rechner dessen Namen einsetzen).

Herkunft: Meta-Aufträge „dropbox“ vom 20.12.2026, „auftrag-holen“ und „uebergabe“ vom 21.12.2026, „auftrag-holen-regeln“ vom 31.12.2026, „antwortregel“ vom 02.01.2027; ersetzt den Abschnitt „Rückmeldung an Meta“ vom 13.12.2026 (Entscheidung F-031).

| Weg | Ort | Richtung | Regel |
|---|---|---|---|
| A Meta-Auftrag | `meta-auftraege\meta-auftrag-reling-JJJJ-MM-TT-<zusatz>.md` | Meta → Projekt | Tagesstart zählt und nennt offene Dateien („Meta-Aufträge: n offen“), bearbeitet wird nach dem Tagesstart-Bericht. Nach `erledigt\` verschieben nur bei Endstatus (erledigt, abgelehnt, entfallen, gemergt); bei teilweise, wartet, blockiert oder rueckfrage bleibt die Datei liegen. |
| B Rückmeldung | `rueckmeldungen\HUGOSURF2023_relingit.yaml` | Projekt → Meta | Je bearbeitetem Auftrag ein Eintrag nach `LIESMICH-muster.yaml.txt` im selben Ordner (`datum`, `key`, `thema`, `status`, `kurztext`, `belege` mit PR und SHA, `auftrag`), nur anhängen. `status`: erledigt, teilweise, wartet, blockiert, abgelehnt, rueckfrage, entfallen, gemergt. Jeder spätere Statuswechsel (z. B. Merge eines Entwurfs-PR) ist ein neuer Eintrag. Nachträge zu einem früheren Eintrag tragen das optionale Feld `nachtrag_zu` („datum/thema“ dieses Eintrags). Schreiber im Dateinamen ist der Rechnername, `CLAUDE-CHAT` oder `CLOUD`, je Schreiber eine eigene Datei. |
| C Ideen | `ideen\HUGOSURF2023_relingit.yaml` | Projekt → Meta | ADG SITZUNGSROUTINE, Grundsätze „Rückmeldung an die projektübergreifende Übersicht“: allgemeine Verbesserungen und Widersprüche, Felder datum, art (idee, widerspruch), bereich, titel, beschreibung, nutzen, bezug; nur anhängen; Zeile `Gemeldet an Meta: <titel>`. Nicht während Tagesstart und Wochenstart schreiben, nur im Bericht nennen. |
| D Übergabe Chat ↔ Code | `uebergabe\<key>\von-chat\`, `an-chat\`, `LIESMICH.txt` | beide | In allen Projekten (Owner 21.12.). Fehlt der Ordner, legt Claude Code ihn mit `LIESMICH.txt` nach dem Muster von `uebergabe\yoga\` an. Eine Git-Warteschlange des Projekts bleibt führend; eine Datei im Ordner ist nie eine Freigabe. Regeln unten. |
| E Sitzungszustand | `projektzustand\HUGOSURF2023_relingit.json` | Projekt → Meta | Schreibt nur der Bereit-Hook (Startskript richtet ihn ein), nie von Hand. Nur Anzeige, nicht führend. |

Übergabe Chat ↔ Code (Weg D, Lernpunkte Yoga-Pilot LU-01 bis LU-04):

- Dateinamen nur `<JJJJ-MM-TT>-<lfd>-<typ>[-N].md`, typ = auftrag, `anlage-<name>`, quittung, fragen, bericht, ergebnis. Gleiche Nummer = gleicher Vorgang.
- Kopf jeder Auftragsdatei: `vorgang`, `fassung`, `art` (neu, ersetzt, ergaenzt), `gueltig_ab`, `status`. Fehlt `art`, in der Quittung fragen und „ergaenzt“ annehmen.
- Wartend ist ein Vorgang ohne Quittung mit `gueltig_ab` heute oder früher. Der Tagesstart zählt offene Vorgänge nur und holt sie nicht ab.
- Quittung schreiben, bevor die Arbeit beginnt. Jede Freigabe des Product Owners im Code-Chat (Merge, Löschen, Entscheidung) sofort als `<vorgang>-ergebnis-N.md` festhalten: Uhrzeit, PR, Kopf-SHA, Merge-SHA. Vorgänge ohne Auftrag aus dem Chat bekommen lfd 90 ff.
- Ein Vorgang, der sich erledigt hat, ohne dass er bearbeitet wurde, bekommt eine Quittung mit `status: entfallen` und Grund.

„Auftrag holen“ (Wege A und D, Ergänzung 21.12.2026, Regel AUS-11 im Standardvorschlag zum Austausch, Übernahme offen):

- „Auftrag holen“ ohne Kennung arbeitet in der laufenden Sitzung alle wartenden Vorgänge nacheinander ab, ohne erneute Eingabe: zuerst die Meta-Aufträge dieses Projekts aus `meta-auftraege\` (älteste zuerst), dann die wartenden Vorgänge aus `uebergabe\<key>\von-chat\`. Vorher nennt die Sitzung die Liste („Auftrag holen: n wartend: …“).
- Wartend bei Weg A ist jede Datei dieses Projekts im Ordner. Steht ihr letzter Eintrag nach Weg B auf wartet, blockiert oder rueckfrage, nur weiterarbeiten, wenn der Grund entfallen ist.
- Je Vorgang: Quittung (Weg D) bzw. Nennung (Weg A), Arbeit, Rückmeldung nach Weg B, bei Endstatus nach `erledigt\` verschieben.
- Nach dem letzten Vorgang sieht die Sitzung in Weg A und D erneut nach (`gueltig_ab` heute oder früher). Neues arbeitet sie ohne Eingabe ab und sieht danach wieder nach. Vorgänge, die auf Rückfrage oder Freigabe warten, zählen nicht als neu und werden nicht erneut begonnen. Wartet nichts Neues mehr: „Auftrag holen: keine weiteren Aufträge“, dann die Leerlaufmeldung. Die Haltepunkte (Rückfrage, Freigabe, PR-Grenze, Budget-Stopp, Stoppgrund des Projekts) gelten auch hier.
- `Auftrag holen <Kennung>` (Dateiname des Meta-Auftrags oder `JJJJ-MM-TT-lfd`) holt genau diesen einen Vorgang.
- Anhalten mit `Wartet auf Entscheidung: <Titel>` bei Rückfrage oder nötiger Freigabe, bei der PR-Grenze, beim Budget-Stopp und bei einem Stoppgrund des Projekts; die übrigen Vorgänge bleiben wartend und werden genannt. Die Merge-Freigabe für einen fertigen Entwurfs-PR hält nicht an: Sie wird gesammelt und am Ende je PR einzeln gefragt.

Für alle Wege:

- Zwei Wege, überall gleich: Meta sendet Aufträge als direkte Nachricht an den Projekt-Chat und mit derselben Kennung als Datei in `meta-auftraege\`; gleiche Kennung nur einmal bearbeiten. Antworten tragen die Kennung und gehen direkt an das Projekt Meta. Kommt die direkte Antwort nicht durch, die Sperre nicht umgehen, sondern die Antwort mit derselben Kennung sofort nach `rueckmeldungen\` legen und zusätzlich in den eigenen Projekt-Chat schreiben. Das geht ohne Rückfrage beim Product Owner, nur als neue Datei oder angehängter Eintrag und ohne Zugangs-, Personen- oder Kundendaten. Weder Nachricht noch Datei ist eine Freigabe.
- Ankunft prüfen (Datei da, Zeitstempel plausibel; wo das Startskript die Ablageliste von Meta mit SHA-256 vergleicht, dessen Warnung im Tagesstart nennen). Netzfehler: 3 Versuche nach 10, 30 und 90 Sekunden, danach „unklar (Netzfehler)“ melden statt abbrechen.
- Nichts löschen, nichts überschreiben (einzige Ausnahme: Verschieben nach `meta-auftraege\erledigt\`).
- Keine Zugangsdaten, keine personenbezogenen Daten, keine Kundendaten, keine Kürzel ohne Erklärung. Anlagen nur, wenn nötig, mit SHA-256 im Auftrag.
- Kein Merge ohne Ja des Product Owners je PR und Head-SHA. Kein Eintrag in der Dropbox ist eine Freigabe.
- Cloud-Läufe (geplante Aufgaben, Cloud-Threads) sehen die Dropbox nicht: Aufträge für sie gehen über das Repo bzw. den Thread, Ideen an Meta über den Thread. Cloud-Threads mit Dropbox-Connector dürfen die eigene Antwort an Meta in `rueckmeldungen\` ablegen, als neue Datei `CLAUDE-CHAT_relingit_JJJJ-MM-TT-<lfd>.yaml`.

Projektprofil (Block `sitzungsroutine`): `rueckmeldung: C:\Users\bmarn\Dropbox\tools\claude\surface\ideen\HUGOSURF2023_relingit.yaml`
