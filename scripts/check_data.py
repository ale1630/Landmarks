#!/usr/bin/env python3
"""Controlla che luoghi, itinerari e foto del progetto siano coerenti tra loro."""
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASSETS = ROOT / "Landmarks/Assets.xcassets"
TEXT = {"name", "state", "description", "imageName", "category"}
CREDIT = {"author", "license", "source"}


def check():
    landmarks = json.loads((ROOT / "Landmarks/Resources/landmarkData.json").read_text(encoding="utf-8"))
    itineraries = json.loads((ROOT / "scripts/itineraryData.json").read_text(encoding="utf-8"))
    # Le categorie ammesse sono quelle dell'app: un'altra renderebbe illeggibile il luogo.
    swift = (ROOT / "Landmarks/Model/Landmark.swift").read_text(encoding="utf-8")
    categories = set(re.findall(r'case \w+ = "([^"]+)"', swift))

    def check_photo(where, name):
        folder = ASSETS / f"{name}.imageset"
        if not (folder / "Contents.json").exists():
            yield f"{where}: manca la foto {name!r}"
            return
        images = json.loads((folder / "Contents.json").read_text(encoding="utf-8"))["images"]
        files = [image["filename"] for image in images if "filename" in image]
        if not files:
            yield f"{where}: la foto {name!r} è vuota"
        for file in files:
            if not (folder / file).exists():
                yield f"{where}: manca il file {file!r}"

    seen = set()
    for landmark in landmarks:
        where = f"Luogo {landmark.get('id')} {landmark.get('name')}"
        if type(landmark.get("id")) is not int or landmark["id"] in seen:
            yield f"{where}: id mancante o ripetuto"
        seen.add(landmark.get("id"))
        for key in sorted(TEXT):
            if not isinstance(landmark.get(key), str) or not landmark[key].strip():
                yield f"{where}: {key!r} mancante"
        if not isinstance(landmark.get("park"), str):  # può essere vuoto
            yield f"{where}: 'park' mancante"
        if type(landmark.get("isFeatured")) is not bool:
            yield f"{where}: 'isFeatured' mancante"
        if landmark.get("category") not in categories:
            yield f"{where}: categoria {landmark.get('category')!r} sconosciuta"
        coordinates = landmark.get("coordinates", {})
        if not (35 <= coordinates.get("latitude", 0) <= 47.5 and 6 <= coordinates.get("longitude", 0) <= 19):
            yield f"{where}: coordinate fuori dall'Italia"
        yield from check_photo(where, landmark.get("imageName"))
        if landmark.get("isFeatured"):
            yield from check_photo(where, f"{landmark.get('imageName')}_feature")
        credits = ["photoCredit"] + (["featurePhotoCredit"] if landmark.get("isFeatured") else [])
        for key in credits:
            credit = landmark.get(key) or {}
            if any(not credit.get(field) for field in CREDIT):
                yield f"{where}: {key!r} incompleto"

    used = set()
    for itinerary in itineraries:
        where = f"Itinerario {itinerary.get('id')} {itinerary.get('name')}"
        if type(itinerary.get("id")) is not int or itinerary["id"] in used:
            yield f"{where}: id mancante o ripetuto"
        used.add(itinerary.get("id"))
        for key in ("name", "description"):
            if not itinerary.get(key):
                yield f"{where}: {key!r} mancante"
        stops = itinerary.get("landmarkIDs", [])
        if len(stops) < 2 or len(set(stops)) != len(stops):
            yield f"{where}: servono almeno due tappe, senza ripetizioni"
        for stop in stops:
            if stop not in seen:
                yield f"{where}: la tappa {stop} non esiste"

    print(f"Controllati {len(landmarks)} luoghi e {len(itineraries)} itinerari.")


if __name__ == "__main__":
    problems = list(check())
    if problems:
        raise SystemExit("\n".join(problems))
    print("Tutto a posto.")
