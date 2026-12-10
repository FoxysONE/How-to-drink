"""Compile a verified furniture release into the existing Godot catalog."""
import argparse
import csv
import hashlib
import io
import json
from pathlib import Path

from forge_integration import GAME_ROW, ROOT, portable


START = "\t# Begin generated Forge catalog"
END = "\t# End generated Forge catalog"


def build(release, root):
    manifest = json.loads((release / "release.json").read_bytes())
    names = json.loads((Path(__file__).with_name("forge_catalog_names.json")).read_bytes())
    resource = root / "scripts/data/furniture.gd"
    code = resource.read_text(encoding="utf-8-sig")
    if START in code:
        start = code.index(START)
        end = code.index(END, start) + len(END) + 1
        code = code[:start] + code[end:]
    current = dict(GAME_ROW.findall(code))
    if "const ITEMS := {\n" not in code:
        raise ValueError("Unexpected game catalog layout")
    translations = root / "localization/strings.csv"
    original = translations.read_text(encoding="utf-8-sig")
    keys = {row[0] for row in csv.reader(io.StringIO(original)) if row}
    encoded = io.StringIO(newline="")
    writer = csv.writer(encoded, lineterminator="\n")
    rows = []
    files = {}
    for item in manifest["catalog"]:
        save_id = item["save_id"]
        if save_id in current or item["placement"] not in ("floor", "wall", "ceiling"):
            continue
        en, fr, category = names[save_id]
        key = item["name_key"]
        for translation in ((key, en, fr),
                            (key + "_DESC", f"{en} for the saloon.",
                             f"{fr} pour le saloon.")):
            if translation[0] not in keys:
                writer.writerow(translation)
        width, depth = item["footprint_m"]
        height = item["dimensions_m"][1]
        # BuildMode uses the full envelope for its floor-anchored placement box.
        # Keep the more precise Forge collision in the release metadata.
        definition = [item["placement"], f"forge3/{save_id}", item["proposed_price"],
                      item["proposed_comfort"], "", key]
        vector = f"Vector3({width:.5f}, {height:.5f}, {depth:.5f})"
        row = ", ".join(json.dumps(value) for value in definition)
        solid = json.dumps(bool(item["solid"]))
        rows.append(f'\t"{save_id}": [{row}, {vector}, {solid}, "{category}", 1],')
        for source, target in (
            (item["selected_model"], f"assets/models/forge3/{save_id}.glb"),
            (item["icon_256"], f"assets/ui/furniture3d/{save_id}.png"),
        ):
            data = (release / portable(source)).read_bytes()
            if hashlib.sha256(data).hexdigest() != manifest["checksums"][source]:
                raise ValueError(f"Staged file hash mismatch: {source}")
            path = root / target
            if path.exists() and path.read_bytes() != data:
                raise FileExistsError(f"Refusing to overwrite {target}")
            files[path] = data
    before, after = code.split("const ITEMS := {\n", 1)
    last = after.index("\n}")
    files[resource] = (before + "const ITEMS := {\n" + after[:last] + "\n" + START
                       + "\n" + "\n".join(rows) + "\n" + END + after[last:]).encode("utf-8")
    files[translations] = (original.rstrip("\n") + "\n" + encoded.getvalue()).encode("utf-8")
    return files, len(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    args = parser.parse_args()
    files, count = build(args.release, ROOT)
    for path, data in files.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    print(f"Compiled {count} new furniture entries")


if __name__ == "__main__":
    main()
