# Freigabe einer neuen Version

Jede neue Version von „Die Fahrt zum Kunden“ und jede Änderung an der Website durchläuft vor der Freigabe die Tore G1 bis G8 (Entscheidung Bernd, 08.11.2026). Bernd muss die Version vor der Freigabe lokal selbst sichten können. Die maschinenlesbare Fassung der Tore steht in [freigabe.yaml](freigabe.yaml).

Quelle der Tore: Auftrag R43. Ein Entwurf `freigabe.yaml` bzw. der Reiter „Freigabe“ der Abstimmungsseite lag im Repository nicht vor; Tore, Prüfungen und Nachweise sind aus dem Auftrag abgeleitet und sollen bei Bedarf mit dem Entwurf abgeglichen werden.

## Regel

- Solange ein Tor **nicht bestanden**, **offen** oder **gesperrt** ist, gibt es keinen Merge nach `main`, keinen Tag und keinen Upload (weder Admin-Bereich noch FTP).
- G3, G4, G5 und G8 haben keine Automatik. `scripts/freigabe-pruefen.ps1` gibt sie nie als bestanden aus.
- G8 erteilt ausschließlich Bernd. G8 bleibt gesperrt, solange eine automatische Prüfung nicht bestanden oder offen ist (eine Prüfung mit „nicht zutreffend“ sperrt nicht) oder die Sichtungsliste einen Nein-Punkt, einen leeren oder einen unlesbaren Punkt oder einen Prüfpunkt ohne erkanntes Tor enthält.
- Lauf auf `main` (R68): Ist `HEAD` gleich `origin/main`, sind G2 (Review) und G7 (Feature-Branch, Pull Request) **nicht zutreffend**, mit Verweis auf den gemergten Pull Request (per `gh`; ohne `gh` offen). G8 bleibt auf `main` immer gesperrt: Freigegeben wird auf dem Feature-Branch vor dem Merge.
- „Bestanden“ gilt nur mit Beleg (Befehl und Ergebnis im Freigabebericht, PR, CI-Lauf).

## Tore

| Tor | Name | Automatik | Prüfung | Nachweis |
|---|---|---|---|---|
| G1 | Code | ja | `scripts/ci-check.ps1`, `node --check` für `assets/js/*.js`, Pester-Tests unter `tests/` | Freigabebericht |
| G2 | Kommentare | ja | Jedes Skript unter `scripts/` erklärt sich in den ersten zehn Zeilen; Pull Request ohne Review-Status „Änderungen angefordert“ (per `gh`) | Freigabebericht |
| G3 | Layout | nein | PDF: Deckblatt, neue Szene, Codebox, SVG-Seite, Mini-TOC, Seitenzahl | Sichtungsliste, Abschnitt PDF |
| G4 | UI | nein | Startseite, Lesefassung, Handout, Datenschutz, Impressum, Podcast-Player je in 390, 768 und 1280 px; dazu Trailer, statische Seiten und Podcast-Folgen laut Abschnitt „Sichtung“, soweit vorhanden | Sichtungsliste, Abschnitt Webseiten |
| G5 | Inhalt | nein | Neue Szene gelesen; Anhang: Bilder gegen Text, gleiche Aussagen in Buch, Website und Systemlandschaft ([ANHANG-PRUEFUNG.md](ANHANG-PRUEFUNG.md)); Versionshistorie und „Neu in vX.YY“ zutreffend; dazu jede Podcast-Folge laut Abschnitt „Sichtung“ | Sichtungsliste, Abschnitt Inhalt |
| G6 | Lokal | ja | Podcast-MP3 gegen `assets/audio/SHA256SUMS.txt` (bei einem Upload-Paket ohne Audio nicht zutreffend); lokale Vorschau möglich (`scripts/vorschau.ps1`, Python); Upload-Paket mit `scripts/pruefe-paket.ps1` gegen `UPLOAD-MANIFEST.txt` (SHA-256 des ZIP und Zahl der Einträge im Bericht; ohne Paket offen; Probepaket einer Arbeitsfassung nicht bestanden, beim Bauen nicht lesbares PDF-Deckblatt offen) | Freigabebericht |
| G7 | Git | ja | `git status` sauber; Feature-Branch gleich `origin`; offener PR gegen `main`, kein Draft, alle Checks grün (per `gh`); auf `main` nicht zutreffend mit Verweis auf den gemergten PR | Freigabebericht |
| G8 | Freigabe Bernd | nein | Ausdrückliche Freigabe, z. B. PR-Kommentar „Freigabe G8 vX.YY: ja“ | PR-Kommentar |

