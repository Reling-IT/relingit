# Repo-Struktur und Release-Ablauf

Diese Seite soll neuen Mitwirkenden und neuen Sitzungen in fünf Minuten zeigen, wo was liegt und wie eine neue Fassung von „Die Fahrt zum Kunden“ live geht. Jede Aussage in den Diagrammen ist in der Belegtabelle darunter mit Datei und Abschnitt belegt.

Stand: `main` 1281bbe vom 08.11.2026. Belege nennen Abschnittsüberschriften (`›`) oder einen wörtlichen Suchbegriff in Anführungszeichen, keine Zeilennummern. So bleiben sie gültig, wenn sich Zeilen verschieben; der Suchbegriff lässt sich mit `git grep -n "<Begriff>" -- <Datei>` auffinden.

Kennzeichnung **offen**: noch nicht im Repository geregelt oder nicht belegbar.

## 1. Verzeichnis- und Dateikarte

```mermaid
flowchart LR
    root["Projektstamm<br/>öffentlich aufrufbare Seiten, .htaccess,<br/>README, Lizenz, Wartungsskript,<br/>.gitignore, .gitattributes"]

    root --> pages["index.html, lesen.html, pdf.html,<br/>handout.html, handout-pdf.html,<br/>admin.html, impressum.html,<br/>datenschutz.html, .htaccess<br/>öffentliche Seiten"]
    root --> source["source<br/>Eingang der neuen Fassung:<br/>fahrt-zum-kunden.html und<br/>Die-Fahrt-zum-Kunden.pdf<br/>wird nicht veröffentlicht"]
    root --> story["story/current<br/>aktuell veröffentlichte lokale<br/>Rückfallfassung, entspricht dem<br/>Supabase-Pfad story/current"]
    root --> scripts["scripts<br/>publish-release.ps1, ci-check.ps1,<br/>build-upload.ps1, freigabe-pruefen.ps1,<br/>vorschau.ps1<br/>lokale und CI-Prüfungen"]
    scripts --> pdfwerkzeug["scripts/pdf<br/>render_story_pdf.py, verify_layout.py<br/>PDF erzeugen und Layout prüfen<br/>freiwillig, siehe docs/PDF-ERZEUGEN.md"]
    root --> tests["tests<br/>Pester-Tests für ci-check.ps1<br/>und publish-release.ps1"]
    root --> assets["assets<br/>css: Gestaltung<br/>img: Logo, Browser-Symbol, Trailer-Standbild<br/>video: Trailer der Startseite<br/>js: öffentliche Logik, PDF-Ansicht,<br/>Administration, Supabase-Konfiguration"]
    assets --> audio["assets/audio und Podcast-Cover<br/>nur lokal, nicht in Git,<br/>siehe docs/PODCAST.md"]
    root --> docs["docs<br/>redaktionelle, Supabase-<br/>und FTP-Anleitungen,<br/>PDF-ERZEUGEN, PODCAST"]
    docs --> vorlagen["docs/vorlagen<br/>Kapitel-Vorlage und<br/>Einbau-Checkliste"]
    root --> supabase["supabase<br/>Datenbank, RLS, Edge Function,<br/>Sicherheitsprüfungen"]
    root --> archive["archive<br/>nur lokal, nicht in Git,<br/>nie auf den Webspace;<br/>nimmt alte FTP-Pakete auf"]
    root --> output["output<br/>nur lokal, nicht in Git;<br/>output/ftp enthält das<br/>aktuelle FTP-Paket"]

    source -- "publish-release.ps1 kopiert" --> story
    scripts -. "build-upload.ps1 schreibt ZIP" .-> output
    scripts -. "publish-release.ps1 verschiebt alte Pakete" .-> archive
```

## 2. Release-Ablauf von der Quelle bis zur Live-Seite

Verantwortliche: **Bernd/Owner** (Handarbeit), **Skript** (lokal von Bernd gestartet), **CI** (GitHub Actions, Job „Website prüfen“ im Workflow „Website CI“).

