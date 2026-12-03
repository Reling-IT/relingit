# R114: Pflichtprüfung „Buch rendern und Layout prüfen“ auch auf main (relingit-intern)

Stand: 03.12.2026. Rolle: KI-Sitzung (Claude Code). Auftrag: `ops/queue`, `queue/R114.yaml`.

## Ergebnis

- Entwurfs-PR `Reling-IT/relingit-intern#5`, Zweig `auftrag-R114-pflichtpruefung-main`, Head 6e02667, Commit signiert.
- `.github/workflows/ci.yml` aus `release/p1`, mit gleichem Job-Namen. Neuer Schritt „Buch im Stand suchen“: Fehlt `buch/fahrt-zum-kunden.html`, werden die weiteren Schritte übersprungen, und der Job endet grün mit dem Hinweis „Rendern übersprungen“. Sonst rendert er wie bisher.
- `werkzeuge/rendern.py` ist nicht mitgenommen, weil der Job es auf `main` nicht braucht. Branchschutz, Rechte (`contents: read`) und SHA-Pins sind unverändert.
- Prüfung an #5: grün, Lauf 47031791945 (Schritte 4 bis 11 übersprungen).

## Zweitprüfung

Ein Unteragent mit eigenem Kontext hat am Head 6e02667 geprüft: kein Muss, kein Soll, fünf Hinweise. Das Ergebnis steht als Kommentar in #5.

## Offen (nach dem Merge durch den Product Owner)

1. `relingit-intern#4` mit update-branch nachziehen. Wegen `strict` genügt ein Re-run nicht. Danach muss die Prüfung grün sein.
2. `release/p1` (#2) nachziehen: Der Add/Add-Konflikt in `ci.yml` wird mit der Fassung von `main` aufgelöst, danach muss `git diff origin/main -- .github/workflows/ci.yml` leer sein. Am neuen Head einen Renderlauf belegen (88 Seiten, Layoutcheck grün).

## Vorschläge und Ideen (Claude)

- Sobald das Buch auf `main` liegt oder auf Zweigen `release/**`, soll ein fehlendes Buch die Prüfung rot machen statt sie zu überspringen (Hinweis 1 der Zweitprüfung).