Ergebniswerte: **bestanden**, **nicht bestanden**, **offen** (keine Automatik oder Prüfung nicht ausführbar, z. B. ohne lokale MP3 oder ohne `gh`), **nicht zutreffend** (Prüfung gilt für diesen Stand nicht, mit Begründung; zählt nicht gegen das Tor), **gesperrt** (nur G8).

## Rollen

| Rolle | Aufgabe |
|---|---|
| Bernd/Owner | Startet Vorschau und Freigabeprüfung, füllt die Sichtungsliste aus, erteilt G8, merged oder gibt den Merge je Pull Request und Head frei, lädt hoch |
| Skript | `scripts/freigabe-pruefen.ps1` prüft G1, G2, G6, G7 und schreibt Freigabebericht und Sichtungsliste; `scripts/vorschau.ps1` stellt die lokale Vorschau bereit |
| CI | GitHub Actions „Website prüfen“; das Ergebnis geht über `gh` in G7 ein |
| Claude/Agent | Bereitet Branch und PR vor, darf G3, G4, G5 und G8 nicht setzen; merged nur nach Freigabe des Owners für einen genannten Pull Request und Head bei grüner CI und unverändertem Head; für Berichte auf `ops/reports` ohne CI-Pflicht (Regeln in `CLAUDE.md`, Entscheidungen Product Owner 11.12., 22.12. und 26.12.2026) |

## Ablauf

```mermaid
flowchart TD
    A["Feature-Branch mit neuer Version,<br/>gepusht, PR gegen main"] --> B["./scripts/freigabe-pruefen.ps1"]
    B --> C{"G1, G2, G6, G7<br/>bestanden?"}
    C -- "nein" --> F["Fehler beheben,<br/>erneut prüfen"] --> B
    C -- "ja" --> D["./scripts/vorschau.ps1<br/>Bernd sichtet lokal"]
    D --> E["Bernd füllt<br/>reports/SICHTUNG-vX.YY.md aus"]
    E --> B2["./scripts/freigabe-pruefen.ps1<br/>wertet die Sichtung aus"]
    B2 --> G{"G8 offen<br/>(nicht gesperrt)?"}
    G -- "nein" --> F
    G -- "ja" --> H["Bernd erteilt G8<br/>als PR-Kommentar"]
    H --> I["Merge, Admin-Bereich,<br/>ggf. FTP (docs/NEUE-GESCHICHTE.md)"]
```

### 1. Freigabeprüfung

Im Projektordner auf dem Feature-Branch:

```powershell
./scripts/freigabe-pruefen.ps1
```

Das Skript schreibt `reports/FREIGABE-vX.YY.md` (Tabelle Tor, Ergebnis, Nachweis und alle Einzelprüfungen) und legt beim ersten Lauf `reports/SICHTUNG-vX.YY.md` an. Die Version kommt aus dem Deckblatt von `source/fahrt-zum-kunden.html`. `reports/` ist in `.gitignore` eingetragen; die Berichte bleiben lokal und werden nicht in `main` committet. Exit-Code 1 bedeutet: mindestens eine automatische Prüfung nicht bestanden. Exit-Code 0 bedeutet **nicht** Freigabe.

Wichtige Schalter:

- `-Projekt <Pfad>`: prüft einen anderen Worktree, z. B. einen Release-Zweig, ohne dort etwas zu ändern (dann zusätzlich `-AusgabeOrdner` außerhalb dieses Worktrees angeben).
- `-AudioOrdner <Pfad>`: Ordner mit den lokalen Podcast-MP3, falls sie nicht unter `assets/audio` liegen.
- `-Paket <Pfad>`: Upload-Paket aus `scripts/build-upload.ps1`, und zwar das ZIP. Wird ein Ordner übergeben, prüft das Skript das gleichnamige ZIP daneben (`<Ordner>.zip`), nicht den Inhalt des Ordners; fehlt das ZIP, bleibt die Paketprüfung offen und G8 gesperrt (Entscheidung des Product Owners, 27.11.2026). Ohne Angabe nimmt das Skript das jüngste `output/ftp/relingit-upload-vX.YY-*.zip` der geprüften Version. Ist das Paket ohne Audio gebaut (Name endet auf `-ohne-audio` oder `UPLOAD-MANIFEST.txt` enthält „Ohne Audio:“), ist die MP3-Prüfung in G6 **nicht zutreffend** (Entscheidung Bernd, 10.11.2026): Die Live-MP3 bleiben beim Upload unverändert. Enthält ein so gekennzeichnetes Paket doch MP3, ist die Prüfung nicht bestanden. Bei einem Paket mit Audio oder ohne Paket werden die lokalen MP3 wie bisher gegen `SHA256SUMS.txt` geprüft. Ein ZIP prüft das Skript zusätzlich mit `scripts/pruefe-paket.ps1` gegen sein Manifest (R68); ein Baum-Vergleich mit einem Commit gehört nicht dazu.
- `-Standards <Pfad>`: Übersicht der Standards-Familie (`data/standards.yaml`) für den Abgleich mit der Faktenliste des Anhangs. Standard ist `../uebersicht` neben dem Projektordner. Fehlt sie, bleibt G1 offen und G8 gesperrt ([ANHANG-PRUEFUNG.md](ANHANG-PRUEFUNG.md)).
- `-OhnePester`, `-OhneGh`: Teilprüfungen auslassen; das betroffene Tor ist dann offen, nie bestanden.