```mermaid
flowchart TD
    A["Bernd/Owner<br/>Neue Fassung als<br/>source/fahrt-zum-kunden.html ablegen"]
    B["Bernd/Owner<br/>PDF mit scripts/pdf/render_story_pdf.py<br/>erzeugen und als<br/>source/Die-Fahrt-zum-Kunden.pdf ablegen<br/>siehe docs/PDF-ERZEUGEN.md"]
    Q["Bernd/Owner<br/>Podcast-Dateien lokal unter<br/>assets/audio und assets/img ablegen<br/>siehe docs/PODCAST.md"]
    C["Bernd/Owner startet<br/>scripts/publish-release.ps1"]
    D["Skript<br/>prüft Version, Datum, Historie, PDF-Kennung,<br/>liest Seitenzahl mit pdfinfo,<br/>prüft PDF-Version mit pdftotext"]
    E["Skript<br/>kopiert source nach story/current,<br/>setzt Rückfallwerte in app.js,<br/>lesen.html und index.html"]
    F["Skript<br/>ruft ci-check.ps1 auf"]
    G["Skript<br/>verschiebt alte Pakete nach archive,<br/>meldet Pakete älter als die letzten drei,<br/>build-upload.ps1 prüft erneut und baut<br/>ZIP mit Manifest in output/ftp"]
    H["Skript<br/>gibt Übergabe an den Admin-Bereich aus:<br/>Version, Datum, Seitenzahl, Dateien,<br/>Handout geändert, FTP-Upload nötig"]
    I["Bernd/Owner<br/>Branch und Pull Request auf main"]
    J["CI<br/>Website prüfen: ci-check.ps1,<br/>JavaScript-Syntax, Git-Historie,<br/>Whitespace"]
    T["Skript und Bernd/Owner<br/>Freigabe G1 bis G8: freigabe-pruefen.ps1,<br/>vorschau.ps1, Sichtungsliste,<br/>G8 nur durch Bernd<br/>siehe docs/FREIGABE.md"]
    K["Bernd/Owner<br/>merged nach grüner CI<br/>und erteilter Freigabe G8"]
    L["Bernd/Owner<br/>admin.html: Anmeldung mit MFA,<br/>Version, Datum, Seitenzahl eintragen,<br/>HTML und PDF wählen, Handout nur bei Änderung<br/>STANDARDWEG"]
    M["Supabase<br/>ersetzt Dateien unter stabilen Adressen<br/>und aktualisiert Versionsangaben"]
    N{"Geändert: Dateien, die nicht über<br/>den Admin-Bereich gehen?<br/>index.html, assets/js, assets/css,<br/>Rechtsseiten, weitere Seiten"}
    O["Bernd/Owner<br/>FTP-Upload des Pakets aus output/ftp<br/>von Hand nach DomainFactory"]
    P["Bernd/Owner<br/>Live-Prüfung der öffentlichen<br/>Landingpage im privaten Browserfenster"]
    R{"Erzähltext geändert?"}
    S["Bernd/Owner<br/>Podcast mit Google Gemini Notebook<br/>(früher NotebookLM)<br/>neu erzeugen"]
    Z(["fertig"])

    A --> B --> Q --> C --> D --> E --> F --> G --> H --> I --> J --> T --> K --> L --> M --> N
    N -- "ja" --> O --> P
    N -- "nein" --> P
    P --> R
    R -- "ja" --> S --> Z
    R -- "nein" --> Z

    classDef owner fill:#e8f0fe,stroke:#3367d6,color:#000
    classDef skript fill:#e6f4ea,stroke:#188038,color:#000
    classDef ci fill:#fef7e0,stroke:#b06000,color:#000
    class A,B,Q,C,I,T,K,L,O,P,S owner
    class D,E,F,G,H skript
    class J ci
```

Legende: blau Bernd/Owner, grün Skript, gelb CI. Supabase (M) ist kein Verantwortlicher, sondern das Zielsystem des Admin-Bereichs.

