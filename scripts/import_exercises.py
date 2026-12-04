#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Rebuild resources/exercises.json and resources/media/ from free-exercise-db.

Usage: scripts/import_exercises.py [--ref <commit sha>]

Downloads free-exercise-db at a pinned commit and converts every exercise. Each exercise's ID is
uuid5(NAMESPACE_DNS, <upstream id>), so it stays the same across imports and existing stores keep
their templates and history linked. When the exercises change, catalogVersion goes up by one, and
the app syncs the new catalog on its next launch (see SeedDataService.syncExerciseCatalog).
Running it again with the same ref changes nothing.
"""

import argparse
import json
import pathlib
import shutil
import subprocess
import sys
import tarfile
import tempfile
import uuid

UPSTREAM = "yuhonas/free-exercise-db"
DEFAULT_REF = "f00c92c7dcf1216a928a52c3706c7ce8e2f71ed5"  # 2026-09-27

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATALOG = ROOT / "resources" / "exercises.json"
MEDIA = ROOT / "resources" / "media"

# Upstream muscle -> MuscleGroup raw value (Workout/Models/Enums.swift).
MUSCLES = {
    "abdominals": "Abs",
    "abductors": "Abductors",
    "adductors": "Adductors",
    "biceps": "Biceps",
    "calves": "Calves",
    "chest": "Chest",
    "forearms": "Forearms",
    "glutes": "Glutes",
    "hamstrings": "Hamstrings",
    "lats": "Lats",
    "lower back": "Lower Back",
    "middle back": "Lats",
    "neck": "Neck",
    "quadriceps": "Quadriceps",
    "shoulders": "Shoulders",
    "traps": "Traps",
    "triceps": "Triceps",
}

# Upstream equipment -> the app's equipment names. None means no equipment listed.
EQUIPMENT = {
    None: None,
    "other": None,
    "bands": "Resistance Bands",
    "barbell": "Barbell",
    "body only": "Bodyweight",
    "cable": "Cable Machine",
    "dumbbell": "Dumbbell",
    "e-z curl bar": "EZ Curl Bar",
    "exercise ball": "Exercise Ball",
    "foam roll": "Foam Roller",
    "kettlebells": "Kettlebell",
    "machine": "Machine",
    "medicine ball": "Medicine Ball",
}

LEVELS = {"beginner": "Beginner", "intermediate": "Intermediate", "expert": "Advanced"}

# Exercises the app bundles under its own ID, name and media folder. An ID must never change once
# shipped: stores match exercises by it.
OVERRIDES = {
    "Barbell_Bench_Press_-_Medium_Grip": {
        "id": "75da7ffa-b20b-5473-9f5b-14a2bb87f19b",
        "key": "Barbell_Bench_Press",
        "name": "Barbell Bench Press",
    },
}


def download(ref: str, into: pathlib.Path) -> pathlib.Path:
    """Fetches the upstream repo at `ref` (curl: it uses the system's certificates)."""
    tarball = into / "upstream.tar.gz"
    url = f"https://codeload.github.com/{UPSTREAM}/tar.gz/{ref}"
    subprocess.run(["curl", "-sfL", "-o", tarball, url], check=True)
    extracted = into / "upstream"
    with tarfile.open(tarball, mode="r:gz") as archive:
        archive.extractall(extracted, filter="data")
    (top,) = extracted.iterdir()
    return top


def dedupe(items):
    return list(dict.fromkeys(items))


def muscles(names, upstream_id):
    try:
        return dedupe(MUSCLES[name] for name in names)
    except KeyError as error:
        sys.exit(f"{upstream_id}: unknown muscle {error}; add it to MUSCLES")


def convert(entry):
    upstream_id = entry["id"]
    override = OVERRIDES.get(upstream_id, {})
    key = override.get("key", upstream_id)
    if entry["equipment"] not in EQUIPMENT:
        sys.exit(f"{upstream_id}: unknown equipment {entry['equipment']!r}; add it to EQUIPMENT")
    equipment = EQUIPMENT[entry["equipment"]]
    primary = muscles(entry["primaryMuscles"], upstream_id)
    if not primary:
        sys.exit(f"{upstream_id}: no primary muscles")
    return {
        "id": override.get("id", str(uuid.uuid5(uuid.NAMESPACE_DNS, key))),
        "name": override.get("name", entry["name"]),
        "description": f"{entry['category'].capitalize()} exercise targeting {entry['primaryMuscles'][0]}.",
        "instructions": entry["instructions"],
        "equipment": [equipment] if equipment else [],
        "primaryMuscles": primary,
        "secondaryMuscles": [m for m in muscles(entry["secondaryMuscles"], upstream_id) if m not in primary],
        "difficultyLevel": LEVELS[entry["level"]],
        "mediaFileName": key if entry["images"] else None,
    }, key


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--ref", default=DEFAULT_REF, help="free-exercise-db commit to import")
    args = parser.parse_args()

    current = json.loads(CATALOG.read_text())
    with tempfile.TemporaryDirectory() as tmp:
        source = download(args.ref, pathlib.Path(tmp))
        upstream = json.loads((source / "dist" / "exercises.json").read_text())

        exercises, media = [], {}
        for entry in sorted(upstream, key=lambda e: e["id"]):
            exercise, key = convert(entry)
            exercises.append(exercise)
            if entry["images"]:
                media[key] = [source / "exercises" / image for image in entry["images"]]

        names = [e["name"] for e in exercises]
        if len(set(names)) != len(names):
            sys.exit("duplicate exercise names; backups match exercises by name")
        ids = [e["id"] for e in exercises]
        if len(set(ids)) != len(ids):
            sys.exit("duplicate exercise IDs")

        if MEDIA.exists():
            shutil.rmtree(MEDIA)
        for key, images in media.items():
            (MEDIA / key).mkdir(parents=True)
            for image in images:
                shutil.copyfile(image, MEDIA / key / image.name)

    version = current["catalogVersion"]
    if exercises != current["exercises"]:
        version += 1
    CATALOG.write_text(json.dumps({"catalogVersion": version, "exercises": exercises}, indent=2) + "\n")
    print(f"{len(exercises)} exercises, catalogVersion {version}")


if __name__ == "__main__":
    main()
