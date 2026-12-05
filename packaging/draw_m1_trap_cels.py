"""Register the trap artwork to the existing Mission 1 danger zones."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[1]
CELL = (256, 288)
# Art grid row, first column, full raised-height limit in world pixels.
TRAPS = ((0, 0, 65), (0, 2, 90), (1, 0, 64), (1, 2, 60), (2, 2, 105), (2, 0, 115))


def isolate(image):
    mask = image.getchannel("A").filter(ImageFilter.MedianFilter(3))
    image.putalpha(mask.point(lambda value: 255 if value >= 168 else 0))
    return image


def fitted_pair(sheet, row, column, height_limit):
    width, height = sheet.size
    tile_w, tile_h = width // 4, height // 3
    art = [
        isolate(sheet.crop((col*tile_w, row*tile_h, (col+1)*tile_w, (row+1)*tile_h)))
        for col in (column, column + 1)
    ]
    x0 = min(image.getbbox()[0] for image in art)
    x1 = max(image.getbbox()[2] for image in art)
    y0 = min(image.getbbox()[1] for image in art)
    floor = art[0].getbbox()[3]
    scale = min(200 / (x1 - x0), (height_limit*2)/(floor-y0))
    width, height = round((x1-x0)*scale), round((floor-y0)*scale)
    if (row,column)==(2,0):
        # The two projectiles leave the upper crystal face at ground minus 115.
        height = height_limit*2
    return [
        isolate(image.crop((x0,y0,x1,floor)).resize((width,height),Image.Resampling.LANCZOS))
        for image in art
    ]


def discharge(index, frame):
    fx = Image.new("RGBA", (128,144))
    draw = ImageDraw.Draw(fx)
    if index == 0:
        length = {2:25, 3:49, 4:34}[frame]
        for side in (-1,1):
            arc = [(64+side*17,106),(64+side*24,96),(64+side*14,89),
                   (64+side*(28 if frame==3 else 20),106-length)]
            draw.line(arc, fill="#193d47", width=6)
            draw.line(arc, fill="#51d8e1", width=3)
            draw.line(arc, fill="#efffe5")
            draw.line([arc[1],(64+side*36,90),(64+side*40,82)],fill="#70c7cf")
    elif index == 2:
        peak = {2:69, 3:54, 4:67}[frame]
        for x in (45,64,83):
            tine = [(x-5,95),(x-6,peak+13),(x+1,peak),
                    (x+6,peak+8),(x+4,95)]
            draw.polygon(tine,fill="#9f4f33",outline="#37252a")
            draw.line([(x-4,93),(x-4,peak+15),(x+1,peak+3)],fill="#df985c",width=2)
            draw.line([(x+1,peak+4),(x+3,peak+16)],fill="#f9d58e")
    elif index == 3:
        reach = {2:16, 3:31, 4:22}[frame]
        for side in (-1,1):
            for ox,oy in ((2,0),(9,3),(16,5)):
                x = 64+side*(reach+ox)
                y = 137-(oy*frame)%12
                draw.line((x,y,x+side*5,y+2),fill="#358489",width=3)
                draw.line((x,y-1,x+side*3,y),fill="#9fe6d6")
    return ImageOps.scale(fx,2,Image.Resampling.NEAREST)


def compose(art, row, frame):
    inactive, open_state = art
    canvas = Image.new("RGBA", CELL)
    sprite = inactive if frame in (0,1) else open_state
    positions = ((CELL[0]-sprite.width)//2, CELL[1]-sprite.height)
    if frame == 1:
        light = ImageEnhance.Color(ImageEnhance.Brightness(sprite).enhance(1.18)).enhance(1.12)
        light.putalpha(sprite.getchannel("A"))
        sprite = light
    if frame in (2,4) and row in (1,4,5):
        # The movable material grows from the unchanged housing.
        base = inactive.getbbox()[1]
        raised = Image.new("RGBA", sprite.size)
        raised.paste(inactive, (0,0))
        fraction = .55 if frame==2 else .75
        contact = base+6
        effect = sprite.crop((0,sprite.getbbox()[1],sprite.width,contact))
        height = max(1,round(effect.height*fraction))
        effect = isolate(effect.resize((effect.width,height),Image.Resampling.LANCZOS))
        raised.alpha_composite(effect,(0,contact-height))
        sprite = raised
    if frame >= 2 and row == 2:
        canvas.alpha_composite(discharge(row,frame))
    canvas.alpha_composite(sprite, positions)
    if frame >= 2 and row in (0,3):
        canvas.alpha_composite(discharge(row,frame))
    return canvas


def main():
    source = Image.open(ROOT / "docs/art-source/m1-trap-keys.png").convert("RGBA")
    atlas = Image.new("RGBA",(CELL[0]*5,CELL[1]*len(TRAPS)))
    for row, definition in enumerate(TRAPS):
        art = fitted_pair(source,*definition)
        for frame in range(5):
            atlas.alpha_composite(compose(art,row,frame),(frame*CELL[0],row*CELL[1]))
    atlas.save(ROOT / "assets/m1-hazard-materials.png",optimize=True)


if __name__ == "__main__":
    main()
