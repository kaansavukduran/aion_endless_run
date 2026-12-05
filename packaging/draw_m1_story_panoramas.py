"""Extract the six independent Mission 1 background paintings at source size."""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs/art-source/m1-story-panorama-keys.png"
PANELS = {
    "shore": (0, 0),
    "quay": (1, 0),
    "canopy": (0, 1),
    "causeway": (1, 1),
    "arena": (0, 2),
    "relay": (1, 2),
}


def main():
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stages", nargs="+", choices=PANELS)
    args = parser.parse_args()
    with Image.open(SOURCE) as source:
        width, height = source.size
        for stage in args.stages:
            column, row = PANELS[stage]
            region = (
                column * width // 2 + 2, row * height // 3 + 2,
                (column + 1) * width // 2 - 2, (row + 1) * height // 3 - 2,
            )
            art = source.crop(region).convert("RGBA")
            art.save(ROOT / "assets" / f"m1-panorama-{stage}.png", optimize=True)


if __name__ == "__main__":
    main()
