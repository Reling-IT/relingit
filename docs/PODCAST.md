# Podcast „Die Geschichte zum Hören“

Die Landingpage (`index.html`, Abschnitt `#podcast`) bindet drei KI-generierte
Audio-Zusammenfassungen zum Stand v1.43 und ein Cover-Bild ein. Die Dateien
werden vom DomainFactory-Webspace ausgeliefert (siehe `datenschutz.html`,
Abschnitt 4).

## Dateien

Die MP3 werden wegen ihrer Größe nicht versioniert; `.gitignore` schließt
`assets/audio/*.mp3` aus. Versioniert sind seit R36:

- `assets/audio/SHA256SUMS.txt`: Prüfsummen und Größen in Byte der MP3
  (Format von `sha256sum`, Größen als Kommentarzeilen `# groesse <Byte> <Datei>`),
- `assets/img/reling-it-podcast-cover.png`: das Cover (Freigabe Bernd, 07.11.2026).

### Reihe v1.43 (seit Dezember 2026)

Entscheidung des Product Owners vom 18.12.2026: Die drei neuen Folgen ersetzen
die vier Folgen von Oktober 2026; die alten bleiben im Release
`podcast-2026-10` erhalten (siehe [Sicherung](#sicherung-github-release)).

| Folge | Datei (Einbindungspfad) | Größe | SHA-256 |
|---|---|---|---|
| 01 Echte KI-Praxis statt Hollywood-Hype (18:08) | `assets/audio/v1-43-01-ki-praxis-statt-hype.mp3` | 17 413 059 B (16,6 MiB) | `55ad7d401c41c41fc960a719e6e9874a9b3fd2a4389661ec61b605d7ac80bef4` |
| 02 Ein vergessener Klick zerstört den KI-Kontext (14:03) | `assets/audio/v1-43-02-vergessener-klick.mp3` | 13 493 438 B (12,9 MiB) | `595d3ea9967afe0a87c0ff0b3f84f8ba0e5c13e70e0c7c39bde2020090150246` |
| 03 Die gefährliche Illusion grüner IT-Haken (14:21) | `assets/audio/v1-43-03-gruene-haken.mp3` | 13 782 248 B (13,1 MiB) | `a0492bcce0845d8251e54200567c1f53f08a7d85d7973d6428bfb02cdfdee439` |
| Cover | `assets/img/reling-it-podcast-cover.png` | 1 005 947 B | `6068294ea84e215e20d265d949b32d01f024cd4d9a7cbfee832b9d4be28d9edd` |

Quelle: NotebookLM-Export als M4A (AAC, 44,1 kHz, mono, rund 98 kbit/s) vom 18.12.2026, mit ffmpeg (libmp3lame) nach MP3 mit 128 kbit/s mono umgewandelt, Metadaten entfernt; Dauer per ffprobe, abgerundet. Größe und Prüfsumme gelten für die Fassung vom 19.12.2026, aus denselben M4A lokal neu umgewandelt (ffmpeg 9.1: `-map 0:a:0 -vn -map_metadata -1 -map_chapters -1 -c:a libmp3lame -b:a 128k -ac 1 -ar 44100`). Sie ersetzt die Fassung vom 18.12.2026 aus der Ablage im Claude-Projekt; diese trägt zusätzlich ein C2PA-Herkunftsmanifest (ID3-Rahmen GEOB, rund 5,8 KB) und passt nicht zu den Prüfsummen. Andere ffmpeg-Versionen können andere Bytes erzeugen: für den Paketbau genau diese Dateien verwenden (`assets/audio/` im Arbeitsklon, später Release `podcast-2026-12`). Die Seite nennt Dezimal-MB. Beim Upload der Reihe v1.43 die vier alten MP3
auf dem Server löschen (siehe Upload-Checkliste); danach
`pruefe-podcast-live.ps1` ausführen.

### Frühere Reihe (Oktober 2026, Archiv)

| Folge | Datei | Größe | SHA-256 |
|---|---|---|---|
| 01 KI als Beifahrer im IT-Systemhaus (11:44) | `ki-als-beifahrer-im-it-systemhaus.mp3` | 11 262 465 B | `4098a1416ca256dbc518c7786b0909b1bc63be9ab63ebdbfbe8150d2029accff` |
| 02 Vom manuellen Logbuch zum KI-gestützten Ticketsystem (19:23) | `vom-logbuch-zum-ki-ticketsystem.mp3` | 18 608 515 B | `9e4e409963d969474096da0f236b2c6094b15284a45da43277dff62895df2bad` |
| 03 Warum KI im Systemhaus nicht lenken darf (23:10) | `warum-ki-nicht-lenken-darf.mp3` | 22 233 475 B | `63091782bf2d8c62020fc69a2746887cdb7fbb136b1c4006be23f2f793ade844` |
| 04 Ein Roman als Blaupause für verantwortungsvolle KI (23:02) | `roman-als-ki-blaupause.mp3` | 22 118 537 B | `816100ff810bcbcef4dd965f0ceb1bcecd1f8de12064f7c02d25968a6b2d9f30` |

Quelle der Werte: Bericht R23 vom 07.11.2026, gegengeprüft in R36 am 08.11.2026.

Prüfen lokal (Git Bash bzw. PowerShell):

```sh
cd assets/audio && sha256sum -c SHA256SUMS.txt
```

```powershell
Get-FileHash -Algorithm SHA256 assets/audio/*.mp3
```

Prüfen live, ohne Download (HTTP HEAD, vergleicht `Content-Length` mit den
Größen aus `SHA256SUMS.txt`; nur lesend, kein FTP):

```powershell
./scripts/pruefe-podcast-live.ps1           # echte HEAD-Anfragen
./scripts/pruefe-podcast-live.ps1 -Trocken  # nur geplante Anfragen anzeigen
```

## Ablageort

- Arbeitsstand der MP3: `C:\Users\bmarn\OneDrive\HTML\reling it\assets\audio\`
  (am 29.11.2026 geprüft: alle vier gleich `SHA256SUMS.txt`; die
  OneDrive-Synchronisation wurde nicht geprüft)
- Cover: versioniert im Repository unter
  `assets/img/reling-it-podcast-cover.png`. Im OneDrive-Ordner lag es am
  29.11.2026 nicht, ebenso wenig die frühere Paketkopie
  `output/ftp/relingit-upload-v1.37-2026-09-05-podcast/`.
- Unabhängige Kopie: GitHub-Release, siehe
  [Sicherung](#sicherung-github-release)
- Live: `https://berndmarnau.de/relingit/assets/audio/<datei>.mp3`

Für einen Paketbau mit Audio aus einem anderen Klon die MP3 an die oben
genannten Einbindungspfade kopieren.

## Verhalten der Skripte

- `scripts/ci-check.ps1`: Fehlen die MP3 (immer in GitHub Actions), meldet
  die Prüfung einen Hinweis und keinen Fehler. Die Verweisprüfung überspringt
  nur genau diese vier Pfade in `index.html` und nur dann, wenn sie fehlen.
  Sind die MP3 vorhanden, prüft sie MP3-Kennung und Größe gegen
  `SHA256SUMS.txt`. Immer Pflicht: das Cover (PNG-Kennung), eine
  `SHA256SUMS.txt` mit Prüfsumme und Größe für genau die MP3 der Reihe, die
  Einbindung aller MP3 und des Covers in `index.html` und die sichtbare
  Quellenangabe „Google Gemini Notebook (früher NotebookLM)“ und „KI-generiert“
  (`p.source-note` im Abschnitt `#podcast`; eine Nennung an anderer Stelle zählt nicht).
  Der alte Name darf in `index.html` nur im Zusatz „früher NotebookLM“ stehen.
- `scripts/ci-check.ps1`, Abschnitt `#podcast` (seit v1.43): je MP3 aus
  `SHA256SUMS.txt` genau eine Karte mit Dauer („<m> Minuten <ss> Sekunden“),
  Download-Link auf dieselbe Datei und Größe in Dezimal-MB passend zur Byte-Zahl;
  die Bildunterschrift nennt die richtige Folgenzahl; keine MP3 außerhalb der
  Liste (alte Reihe), keine Platzhalter `{{…}}`, nicht der Begriff
  „Digitalgeschichte“. Tests: `tests/build-upload.Tests.ps1`.
- `scripts/build-upload.ps1` (und damit `publish-release.ps1`): bricht ab,
  bevor ein Paketordner angelegt wird, wenn eine MP3 fehlt oder ihre SHA-256
  nicht zu `SHA256SUMS.txt` passt. Ein FTP-Paket ohne Podcast kann so nicht
  unbemerkt entstehen.
- `-OhneAudio` (bei `build-upload.ps1` und `publish-release.ps1`): Für
  Textkorrekturen ohne neue Folgen. Die MP3 werden weder verlangt noch in ZIP
  und Manifest aufgenommen, der Paketname endet auf `-ohne-audio`, das Manifest
  trägt den Hinweis „Ohne Audio“. Beim Upload die Live-MP3 auf dem Server nicht
  löschen; danach `pruefe-podcast-live.ps1` ausführen.

## Regel für neue Folgen

Den Podcast nur neu erzeugen, wenn der Erzähltext geändert wurde. Dann:

1. Neue MP3 an den Einbindungspfad legen (gleicher Name oder neuer Name plus
   Anpassung in `index.html`, `ci-check.ps1`, `scripts/gemeinsam.ps1`
   (Paketliste `Get-PaketDateien`) und `tests/TestHelfer.ps1`).
2. Größe, Dauer und SHA-256 in dieser Datei, in `assets/audio/SHA256SUMS.txt`
   und in `index.html` (Dezimal-MB) nachtragen.
3. Zusätzliche Sicherung außerhalb von OneDrive anlegen (Vorschlag siehe unten).

## Werkzeug

Entscheidung des Owners vom 07.11.2026: Der Podcast wird mit **Google NotebookLM**
erzeugt.

Entscheidung des Owners vom 27.12.2026: Google hat NotebookLM im Juli 2026 umbenannt.
Ab v1.45 steht überall **„Google Gemini Notebook (früher NotebookLM)“**. `datenschutz.html`, `index.html`, `werkstatt.html`, `ci-check.ps1`, `docs/NEUE-GESCHICHTE.md` §6
und `docs/vorlagen/EINBAU-CHECKLISTE.md` nennen einheitlich dieses Werkzeug. Bei einem
Wechsel müssen Datenschutz, Quellenangabe, FAQ und die Prüfung in `ci-check.ps1`
gemeinsam angepasst werden.

## Sicherung (GitHub-Release)

Freigabe des Owners vom 07.11.2026 (Auftrag R35, Variante C aus Bericht R23).
Unabhängige Kopie außerhalb von OneDrive:

- Release: [`podcast-2026-10`](https://github.com/Reling-IT/relingit/releases/tag/podcast-2026-10),
  angelegt am 08.11.2026, Tag auf Commit `1281bbe` (main), kein Prerelease.
- Assets: die vier MP3 der früheren Reihe und das Cover, Dateinamen wie in der Archivtabelle oben.
- Prüfsummenabgleich am 08.11.2026: Quelle im OneDrive, die Asset-Angaben bei
  GitHub (`digest`) und ein frischer Download per `gh release download` stimmen
  in Größe und SHA-256 für alle fünf Dateien mit der Tabelle oben überein.

Wiederherstellen und prüfen:

```powershell
gh release download podcast-2026-10 --repo Reling-IT/relingit --dir podcast
Get-FileHash -Algorithm SHA256 podcast/*
```

Die Dateien danach an die Einbindungspfade (`assets/audio/`, `assets/img/`)
kopieren. Neue Folge: neues Release (z. B. `podcast-JJJJ-MM`) mit eigener
Freigabe, das alte Release bleibt als Stand erhalten. Für die Reihe v1.43 ist
`podcast-2026-12` vorgesehen (anlegen erst nach Freigabe).
