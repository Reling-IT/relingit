---
titel: 'R100: Wege zum Sprachmodell mit EU-Bezug (nur lesend)'
datum: 2026-11-29
auftrag: R100
bearbeiter: 'Claude Code; Recherche durch Unteragenten mit eigenem Kontext'
---

# R100: Wege zum Sprachmodell mit EU-Bezug

Abruf aller Quellen am 29.11.2026. Keine Entscheidung, keine Empfehlung, kein Rechtsrat. „Unklar“ heißt: nicht belegt.

**Gegenprüfung:** Selbst nachgelesen hat die ausführende Sitzung nur Q1 (direkte API) und Q7 (Regionen auf `bedrock-mantle`). Alle übrigen Angaben stammen aus der Recherche des Unteragenten und sind nicht gegengeprüft. Quellen mit „A“ wurden nur als Werkzeug-Zusammenfassung gelesen.

## Überblick

| Weg | EU-Verarbeitung | Modelle mit EU-Bezug | Vertrag, Auftragsverarbeiter | Training, Speicherung |
|---|---|---|---|---|
| 1 Claude API direkt | Nein: Inferenz nur `us` oder `global`, Speicherort nur `us` | keine | Anthropic Ireland (Kunden im EWR), Anthropic-DPA | kein Training; Löschung in der Regel binnen 30 Tagen |
| 2a Bedrock In-Region | Ja, `eu-north-1` (Stockholm) und `eu-west-1` (Irland), Endpunkt `bedrock-mantle`; nicht Frankfurt | Opus 5, 4.8, 4.7; Sonnet 5; Haiku 4.5 | AWS-DPA, dazu Anthropic-Bedingungen (Zusammenspiel unklar) | kein Training; Speichermodus je Region |
| 2b Bedrock Geo EU | Ja, Routing innerhalb der EU-Zielregionen, auch ab Frankfurt | u. a. Opus 5.5, 5, 4.8, 4.7, 4.6; Sonnet 5.5, 5, 4.6; Haiku 5.5, 4.5 | wie 2a | wie 2a |
| 3 Google, Claude „Google managed“ | Ja: Multi-Region `eu`, ältere Modelle `europe-west1` | Claude 4.5 bis 5.5 und Fable | Google Cloud als Auftragsverarbeiter (CDPA); Anthropic-Bedingungen für die Modellnutzung | kein Training durch Google; Ausnahmen bei der Protokollierung |
| 4 Lokales Modell | Ort selbst bestimmt | offene Gewichte | Modelllizenz | selbst verantwortet |

**Vorbefund vom 27.11.2026:** „Direkte API ohne EU-Option“ ist bestätigt (Q1). „Bedrock nur Geo EU, nicht In-Region“ gilt so nicht: Für Frankfurt trifft es zu, für Stockholm und Irland gibt es In-Region über `bedrock-mantle` (Q7).

## 1. Claude API direkt

- `inference_geo` kennt nur `global` und `us`; Workspace-Geo (Speicherung) nur `us` (Q1).
- Vertragspartner im EWR, in der Schweiz und im Vereinigten Königreich ist Anthropic Ireland; kein Training mit Kundeninhalten; DPA einbezogen (Q3, Q4).
- Speicherung: Löschung binnen 30 Tagen mit Ausnahmen; Zero Data Retention auf Anfrage; markierte Inhalte länger; Fable- und Mythos-Modelle verlangen 30 Tage (Q2, Q5).

## 2. Amazon Bedrock

- In-Region: Verarbeitung vollständig in der gewählten Region (Q6, Q7). Für Opus 5.5, Sonnet 5.5 und Haiku 5.5 laut Recherche in keiner EU-Region In-Region (Q6). London liegt nicht in der EU.
- `bedrock-mantle` unterstützt unter anderem Files API, Batches und serverseitige Werkzeuge nicht (Q7).
- Geo EU: Kennung `eu.anthropic.…`; ab Frankfurt Ziele in Frankfurt, Stockholm, Mailand, Spanien, Irland, Paris (Q8). Ein- und Ausgaben können die Quellregion verlassen (Q9).
- Nicht an die EU gebunden: Fable-Modelle in EU-Regionen nur „Global“ (Q6).
- Vertrag: AWS Service Terms beziehen das AWS-DPA ein (Q12); AWS nennt zugleich Anthropic als Verkäufer mit Anthropic Commercial Terms (Q13).
- Kein Training und keine Weitergabe an Modellanbieter (Q14). Speichermodus je Konto und Region; Fable bis 30 Tage (Q10, Q11).

## 3. Google (Vertex AI heißt in der Dokumentation jetzt „Gemini Enterprise Agent Platform“)