Reihenfolge: Erst Pull Request und Merge, dann Upload über den Admin-Bereich (`docs/NEUE-GESCHICHTE.md`, Schritte 4 und 5).

## Ordner-Hash für Archivpakete (scripts/ordner-hash.ps1, Auftrag R55)

Vor dem Löschen eines Pakets aus `archive/ftp-packages` wird geprüft, ob es noch genau dem inventarisierten Stand entspricht. Dafür berechnet `scripts/ordner-hash.ps1` den Ordner-Hash nach der Methode aus R45/R48. Das Skript liest nur; es schreibt, verschiebt und löscht nichts.

```powershell
./scripts/ordner-hash.ps1 -Pfad "archive/ftp-packages/<Zeitstempel>" -Erwartet <Hash aus dem Inventurbericht>
```

- Methode: alle Dateien (auch versteckte), Zeile `<SHA-256 groß>  <relativer Pfad mit \>`, Zeilen mit LF verbunden ohne Schluss-LF, UTF-8 ohne BOM, davon SHA-256.
- Sortierung: **kulturabhängig**, `Sort-Object FullName -Culture de-DE` (ohne Groß-/Kleinschreibung), wie bei der Inventur R45. Ordinal sortiert steht z. B. `UPLOAD-MANIFEST.txt` vor `admin.html`, und der Hash weicht ab (Fehlstart R48). `-Sortierung Ordinal` gibt es nur zum Vergleich.
- Cloud-Platzhalter: Vor dem ersten Lesen prüft das Skript nur die Attribute (Offline, RecallOnOpen, RecallOnDataAccess; Maske wie R45). Bei einem Treffer listet es die Einträge und bricht ohne Hash ab. Es wird nichts hydriert.
- Exit-Code: 0 Hash berechnet (und gleich `-Erwartet`), 1 Abweichung von `-Erwartet`, 2 Abbruch ohne Hash (Ordner fehlt, leer, Platzhalter). `-Zeilen` gibt die gehashten Zeilen zum Vergleich aus.
- Tests: `tests/ordner-hash.Tests.ps1` (kleiner Testordner im TestDrive).

## Aufräumen prüfen: Worktrees und Branches (scripts/aufraeumen-pruefen.ps1)

Nach einem Merge zeigt `./scripts/aufraeumen-pruefen.ps1` nur lesend als Tabelle, was sich aufräumen lässt. Das Skript löscht nichts, pusht nichts und ändert keine Refs; Löschen bleibt Handarbeit. Git läuft mit `GIT_OPTIONAL_LOCKS=0` und `--no-optional-locks`. Ein `git fetch --prune origin` erfolgt nur mit dem Schalter `-Fetch`, sonst gilt der zuletzt geholte Stand von `origin/main`.

| Spalte | Prüfung |
|---|---|
| sauber | `git status --porcelain` je Worktree ohne Ausgabe |
| ignorierte Dateien | `git status --porcelain --ignored`, Zeilen mit `!!` (zum Beispiel `output/`, `reports/`). `git worktree remove` löscht sie mit, deshalb vorher sichern. |
| in origin/main | ja: `git merge-base --is-ancestor`; Squash-gleich: `git diff --quiet` gegen die Basis oder Patch-ID des Gesamtdiffs (`git patch-id --stable`) in einem Commit der Basis; nein: mit Anzahl eigener Commits und `git diff --shortstat` |
| Remote | Upstream und Abstand, „gelöscht“ bei entferntem Remote-Branch |
| Empfehlung | reiner Text, zum Beispiel `git branch -d` (Vorfahre) oder `git branch -D` (Squash); belassen werden `main`, `ops/queue`, `ops/reports`, der Arbeitsklon und Worktrees mit Änderungen |

Aufruf: `./scripts/aufraeumen-pruefen.ps1` (Tabelle) oder `./scripts/aufraeumen-pruefen.ps1 -Markdown` (für Berichte); `-Basis` wählt einen anderen Vergleichsstand. Grundlage sind die Prüfungen aus dem Aufräumbericht R44 (`ops/reports`, `reports/R44-BERICHT.md`). Tests: `tests/aufraeumen-pruefen.Tests.ps1`.

