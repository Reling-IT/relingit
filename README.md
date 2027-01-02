# Die Fahrt zum Kunden

Landingpage, Online-Lesefassung und Workshop-Handout zur fortlaufenden Kurzgeschichte von Bernd Marnau.

**Worum es geht:** Frei erfundene Kurzgeschichten über Reling IT, ein fiktives kleines IT-Systemhaus, in dem zwei KI-Assistenten (Navis und Lumen) mitarbeiten, aber nie entscheiden. Geschrieben als Begleitmaterial für Workshops zu KI im Arbeitsalltag; ein zweiter Teil zeigt die reale Technik dahinter.

**Zum Lesen und Verweisen** (Website [berndmarnau.de/relingit](https://berndmarnau.de/relingit/), dieselben Dateien hier im Repository):

- [`ueber.html`](ueber.html): Über das Buch, mit Einordnung, Figuren, Aufbau, Film und Podcast
- [`buch.html`](buch.html): die ganze Geschichte als einfache Seite
- [`geschichten/`](geschichten/index.html): jede Geschichte einzeln unter fester Adresse `geschichten/<kennung>.html`
- [`llms.txt`](llms.txt): Einstieg für KI-Assistenten und andere Projekte

Die öffentliche Landingpage wird manuell per FTP bei DomainFactory gehostet. GitHub dient als Quellcode-Repository und CI-Plattform, führt aber kein Deployment aus. Supabase übernimmt Leserfeedback, Versionsmetadaten sowie die jeweils aktuelle HTML- und PDF-Fassung.

## Projektstruktur

- `assets/css`: gemeinsame Gestaltung und Rechtseiten-Stile
- `assets/audio`: lokal ausgelieferter, KI-generierter Podcast (MP3 nicht im Repository, versioniert ist nur `SHA256SUMS.txt`, siehe `docs/PODCAST.md`)
- `assets/img`: RelingIT-Logo, Browser-Symbol, Podcast-Cover und Standbild des Trailers
- `assets/video`: stummer Trailer im Hero der Startseite und Dezember-Trailer mit Player im Abschnitt „Trailer“; Herkunft und Neuerzeugung in [docs/TRAILER.md](docs/TRAILER.md), Blender-Skript unter `scripts/trailer`
- `assets/js`: öffentliche Logik, PDF-Ansicht, Administration und Supabase-Konfiguration
- `archive`: ausschließlich lokales Archiv für nicht mehr aktive Dateien
- `story/current`: aktuell veröffentlichte lokale Rückfallfassung; entspricht dem Supabase-Pfad `story/current`
- `buch.html`, `geschichten/`, `sitemap.xml`: statische, für Suchmaschinen und KI lesbare Fassung mit einer stabilen Adresse je Geschichte, erzeugt von `scripts/web/build_static_pages.py` (siehe [docs/AUFFINDBARKEIT.md](docs/AUFFINDBARKEIT.md))
- `ringbuch`: das Buch als Ringbuch zum Umblättern für das Handy; `index.html` erzeugt `scripts/web/build_ringbuch.py` (siehe [docs/RINGBUCH.md](docs/RINGBUCH.md))
- `docs`: redaktionelle, Supabase- und FTP-Anleitungen; Repo-Struktur und Release-Ablauf als Diagramme in [docs/ABLAUF.md](docs/ABLAUF.md); Tagesstart für KI-Sitzungen in [docs/TAGESSTART.md](docs/TAGESSTART.md); Vorlage für Rückmeldungen aus dem Workshop in [docs/WORKSHOP-FEEDBACK.md](docs/WORKSHOP-FEEDBACK.md)
- `docs/vorlagen`: Kapitel-Vorlage und Einbau-Checkliste für neue Geschichten
- `scripts`: lokale und CI-Prüfungen, Freigabeprüfung (`freigabe-pruefen.ps1`) und lokale Vorschau (`vorschau.ps1`), siehe [docs/FREIGABE.md](docs/FREIGABE.md); Aufräumprüfung für Worktrees und Branches (`aufraeumen-pruefen.ps1`, nur lesend, siehe [docs/ABLAUF.md](docs/ABLAUF.md#aufräumen-prüfen-worktrees-und-branches-scriptsaufraeumen-pruefenps1)); Merge-Prüfung für einen freigegebenen Head (`merge-pruefen.ps1`, nur lesend, siehe [docs/ABLAUF.md](docs/ABLAUF.md#merge-prüfen-head-ci-und-zusammenführbarkeit-scriptsmerge-pruefenps1-auftrag-r79)); Prüfung nach dem FTP-Upload, je Datei per HTTPS gegen das Paket (`pruefe-upload-https.ps1`, nur lesend, siehe [docs/vorlagen/UPLOAD-CHECKLISTE.md](docs/vorlagen/UPLOAD-CHECKLISTE.md))
- `docs/anhang-fakten.json`: Faktenliste für Anhang, Website und Systemlandschaft, geprüft in jeder Version (siehe [docs/ANHANG-PRUEFUNG.md](docs/ANHANG-PRUEFUNG.md))
- `scripts/pdf`: freiwillige Werkzeuge zum Erzeugen und Prüfen der PDF (siehe [docs/PDF-ERZEUGEN.md](docs/PDF-ERZEUGEN.md))
- `source`: ursprüngliche Quelldateien, die nicht veröffentlicht werden
- `supabase`: Datenbank, RLS, Edge Function und Sicherheitsprüfungen
- `tests`: Pester-Tests für `ci-check.ps1`, `publish-release.ps1`, `build-upload.ps1`, `freigabe-pruefen.ps1`, `sichtung-auswerten.ps1`, `vorschau.ps1`, `aufraeumen-pruefen.ps1`, `live-pruefen.ps1`, `ordner-hash.ps1`, `pruefe-paket.ps1`, `pruefe-upload-https.ps1`, `pruefe-private-verweise.ps1` und `merge-pruefen.ps1`
- Projektstamm: öffentlich aufrufbare Seiten mit `.htaccess`, README, Lizenz, Wartungsskript, `CLAUDE.md` (Hinweise und Sitzungsroutine für KI-Sitzungen) sowie `.gitignore` und `.gitattributes`

Inhalte unter `archive/` werden nicht zu GitHub übertragen und dürfen nicht auf den DomainFactory-Webspace kopiert werden. Die genaue Ablageregel steht in `archive/README.md`.

## Neue Version veröffentlichen

Standardweg für eine neue Buchfassung ist der Admin-Bereich `admin.html` mit Supabase. FTP ist nur für Dateien nötig, die nicht über den Admin-Bereich gehen: `index.html`, `assets/js`, `assets/css`, `assets/fonts` (sobald vorhanden), `impressum.html`, `datenschutz.html` und weitere Seiten (vollständige Regel: [FTP-Fall in docs/NEUE-GESCHICHTE.md](docs/NEUE-GESCHICHTE.md#ftp-fall)). Der vollständige Ablauf mit Befehlen und erwarteten Ergebnissen steht in `docs/NEUE-GESCHICHTE.md`. Die Hinweiskarte „Neu bei Reling IT“ auf der Startseite wird je Veröffentlichung im Block `PFLEGESTELLE` in `assets/js/app.js` gepflegt ([Hinweiskarte auf der Startseite](docs/NEUE-GESCHICHTE.md#hinweiskarte-auf-der-startseite)).

Vor jeder Freigabe durchläuft die Version die Tore G1 Code bis G8 Freigabe Bernd. Ohne bestandene bzw. von Bernd erteilte Tore gibt es keinen Merge, keinen Tag und keinen Upload. Prozess, Tore und Nachweise: [docs/FREIGABE.md](docs/FREIGABE.md) (maschinenlesbar: [docs/freigabe.yaml](docs/freigabe.yaml)); Prüfung mit `./scripts/freigabe-pruefen.ps1`.

Das Repository liegt kanonisch unter `Reling-IT/relingit`. Unter dem persönlichen Konto `bmarnau` darf kein Repository `relingit` neu angelegt werden.

### Empfohlener lokaler Ablauf

1. Die neue HTML-Datei immer als `source/fahrt-zum-kunden.html` ablegen.
2. Die passende PDF immer als `source/Die-Fahrt-zum-Kunden.pdf` ablegen.
3. Keine Dateien manuell nach `story/current` kopieren und kein ZIP von Hand bauen.
4. Im Projektordner nur diesen Befehl ausführen:

```powershell
./scripts/publish-release.ps1
```

Das Skript übernimmt Version und Datum aus der HTML-Datei, verlangt den gleichen
Stand im letzten Eintrag der Versionshistorie, liest die Seitenzahl automatisch
aus der PDF, aktualisiert die lokale LP (Rückfallwert in `app.js`, `lesen.html`, `anhang.html` und die Seitenzahl in `index.html`) und
erstellt anschließend das geprüfte FTP-Paket. `source` und `story/current`
müssen danach für HTML und PDF bytegenau übereinstimmen. Bei einer Abweichung
wird die Veröffentlichung abgebrochen. Bereits vorhandene FTP-Pakete werden
vorher automatisch ins lokale Archiv verschoben; in `output/ftp` bleibt damit
immer nur die aktuelle Ausgabe. Am Ende gibt das Skript Version, Datum,
Seitenzahl und die im Admin-Bereich auszuwählenden Dateien aus und meldet, ob
das Handout geändert ist und ob ein FTP-Upload nötig ist.

Die PDF lässt sich lokal aus der HTML-Quelle erzeugen und auf Layoutfehler prüfen
(`scripts/pdf/render_story_pdf.py`, `scripts/pdf/verify_layout.py`). Einrichtung,
Befehle und bekannte Stolpersteine stehen in [docs/PDF-ERZEUGEN.md](docs/PDF-ERZEUGEN.md).
Diese Werkzeuge sind freiwillig und keine Voraussetzung für `ci-check.ps1`.
`publish-release.ps1` braucht dagegen `pdfinfo` und `pdftotext` aus Poppler
(Einrichtung: [docs/PDF-ERZEUGEN.md](docs/PDF-ERZEUGEN.md), Schritt 4).

Die Pester-Tests für `ci-check.ps1`, `publish-release.ps1`, `build-upload.ps1`, `freigabe-pruefen.ps1`, `sichtung-auswerten.ps1`, `vorschau.ps1`, `aufraeumen-pruefen.ps1`, `live-pruefen.ps1`, `ordner-hash.ps1`, `pruefe-paket.ps1`, `pruefe-upload-https.ps1`, `pruefe-private-verweise.ps1` und `merge-pruefen.ps1` laufen im Projektordner mit `Invoke-Pester -Path tests` (Zielversion Pester 5, läuft auch mit dem in Windows mitgelieferten Pester 3.4; die PDF-Tests brauchen `pdftotext`). Die CI führt sie bei jedem Lauf mit Pester 5 und `pdftotext` aus poppler-utils aus; ein roter Test macht die CI rot. Sie nutzen nur kleine Fixtures unter `tests/fixtures` in einem temporären Mini-Projekt.

### Veröffentlichung über Supabase

1. Den geschützten Bereich `admin.html` aufrufen und mit dem Supabase-Administratorkonto anmelden.
2. Den sechsstelligen Code der Authenticator-App bestätigen.
3. Version, Datum und Seitenzahl eintragen.
4. Neue PDF und HTML-Lesefassung auswählen.
5. Falls geändert, das Handout zusätzlich als HTML und PDF auswählen.
6. Veröffentlichen und anschließend die öffentliche Landingpage prüfen.

`publish-release.ps1` baut das FTP-Paket bereits mit. `build-upload.ps1` ist nur
nötig, wenn ohne neue Buchfassung ein Paket gebaut werden soll (zum Beispiel nach
einer Änderung am Impressum). Dazu im Projektordner ausführen:

```powershell
./scripts/build-upload.ps1
```

Der Paketbau prüft verbindlich, dass Versionsnummer und Datum in der lokalen
Fallback-Konfiguration, der Leseansicht und der HTML-Geschichte übereinstimmen.
Das ZIP enthält außerdem `UPLOAD-MANIFEST.txt` mit Version, Datum und
SHA-256-Prüfsummen. Nach dem Packen wird das ZIP erneut geöffnet und jede
enthaltene Nutzdatei bytegenau mit ihrer aktuellen Quelle verglichen. Ein
bereits vorhandenes Paket wird nicht überschrieben;
für eine weitere Ausgabe kann beispielsweise `-Suffix r2` verwendet werden.
Für Textkorrekturen ohne neue Podcast-Folgen baut `./scripts/build-upload.ps1 -OhneAudio`
ein Paket ohne die Podcast-MP3 (Name endet auf `-ohne-audio`, Live-MP3 beim
Upload nicht löschen). Ohne den Schalter müssen die MP3 lokal vorliegen und zu
`assets/audio/SHA256SUMS.txt` passen. Die Live-MP3 lassen sich ohne Download mit
`./scripts/pruefe-podcast-live.ps1` prüfen (HTTP HEAD, siehe `docs/PODCAST.md`).

Steht auf dem Deckblatt (HTML oder PDF) oder in der letzten Zeile der Versionshistorie noch
„Arbeitsfassung“, brechen `publish-release.ps1` und `build-upload.ps1` ab und
nennen die Fundstelle. Nur für Probeläufe baut `-ArbeitsfassungErlaubt` trotzdem;
Paketname (`-arbeitsfassung`) und Manifest kennzeichnen das Probepaket, es wird
nicht hochgeladen.

Supabase ersetzt die Dateien unter stabilen Adressen und aktualisiert die Versionsangaben. Das Handout liegt dauerhaft unter `workshop-handout.html` und `workshop-handout.pdf`. Seit den statischen Seiten (`buch.html`, `ueber.html`, `geschichten/`, `llms.txt`, `sitemap.xml`, siehe [docs/AUFFINDBARKEIT.md](docs/AUFFINDBARKEIT.md)) braucht jede neue Buchfassung zusätzlich einen DomainFactory-Upload, sonst zeigen diese Seiten den alten Stand. Per FTP zu DomainFactory gehen nur geänderte Dateien, die nicht über den Admin-Bereich laufen (siehe [Neue Version veröffentlichen](#neue-version-veröffentlichen)).

## Rückmeldungen mit Supabase

1. Im Supabase-Dashboard den SQL Editor öffnen und `supabase/setup.sql` ausführen.
2. In `assets/js/supabase-config.js` die Project URL und den öffentlichen Publishable Key eintragen.
3. Niemals einen Secret- oder Service-Role-Key in diese Website eintragen.

Anonyme Besucher dürfen keine Feedbacktabellen direkt verwenden. Rückmeldungen
laufen ausschließlich über eine Supabase Edge Function mit Plausibilitäts- und
Rate-Limit-Prüfung. Leser können vorhandene Einträge weder lesen noch ändern
oder löschen. Das Formular fragt keine Kontaktdaten ab. Einrichtung und
Restrisiken stehen in [docs/SICHERHEIT.md](docs/SICHERHEIT.md).

## Anhang-Seite

`anhang.html` zeigt nur den Anhang des Buches (alle Blöcke `section.appendix`) mit eigenem Inhaltsverzeichnis. Sie lädt dieselbe Buchfassung wie `lesen.html` (Supabase, sonst `story/current`) und schneidet den Anhang im Browser heraus (`assets/js/story-viewer.js`, `data-extract="anhang"`; ohne Skriptausführung, iframe ohne `allow-scripts`). Es gibt keine zweite Datei und keinen zweiten Upload: Eine neue Buchfassung über den Admin-Bereich aktualisiert auch den Anhang. `ci-check.ps1` verlangt für jeden Anhang-Block eine Überschrift und eine eindeutige, stabile ID (an der `section` oder an ihrer ersten `h2`, Form `kap-<name>`).

## Lokale Vorschau

Die Website ist statisch und kann mit jedem lokalen Webserver ausgeliefert werden. Einstiegspunkt ist `index.html`.

Für die Sichtung vor einer Freigabe startet `./scripts/vorschau.ps1` eine Kopie der öffentlichen Dateien aus dem aktuellen Zweig in einem temporären Ordner außerhalb des Repositorys, mit einem Webserver nur auf `127.0.0.1` und ohne Supabase-Zugriff (Beenden mit Strg+C). Für die Sichtung am Handy lauscht sie mit `-WlanAdresse` auf der angegebenen privaten Adresse. Details: [docs/FREIGABE.md](docs/FREIGABE.md#2-lokale-vorschau).

## Öffentliche Ablagen: Verweise auf private Repositories prüfen

Vor jedem Commit auf `ops/reports` oder `ops/queue` die vorgemerkten Änderungen prüfen:

```powershell
pwsh scripts/pruefe-private-verweise.ps1 -Repo C:\dev\wt\relingit\rep
```

Das Skript meldet in den neuen Zeilen Verweise mit PR-Nummer oder Pfad auf die privaten Repositories (`relingit-intern`, `relingit-agenten`) und Commit-Kennungen, die es in deren lokalen Klonen findet. Es liest nur. Exit 0 heißt kein Befund, Exit 1 Befund, Exit 2 Fehler oder kein lokaler Klon (mit `-OhneKlone` werden nur die Verweise geprüft). Nicht erkannt wird ein Verweis ohne Repository-Namen, etwa „Entwurfs-PR #1“ im Satz über ein privates Repository. Grundlage ist AGT-44 mit der Entscheidung des Product Owners vom 03.12.2026: Öffentlich steht dazu nur ein Kurzverweis.

## Lokale Arbeitskopie aktuell halten

Dieses Verzeichnis verfolgt `origin/main` des GitHub-Repositorys. Vor der Arbeit `repo-aktualisieren.ps1` per Rechtsklick **Mit PowerShell ausführen** starten. Das Skript verwendet nur einen Fast-Forward-Pull und stoppt bei lokalen, noch nicht gesicherten Änderungen, damit nichts überschrieben wird.

Nach eigenen Änderungen werden diese zuerst committed und anschließend zu GitHub gepusht. Erst nach dem ersten Commit der hier neu erstellten Dateien ist die Arbeitskopie wieder vollständig sauber und kann mit dem Aktualisierungsskript synchronisiert werden.

## Continuous Integration

GitHub Actions führt bei jedem Push auf `main`, bei Pull Requests und manuell die Workflow-Datei `.github/workflows/ci.yml` aus. Der Job heißt „Website prüfen“ im Workflow „Website CI“. Geprüft werden Pflichtdateien, die Übereinstimmung von Versionsnummer, Veröffentlichungsdatum und Seitenzahl, die Vollständigkeit der Buchquelle (Deckblatt, Inhaltsverzeichnis, Personenliste, Versionshistorie), Podcast-Dateien und Quellenangabe, lokale HTML-Verweise, doppelte IDs, PDF-Kennung, JavaScript-Syntax, Git-Whitespace, Geheimnismuster, die Pester-Tests unter `tests/` sowie wesentliche MFA-, RLS- und Rate-Limit-Invarianten. Der öffentliche Publishable Key ist zulässig; Secret- und Service-Role-Keys sind es nicht. `main` darf nur über einen Pull Request mit erfolgreicher CI geändert werden.

Der Workflow „Live-Prüfung täglich“ (`.github/workflows/live-pruefung.yml`) vergleicht täglich um 06:15 UTC und von Hand die Live-Seite mit dem jüngsten Tag `v*` (`scripts/live-pruefen.ps1`, nur lesend, ohne Geheimnisse). Ein roter Lauf heißt Abweichung (Exit 1) oder nicht abrufbar (Exit 2, auch bei der Prüfseite des Hosters). Nach einem Upload den Tag am selben Tag setzen, sonst meldet der nächste Lauf eine Abweichung.
