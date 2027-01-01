# Prüfung des Anhangs in jeder Version

Der Anhang des Buchs, die Website und die Systemlandschaft machen Angaben zu denselben Dingen: Standards, Fachreports, Aufgaben von Navis und Lumen. Damit sie nicht auseinanderlaufen, gibt es eine gemeinsame Faktenliste, [anhang-fakten.json](anhang-fakten.json). Jede Version wird dagegen geprüft.

```mermaid
flowchart LR
    F["docs/anhang-fakten.json"] --> C["ci-check.ps1<br/>lokal, beim Paketbau, in der CI"]
    F --> G["freigabe-pruefen.ps1<br/>vor der Freigabe"]
    B["Buchfassung und alle<br/>öffentlichen Seiten"] --> C
    S["Standards-Übersicht<br/>(nur lokal lesbar)"] --> G
    C -- "Fehler" --> X["kein Paket, CI rot"]
    G -- "offen oder nicht bestanden" --> Y["G8 gesperrt"]
    G --> U["Sichtungsliste:<br/>Urteil durch einen Menschen"]
```

## Was automatisch läuft

`scripts/ci-check.ps1` prüft die Buchfassung und jede Seite aus `Get-PaketDateien`. Eine neue Seite, die dort steht, wird ohne weitere Pflege mitgeprüft. Gelesen werden auch Bildtexte (`alt`) und Seitenbeschreibungen, nicht aber die Versionshistorie, denn sie beschreibt frühere Stände.

| Angabe in der Faktenliste | Prüfung |
|---|---|
| `standards` | Anzahl, Kürzel und Namen; Liste im Anhang vollständig; Abgleich für diese Version bestätigt |
| `fachreports` | Anzahl auf allen Seiten |
| `verbotene_aussagen` | Ein Satz, auf den `muster` passt und `ausser` nicht, ist ein Fehler |
| `pflichtaussagen` | `muster` muss im genannten Abschnitt des Buchs stehen |
| `bilder` | SHA-256 und Abschnitt jedes Bilds im Anhang, auch direkt eingebetteter SVG-Grafiken; ein neues, vertauschtes oder geändertes Bild fällt auf, bis es angesehen und eingetragen ist |
| `urteil` | Punkte für die Sichtungsliste (Tor G5) |
| `bekannte_abweichungen` | Geduldet bis unterhalb von `offen_bis`, ab dieser Version ein Fehler |

## Was die CI nicht kann

- **Standards.** Die Repositories der Standards sind privat, die CI dieses öffentlichen Repositorys liest sie nicht. Ein Zugangsschlüssel wird dafür nicht hinterlegt. Stattdessen vergleicht `freigabe-pruefen.ps1` lokal mit der Übersicht; ohne sie bleibt G1 offen und G8 gesperrt. Die CI verlangt nur, dass `abgeglichen_fuer_version` zur Buchfassung passt.
- **Bilder und Sinn.** Ob ein Bild zum Text passt, entscheidet ein Mensch. Die Punkte aus `urteil` stehen in der Sichtungsliste. Fehlt einer oder ist er leer, bleibt G8 gesperrt, auch bei einer von Hand vorbereiteten Liste.
- **Neue Fehler in anderen Worten.** Die Muster erkennen bekannte falsche Aussagen. Eine neue gehört nach dem Fund in die Faktenliste.

## Schritte je Version

1. Arbeitskopie der Standards-Übersicht aktualisieren (`git pull`).
2. Neue Buchfassung vor der Übernahme prüfen:

   ```powershell
   ./scripts/anhang-pruefen.ps1 -Buch <Pfad>\fahrt-zum-kunden.html -Standards <Pfad>\uebersicht\data\standards.yaml
   ```

3. Weicht die Übersicht ab: Faktenliste und Text anpassen. Passt sie: `abgeglichen_am` und `abgeglichen_fuer_version` setzen.
4. Gemeldete Abweichungen beheben und ihren Eintrag in `bekannte_abweichungen` löschen. `offen_bis` nur mit Entscheidung des Product Owners verschieben.
5. Neue oder geänderte Bilder ansehen und mit SHA-256 eintragen.
6. Freigabeprüfung mit demselben Pfad ausführen. Ohne `-Standards` wird nur unter `../uebersicht` gesucht; liegt die Übersicht woanders, bleibt G1 offen. Der Pfad gehört deshalb in jeden Auftrag zum Paketbau.

   ```powershell
   ./scripts/freigabe-pruefen.ps1 -Standards <Pfad>\uebersicht\data\standards.yaml
   ```

Die Faktenliste ist öffentlich. Sie enthält nur Angaben, die im Buch stehen oder für die nächste Fassung freigegeben sind, keine internen Dateinamen, Stände oder Verweise.