## Merge prüfen: Head, CI und Zusammenführbarkeit (scripts/merge-pruefen.ps1, Auftrag R79)

Vor einem Merge prüft `scripts/merge-pruefen.ps1` nur lesend, ob der Pull Request noch genau dem freigegebenen Head entspricht. Grundlage sind die Merge-Regeln in [CLAUDE.md](../CLAUDE.md) › Maßgebliche Regeln. Voraussetzung: PowerShell 7, `gh` angemeldet.

```powershell
./scripts/merge-pruefen.ps1 -PullRequest <Nummer> -Head <freigegebener Head-SHA, 40 Zeichen>
```

| Zeile | Prüfung |
|---|---|
| Head | aktueller Head gleich freigegebenem Head; jeder andere Head braucht eine neue Freigabe |
| Änderungszeilen | nur bei geändertem Head: hinzugefügte und entfernte Zeilen beider Stände gegen den Zielzweig, ohne Zeilennummern und Kontext. Nur Information: Auch gleiche Zeilen nach einem Nachziehen von `main` ersetzen keine Freigabe. |
| CI | Check-Runs und Commit-Status genau am aktuellen Head; jede Pflichtprüfung des Zielzweigs muss erfolgreich sein. Fehlende, laufende und abgebrochene Prüfungen gelten nicht als grün. |
| Zusammenführbarkeit | offen, kein Entwurf, ohne Konflikt, nicht blockiert und nicht hinter dem Zielzweig („hinter dem Zielzweig“ meldet GitHub nur bei strengem Branchschutz) |

- Das Skript führt keinen Merge aus und ist keine Freigabe. Ob der Product Owner den Head freigegeben hat und ob die Tore in [FREIGABE.md](FREIGABE.md) bestanden sind, prüft es nicht. Passt alles, nennt es den Befehl mit `--match-head-commit` als Text.
- Alle Daten kommen über `gh api --method GET`; Git wird nicht aufgerufen, ein `git fetch` ist nicht nötig.
- Exit-Code: 0 alles passt, 1 mindestens eine Prüfung passt nicht oder ist unklar, 2 Abbruch ohne Ergebnis (ungültige Eingabe, `gh` fehlt, Netz- oder Rechtefehler, Push während der Prüfung).
- Ein abgebrochener Lauf am selben Head zählt auch dann als Mangel, wenn ein zweiter Lauf erfolgreich war; dann den abgebrochenen Lauf auf GitHub neu starten.
- Pull Requests auf `ops/reports` haben keine CI. Das Skript endet dort mit Exit 1, weil fehlende Prüfungen nicht als grün gelten. Ändert der Pull Request nur Dateien unter `reports/`, gilt die Ausnahme in [CLAUDE.md](../CLAUDE.md) › Maßgebliche Regeln: Die Zeile „CI“ und Exit 1 sind dann erwartet, Head und Zusammenführbarkeit müssen trotzdem passen.
- Eine freiwillige Prüfung, die am Head noch gar nicht angelegt ist, kann das Skript nicht sehen. Pflichtprüfungen des Zielzweigs meldet es auch dann als fehlend.
- Tests: `tests/merge-pruefen.Tests.ps1` (ohne Netz, Antworten von `gh` als Testdaten).

## Belegtabelle

### Verzeichniskarte

