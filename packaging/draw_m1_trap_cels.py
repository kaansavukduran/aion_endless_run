"""Register the trap artwork to the existing Mission 1 danger zones."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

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
    fx = Image.new("RGBA", CELL)
    d = ImageDraw.Draw(fx)
    if index == 0:
        lift={2:49,3:93,4:67}[frame]
        for side in (-1,1):
            def pt(dx,y):return (128+side*dx,y)
            points=[pt(35,212),pt(47,196),pt(39,187),pt(33,184),
                    pt(41+frame,174),pt(55 if frame==3 else 46,212-lift)]
            d.line(points,fill="#244a56",width=8)
            d.line(points,fill="#4eacbc",width=5)
            d.line(points,fill="#c5f7dc",width=2)
            branch=[points[2],pt(53,181),pt(61,177),pt(66,165)]
            d.line(branch,fill="#4d9da9",width=3)
            d.line(branch[1:],fill="#b0e3ce")
            for dx,y in ((45,159),(63,169)):
                x,j=pt(dx,y+frame)
                d.line((x,j,x+side*2,j-3),fill="#a4dbcb")
    elif index == 2:
        peak={2:138,3:108,4:134}[frame]
        for x,delta in ((90,3),(128,-4),(166,5)):
            y=peak+delta
            tine=[(x-11,191),(x-10,y+24),(x+2,y),(x+12,y+15),(x+8,191)]
            d.polygon(tine,fill="#422d31")
            d.polygon([(x-8,187),(x-8,y+26),(x+2,y+4),(x,y+22),(x-1,186)],fill="#bd7149")
            d.polygon([(x+1,y+20),(x+3,y+5),(x+9,y+16),(x+5,187),(x,187)],fill="#8b4c3b")
            d.line([(x-7,y+25),(x+1,y+6),(x+1,y+13)],fill="#ffd58d",width=2)
            for notch in (30,44,58):
                if y+notch<182:
                    d.line([(x-8,y+notch),(x-2,y+notch+2),(x+6,y+notch)],fill="#684136",width=2)
            d.line([(x-5,184),(x-3,y+23)],fill="#dd9959")
    elif index == 3:
        reach={2:28,3:52,4:39}[frame]
        for side in (-1,1):
            for i,(delta,up) in enumerate(((8,3),(24,12),(37,19))):
                x=128+side*(reach+delta)
                y=271-up+frame%3*3
                splash=[(x-side*9,y+4),(x-side*2,y-2),(x+side*5,y-10),(x+side*3,y-2),(x+side*9,y+1),(x+side*2,y+3)]
                d.polygon(splash,fill="#548e90")
                d.line([splash[0],splash[1],splash[2]],fill="#bcdfc5",width=2)
                if i: d.ellipse((x+side*3-2,y-17,x+side*3+2,y-13),fill="#8fc6bb")
    return fx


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
