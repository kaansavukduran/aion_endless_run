"""Check RGBA source PNGs and the 128 px minimum edge used by Aion art."""

import argparse
import hashlib
import json
from pathlib import Path
import struct


PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"
OTHER_RASTER_FORMATS = {".avif", ".bmp", ".gif", ".jpeg", ".jpg", ".qoi", ".tga", ".tiff", ".webp"}
MINIMUM_EDGE = 128


def minimum_size(size: tuple[int, int]) -> tuple[int, int]:
    width, height = size
    return (
        width * max(1, (MINIMUM_EDGE + width - 1) // width),
        height * max(1, (MINIMUM_EDGE + height - 1) // height),
    )


def preserve_grid_at_minimum(image):
    from PIL import Image

    size = minimum_size(image.size)
    return image if image.size == size else image.resize(size, Image.Resampling.NEAREST)


def inspect_png(path: Path) -> dict:
    with path.open("rb") as stream:
        header = stream.read(29)
    if len(header) != 29 or header[:16] != PNG_SIGNATURE + b"\0\0\0\rIHDR":
        raise ValueError("invalid PNG header")
    width, height, depth, color_type = struct.unpack(">IIBB", header[16:26])
    if not width or not height or depth not in (8, 16) or color_type != 6:
        raise ValueError(f"expected RGBA with at least 8 bits per channel, got type {color_type} at {depth} bits")
    if min(width, height) < MINIMUM_EDGE:
        raise ValueError(f"{width} × {height}: each source edge must be at least {MINIMUM_EDGE} px")
    return {"width": width, "height": height, "channels": "RGBA", "bits_per_channel": depth}


def inspect_registered_art(assets: Path, raster: dict) -> list:
    from PIL import Image

    color_pass = json.loads((assets / "CAMPAIGN-COLOR-PASS.json").read_text(encoding="utf-8"))
    layout = []

    def record(name, family, cells, authored_display, expected_hash=None):
        image = raster[name]
        if expected_hash:
            with (assets / name).open("rb") as stream:
                if hashlib.file_digest(stream, "sha256").hexdigest() != expected_hash:
                    raise ValueError(f"{name}: art must match its registration")
        for x, y, width, height in cells:
            if (min(width, height) < MINIMUM_EDGE or x < 0 or y < 0
                    or x + width > image["width"] or y + height > image["height"]):
                raise ValueError(f"{name}: out-of-bounds or undersize animation cell")
            if width < authored_display[0] * 2 or height < authored_display[1] * 2:
                raise ValueError(f"{name}: cell undersamples the registered game scale")
        layout.append({
            "family": family, "path": name, "cells": len(cells),
            "source_cell": cells[0][2:], "registered_world_size": authored_display,
        })

    for name, entry in color_pass["atlases"].items():
        for index, family in enumerate(entry["families"]):
            record(family["path"].removeprefix("assets/"), f"{name}-{index}",
                   [cell for row in family["cells"] for cell in row], family["display"], family["sha256"])
    for kind, pickup in color_pass["pickups"].items():
        record("cohesion/pickups.png", kind, [pickup["cell"]], pickup["display"])
    record("cohesion/gates.png", "gate", [
        [frame * 256, material * 384, 256, 384] for material in range(3) for frame in range(6)
    ], [128, 192])
    record("cohesion/field-props.png", "field equipment", [
        [column * 384, row * 288, 384, 288] for row, columns in ((0, 3), (1, 4))
        for column in range(columns)
    ], [128, 96])
    record("m1-hazard-materials.png", "trap states", [
        [frame * 256, kind * 288, 256, 288] for kind in range(6) for frame in range(5)
    ], [128, 144])
    route_signs = "m1-route-signs.png"
    story_plates = [[state * 192, route * 128, 192, 128] for route in range(4) for state in range(2)]
    record(route_signs, "route story plates", story_plates, [88, 38])
    record(route_signs, "small direction signs", [[i * 192, 512, 192, 128] for i in range(4)], [44, 25])
    record(route_signs, "junction label panel", [[384, 0, 352, 128]], [164, 31])
    record(route_signs, "route approach panel", [[0, 640, 608, 128]], [288, 34])
    with Image.open(assets / route_signs) as atlas:
        for x, y, width, height in story_plates:
            cell = atlas.crop((x, y, x + width, y + height))
            if cell.getbbox() != (8, 36, 184, 112):
                raise ValueError(f"{route_signs}: visible size or planted feet changed")
            half = cell.resize((width // 2, height // 2), Image.Resampling.NEAREST)
            if half.resize(cell.size, Image.Resampling.NEAREST).tobytes() == cell.tobytes():
                raise ValueError(f"{route_signs}: enlarged low-resolution plate at {x},{y}")
    return layout


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", type=Path, help="save a machine-readable inventory")
    arguments = parser.parse_args()
    assets = Path(__file__).resolve().parents[1] / "assets"
    grids = json.loads((assets / 'SOURCE-PIXEL-GRIDS.json').read_text(encoding='utf-8'))
    inventory = {"minimum_edge": MINIMUM_EDGE, "raster": [], "vector": [], "errors": []}
    for path in sorted(assets.rglob("*")):
        if not path.is_file():
            continue
        name = path.relative_to(assets).as_posix()
        extension = path.suffix.casefold()
        if extension == ".png":
            try:
                record = {"path": name, **inspect_png(path)}
                if name in grids:
                    logical_width, logical_height = grids[name]
                    physical = (record['width'], record['height'])
                    logical = (logical_width, logical_height)
                    expected = minimum_size(logical)
                    if physical != expected:
                        raise ValueError(f"expected {expected} from the registered grid {logical}, got {physical}")
                    record['authored_grid'] = list(logical)
                inventory["raster"].append(record)
            except (ValueError, OSError) as error:
                inventory["errors"].append(f"{name}: {error}")
        elif extension == ".svg":
            inventory["vector"].append(name)
        elif extension in OTHER_RASTER_FORMATS:
            inventory["errors"].append(f"{name}: convert raster artwork to an inspectable RGBA PNG")
    try:
        inventory["registered_art"] = inspect_registered_art(assets, {r["path"]: r for r in inventory["raster"]})
    except (KeyError, ValueError, OSError) as error:
        inventory["errors"].append(f"registered art: {error}")
    if arguments.json:
        arguments.json.parent.mkdir(parents=True, exist_ok=True)
        arguments.json.write_text(json.dumps(inventory, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f'{len(inventory["raster"])} RGBA PNG sources ≥ {MINIMUM_EDGE} px, {len(inventory["vector"])} SVG sources')
    if "registered_art" in inventory:
        print(f'{sum(entry["cells"] for entry in inventory["registered_art"])} sampled cells in play-scale registration')
    for error in inventory["errors"]:
        print(error)
    return int(bool(inventory["errors"]))


if __name__ == "__main__":
    raise SystemExit(main())
