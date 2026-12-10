"""Review or stage Forge releases selected from local Git.

Staging never changes the game's resource or save paths. A release directory
is published only after all selected inputs have been read and validated.
"""
import argparse
import hashlib
import io
import json
import math
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
import tempfile
import zipfile


ROOT = Path(__file__).resolve().parents[1]
FORGE = "asset_staging/v2"
PILOT = {"bar_counter", "bar_counter_end", "table_round", "chair_saloon"}
LOTS = ("furniture", "service", "characters", "architecture", "animals",
        "environment", "sprites", "materials")
IDENTIFIER = re.compile(r"[a-z0-9][a-z0-9_]*\Z")
GAME_ROW = re.compile(r'^\s*"([^"]+)": \["(?:floor|wall|ceiling)",\s*"([^"]+)"', re.M)


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args])


def portable(path):
    candidate = PurePosixPath(path)
    if candidate.is_absolute() or candidate.as_posix() != path or any(
        part == ".." or "\\" in part or ":" in part for part in candidate.parts
    ):
        raise ValueError(f"Invalid staged path: {path}")
    return candidate


def numeric_vector(values, size, positive=False):
    return isinstance(values, list) and len(values) == size and all(
        type(value) in (float, int) and math.isfinite(value) and (not positive or value > 0)
        for value in values
    )


def inspect_glb(data):
    if len(data) < 20:
        raise ValueError("Incomplete GLB")
    magic, version, length, json_length, chunk = struct.unpack_from("<4sIII4s", data)
    if (magic, version, length, chunk) != (b"glTF", 2, len(data), b"JSON") or json_length > len(data) - 20:
        raise ValueError("Invalid GLB container")
    document = json.loads(data[20:20 + json_length])
    if not document.get("meshes") or not document.get("scenes"):
        raise ValueError("GLB has no mesh or scene")
    if any(not entry["uri"].startswith("data:") for key in ("images", "buffers")
           for entry in document.get(key, []) if "uri" in entry):
        raise ValueError("GLB depends on an external file")
    for mesh in document["meshes"]:
        for surface in mesh["primitives"]:
            index = surface.get("material")
            material = {} if index is None else document["materials"][index]
            if material.get("name", "").startswith("ForgePalette_") and "COLOR_0" not in surface["attributes"]:
                raise ValueError("Forge palette surface is missing COLOR_0")


def inspect_icon(data, expected):
    if data[:16] != b"\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR" or len(data) < 29:
        raise ValueError("Invalid PNG icon")
    width, height, depth, mode = struct.unpack_from(">IIBB", data, 16)
    if (width, height, depth, mode) != (expected, expected, 8, 6):
        raise ValueError(f"Expected {expected}px RGBA icon")


def game_items(path):
    return dict(GAME_ROW.findall(path.read_text(encoding="utf-8-sig"))) if path else {}