- Multi-Region `eu`: Fable 5.2, 5.1, 5; Opus 5.5, 5, 4.8, 4.7; Sonnet 5.5, 5; Haiku 5.5 (Q15). `europe-west1`: Opus 4.6, Sonnet 4.6, Haiku 4.5.
- Der `eu`-Endpunkt deckt EU-Mitgliedstaaten ab, ohne Vereinigtes Königreich und Schweiz (Q16).
- Zwei Angebote: „Google managed“ und „Anthropic managed“ (ohne EU-Geo). Die EU-Angaben gelten nur für „Google managed“ (Q1, Q17).
- Vertrag: Cloud Data Processing Addendum; Bindung an Anthropic-Bedingungen (Q18, Q19, Q20). Kein Training ohne Erlaubnis (Q19).
- Speicherung: Modelle der Klasse „Advanced AI“ (unter anderem Fable) bis 30 Tage protokolliert (Q20). Zero Data Retention für Claude unklar (Q21).

## 4. Lokal betriebenes Modell (Beispiele, keine Rangfolge, nicht getestet)

| Modell | Lizenz laut Modellkarte | Hardwareangabe des Herstellers |
|---|---|---|
| OpenAI gpt-oss-20b / 120b | Apache 2.0 | 16 GB Speicher bzw. eine 80-GB-GPU (Q22) |
| Google Gemma 4 12B / 31B | Apache 2.0 | ca. 26,7 bis 6,7 GB bzw. 69,9 bis 17,5 GB je nach Quantisierung (Q23, Q24) |
| Mistral Small 4 | Apache 2.0 | Serverausstattung mit mehreren Rechenzentrums-GPUs (Q25, Q26) |
| Qwen3.8-27B | Apache 2.0 | unklar (Q27) |

Die Angaben sind nicht vergleichbar (Speicher zum Laden gegenüber Serverausstattung). Nutzungsrichtlinien der Hersteller nicht geprüft.

## Offene Punkte

1. Bedrock: Verhältnis von AWS-DPA und Anthropic-Bedingungen, auch für `bedrock-mantle`.
2. Bedrock: Modellzugang im konkreten Konto, Kontingente, effektiver Speichermodus, Abkündigungen.
3. Google: Zero Data Retention und Standardprotokollierung für Claude; ob das CDPA Claude vollständig erfasst; Speicherort ruhender Daten und Unterauftragsverarbeiter.
4. Direkte API: Unterauftragsverarbeiter und Verarbeitungsorte.
5. Lokal: Qualität auf Deutsch und für den Anwendungsfall, Hardware unter Last.
6. Nicht untersucht: Claude in Microsoft Foundry, andere Modellanbieter, gehostete offene Modelle.
7. Der Stand ändert sich häufig; vor der Zielstufe neu prüfen. Rechtliche Bewertung gesondert.

## Quellen (Abruf 29.11.2026)

`AN` = https://platform.claude.com/docs/en, `AWS` = https://docs.aws.amazon.com/bedrock/latest/userguide, `G` = https://docs.cloud.google.com/gemini-enterprise-agent-platform, `HF` = https://huggingface.co

- Q1 `AN`/manage-claude/data-residency
- Q2 `AN`/manage-claude/api-and-data-retention
- Q3 (A) https://www.anthropic.com/legal/commercial-terms
- Q4 (A) https://www.anthropic.com/legal/data-processing-addendum
- Q5 (A) https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data
- Q6 `AWS`/models-region-compatibility.html
- Q7 `AN`/build-with-claude/claude-in-amazon-bedrock
- Q8 `AWS`/model-card-anthropic-claude-opus-5.html (ebenso -opus-5-5, -sonnet-5-5, -sonnet-4-6, -opus-4-8)
- Q9 `AWS`/geographic-cross-region-inference.html
- Q10 `AWS`/data-retention.html
- Q11 `AWS`/abuse-detection.html
- Q12 https://aws.amazon.com/service-terms/
- Q13 https://aws.amazon.com/legal/bedrock/third-party-models/
- Q14 (A) https://aws.amazon.com/bedrock/faqs/
- Q15 `G`/models/partner-models/claude/opus-5-5 (je Modell eine Seite)
- Q16 `G`/resources/data-residency
- Q17 `G`/models/partner-models/claude/anthropic-managed
- Q18 https://cloud.google.com/terms/data-processing-addendum
- Q19 https://cloud.google.com/terms/service-terms
- Q20 `G`/models/abuse-monitoring
- Q21 `G`/resources/zero-data-retention
- Q22 `HF`/openai/gpt-oss-120b und `HF`/openai/gpt-oss-20b
- Q23 `HF`/google/gemma-4-31B-it und `HF`/google/gemma-4-12B-it
- Q24 https://ai.google.dev/gemma/docs/core
- Q25 `HF`/mistralai/Mistral-Small-4-119B-2603
- Q26 (A) https://mistral.ai/news/mistral-small-4
- Q27 `HF`/Qwen/Qwen3.8-27B

Hygiene: keine Branches oder PRs aus diesem Auftrag.

```yaml
Reifegrad: Recherchestand 29.11.2026, teilweise gegengeprueft
Projektstatus: R100 ausgefuehrt, keine Entscheidung
Offene_Fragen:
  - Welche offenen Punkte muessen vor einer Entscheidung geklaert werden
Roadmap:
  Sprints_bis_BSF: unklar
  Sprints_bis_MVP: unklar
```