| Aussage | Quelle (Datei › Abschnitt oder „Suchbegriff“) |
|---|---|
| Projektstamm enthält die öffentlich aufrufbaren Seiten, README, Lizenz und Wartungsskript | README.md › Projektstruktur |
| Liste der öffentlichen Seiten im Projektstamm | scripts/gemeinsam.ps1 „Get-PaketDateien“ (genutzt von build-upload.ps1 und vorschau.ps1); scripts/ci-check.ps1 „Diese Dateien bilden die minimale veröffentlichungsfähige Website“ |
| `source` enthält die ursprünglichen Quelldateien, die nicht veröffentlicht werden | README.md › Projektstruktur |
| Dateinamen in `source` sind fest vorgegeben | README.md › Empfohlener lokaler Ablauf, Punkte 1 und 2; scripts/publish-release.ps1 „$sourceHtml“, „$sourcePdf“ |
| `story/current` ist die lokale Rückfallfassung und entspricht dem Supabase-Pfad | README.md › Projektstruktur |
| `publish-release.ps1` kopiert `source` nach `story/current` | scripts/publish-release.ps1 „Erst nach allen Eingangsprüfungen“ |
| `scripts` enthält lokale und CI-Prüfungen, `scripts/pdf` die PDF-Werkzeuge | README.md › Projektstruktur; docs/PDF-ERZEUGEN.md (Einleitung) |
| `scripts` enthält auch Freigabeprüfung und lokale Vorschau | README.md › Projektstruktur; docs/FREIGABE.md › Ablauf |
| `tests` enthält die Pester-Tests | README.md › Empfohlener lokaler Ablauf „Invoke-Pester -Path tests“ |
| Inhalt von `assets` (css, audio, img, js) | README.md › Projektstruktur |
| Podcast-MP3 und Cover liegen nicht in Git | .gitignore „Podcast-Dateien“; docs/PODCAST.md |
| `docs` enthält redaktionelle, Supabase- und FTP-Anleitungen, `docs/vorlagen` Vorlage und Checkliste | README.md › Projektstruktur; docs/NEUE-GESCHICHTE.md › 1. Schreiben |
| `supabase` enthält Datenbank, RLS, Edge Function und Sicherheitsprüfungen | README.md › Projektstruktur |
| `archive` nur lokal, nicht in Git, nie auf den Webspace | README.md › Projektstruktur (Absatz nach der Liste); .gitignore „archive/*“ |
| Alte FTP-Pakete werden nach `archive/ftp-packages` verschoben | scripts/publish-release.ps1 „Alte FTP-Pakete bleiben wiederherstellbar“ |
| `output` ist nicht in Git | .gitignore „output/“ |
| `build-upload.ps1` schreibt das ZIP nach `output/ftp` | scripts/build-upload.ps1 „$outputRoot“, „Compress-Archive“ |

### Release-Ablauf

| Aussage | Quelle (Datei › Abschnitt oder „Suchbegriff“) |
|---|---|
| A: Neue HTML-Datei als `source/fahrt-zum-kunden.html` ablegen | README.md › Empfohlener lokaler Ablauf, Punkt 1 |
| B: Passende PDF als `source/Die-Fahrt-zum-Kunden.pdf` ablegen | README.md › Empfohlener lokaler Ablauf, Punkt 2 |
| B: PDF mit `scripts/pdf/render_story_pdf.py` erzeugen, Layout mit `verify_layout.py` prüfen | docs/PDF-ERZEUGEN.md › Rendern und prüfen; docs/NEUE-GESCHICHTE.md › 2. Einbauen und PDF erzeugen |
| Q: Ohne Podcast-Dateien baut `build-upload.ps1` kein Paket | scripts/build-upload.ps1 „Paket abgebrochen, Dateien fehlen“; docs/PODCAST.md |
| C: Bernd startet nur `./scripts/publish-release.ps1`, keine Handkopien | README.md › Empfohlener lokaler Ablauf, Punkte 3 und 4 |
| D: Prüfung von Version, Datum und Versionshistorie | scripts/publish-release.ps1 „ist nicht die höchste Version der Historie“, „Der letzte Historieneintrag“ |
| D: Prüfung der PDF-Kennung | scripts/publish-release.ps1 „keine gültige PDF-Kennung“ |
| D: Seitenzahl per `pdfinfo`, ersatzweise `-PageCount` | scripts/publish-release.ps1 „Wenn pdfinfo vorhanden ist“ |
| D: PDF-Version auf dem Deckblatt per `pdftotext` gegen die HTML-Quelle | scripts/publish-release.ps1 „Die PDF muss zur HTML-Quelle passen“; docs/NEUE-GESCHICHTE.md › 3. Bauen und prüfen „PDF-Version“ |
| D: Kein Vermerk „Arbeitsfassung“ auf dem Deckblatt (HTML, PDF) und in der letzten Historienzeile | scripts/publish-release.ps1 und scripts/build-upload.ps1 „Test-Arbeitsfassung“; Regel in scripts/gemeinsam.ps1 |
| E: Kopie nach `story/current` erst nach allen Eingangsprüfungen | scripts/publish-release.ps1 „Erst nach allen Eingangsprüfungen“ |
| E: Rückfallwerte in `app.js`, `lesen.html`, Seitenzahl in `index.html` | scripts/publish-release.ps1 „$appPath“, „$readerPath“, „Die statische Seitenzahl der LP“; README.md › Empfohlener lokaler Ablauf |
| F: `publish-release.ps1` ruft `ci-check.ps1` auf | scripts/publish-release.ps1 „ci-check.ps1“ |
| F: `ci-check.ps1` prüft u. a. Gleichstand von Version, Datum, Seitenzahl und Vollständigkeit der Buchquelle | scripts/ci-check.ps1 „Versionsnummer und Veröffentlichungsdatum müssen“, „Die statische Seitenzahl der Landingpage“, „Vollständigkeit der Buchquelle“ |
| F: bytegenaue Übereinstimmung `source` / `story/current` | scripts/ci-check.ps1 „Die freigegebene Rückfallfassung darf niemals hinter“ |
| G: Alte Pakete wandern ins Archiv | scripts/publish-release.ps1 „Alte FTP-Pakete bleiben wiederherstellbar“ |
| G: `build-upload.ps1` wird aufgerufen | scripts/publish-release.ps1 „build-upload.ps1“ |
| G: `build-upload.ps1` prüft vorher erneut mit `ci-check.ps1` | scripts/build-upload.ps1 „Ohne erfolgreiche Qualitäts- und Metadatenprüfung“ |
| G: ZIP mit `UPLOAD-MANIFEST.txt` und SHA-256, bytegenaue Nachkontrolle | scripts/build-upload.ps1 „$manifestLines“, „Die Kontrolle liest das fertige ZIP erneut ein“; README.md › Veröffentlichung über Supabase (Absatz zum Paketbau) |
| H: Admin-Übergabe (Version, Datum, Seitenzahl, Dateien, Handout, FTP-Bedarf) | scripts/publish-release.ps1 „Übergabe an den Admin-Bereich“; docs/NEUE-GESCHICHTE.md › 3. Bauen und prüfen |
| I: Änderungen an `main` nur über Pull Request mit erfolgreicher CI | README.md › Continuous Integration |
| I: Konkrete Branch- und PR-Befehle für eine neue Fassung | docs/NEUE-GESCHICHTE.md › 4. Per Branch und Pull Request veröffentlichen |
| J: CI läuft bei Push auf `main`, bei Pull Requests und manuell | .github/workflows/ci.yml „on:“; README.md › Continuous Integration |
| J: CI-Schritte ci-check, JavaScript-Syntax, Git-Historie, Whitespace | .github/workflows/ci.yml, Job „Website prüfen“ |
| J: CI führt kein Deployment aus | README.md (Einleitung); .github/workflows/ci.yml „Qualitätskontrolle ohne Deployment“ |
| T: Vor dem Merge Tore G1 bis G8 mit `freigabe-pruefen.ps1`, lokaler Vorschau und Sichtungsliste; kein Merge, Tag oder Upload bei offenem Tor | docs/FREIGABE.md › Regel, › Ablauf; docs/freigabe.yaml „tore“ |
| K: Gemergt wird nur durch den Owner | docs/NEUE-GESCHICHTE.md › 4. Per Branch und Pull Request veröffentlichen |
| L: Ablauf im Admin-Bereich (Anmeldung, Authenticator-Code, Version, Datum, Seitenzahl, PDF und HTML, Handout falls geändert) | README.md › Veröffentlichung über Supabase; docs/NEUE-GESCHICHTE.md › 5. Über den Admin-Bereich hochladen |
| L: Admin-Bereich mit Supabase ist der **Standardweg** | README.md › Neue Version veröffentlichen; docs/NEUE-GESCHICHTE.md (Einleitung) |
| L: Reihenfolge erst Pull Request, dann Admin-Bereich | docs/NEUE-GESCHICHTE.md › 4. und 5. |
| M: Supabase ersetzt Dateien unter stabilen Adressen und aktualisiert Versionsangaben | README.md › Veröffentlichung über Supabase (letzter Absatz) |
| N: FTP-Regel: alle geänderten Dateien, die nicht über den Admin-Bereich gehen | docs/NEUE-GESCHICHTE.md › FTP-Fall; docs/DOMAINFACTORY-DEPLOYMENT.md › Neue Fortsetzung veröffentlichen |
| N: `publish-release.ps1` meldet `index.html`, `assets/js`, `impressum.html`, `datenschutz.html`, die statischen Seiten und `assets/css` als „FTP-Upload nötig: ja“, weitere öffentliche Dateien als „Hinweis“ | scripts/publish-release.ps1 „FTP-relevant laut Entscheidung q15“, „Weitere öffentliche Dateien“ |
| O: FTP-Upload erfolgt manuell zu DomainFactory | README.md (Einleitung); docs/DOMAINFACTORY-DEPLOYMENT.md (Einleitung) |
| O: Paket liegt in `output/ftp`, Upload von Hand | docs/DOMAINFACTORY-DEPLOYMENT.md › FTP-Paket hochladen; scripts/publish-release.ps1 „Upload erfolgt von Hand“ |
| P: Nach dem Veröffentlichen die öffentliche Landingpage prüfen, im privaten Browserfenster | docs/NEUE-GESCHICHTE.md › 5. Über den Admin-Bereich hochladen; docs/DOMAINFACTORY-DEPLOYMENT.md › Vor dem FTP-Upload |
| R/S: Podcast nur bei geändertem Erzähltext neu erzeugen | docs/NEUE-GESCHICHTE.md › 6. Podcast |

## 3. Aufbewahrung alter FTP-Pakete (archive/ftp-packages)

Seit R49 (Entscheidung Bernd vom 09.11.2026). `publish-release.ps1` verschiebt alte Pakete aus `output/ftp` nach `archive/ftp-packages/<Zeitstempel>` (Schritt G) und meldet danach, welche Pakete aufgeräumt werden könnten.

Regel:

1. Die **letzten drei Pakete** bleiben immer. „Letzte“ richtet sich nach dem Zeitstempel im Ordnernamen (`yyyyMMdd-HHmmss-fff`, z. B. `20260905-193924-327`), nicht nach dem Änderungsdatum. Geschützte Pakete zählen bei den drei mit (Entscheidung Bernd vom 10.11.2026).
2. Ältere Pakete werden **nur gemeldet**. Das Skript löscht, verschiebt und ändert im Archiv nichts. Gelöscht wird nur nach Freigabe durch Bernd, je Paket, als eigener Aufräumauftrag (Verfahren wie R45/R48: Ordner-Hash, Papierkorb).
3. **Geschützte Pakete werden nie gemeldet**, egal wie alt.
4. Ordner, deren Name kein solcher Zeitstempel ist, gelten nicht als Paket; das Skript nennt sie nur als Hinweis.
5. Fehlt `archive/ftp-packages`, meldet das Skript „Ordner fehlt, nichts zu melden“ und läuft weiter.

**Geschützt** ist ein Paket, wenn in seinem Ordner eine Datei `GESCHUETZT.txt` liegt. Das Skript prüft nur, ob diese Datei existiert; der Inhalt wird nie gelesen und darf frei einen Grund nennen (Datum, wer, warum). Gründe für diesen Weg:

- Die Markierung liegt beim Paket. Wird ein Ordner verschoben oder aus dem Papierkorb wiederhergestellt, bleibt der Schutz erhalten; eine getrennte Liste könnte veralten.
- Die Prüfung braucht keinen Dateiinhalt. OneDrive-Platzhalter (nur online verfügbare Dateien) werden dadurch nicht heruntergeladen; das Skript liest nur Verzeichnisnamen und Dateisystem-Metadaten, berechnet keine Größen und geht nicht rekursiv in die Pakete.
- Schutz setzen und aufheben ist ohne Skript nachvollziehbar: Datei anlegen bzw. entfernen.

Beispiel: Das Paket `20260905-193924-327` ist geschützt (R13, R45, R48). Bernd markiert es einmalig, z. B. in PowerShell im Projektordner:

```powershell
Set-Content -LiteralPath "archive/ftp-packages/20260905-193924-327/GESCHUETZT.txt" -Value "Geschützt laut R45/R48, 09.11.2026, Bernd"
```

Solange die Datei fehlt, gilt das Paket für das Skript als ungeschützt und kann gemeldet werden; gelöscht wird es dadurch trotzdem nicht.

| Aussage | Quelle (Datei › Abschnitt oder „Suchbegriff“) |
|---|---|
| Meldung nach dem Verschieben, nur Anzeige | scripts/publish-release.ps1 „Nur melden (R49)“ |
| Sortierung nach Zeitstempel im Namen, Markierung `GESCHUETZT.txt`, keine Dateiinhalte | scripts/publish-release.ps1 „Get-FtpPaketAufbewahrung“ |
| Tests mit mehreren Paketen, geschütztem, leerem und fehlendem Ordner | tests/publish-release.Tests.ps1 „Aufbewahrung archive/ftp-packages“ |

## Offene Punkte

- Keine offenen Punkte zum Ablauf. Die Belege dieser Seite werden nicht automatisch geprüft; nach größeren Änderungen an README, NEUE-GESCHICHTE oder den Skripten die Suchbegriffe stichprobenartig mit `git grep` kontrollieren.

## Upload-Paket prüfen (scripts/pruefe-paket.ps1, Auftrag R62)

Vor einem FTP-Upload prüft `scripts/pruefe-paket.ps1` das ZIP aus `build-upload.ps1` reproduzierbar. Die Ausgabe ist eine Markdown-Tabelle wie in der Upload-Checkliste (R51) und kann direkt in einen Bericht übernommen werden. Das Skript liest nur: Die Einträge werden direkt aus dem ZIP gehasht, es wird nichts auf die Platte entpackt.

```powershell
./scripts/pruefe-paket.ps1 -Zip "output/ftp/<Paket>.zip" -Vorgaenger "archive/ftp-packages/<Zeitstempel>/<Vorgänger>.zip" -ErwartetHash <SHA-256 des ZIP>
```

- Manifest: Jede Datei im ZIP wird per SHA-256 mit `UPLOAD-MANIFEST.txt` verglichen. Gemeldet werden Abweichungen, im Manifest genannte, aber fehlende Dateien und zusätzliche Dateien ohne Manifestzeile; dazu die Anzahl der Einträge.
- Vorgänger (optional, ZIP oder entpackter Ordner): je Nutzdatei geändert, neu oder unverändert, dazu Dateien, die nur im Vorgänger stehen (entfallen).
- Exit-Code: 0 Paket gleich Manifest (und ZIP-Hash gleich `-ErwartetHash`), 1 Abweichung (Prüfsumme, fehlende oder zusätzliche Datei, Manifest fehlt, ZIP-Hash ungleich `-ErwartetHash`), 2 Abbruch ohne Prüfung (ZIP oder Vorgänger fehlt oder ist nicht lesbar).
- Tests: `tests/pruefe-paket.Tests.ps1` (kleine Testpakete im TestDrive).
