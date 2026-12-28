#!/usr/bin/env python3
"""Allinea le raccolte "landmarks" e "itineraries" di Firestore ai file JSON del progetto.

I luoghi stanno in Landmarks/Resources/landmarkData.json, gli itinerari in
scripts/itineraryData.json.

Senza opzioni mostra solo che cosa cambierebbe; con --apply scrive le modifiche.
Non cancella mai nulla e non tocca i campi che non sono nel JSON.
Usa l'accesso Google di gcloud (già pronto in Cloud Shell), quindi le regole
Firestore restano chiuse.

    python3 scripts/upload_landmarks.py [--apply]
"""
import argparse
import json
import os
import pathlib
import subprocess
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
LANDMARKS = ROOT / "Landmarks/Resources/landmarkData.json"
ITINERARIES = ROOT / "scripts/itineraryData.json"
IGNORED = {"city"}  # presente nel JSON ma non usato dall'app


def to_firestore(value):
    if isinstance(value, bool):
        return {"booleanValue": value}
    if isinstance(value, int):
        return {"integerValue": str(value)}
    if isinstance(value, float):
        return {"doubleValue": value}
    if isinstance(value, str):
        return {"stringValue": value}
    if isinstance(value, dict):
        return {"mapValue": {"fields": {k: to_firestore(v) for k, v in value.items()}}}
    if isinstance(value, list):
        return {"arrayValue": {"values": [to_firestore(v) for v in value]}}
    raise TypeError(f"Tipo non gestito: {type(value)}")


def from_firestore(value):
    kind, content = next(iter(value.items()))
    if kind == "mapValue":
        return {k: from_firestore(v) for k, v in content.get("fields", {}).items()}
    if kind == "arrayValue":
        return [from_firestore(v) for v in content.get("values", [])]
    if kind == "integerValue":
        return int(content)
    return content


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true", help="scrive davvero le modifiche")
    parser.add_argument("--project", default="landmarks-e2fec")
    args = parser.parse_args()

    landmarks = json.loads(LANDMARKS.read_text(encoding="utf-8"))
    for landmark in landmarks:
        landmark["coordinates"] = {k: float(v) for k, v in landmark["coordinates"].items()}
    itineraries = json.loads(ITINERARIES.read_text(encoding="utf-8"))

    known = {landmark["id"] for landmark in landmarks}
    for itinerary in itineraries:
        unknown = set(itinerary["landmarkIDs"]) - known
        if unknown:
            raise SystemExit(f"Itinerario {itinerary['name']!r}: luoghi inesistenti {sorted(unknown)}")

    emulator = os.environ.get("FIRESTORE_EMULATOR_HOST")
    if emulator:
        host, token = f"http://{emulator}", "owner"
    else:
        host = "https://firestore.googleapis.com"
        token = subprocess.check_output(["gcloud", "auth", "print-access-token"], text=True).strip()

    database = f"projects/{args.project}/databases/(default)"

    def call(path, body=None):
        request = urllib.request.Request(
            f"{host}/v1/{database}/documents{path}",
            data=None if body is None else json.dumps(body).encode(),
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/json",
                "x-goog-user-project": args.project,
            },
        )
        try:
            with urllib.request.urlopen(request) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            raise SystemExit(f"Errore Firestore {error.code}: {error.read().decode()}")

    def pending_writes(collection, items):
        existing, page = {}, ""
        while True:
            result = call(f"/{collection}?pageSize=300{page}")
            for document in result.get("documents", []):
                fields = document.get("fields", {})
                existing[document["name"].rsplit("/", 1)[1]] = {k: from_firestore(v) for k, v in fields.items()}
            if not result.get("nextPageToken"):
                break
            page = f"&pageToken={result['nextPageToken']}"

        writes = []
        for item in items:
            key = str(item["id"])
            wanted = {k: v for k, v in item.items() if k not in IGNORED}
            current = existing.get(key)
            changed = [k for k, v in wanted.items() if current is None or current.get(k) != v]
            if not changed:
                continue
            if current is None:
                print(f"+ {key} {item['name']}")
            else:
                print(f"~ {key} {item['name']}")
                for k in changed:
                    print(f"    {k}: {str(current.get(k))[:60]!r} -> {str(wanted[k])[:60]!r}")
            writes.append({
                "update": {
                    "name": f"{database}/documents/{collection}/{key}",
                    "fields": {k: to_firestore(wanted[k]) for k in changed},
                },
                "updateMask": {"fieldPaths": changed},
            })
        print(f"{collection}: {len(existing)} su Firestore, {len(writes)} da scrivere.\n")
        return writes

    writes = pending_writes("landmarks", landmarks) + pending_writes("itineraries", itineraries)
    if not writes:
        return
    if not args.apply:
        print("Nessuna modifica fatta. Rilancia con --apply per scrivere.")
        return
    for start in range(0, len(writes), 400):
        call(":commit", {"writes": writes[start:start + 400]})
    print("Fatto.")

if __name__ == "__main__":
    main()
