"""Import an original Mission 1 environment painting for the indicated game view."""

import argparse
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
VIEWS = (
    "shore", "quay", "fork_one", "canopy", "fork_two", "causeway", "water",
    "terrace", "roots", "relay", "arena", "shore-portrait", "arena-portrait",
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("view", choices=VIEWS)
    parser.add_argument("painting", type=Path, help="Full-size original canvas for this view")
    args = parser.parse_args()
    with Image.open(args.painting) as source:
        portrait = args.view.endswith("-portrait")
        minimum = (1024, 1536) if portrait else (1536, 1024)
        if any(size < limit for size, limit in zip(source.size, minimum)):
            parser.error(f"{args.view} needs an original painting at least {minimum[0]} × {minimum[1]}")
        if (source.height > source.width) != portrait:
            parser.error(f"The painting orientation does not match {args.view}")
        output = ROOT / "assets" / f"m1-panorama-{args.view}.png"
        source.convert("RGBA").save(output, optimize=True)


if __name__ == "__main__":
    main()
