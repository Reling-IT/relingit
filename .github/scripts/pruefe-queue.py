#!/usr/bin/env python3
"""Prueflauf fuer die Warteschlange auf ops/queue (nur lesen).

Fehler (Exit 1):
- eine YAML-Datei unter queue/ ist nicht lesbar oder hat einen Schluessel doppelt
- unter queue/ liegt eine Datei, die nicht INDEX.yaml oder R<Zahl>.yaml heisst
- queue/INDEX.yaml hat keine Liste "auftraege" oder keine Liste "statuswerte"
- ein Eintrag im Index ohne Pflichtfeld (id, titel, art, gate, status, abhaengig_von)
- id nicht in der Form R<Zahl> oder doppelt
- status nicht in "statuswerte", gate nicht ja oder nein
- abhaengig_von nennt einen Auftrag, den der Index nicht kennt
- eine Auftragsdatei queue/R<n>.yaml: id passt nicht zum Dateinamen, fehlt im Index,
  oder art bzw. gate weichen vom Index ab

Nur Hinweis (Exit 0): titel oder status weichen zwischen Datei und Index ab
(der Index fuehrt den Status), Index-Eintrag ohne Auftragsdatei.

Nicht geprueft: Zyklen und Selbstbezug in abhaengig_von, gleiche Nummern mit und
ohne fuehrende Null (R4 neben R04), Felder bei Index-Eintraegen ohne Datei.

Aufruf: python3 .github/scripts/pruefe-queue.py [Repo-Wurzel]
"""
import glob
import os
import re
import sys

import yaml

PFLICHT = ("id", "titel", "art", "gate", "status", "abhaengig_von")
ERLAUBT_SONST = {"README.md"}


class EindeutigerLoader(yaml.SafeLoader):
    """SafeLoader, der doppelte Schluessel ablehnt."""


def _zuordnung(loader, knoten, deep=False):
    schluessel = set()
    for k, _ in knoten.value:
        wert = loader.construct_object(k, deep=deep)
        if wert in schluessel:
            raise yaml.constructor.ConstructorError(
                None, None, f"Schluessel {wert!r} doppelt", k.start_mark)
        schluessel.add(wert)
    return loader.construct_mapping(knoten, deep=deep)


EindeutigerLoader.add_constructor(
    yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, _zuordnung)


def main(wurzel):
    fehler, hinweise = [], []
    daten = {}
    vorhanden = set()
    for pfad in sorted(glob.glob(os.path.join(wurzel, "queue", "*"))):
        name = os.path.relpath(pfad, wurzel).replace(os.sep, "/")
        basis = os.path.basename(pfad)
        if basis in ERLAUBT_SONST:
            continue
        if not os.path.isfile(pfad) or not (basis == "INDEX.yaml" or re.fullmatch(r"R\d+\.yaml", basis)):
            fehler.append(f"{name}: unerwartete Datei (erlaubt: INDEX.yaml, R<Zahl>.yaml, README.md)")
            continue
        vorhanden.add(name)
        try:
            with open(pfad, encoding="utf-8") as f:
                daten[name] = yaml.load(f, Loader=EindeutigerLoader)  # noqa: S506 (SafeLoader)
        except Exception as e:  # noqa: BLE001
            fehler.append(f"{name}: YAML nicht lesbar ({e.__class__.__name__}: {e})")
    index = daten.get("queue/INDEX.yaml")
    if not isinstance(index, dict):
        fehler.append("queue/INDEX.yaml fehlt oder ist keine Zuordnung")
        return ausgabe(fehler, hinweise)
    auftraege = index.get("auftraege")
    statuswerte = index.get("statuswerte")
    if not isinstance(auftraege, list) or not isinstance(statuswerte, list):
        fehler.append("queue/INDEX.yaml: Liste auftraege oder statuswerte fehlt")
        return ausgabe(fehler, hinweise)

    nach_id = {}
    for nr, e in enumerate(auftraege, 1):
        if not isinstance(e, dict):
            fehler.append(f"INDEX Eintrag {nr}: keine Zuordnung")
            continue
        i = e.get("id", f"Eintrag {nr}")
        if not isinstance(i, str):
            fehler.append(f"INDEX Eintrag {nr}: id ist kein Text")
            continue
        for k in PFLICHT:
            if k not in e:
                fehler.append(f"INDEX {i}: Feld {k} fehlt")
        if not re.fullmatch(r"R\d+", str(i)):
            fehler.append(f"INDEX {i}: id nicht in der Form R<Zahl>")
        if i in nach_id:
            fehler.append(f"INDEX {i}: id doppelt")
        nach_id[i] = e
        if "status" in e and e["status"] not in statuswerte:
            fehler.append(f"INDEX {i}: status {e['status']!r} nicht in statuswerte")
        if "gate" in e and e["gate"] not in ("ja", "nein"):
            fehler.append(f"INDEX {i}: gate {e['gate']!r} nicht ja oder nein")
    for i, e in nach_id.items():
        abh = e.get("abhaengig_von") or []
        if not isinstance(abh, list):
            fehler.append(f"INDEX {i}: abhaengig_von ist keine Liste")
            continue
        for r in abh:
            if not isinstance(r, str):
                fehler.append(f"INDEX {i}: abhaengig_von enthaelt keinen Text ({r!r})")
            elif r not in nach_id:
                fehler.append(f"INDEX {i}: abhaengig_von nennt unbekannten Auftrag {r}")

    for name, d in daten.items():
        m = re.fullmatch(r"queue/(R\d+)\.yaml", name)
        if not m:
            continue
        fid = m.group(1)
        if not isinstance(d, dict):
            fehler.append(f"{name}: keine Zuordnung")
            continue
        if d.get("id") != fid:
            fehler.append(f"{name}: id {d.get('id')!r} passt nicht zum Dateinamen")
            continue
        if fid not in nach_id:
            fehler.append(f"{name}: Auftrag fehlt im Index")
            continue
        for k in ("art", "gate"):
            if k in d and d[k] != nach_id[fid].get(k):
                fehler.append(f"{name}: {k} {d[k]!r} weicht vom Index ab ({nach_id[fid].get(k)!r})")
        for k in ("titel", "status"):
            if k in d and d[k] != nach_id[fid].get(k):
                hinweise.append(f"{name}: {k} weicht vom Index ab (Index gilt)")
    for i in nach_id:
        if f"queue/{i}.yaml" not in vorhanden:
            hinweise.append(f"INDEX {i}: keine Auftragsdatei")
    return ausgabe(fehler, hinweise, len(nach_id), len(daten))


def ausgabe(fehler, hinweise, n_index=0, n_dateien=0):
    for h in hinweise:
        print(f"Hinweis: {h}")
    for f in fehler:
        print(f"Fehler: {f}")
    if fehler:
        print(f"FEHLER: {len(fehler)} Befund(e).")
        return 1
    print(f"OK: {n_dateien} YAML-Dateien lesbar, {n_index} Auftraege im Index, IDs eindeutig, "
          f"Index und Auftragsdateien stimmig ({len(hinweise)} Hinweise).")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "."))
