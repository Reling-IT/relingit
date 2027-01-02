# Ringbuch für das Handy

Seit v1.45 gibt es die Geschichten aus Teil 1 auch als Ringbuch zum Umblättern: `ringbuch/index.html`, Einstieg im Kasten „Lesen“ der Startseite. Die Seite ist für das Handy gemacht und lässt sich dort auf den Startbildschirm legen. Teil 2 und Anhang stehen im Inhaltsverzeichnis unter den Geschichten, am Ende einer Geschichte außerdem ein Verweis auf den passenden Abschnitt. Sie öffnen sich wie die Systemlandschaft (`systemlandschaft.html`) in einem Fenster über dem Ringbuch. Das letzte Blatt verweist auf das ganze Buch (`buch.html`).

## Aufbau

| Datei | Zweck | Pflege |
|---|---|---|
| `ringbuch/index.html` | Text aller Geschichten, wortgleich aus der Buchfassung | erzeugt, nie von Hand ändern |
| `ringbuch/ringbuch.js` | teilt den Text in Seiten für den jeweiligen Bildschirm, blättert, erzeugt das Papiergeräusch | von Hand |
| `ringbuch/ringbuch.css` | Gestaltung, Schriften aus `assets/fonts` | von Hand |
| `ringbuch/manifest.json`, `icon-*.png` | Name und Symbol auf dem Startbildschirm | von Hand |
| `scripts/web/ringbuch/vorlage.html.txt` | Gerüst der Seite | von Hand |
| `scripts/web/ringbuch/bilder/kap-<kennung>.svg` | Szenenbilder in Handyfassung | von Hand |

Der Ablauf:

```mermaid
flowchart LR
  B[story/current/fahrt-zum-kunden.html] --> G[scripts/web/build_ringbuch.py]
  V[Vorlage und Szenenbilder] --> G
  G --> I[ringbuch/index.html]
  I --> J[ringbuch.js bildet Seiten je Bildschirm]
```

## Regeln

- Der Generator vergleicht jeden Text mit der Buchfassung und bricht bei einer Abweichung ab.
- Beschriftungen in einem Szenenbild der Handyfassung müssen im Szenenbild der Buchfassung vorkommen. Fehlt eine Handyfassung, nimmt der Generator das Buchbild in hellen Farben und gibt einen Hinweis aus.
- Die Nummern (Register.Geschichte, zum Beispiel 4.4) sind fest. Eine vergebene Nummer wird nicht neu belegt.
- Keine Bibliothek, keine fremden Server, keine Cookies. Im Browser gemerkt (Local Storage) werden nur `ringbuch-ton`, `ringbuch-laut`, `ringbuch-schrift` und `ringbuch-stelle`, jeweils erst nach einer Wahl im Menü. Die Lesestelle wird nur bei eingeschaltetem Schalter „Lesestelle merken“ gespeichert (anfangs aus); beim Ausschalten wird der Eintrag gelöscht. Kommt etwas dazu, `datenschutz.html` prüfen.
- Die Seite trägt `noindex`; Suchmaschinen sollen `buch.html` und die Einzelseiten zeigen ([AUFFINDBARKEIT.md](AUFFINDBARKEIT.md)).
- Ohne JavaScript ist die Seite ein langer, lesbarer Text.
- Wer im Gerät „Bewegung reduzieren“ eingestellt hat, sieht den Seitenwechsel ohne Bewegung.

## Fenster für Anhang und Systemlandschaft

- Das Fenster zeigt die vorhandenen Seiten der Webseite (`geschichten/<kennung>.html`, `systemlandschaft.html`) in einem `iframe`. `ringbuch.js` blendet dort Kopf und Fuß aus. Die Content-Security-Policy erlaubt das nur für Seiten derselben Domain (`frame-src 'self'`, `frame-ancestors 'self'`).
- Die Zurück-Taste, Escape und der Knopf schließen das Fenster; die Ringbuchseite bleibt. Dafür entsteht beim Öffnen ein Eintrag im Browserverlauf, der beim Schließen wieder entfällt. Die Vorwärts-Taste öffnet ein geschlossenes Fenster nicht wieder. Links im Fenster ersetzen die Seite ohne eigenen Eintrag.
- Ein Link auf eine Geschichte schließt das Fenster und öffnet sie im Ringbuch. Ist sie dort schon aufgeschlagen, bleibt die Seite stehen. Links zu anderen Seiten öffnen sich in einem neuen Tab.
- Fehlt die Seite oder das Netz, steht im Fenster ein Hinweis mit Link. Erkannt wird das am fehlenden `<main>`; jede Seite im Fenster braucht eines.
- Die Liste erzeugt `build_ringbuch.py` aus der Buchfassung. Ein neuer Abschnitt erscheint von selbst; was fehlen soll, steht in `OHNE_ANHANG` (die Versionshistorie).
- Verweise aus einer Geschichte auf eine Stelle der Systemlandschaft stehen in `LANDSCHAFT`.
- Mit gedrückter Strg-Taste sind es gewöhnliche Links. Ohne JavaScript gilt das für die Verweise am Ende der Geschichten; das Menü mit der Liste zum Anhang ist dann ausgeblendet.

## Neue Geschichte

1. In `scripts/web/build_ringbuch.py` die Kennung (Kapitel-ID ohne `kap-`) in `REGISTER` am Ende ihres Registers eintragen.
2. Empfohlen: Szenenbild als `scripts/web/ringbuch/bilder/kap-<kennung>.svg` zeichnen, 420 Einheiten breit, Schrift ab Größe 19, damit sie auf dem Handy lesbar bleibt.
3. Gibt es einen passenden Abschnitt in Teil 2 oder im Anhang, ihn in `BEZUG` eintragen. Der Verweis steht dann als „Realer Bezug dazu“ am Ende der Geschichte und öffnet die Einzelseite unter `geschichten/` im Fenster.
4. `scripts/publish-release.ps1` erzeugt die Seite mit der neuen Buchfassung. Fehlt die Nummer, bricht es ab, bevor `story/current` ersetzt wird.

Nur neu erzeugen: `python scripts/web/build_ringbuch.py`.

## Prüfung

`scripts/ci-check.ps1` vergleicht die Seite mit der Buchfassung (`--pruefen`), `tests/ringbuch.Tests.ps1` prüft Inhalt, Paketliste und Einstieg. Von Hand auf einem echten Handy: wischen, tippen, Schriftgröße ändern, Ton und Lautstärke, „Lesestelle merken“ einschalten und Seite neu laden (Lesestelle bleibt), Inhaltsverzeichnis, einen Abschnitt aus dem Anhang und die Systemlandschaft öffnen und mit Knopf und Zurück-Taste schließen.
