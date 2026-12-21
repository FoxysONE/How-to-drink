"""Reconcile a staged release with the models referenced by the live catalog."""
import argparse
import hashlib
import json
from pathlib import Path

from forge_integration import PILOT, ROOT, game_items, write_json


def _record_extra(row, root, checksums):
    family, name = row["family"], row["id"]
    if family == "environment":
        path, use, source = f"assets/models/forge4/{name}.glb", "town scenery", row["source"]
    elif family == "animals" and name in ("animal_donkey", "animal_rabbit", "animal_rooster"):
        path, use, source = f"assets/models/forge2/{name}.glb", "animated town species", row["source"]
    elif family == "sprites" and name == "079":
        path, use, source = "assets/ui/ingredients/mint_forge.png", "shop and pantry ingredient icon", row.get("alternative")
    else:
        return
    installed = root / path
    if installed.is_file() and hashlib.sha256(installed.read_bytes()).hexdigest() == checksums.get(source):
        row.update(status="integrated", runtime_use=use, runtime_path=path, selected_source=source)


def register(release, root):
    report = json.loads((release / "release.json").read_bytes())
    items = game_items(root / "scripts/data/furniture.gd")
    uses = {}
    for item in report["catalog"]:
        save_id = item["save_id"]
        model = items.get(save_id)
        path = f"assets/models/{model}.glb" if model else None
        item["runtime_model"] = path
        item["available_in_game"] = bool(path)
        if not path or not (root / path).is_file():
            continue
        actual = hashlib.sha256((root / path).read_bytes()).hexdigest()
        selected = item["selected_model"]
        for source in (selected, item["model_glb"]):
            if actual == report["checksums"].get(source):
                uses.setdefault(source, []).append({"save_id": save_id, "path": path})
                break
    for row in report["registry"]:
        _record_extra(row, root, report["checksums"])
        use = uses.get(row["source"])
        if use:
            row["status"] = "integrated"
            row["catalog_use"] = use
            row["runtime_use"] = "fixed furniture and construction" if row["runtime_use"] else "construction catalog"
        if row["id"] in PILOT and row["family"] == "materials":
            path = f"assets/forge_pilot/{row['id']}.glb"
            if (root / path).is_file() and hashlib.sha256((root / path).read_bytes()).hexdigest() == report["checksums"].get(row["source"]):
                row["status"] = "integrated"
                row["runtime_use"] = "fixed furniture and construction" if use else "saloon fixed furniture"
                row["pilot_file"] = path
                row["replaces"] = f"assets/models/{row['id']}.glb"
    report.pop("checksums")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    result = register(args.release, ROOT)
    write_json(args.destination, result)
    print(f"{sum(row['status'] == 'integrated' for row in result['registry'])} Forge records referenced by the game")
