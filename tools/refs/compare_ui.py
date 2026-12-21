"""Before/after boards: docs/baseline_v06/<shot>.png (V0.6) next to docs/screenshots/<shot>.png (now).
Writes docs/compare/ui/<shot>.jpg and an index README. Run after tools/capture.ps1."""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SHOTS = ["00_main_menu", "01_interior", "06_customer", "19_dialogue_hotelier", "20_store_ing", "21_store_drinks",
         "22_bar_menu", "23_bank", "24_post", "25_station", "26_sheriff", "27_inventory", "28_map", "29_progress",
         "30_memory", "31_darts", "34_build_mode", "36_dominoes"]


def board(name: str) -> str:
    a = Image.open(os.path.join(ROOT, "docs", "baseline_v06", name + ".png")).convert("RGB")
    b = Image.open(os.path.join(ROOT, "docs", "screenshots", name + ".png")).convert("RGB")
    w, h = 960, 540
    out = Image.new("RGB", (w * 2 + 12, h + 36), (24, 20, 17))
    d = ImageDraw.Draw(out)
    for i, (im, tag) in enumerate(((a, "V0.6 (before)"), (b, "V0.7 (after)"))):
        out.paste(im.resize((w, h)), (i * (w + 12), 36))
        d.text((i * (w + 12) + 8, 10), tag + "  -  " + name, fill=(241, 230, 207))
    rel = os.path.join("docs", "compare", "ui", name + ".jpg")
    out.save(os.path.join(ROOT, rel), quality=82)
    return rel


def main() -> None:
    os.makedirs(os.path.join(ROOT, "docs", "compare", "ui"), exist_ok=True)
    lines = ["# UI before/after (V0.6 -> V0.7)", "", "Automated captures, same viewpoints (tools/capture.ps1). Not a human review.", ""]
    for n in SHOTS:
        if os.path.exists(os.path.join(ROOT, "docs", "baseline_v06", n + ".png")):
            board(n)
            lines.append("- [%s](%s.jpg)" % (n, n))
    lines += ["", "New screens without a V0.6 equivalent: 37_pause (restyled), 38_settings_*, 39_ledger, 40_summary, 41_loading (docs/screenshots)."]
    with open(os.path.join(ROOT, "docs", "compare", "ui", "README.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("boards", len(lines) - 6)


if __name__ == "__main__":
    main()
