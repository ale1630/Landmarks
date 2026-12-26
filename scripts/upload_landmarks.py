#!/usr/bin/env python3
"""Allinea la raccolta "landmarks" di Firestore a Landmarks/Resources/landmarkData.json.

Senza opzioni mostra solo che cosa cambierebbe; con --apply scrive le modifiche.
Non cancella mai nulla e non tocca i campi che non sono nel JSON.
Usa l'accesso Google di gcloud (già pronto in Cloud Shell), quindi le regole
Firestore restano chiuse.

    python3 scripts/upload_landmarks.py [--apply] [--data FILE_O_URL]
"""
import argparse
import json
import os
import pathlib
import subprocess
import urllib.error
import urllib.request

DEFAULT_DATA = pathlib.Path(__file__).resolve().parent.parent / "Landmarks/Resources/landmarkData.json"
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
    raise TypeError(f"Tipo non gestito: {type(value)}")


def from_firestore(value):
    kind, content = next(iter(value.items()))
    if kind == "mapValue":
        return {k: from_firestore(v) for k, v in content.get("fields", {}).items()}
    if kind == "integerValue":
        return int(content)
    return content


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apply", action="store_true", help="scrive davvero le modifiche")
    parser.add_argument("--data", default=str(DEFAULT_DATA), help="file o URL https del JSON")
    parser.add_argument("--project", default="landmarks-e2fec")
    args = parser.parse_args()

    if args.data.startswith("https://"):
        with urllib.request.urlopen(args.data) as response:
            landmarks = json.load(response)
    else:
        landmarks = json.loads(pathlib.Path(args.data).read_text(encoding="utf-8"))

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

    existing, page = {}, ""
    while True:
        result = call(f"/landmarks?pageSize=300{page}")
        for document in result.get("documents", []):
            fields = document.get("fields", {})
            existing[document["name"].rsplit("/", 1)[1]] = {k: from_firestore(v) for k, v in fields.items()}
        if not result.get("nextPageToken"):
            break
        page = f"&pageToken={result['nextPageToken']}"

    writes = []
    for landmark in landmarks:
        key = str(landmark["id"])
        wanted = {k: v for k, v in landmark.items() if k not in IGNORED}
        wanted["coordinates"] = {k: float(v) for k, v in wanted["coordinates"].items()}
        current = existing.get(key)
        changed = [k for k, v in wanted.items() if current is None or current.get(k) != v]
        if not changed:
            continue
        if current is None:
            print(f"+ {key} {landmark['name']}")
        else:
            print(f"~ {key} {landmark['name']}")
            for k in changed:
                print(f"    {k}: {str(current.get(k))[:60]!r} -> {str(wanted[k])[:60]!r}")
        writes.append({
            "update": {
                "name": f"{database}/documents/landmarks/{key}",
                "fields": {k: to_firestore(wanted[k]) for k in changed},
            },
            "updateMask": {"fieldPaths": changed},
        })

    print(f"\nSu Firestore: {len(existing)} luoghi. Da scrivere: {len(writes)}.")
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
