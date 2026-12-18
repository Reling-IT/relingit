---
titel: 'R123: Freigabenachweis für das Paket 92667C01 (Stand f7baa7f)'
datum: 2026-12-18
auftrag: R123 (ops/queue, queue/R123.yaml)
---

# R123: Freigabenachweis Paket v1.43 (92667C01…E9D9, Stand f7baa7f)

Rolle: KI-Sitzung, Auftrag des Product Owners im Chat vom 18.12.2026. Ich habe nur gelesen: kein Upload, kein Tag, kein Merge und keine Änderung am Paketinhalt. G3, G4, G5 und G8 setzt nur der Product Owner.

## Bezug zum Probelauf

Als „Probelauf-Auftrag“ lese ich R107 (`queue/R107.yaml`, Einträge vom 07.12. und 08.12.2026); das ist Auslegung. Was R107 und die übrigen genannten Stellen schon belegen, wiederhole ich hier nicht:
- lokaler Probelauf, bestanden am 08.12.2026, soweit lokal möglich;
- Sichtung G3 bis G5 durch den Product Owner am 09.12.2026 (in R107 als Termin genannt);
- G8 für v1.43 im [PR #77 Geschichte v1.43](https://github.com/Reling-IT/relingit/pull/77);
- Paketbau und Paketprüfung für f7baa7f in der Upload-Checkliste v1.43 (ops/reports), Zeilen „Prüfung“ und „Freigabe“;
- Sichtung des Pakets am 17.12.2026 durch den Product Owner ohne Befunde (Tagesbericht 17.12.).

Der Probelauf vom 08.12. und G8 in PR #77 betreffen einen älteren Stand. Seit G8 in PR #77 sind dazugekommen: die Hinweiskarte ([PR #83 Startseite: Hinweiskarte „Neu bei Reling IT“ (P1)](https://github.com/Reling-IT/relingit/pull/83)), ihre Nachbesserung ([PR #85 Hinweiskarte: Schließen unter älterem Safari, Fokus nach Mausklick](https://github.com/Reling-IT/relingit/pull/85)) und der Dezember-Trailer ([PR #100 Startseite: Dezember-Trailer mit Player im eigenen Abschnitt](https://github.com/Reling-IT/relingit/pull/100)). Keiner der drei hat einen G8-Kommentar.

## Vorgehen

- Worktree auf f7baa7f (Squash von PR #100) außerhalb des Arbeitsklons. Im Arbeitsklon (`main` c4c22fa) zeigte `git status` keine Änderungen.
- `./scripts/freigabe-pruefen.ps1 -Projekt <Worktree f7baa7f> -AusgabeOrdner <Ordner> -Paket output\ftp\relingit-upload-v1.43-2026-12-09-f7baa7f-ohne-audio.zip`. Der Ausgabeordner liegt außerhalb des Worktrees, im ignorierten Ordner `output\` des Arbeitsklons. `FREIGABE-v1.43.md` und `SICHTUNG-v1.43.md` bleiben lokal, wie der Auftrag es vorsieht.
- Der erste Lauf am 18.12.2026 um 04:32 hat die Sichtungsliste angelegt. Danach habe ich sie für Tor G4 um W19 bis W21 ergänzt: Startseite, Abschnitt `#trailer` in 390, 768 und 1280 px; Poster sichtbar, Abspielen erst nach Klick, kein Überlauf. Die Tabelle unten beruht auf der erneuten Auswertung um 04:40. Beide Läufe endeten laut Konsolenausgabe mit Exit 1 (G7).

## Tore

In der Spalte „Skript“ steht der Befund von `freigabe-pruefen.ps1` wörtlich. Die Spalte „Auslegung“ ist meine Lesart nach `docs/FREIGABE.md` und dem Auftrag R123.

| Tor | Skript (04:40) | Auslegung | Beleg |
| --- | --- | --- | --- |
| G1 Code | bestanden | – | `ci-check.ps1` Exit 0; `node --check` für 6 Dateien ohne Fehler; `Invoke-Pester -Path tests` 113 von 113 |
| G2 Kommentare | offen (Review: „kein Feature-Branch“; Kopfkommentar bestanden) | Review nicht zutreffend auf `main`: PR #100 ist zusammengeführt und hat keinen Status „Änderungen angefordert“ (0 Reviews) | 15 Skripte unter `scripts/` mit Kopfkommentar; `gh pr view 100` |
| G3 Layout | offen | Product Owner | Sichtungsliste: 6 Punkte leer |
| G4 UI | offen | Product Owner | Sichtungsliste: 21 Punkte leer (W01 bis W21) |
| G5 Inhalt | offen | Product Owner | Sichtungsliste: 2 Punkte leer |
| G6 Lokal | bestanden | – | Paket SHA-256 `92667C011BE97F2DF1F8A74D6072F644979BFC7B4F3A4FDD61A27E5C8F43E9D9`, 43 Einträge, jede Datei gleich `UPLOAD-MANIFEST.txt` (`pruefe-paket.ps1` Exit 0); Podcast-MP3 nicht zutreffend (Paket ohne Audio); lokale Vorschau möglich |
| G7 Git | nicht bestanden („losgelöster Stand f7baa7f ohne passenden Remote-Zweig“) | nicht zutreffend: f7baa7f ist der Squash von PR #100 auf `main`, CI grün. Die Regel „Lauf auf `main`“ (`docs/FREIGABE.md`, R68) greift im Skript nicht, weil `main` inzwischen auf c4c22fa steht. Dort ist keine Paketdatei geändert. | `git status` sauber (bestanden) |
| G8 Freigabe | gesperrt („Voraussetzungen fehlen: G2 offen; G7 nicht bestanden; G3 Sichtung unvollständig (0 Nein, 6 leer); G4 Sichtung unvollständig (0 Nein, 21 leer); G5 Sichtung unvollständig (0 Nein, 2 leer)“) | Bleibt per Skript gesperrt, siehe unten | – |

## G8 für einen bereits zusammengeführten Stand

Laut `docs/FREIGABE.md` bleibt G8 auf `main` immer gesperrt, weil die Freigabe auf dem Feature-Zweig vor dem Merge erfolgt. Für den Stand f7baa7f kann das Skript G8 deshalb nicht öffnen, auch nicht nach ausgefüllter Sichtung. Den Nachweis „G8-Kommentar des Product Owners“ aus R123 erreicht das Skript also nicht von selbst. Der Product Owner entscheidet, wie G8 für das Paket erteilt wird.

Mein Vorschlag (Empfehlung): Der Product Owner trägt W19 bis W21 in die Sichtungsliste ein und setzt dann einen Kommentar in [PR #100](https://github.com/Reling-IT/relingit/pull/100). Darin nennt er die Abweichung von `docs/FREIGABE.md` und verweist auf diesen Bericht:

> Freigabe G8 v1.43, Paket 92667C01…E9D9 (f7baa7f): ja. Abweichung von docs/FREIGABE.md: G8 nach dem Merge für den Stand f7baa7f (neu seit G8 in PR #77: Hinweiskarte PR #83 und #85, Dezember-Trailer PR #100); G1 bis G7 laut R123-Bericht.

Den Kommentar setzt nur der Product Owner.

## Hinweis

[PR #100](https://github.com/Reling-IT/relingit/pull/100) hat keinen Kommentar zur Zweitprüfung. Die globale Empfehlung „Zweitprüfung vor jedem Merge“ ist dort nicht belegt. Das ist kein Tor nach `docs/FREIGABE.md`.
