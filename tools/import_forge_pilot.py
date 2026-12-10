"""Install the exact reviewed Forge exports from local Git."""
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]
REVISION = "71211c0"
MODELS = ("bar_counter", "bar_counter_end", "table_round", "chair_saloon")


if __name__ == "__main__":
    destination = ROOT / "assets/forge_pilot"
    destination.mkdir(parents=True, exist_ok=True)
    for model in MODELS:
        source = f"{REVISION}:asset_staging/v2/materials/{model}/{model}.glb"
        data = subprocess.check_output(["git", "show", source], cwd=ROOT)
        if data[:4] != b"glTF":
            raise ValueError(f"{model}: expected GLB")
        (destination / f"{model}.glb").write_bytes(data)
