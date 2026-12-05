"""Register the individually drawn heavy and warden poses without changing physics."""

import hashlib
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

from draw_campaign_pixel_pass import registered_cel

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"
KEYS = ROOT / "docs/art-source"
FAMILIES = {"heavy-machines": ("m1-heavy-poses.png", 4), "mini-bosses": ("m1-warden-poses.png", 3)}
# Body arcs in stored texels. The nearest feet stay on the previous anchor.
FLEX = ((0, 1, 2, 3, -2, -1), (0, 1, 2, 3, 4, 5),
        (3, 1, -1, -4, -2, 0), (-3, -2, -1, 0, 1, 2))


def clean_art(sprite):
    mask = sprite.getchannel("A").filter(ImageFilter.MedianFilter(3))
    mask = mask.point(lambda value: 255 if value >= 177 else 0)
    clipped = mask.copy()
    # Eliminate the occasional neighboring nozzle tip crossing a cell border.
    for x in (0,1,2,mask.width-1,mask.width-2,mask.width-3):
        for y in range(mask.height):
            if clipped.getpixel((x,y)) == 255:
                ImageDraw.floodfill(clipped,(x,y),128)
    area = clipped.histogram()
    if area[128] < area[255]*.13:
        mask = clipped.point(lambda value: 255 if value == 255 else 0)
    rgb = ImageEnhance.Color(sprite.convert("RGB")).enhance(.91).convert("RGBA")
    rgb.putalpha(mask)
    return rgb.crop(mask.getbbox())


def keys_for_family(sheet, index, rows):
    width, height = sheet.size
    y0, y1 = index*height//rows, (index+1)*height//rows
    return [
        clean_art(sheet.crop((col*width//4, y0, (col+1)*width//4, y1)))
        for col in range(4)
    ]


def inertial_art(base, amount):
    """Apply a small body flex while keeping the contact row fixed."""
    if amount == 0:
        return base
    width,height = base.size
    bounds = base.getbbox()
    bands = [0,bounds[1]+(height-bounds[1])//3,
             bounds[1]+(height-bounds[1])*2//3,bounds[3],height]
    shifts = [amount,amount,round(amount*.42),0,0]
    mesh = []
    for (start,end),(dx0,dx1) in zip(zip(bands,bands[1:]),zip(shifts,shifts[1:])):
        if start==end:
            continue
        mesh.append(((0,start,width,end),(-dx0,start,-dx1,end,width-dx1,end,width-dx0,start)))
    return base.transform(base.size,Image.Transform.MESH,mesh,Image.Resampling.NEAREST)


def register_family(old_spec, old_image, key_sheet, family, index, row_count):
    previous_row = index*4
    source, sx, sy = registered_cel(old_image,old_spec["frames"][previous_row][0],
                                    old_spec["scales"][previous_row])
    sx = (sx-family["offset"][0])*2
    sy = (sy-family["offset"][1])*2
    bx0,by0,bx1,by1 = (value*2 for value in source.getbbox())
    pivot_x = sx+(bx0+bx1)//2
    support = sy+by1

    key_poses = keys_for_family(key_sheet,index,row_count)
    display_w,display_h = (value*2 for value in family["display"])
    size = (display_w,display_h)
    scale = min((bx1-bx0)/key_poses[0].width, (by1-by0)/key_poses[0].height,
                (display_w-24)/max(art.width for art in key_poses),
                (support-10)/max(art.height for art in key_poses))
    output_path = ROOT / family["path"]
    with Image.open(output_path) as previous:
        output = Image.new("RGBA",previous.size)

    for phase, art in enumerate(key_poses):
        pose = art.resize((round(art.width*scale),round(art.height*scale)),Image.Resampling.LANCZOS)
        pose.putalpha(pose.getchannel("A").point(lambda value:255 if value>=145 else 0))
        frame = Image.new("RGBA",size)
        left = max(8,min(display_w-pose.width-8,pivot_x-pose.width//2))
        frame.alpha_composite(pose,(left,support-pose.height))
        for moment,(x,y,w,h) in enumerate(family["cells"][phase]):
            assert (w,h)==size
            sample = inertial_art(frame,FLEX[phase][moment%6])
            art_bounds = sample.getbbox()
            assert art_bounds[3]==support and art_bounds[0]>0 and art_bounds[2]<w
            output.alpha_composite(sample,(x,y))
    output.save(output_path,optimize=True)
    family["sha256"] = hashlib.sha256(output_path.read_bytes()).hexdigest()
    family["authored_poses"] = 4
    family["floor_line_texel"] = support


def apply(register):
    specs = json.loads((ASSETS / "CAMPAIGN-EXPANSION-PROVENANCE.json").read_text())["atlases"]
    for key,(filename,rows) in FAMILIES.items():
        spec = specs[key]
        original = Image.open(ROOT / spec["path"]).convert("RGBA")
        keys = Image.open(KEYS / filename).convert("RGBA")
        for index,family in enumerate(register["atlases"][key]["families"]):
            register_family(spec,original,keys,family,index,rows)


def main():
    path = ASSETS / "CAMPAIGN-COLOR-PASS.json"
    register = json.loads(path.read_text())
    apply(register)
    path.write_text(json.dumps(register,separators=(",",":"))+"\n")


if __name__ == "__main__":
    main()