def plan(revision, game_catalog=None):
    lots = {}
    for group in LOTS:
        manifest_path = f"{FORGE}/lots/{group}.json"
        manifest = json.loads(git("show", f"{revision}:{manifest_path}"))
        if manifest["lot"] != group:
            raise ValueError(f"Manifest does not describe {group}")
        lots[group] = manifest["entries"]
    catalog = json.loads(git("show", f"{revision}:{FORGE}/construction-catalog.json"))
    furniture_ids = {row["id"] for row in lots["furniture"]}
    optimized = {row["id"]: row for row in lots["materials"] if row.get("material_mode") == "vertex_color"
                 and row.get("godot_validated")}
    current = game_items(game_catalog)
    catalog_by_id = {}
    save_ids = set()
    for item in catalog:
        name = item["id"]
        if name not in furniture_ids:
            continue
        save_id = item.get("legacy_save_id") or name
        if not IDENTIFIER.fullmatch(name) or not IDENTIFIER.fullmatch(save_id) or save_id in save_ids:
            raise ValueError(f"Invalid or duplicate catalog identifier: {save_id}")
        save_ids.add(save_id)
        if not numeric_vector(item["dimensions_m"], 3, True) or not numeric_vector(item["footprint_m"], 2, True):
            raise ValueError(f"Invalid dimensions for {name}")
        collision = item.get("collision")
        if collision and (collision["type"] != "box" or not numeric_vector(collision["center_m"], 3)
                          or not numeric_vector(collision["size_m"], 3, True)):
            raise ValueError(f"Unsupported catalog collision for {name}")
        candidate = optimized.get(name)
        if candidate:
            source_size = item["dimensions_m"]
            optimized_size = candidate["after"]["dimensions_m"]
            if any(abs(a - b) > 0.002 for a, b in zip(source_size, optimized_size)):
                raise ValueError(f"Optimized variant changes {name} dimensions")
        model = candidate["path"] if candidate else item["model_glb"]
        blockers = []
        if save_id in current:
            blockers.append("Preserve existing save ID, economy and placement contract")
        catalog_by_id[name] = dict(item, save_id=save_id, selected_model=model,
                                   existing_model=current.get(save_id), blockers=blockers,
                                   material_policy="vertex_palette" if candidate else "source_material",
                                   available_in_game=False)
    if set(catalog_by_id) != furniture_ids:
        raise ValueError("Furniture manifest and construction catalog disagree")

    registry = []
    for group, rows in lots.items():
        for row in rows:
            source = row.get("path") or row.get("candidate") or row.get("crop_alternative")
            if source:
                portable(source)
            identity = row.get("unique_id") or row.get("key") or row["id"]
            validated = row.get("godot_validated") or row.get("godot_reimported")
            stats = row.get("after", row.get("statistics", row))
            registry.append(dict(
                identity=identity, id=row["id"], version=revision, family=group, source=source,
                reference=row.get("member"), alternative=row.get("crop_alternative"),
                status="staged_validated" if validated else "reserved",
                runtime_use=None, replaces=None,
                staging_godot_check=bool(validated), human_validation_required=True,
                performance={key: stats[key] for key in ("triangles", "surfaces") if key in stats},
                provenance=row.get("provenance"), license=row.get("license"),
                blockers=catalog_by_id.get(row["id"], {}).get("blockers", []) if group == "furniture" else [],
            ))
    return dict(revision=revision, registry=registry, catalog=list(catalog_by_id.values()))


def selected_files(report, groups):
    files = {row["source"] for row in report["registry"] if row["family"] in groups and row["source"]}
    if "sprites" in groups:
        files.update(row["alternative"] for row in report["registry"] if row.get("alternative"))
    if "furniture" in groups:
        for item in report["catalog"]:
            files.update(item[key] for key in ("selected_model", "icon_256", "icon_512"))
    return sorted(files)


def stage(report, groups, destination):
    destination = destination.resolve()
    if destination.exists():
        raise FileExistsError(f"Use a new release path: {destination}")
    files = selected_files(report, groups)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as temp:
        release = Path(temp) / "release"
        release.mkdir()
        (release / ".gdignore").touch()
        checksums = {}
        for offset in range(0, len(files), 32):
            batch = files[offset:offset + 32]
            archive = git("archive", "--format=zip", report["revision"], "--", *batch)
            with zipfile.ZipFile(io.BytesIO(archive)) as source:
                for name in batch:
                    data = source.read(name)
                    relative = portable(name)
                    if relative.suffix == ".glb":
                        inspect_glb(data)
                    if relative.name in ("256.png", "512.png"):
                        inspect_icon(data, int(relative.stem))
                    file = release / relative
                    file.parent.mkdir(parents=True, exist_ok=True)
                    file.write_bytes(data)
                    checksums[name] = hashlib.sha256(data).hexdigest()
        write_json(release / "release.json", dict(report, categories=groups, checksums=checksums))
        release.rename(destination)


def write_json(path, value):
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--revision", default="71211c0")
    parser.add_argument("--game-catalog", type=Path)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--stage", type=Path)
    parser.add_argument("--category", action="append", choices=LOTS)
    args = parser.parse_args()
    revision = git("rev-parse", "--verify", "--end-of-options", args.revision).decode().strip()
    if git("cat-file", "-t", revision).strip() != b"commit":
        parser.error("--revision must identify a commit")
    report = plan(revision, args.game_catalog)
    if args.report:
        write_json(args.report, report)
    if args.stage:
        stage(report, args.category or list(LOTS), args.stage)
    print(f"{len(report['registry'])} registry rows, {len(report['catalog'])} catalog items")


if __name__ == "__main__":
    main()