### 2. Lokale Vorschau

```powershell
./scripts/vorschau.ps1            # Port 8043, öffnet index.html
./scripts/vorschau.ps1 -Port 8100 -Pdf
```

Das Skript kopiert die öffentlichen Dateien (Paketliste `Get-PaketDateien` aus `scripts/gemeinsam.ps1`, dieselbe wie für `scripts/build-upload.ps1`) in einen temporären Ordner außerhalb des Repositorys, schaltet in der Kopie Supabase ab (die Seiten zeigen die lokale Rückfallfassung dieses Zweigs), startet `python -m http.server` ausschließlich auf `127.0.0.1` und öffnet die Startseite. Strg+C beendet den Server und löscht die Kopie. Kein FTP, keine Zugangsdaten, kein Netzwerkzugriff außer dem lokalen Server. Ohne lokale MP3 zeigt der Podcast-Player nur die Darstellung.

### 3. Sichtung

Bernd trägt in `reports/SICHTUNG-vX.YY.md` je Prüfpunkt **Ja** oder **Nein** ein, bei Nein mit Bemerkung. Breiten stellt man im Browser über die Entwicklerwerkzeuge ein (Strg+Umschalt+I, dann Strg+Umschalt+M). Das Skript überschreibt eine vorhandene Sichtungsliste nie; ein erneuter Lauf wertet sie aus. Die Liste ist der Nachweis für G3, G4 und G5.

Beim Anlegen nimmt das Skript neben den festen Punkten (W01 bis W18, P01 bis P06, I01 und I02) weitere Bereiche auf, soweit sie im geprüften Stand vorhanden sind; fehlt ein Bereich, entfällt sein Punkt:

- Trailer (Abschnitt `trailer` in `index.html`), `buch.html`, `ueber.html`, `geschichten/index.html`, `werkstatt.html`, `systemlandschaft.html`, `ringbuch/index.html` und eine Einzelseite unter `geschichten/`: je in 390, 768 und 1280 px. Eine zweite Einzelseite nur in 1280 px.
- Jede Podcast-Folge aus `assets/audio/SHA256SUMS.txt`: Player, Download und Quellenangabe (G4, 1280 px) und „ganz angehört“ (G5). Ist eine Folge unverändert (gleiche SHA-256 wie bei der früheren Sichtung), genügt bei G5 **Ja** mit der Version dieser Sichtung in der Bemerkung; neue und geänderte Folgen werden ganz angehört (Entscheidung Product Owner 25.12.2026).
- Anhang: die Punkte aus `urteil` in `docs/anhang-fakten.json` (G5). Fehlt einer davon in einer vorhandenen oder von Hand vorbereiteten Liste, bleibt G8 gesperrt; dann die Zeile nachtragen.

Auswertung (R78): Das Skript liest die Spalten **Tor** und **Ergebnis** je Tabelle aus deren Kopfzeile (erste Zelle „Nr“, oder eine Zeile, die Tor nicht vorn und Ergebnis nennt). Eine von Hand vorbereitete Liste darf deshalb andere oder zusätzliche Spalten haben (zum Beispiel „Stelle“ statt „Breite“ wie in v1.39). Hilfstabellen ohne Spalte Ergebnis, etwa Seitenverweise, zählen nicht. Steht ein Prüfpunkt mit Tor G3 bis G5 in einer Tabelle ohne Spalte Ergebnis oder fehlt ihm die Ergebniszelle, gilt er als **unlesbar** und sperrt G8 wie ein leerer Punkt. Hat eine Tabelle die Spalte Ergebnis und beginnt ihr Kopf mit „Nr“ oder nennt er auch die Spalte Tor (nicht als erste), zählt jede Datenzeile, gleich wie ihre Nummer aussieht, und muss in der Spalte **Tor** genau G3, G4 oder G5 nennen; sonst sperrt sie G8. Außerhalb solcher Tabellen sperrt eine Zeile mit Prüfnummer (wie W01), in der eine Zelle mit G3, G4 oder G5 beginnt oder „Nein“ lautet. Nicht erkannt wird dort eine Zeile ohne Prüfnummer oder ohne Tor und „Nein“. Fettschrift und Tabellen ohne führende Pipe werden mitgelesen.

