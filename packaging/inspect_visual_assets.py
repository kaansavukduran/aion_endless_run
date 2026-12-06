"""Inspect the visible pixel grid of game artwork and its registered animation cels."""

import argparse
import hashlib
import json
from math import gcd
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


def repeated_grid(image) -> int:
    """Find exact, reversible whole-pixel enlargement, ignoring invisible RGB."""
    from PIL import Image, ImageChops

    rgba = image.convert("RGBA")
    rgba.paste((0, 0, 0, 0), mask=rgba.getchannel("A").point(lambda alpha: 255 if alpha == 0 else 0))
    bounds = rgba.getchannel("A").getbbox()
    if bounds is None:
        return 1
    rgba = rgba.crop(bounds)
    # Tight bounds also catch a low-density drawing placed at an odd atlas offset.
    divisor = gcd(rgba.width, rgba.height)
    factor = 1
    prime = 2
    while divisor > 1:
        if prime * prime > divisor:
            prime = divisor
        if divisor % prime:
            prime += 1
            continue
        divisor //= prime
        smaller = rgba.resize((rgba.width // prime, rgba.height // prime), Image.Resampling.NEAREST)
        restored = smaller.resize(rgba.size, Image.Resampling.NEAREST)
        if not ImageChops.difference(rgba, restored).getbbox(alpha_only=False):
            rgba = smaller
            factor *= prime
    return factor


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
    from PIL import Image

    with Image.open(path) as image:
        return {"width": width, "height": height, "channels": "RGBA", "bits_per_channel": depth,
                "visible_bounds": image.getchannel("A").getbbox(), "repeated_grid": repeated_grid(image)}


def inspect_registered_art(assets: Path, raster: dict) -> list:
    from PIL import Image

    color_pass = json.loads((assets / "CAMPAIGN-COLOR-PASS.json").read_text(encoding="utf-8"))
    layout = []

    def record(name, family, cells, authored_display, expected_hash=None, native=False,
               samples=2, clear_corners=False):
        image = raster[name]
        if expected_hash:
            with (assets / name).open("rb") as stream:
                if hashlib.file_digest(stream, "sha256").hexdigest() != expected_hash:
                    raise ValueError(f"{name}: art must match its registration")
        for x, y, width, height in cells:
            if (min(width, height) < (MINIMUM_EDGE if samples == 2 else 1) or x < 0 or y < 0
                    or x + width > image["width"] or y + height > image["height"]):
                raise ValueError(f"{name}: out-of-bounds or undersize animation cell")
            if width < authored_display[0] * samples or height < authored_display[1] * samples:
                raise ValueError(f"{name}: cell undersamples the registered game scale")
        bounds = []
        grid = []
        with Image.open(assets / name) as atlas:
            for x, y, width, height in cells:
                cell = atlas.crop((x, y, x + width, y + height))
                visible = cell.getchannel("A").getbbox()
                if visible is None:
                    raise ValueError(f"{family}: registered empty frame at {x},{y}")
                if clear_corners and any(cell.getpixel(p)[3] for p in (
                    (0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)
                )):
                    raise ValueError(f"{family}: background pixels visible around sprite at {x},{y}")
                factor = repeated_grid(cell)
                if native and factor > 1:
                    raise ValueError(f"{family}: frame at {x},{y} is a {factor}x copy of a smaller drawing")
                bounds.append(visible)
                grid.append(factor)
        layout.append({
            "family": family, "path": name, "cells": len(cells),
            "source_cell": cells[0][2:], "registered_world_size": authored_display,
            "frame_visible_bounds": bounds, "frame_repeated_grids": grid,
        })

    for name, entry in color_pass["atlases"].items():
        for index, family in enumerate(entry["families"]):
            record(family["path"].removeprefix("assets/"), f"{name}-{index}",
                   [cell for row in family["cells"] for cell in row], family["display"], family["sha256"], native=True)
    for kind, pickup in color_pass["pickups"].items():
        record("cohesion/pickups.png", kind, [pickup["cell"]], pickup["display"], native=True)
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
    for row, label in enumerate(("intact", "damaged", "destruction")):
        record("m1-shore-turret.png", "shore cannon " + label,
               [[i * 336, row * 228, 336, 228] for i in range(7)], [168, 114], native=True)
    for row, label in enumerate(("metal impact", "Light splash", "Nova discharge")):
        record("campaign-energy-impacts.png", label,
               [[i * 160, row * 128, 160, 128] for i in range(6)], [160, 128], native=True, samples=1)
    record("m1-canal-lining.png", "maintenance passage masonry", [[0, 0, 528, 176]],
           [264, 88], native=True)
    route_signs = "m1-route-signs.png"
    story_plates = [[state * 192, route * 128, 192, 128] for route in range(4) for state in range(2)]
    record(route_signs, "route story plates", story_plates, [88, 38], native=True)
    record(route_signs, "small direction signs", [[i * 192, 512, 192, 128] for i in range(4)], [44, 25])
    record(route_signs, "junction label panel", [[384, 0, 352, 128]], [164, 31])
    record(route_signs, "route approach panel", [[0, 640, 608, 128]], [288, 34])
    with Image.open(assets / route_signs) as atlas:
        for x, y, width, height in story_plates:
            cell = atlas.crop((x, y, x + width, y + height))
            if cell.getbbox() != (8, 36, 184, 112):
                raise ValueError(f"{route_signs}: visible size or planted feet changed")

    def grid(size, columns, count):
        width, height = size
        return [[i % columns * width, i // columns * height, width, height] for i in range(count)]

    gaits = json.loads((assets / "KEEPER-GAITS.json").read_text())
    keeper_cells = grid([gaits["cell"]] * 2, gaits["columns"], gaits["frames_per_gait"])
    for index, keeper in enumerate(gaits["variants"]):
        display = [round(gaits["cell"] * keeper["scale"], 2)] * 2
        for gait in ("walk", "jog"):
            strip = keeper[gait]
            record(strip["path"].removeprefix("assets/"), f"keeper {index} {gait}",
                   keeper_cells, display, strip["sha256"], native=True, samples=2, clear_corners=True)

    boss = json.loads((assets / "m1-root-engine-body-PROVENANCE.json").read_text())
    record("m1-root-engine-body.png", "root engine poses",
           grid(boss["source_cell"], boss["columns"], boss["distinct_frames"]),
           boss["draw_cell"], boss["sha256"], native=True, samples=1, clear_corners=True)
    record("m1-root-eruption.png", "emerging and retreating roots", grid([60, 128], 8, 32),
           [60, 128], native=True, samples=1)
    vehicles = json.loads((assets / "M1-VEHICLE-CABINS.json").read_text())
    scale = vehicles["target_height"] / vehicles["source_height"]
    hull_display = [round(length * scale, 2) for length in vehicles["cell"]]
    for kind in vehicles["types"]:
        record(f"m1-vehicle-{kind}.png", f"{kind} hull and hatch", grid(vehicles["cell"], 4, 16),
               hull_display, native=True, samples=1, clear_corners=True)
    record("m1-vehicle-barrels.png", "four vehicle cannons", grid([128,128], 4, 4),
           [64,64], native=True, samples=1, clear_corners=True)
    hive = json.loads((assets / "m1-hive-defeat-PROVENANCE.json").read_text())
    record("m1-hive-defeat.png", "hive airborne and ground impact", [f["rect"] for f in hive["frames"]],
           hive["cell"], hive["sha256"], native=True, samples=1, clear_corners=True)
    record("m1-action-effects.png", "rocket impact", grid([128,128], 8, 8), [128,128], native=True, samples=1)
    effects = "m1-action-effects.png"
    record(effects, "weapon-specific muzzle flashes", [
        [kind * 48, 128 + frame * 32, 48, 32] for frame in range(3) for kind in range(15)
    ], [48, 32], native=True, samples=1)
    for x, length in [(0, 24), (32, 64), (104, 124), (240, 188), (440, 240)]:
        record(effects, f"Light tongue {length}", [[x, y, length, 32] for y in (224, 256)],
               [length, 32], native=True, samples=1)
    rescue = json.loads((assets / "CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]["rescue-npcs"]
    for keeper, frames in enumerate(rescue["frames"]):
        left, top, right, bottom = frames[5]["bounds"]
        width, height = right - left + 4, bottom - top + 4
        world = [round(size * rescue["scales"][keeper], 2) for size in (width, height)]
        record("cohesion/keeper-gifts.png", f"keeper handoff {keeper}",
               [[beat * 176, keeper * 184, width, height] for beat in range(5)], world, native=True, samples=1)
    for path in sorted((assets / "cohesion").glob("ground-*.png")):
        name = path.relative_to(assets).as_posix()
        record(name, f"{path.stem} floor", [[0, 0, 1408, 256]], [704, 128], native=True)
        record(name, f"{path.stem} bank", [[0, 256, 1408, 128]], [704, 64], native=True)
    for label, rect in {
        "left collar": (144, 0, 8, 24), "right collar": (0, 0, 8, 24),
        "pile": (152, 0, 12, 32), "foot": (164, 0, 20, 8),
        "brace": (48, 32, 32, 32), "reverse brace": (80, 32, 32, 32),
        **{f"deck {i}": (48 + 32*i, 0, 32, 24) for i in range(3)},
    }.items():
        record("campaign-timber.png", label, [[n*2 for n in rect]], rect[2:], native=True, samples=1)
    for label, rect in {"wharf facade": (0, 0, 400, 230), "tide gauge": (407, 0, 38, 88)}.items():
        record("m1-pier-house.png", label, [[n*2 for n in rect]], rect[2:], native=True, samples=1)
    for label, rect, display in [
        ("workshop plank", [34, 241, 447, 81], [55, 11]),
        ("bullseye", [622, 83, 289, 356], [40, 49]),
        ("lantern arch", [1117, 31, 340, 456], [96, 129]),
        ("drafting bench", [48, 575, 444, 377], [132, 112]),
        ("practice dummy", [628, 549, 284, 410], [44, 63]),
        ("broken target", [1062, 748, 412, 147], [56, 20]),
    ]:
        record("workshop-drawings.png", label, [rect], display, native=True, samples=1)
    record("m1-sprint-fire.png", "sprint ribbons", grid([128,72], 8, 16), [128,72], native=True, samples=1)
    record("cohesion/field-mechanisms.png", "field mechanisms", grid([256,192], 4, 16), [128,96], native=True)
    for row, scale in enumerate((.315, .237, .270, .271)):
        cells = [[frame * 320, row * 320, 320, 320] for frame in range(4)]
        record("runner-creature-defeats.png", f"endless defeat {row}", cells,
               [round(320*scale, 2)] * 2, native=True)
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
