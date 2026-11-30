"""Check the four-channel PNG source contract and describe the visual inventory."""

import argparse
import json
from pathlib import Path
import struct


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
OTHER_RASTER_FORMATS = {".avif", ".bmp", ".gif", ".jpeg", ".jpg", ".qoi", ".tga", ".tiff", ".webp"}


def inspect_png(path: Path) -> dict:
    with path.open("rb") as stream:
        header = stream.read(29)
    if len(header) != 29 or header[:16] != PNG_SIGNATURE + b"\0\0\0\rIHDR":
        raise ValueError("invalid PNG header")
    width, height, depth, color_type = struct.unpack(">IIBB", header[16:26])
    if not width or not height or depth not in (8, 16) or color_type != 6:
        raise ValueError(f"expected RGBA with at least 8 bits per channel, got type {color_type} at {depth} bits")
    return {"width": width, "height": height, "channels": "RGBA", "bits_per_channel": depth}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", type=Path, help="save a machine-readable inventory")
    arguments = parser.parse_args()
    assets = Path(__file__).resolve().parents[1] / "assets"
    inventory = {"raster": [], "vector": [], "errors": []}
    for path in sorted(assets.rglob("*")):
        if not path.is_file():
            continue
        name = path.relative_to(assets).as_posix()
        extension = path.suffix.casefold()
        if extension == ".png":
            try:
                inventory["raster"].append({"path": name, **inspect_png(path)})
            except (ValueError, OSError) as error:
                inventory["errors"].append(f"{name}: {error}")
        elif extension == ".svg":
            inventory["vector"].append(name)
        elif extension in OTHER_RASTER_FORMATS:
            inventory["errors"].append(f"{name}: convert raster artwork to an inspectable RGBA PNG")
    if arguments.json:
        arguments.json.parent.mkdir(parents=True, exist_ok=True)
        arguments.json.write_text(json.dumps(inventory, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f'{len(inventory["raster"])} RGBA PNG sources, {len(inventory["vector"])} SVG sources')
    for error in inventory["errors"]:
        print(error)
    return int(bool(inventory["errors"]))


if __name__ == "__main__":
    raise SystemExit(main())
