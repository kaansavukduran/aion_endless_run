"""Register original, left-facing keeper walking cels for Mission 1."""
import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
CELL = 224
COLUMNS = 4
FRAMES = 12
PIVOT = (112, 204)
GAITS = ("walk",)


def registered_variant(source: Path, row: int, standing_height: float, colors: int) -> dict:
    """All walking poses share a material palette, body scale and physical origin."""
    source_dir = source / f"{row:02d}"
    master_path = source / f"{row:02d}.webp"
    master = None
    if master_path.exists():
        with Image.open(master_path) as archived:
            master = archived.convert("RGBA")
        if master.size != (COLUMNS * CELL, 6 * CELL):
            raise ValueError(f"{master_path}: expected 4 × 6 original registered poses")
    contacts_path = source / f"{row:02d}.contacts.json" if master else source_dir / "contacts.json"
    contacts = json.loads(contacts_path.read_text())
    if any(len(contacts.get(gait, [])) != FRAMES for gait in GAITS):
        raise ValueError(f"{contacts_path}: expected {FRAMES} step registrations for each gait")
    cels = {}
    for gait_index, gait in enumerate(GAITS):
        cels[gait] = []
        # The source stride covers 7.8 texels per walking cel. Center each
        # planted half-step on the authored foot to minimize ankle displacement.
        half_step = FRAMES // 2
        sole_step = 7.8
        anchors = []
        for first in range(0, FRAMES, half_step):
            support = contacts[gait][first:first + half_step]
            offsets = [key.get("contact_pixel_x", key["x"]) - i * sole_step
                       for i, key in enumerate(support)]
            anchors.append(sum(offsets) / len(offsets))
        for index in range(FRAMES):
            if master:
                path = master_path
                offset = gait_index * FRAMES + index
                x, y = offset % COLUMNS * CELL, offset // COLUMNS * CELL
                cel = master.crop((x, y, x + CELL, y + CELL))
            else:
                path = source_dir / f"{gait}-{index:02d}.png"
                with Image.open(path) as original:
                    cel = original.convert("RGBA")
            # Lossless WebP may leave the invisible RGB undefined. It should
            # never influence visible pigment selection or atlas reproducibility.
            alpha = cel.getchannel("A")
            cel.paste((0, 0, 0, 0), mask=alpha.point(lambda a: 255 if a == 0 else 0))
            if cel.size != (CELL, CELL):
                raise ValueError(f"{path}: expected a registered {CELL}-pixel square")
            bounds = cel.getchannel("A").getbbox()
            if not bounds or min(bounds[:2]) < 2 or max(bounds[2:]) > CELL - 2:
                raise ValueError(f"{path}: missing silhouette or transparent sampling gutter")
            # Anchor the planted sole to its travel arc. Apply the correction
            # below the knee so the bag, hands and head retain their posing.
            foot = contacts[gait][index]
            if foot["foot"] in ("near", "far"):
                anchor = anchors[index // half_step]
                x = foot.get("contact_pixel_x", foot["x"])
                shift = round(anchor + (index % half_step) * sole_step - x)
                floor_y = round(foot["y"])
                knee_y = round(foot.get(foot["foot"] + "_knee", (0, (foot["hip"][1] + floor_y) / 2))[1])
                registered = cel.copy()
                for y in range(knee_y, CELL):
                    t = min(1., (y - knee_y) / max(1, floor_y - knee_y))
                    dx = round(shift * t * t * (3. - 2. * t))
                    if dx:
                        registered.paste((0, 0, 0, 0), (0, y, CELL, y+1))
                        registered.paste(cel.crop((0, y, CELL, y+1)), (dx, y))
                cel = registered
                foot["contact_pixel_x"] = x + shift
            cels[gait].append(cel)

    samples = Image.new("RGB", (CELL * COLUMNS, CELL * (FRAMES // COLUMNS)))
    for i, cel in enumerate(cels["walk"]):
        samples.paste(cel.convert("RGB"), (i % COLUMNS * CELL, i // COLUMNS * CELL))
    palette = samples.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    reference = cels["walk"][0].getchannel("A").getbbox()
    reference_height = reference[3] - reference[1]
    variant = {"reference_height": reference_height, "scale": round(standing_height / reference_height, 8)}
    for gait in GAITS:
        sheet = Image.new("RGBA", (CELL * COLUMNS, CELL * (FRAMES // COLUMNS)))
        frames = []
        for index, cel in enumerate(cels[gait]):
            alpha = cel.getchannel("A")
            colored = cel.convert("RGB").quantize(palette=palette, dither=Image.Dither.NONE).convert("RGBA")
            colored.putalpha(alpha)
            colored.paste((0, 0, 0, 0), mask=alpha.point(lambda a: 255 if a == 0 else 0))
            sheet.paste(colored, (index % COLUMNS * CELL, index // COLUMNS * CELL))
            registration = {"bounds": list(alpha.getbbox())}
            foot = contacts[gait][index]
            support = foot["foot"]
            if support not in ("near", "far", "air"):
                raise ValueError(f"{contacts_path}: unknown support foot {support!r}")
            registration["support"] = support
            if support != "air":
                # The shoe's geometric midpoint can sit between empty texels
                # during a heel or toe plant. Use the drawn sole when supplied.
                x = foot.get("contact_pixel_x", foot["x"])
                y = foot["y"]
                px, py = round(x), round(y)
                sole = alpha.crop((px - 1, py - 1, px + 2, py + 2))
                if not (0 <= px < CELL and 0 <= py < CELL) or sole.getextrema()[1] < 128:
                    raise ValueError(f"{contacts_path}: {gait} {index} has no visible sole at {(x, y)}")
                registration["contact"] = [round(x, 2), round(y, 2)]
            frames.append(registration)
        destination = ASSETS / "keeper-gaits" / f"{row:02d}-{gait}.png"
        destination.parent.mkdir(exist_ok=True)
        sheet.save(destination, optimize=True)
        # Transparent texels are already scrubbed. Repainting their borders
        # would waste web-pack bytes and change the canonical pixel art.
        settings = destination.with_suffix(".png.import")
        if not settings.exists():
            settings.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n'
                                '\n[params]\ncompress/mode=0\nmipmaps/generate=false\n'
                                'process/fix_alpha_border=false\n')
        variant[gait] = {
            "path": destination.relative_to(ROOT).as_posix(),
            "sha256": hashlib.sha256(destination.read_bytes()).hexdigest(),
            "frames": frames,
        }
    return variant


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, nargs="?", default=ROOT / "docs/art-source/keeper-gaits",
                        help="Registered NN.webp masters, or per-identity folders of separate RGBA cels")
    parser.add_argument("--colors", type=int, default=128)
    args = parser.parse_args()
    rescue = json.loads((ASSETS / "CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]["rescue-npcs"]
    variants = []
    for row, source_scale in enumerate(rescue["scales"]):
        body = rescue["frames"][row][6]["body_bounds"]
        variants.append(registered_variant(args.source, row, (body[3] - body[1]) * source_scale, args.colors))
    manifest = {"cell": CELL, "columns": COLUMNS, "origin": list(PIVOT), "source_facing": -1,
                "frames_per_gait": FRAMES, "colors_per_keeper": args.colors, "variants": variants}
    (ASSETS / "KEEPER-GAITS.json").write_text(json.dumps(manifest, indent=2) + "\n")


if __name__ == "__main__":
    main()