Der Download-Link des Handouts liegt auf der Startseite (Abschnitt Handout) und auf `handout-pdf.html`, nicht auf `handout.html`; die Punkte W07 bis W09 prüfen das so (Entscheidung des Product Owners, 24.11.2026).

#### Sichtung am Handy

```powershell
./scripts/vorschau.ps1 -WlanAdresse <WLAN-Adresse dieses Rechners>
```

Die Adresse zeigt `ipconfig` beim WLAN-Adapter als „IPv4-Adresse“; das Skript rät sie nicht. Erlaubt sind nur private IPv4-Adressen, 0.0.0.0 und öffentliche Adressen lehnt es ab. Die echte Adresse gehört in keine Datei des Repositorys.

1. Handy ins selbe WLAN, nicht ins Gastnetz, VPN am Handy aus. Nur im eigenen WLAN starten: Solange die Vorschau läuft, kann sie jedes Gerät in diesem Netz öffnen.
2. Die vom Skript genannte Adresse mit `http://` eintippen. „Nicht sicher“ in der Adresszeile ist hier normal.
3. Fragt Windows, ob Python zugelassen werden soll: nur private Netzwerke zulassen, nicht abbrechen. Lädt die Seite nicht, die Firewall nicht abschalten, sondern die Ursache klären.

In dieser Betriebsart liefert `scripts/vorschau-server.py` die Kopie aus, mit den Kopfzeilen aus `.htaccess` (ohne HSTS) und mit Teilabrufen, damit Ton und Video auch in Safari spielen. Supabase ist immer abgeschaltet. Nach der Sichtung mit Strg+C beenden; spätestens nach 120 Minuten endet der Server von selbst. Wird das Terminalfenster geschlossen oder der Prozess hart beendet, endet der Server ebenfalls, aber die Kopie `relingit-vorschau-…` im Temp-Verzeichnis kann liegen bleiben; dann von Hand löschen. Nicht prüfbar sind hier die Anmeldung, das Absenden einer Rückmeldung, die Umleitung auf HTTPS und die Installation des Ringbuchs als App.

### 4. Freigabe G8

Ist G8 im Freigabebericht **offen** (nicht gesperrt), erteilt Bernd die Freigabe als Kommentar im Pull Request, z. B. „Freigabe G8 v1.38: ja“, und hängt Freigabebericht und Sichtungsliste an oder fasst sie zusammen. Danach folgen Merge und Veröffentlichung nach [NEUE-GESCHICHTE.md](NEUE-GESCHICHTE.md).

### 5. Nach dem Upload

Die Upload-Checkliste folgt der Vorlage [vorlagen/UPLOAD-CHECKLISTE.md](vorlagen/UPLOAD-CHECKLISTE.md) mit den Sollwerten aus `./scripts/live-pruefen.ps1 -NurSollwerte`. Nach FTP und Admin-Bereich prüft `./scripts/publish-release.ps1 -NurPruefen` nur lesend, ob `story_release`, der Speicher `story/current` sowie auf dem Webspace `index.html`, `assets/js/app.js`, die statischen Seiten und alle Einzelseiten unter `geschichten/` (ohne Rückfallwerte) dem Stand von `main` entsprechen (Exit 0). Weitere Webspace-Dateien (CSS, Bilder, Schriften, Audio, übrige HTML-Seiten) vergleicht diese Prüfung nicht; das übernimmt nach jedem FTP-Upload `./scripts/pruefe-upload-https.ps1` (Aufruf in der Upload-Checkliste, Schritt 1b). Erst danach wird getaggt. Liegt auf `main` schon eine neue öffentliche Datei, die erst mit der nächsten Veröffentlichung hochgeladen wird, endet die Prüfung mit Exit 2 (erwarteter Fehlalarm); dann gegen den Arbeitsbaum des letzten Tags prüfen. Einzelheiten: [SUPABASE-BETRIEB.md](SUPABASE-BETRIEB.md).
