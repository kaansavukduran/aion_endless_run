"""Register four illustrated field mechanisms and articulate only their moving parts."""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps

from draw_m1_field_density import register

ROOT = Path(__file__).resolve().parents[1]
SIZE = (256, 192)
FLOOR = 184
# All coordinates below are in stored texels (two per world unit).
BODIES = ((192,72), (192,160), (176,160), (112,176))


def anchored(frame, x=128):
    cel = Image.new("RGBA", SIZE)
    cel.alpha_composite(frame, (x-frame.width//2, FLOOR-frame.height))
    return cel


def cover(frame, beat):
    stage = frame.copy()
    pen = ImageDraw.Draw(stage)
    if beat in (1, 2):
        breaks = [(128,18),(119,29),(122,35),(109,43),(111,50)]
        if beat == 2:
            breaks.extend([(100,56),(103,64),(97,70)])
            pen.line([(120,32),(136,36),(141,40)], fill="#473339", width=2)
        pen.line([(x+1,y) for x,y in breaks], fill="#b69a73", width=2)
        pen.line(breaks, fill="#3b2b30", width=3)
    if beat == 3:
        # Break at old mortar joints, then settle the two dislodged cap fragments.
        rubble = frame.crop((0,42,192,72))
        rubble.alpha_composite(frame.crop((30,23,82,37)).rotate(11,expand=True), (42,3))
        rubble.alpha_composite(frame.crop((100,26,155,42)).rotate(-9,expand=True), (108,4))
        mask = Image.new("L", rubble.size)
        ImageDraw.Draw(mask).polygon([(0,21),(8,18),(15,19),(25,14),(38,15),(46,9),(52,8),(58,10),(72,5),(84,8),(97,15),(107,13),(115,10),(123,13),(133,7),(149,7),(158,10),(169,13),(178,12),(188,18),(192,20),(192,30),(0,30)], fill=255)
        rubble.putalpha(ImageChops.multiply(mask, rubble.getchannel("A")))
        stage = rubble
    return anchored(stage)


def grate(frame, beat):
    stage = frame.copy()
    if beat == 1:
        pen = ImageDraw.Draw(stage)
        for x, y in [(88,88),(99,60),(115,111)]:
            pen.line([(x-3,y-5),(x+2,y-1),(x-2,y+5)], fill="#422e37", width=3)
            pen.line([(x-2,y-5),(x+3,y-2)], fill="#ebba7e", width=1)
    elif beat >= 2:
        # The leaf splits. Both mounting pillars stay bolted to the sill.
        # Keep the opening physically transparent and leave a little bent metal.
        left,top,right,bottom=53,40,138,142
        stage.paste((0,0,0,0), (left,top,right,bottom))
        slat = frame.crop((83,46,92,98 if beat==2 else 86))
        edge = slat.rotate(-18 if beat==2 else -38, expand=True)
        stage.alpha_composite(edge, (left-4,bottom-edge.height))
        edge = ImageOps.mirror(slat).rotate(19 if beat==2 else 44, expand=True)
        stage.alpha_composite(edge,(right-edge.width+3,bottom-edge.height))
    return anchored(stage)


def pump(frame, beat):
    stage = frame.copy()
    if beat:
        # Rotate the spokes inside their bearing, leaving the casting and feet anchored.
        wheel = (6,58,61,110)
        bearing = frame.crop(wheel)
        mask = Image.new("L",bearing.size)
        ImageDraw.Draw(mask).ellipse((1,1,bearing.width-2,bearing.height-2),fill=255)
        stage.paste(bearing.rotate((0,8,19,39)[beat],Image.Resampling.NEAREST),wheel[:2],mask)
        gauge=(130,64,135,81)
        ink=ImageDraw.Draw(stage)
        top=(80,77,67,65)[beat]
        ink.rectangle((gauge[0],top,gauge[2],gauge[3]), fill="#427a75")
        ink.line((gauge[0],top,gauge[2],top), fill="#9fd6bd",width=2)
    return anchored(stage)


def pennant(frame,beat):
    # Separate the flag from the pole at the sewn mast edge. Wave amplitude
    # grows toward the loose tip; the pole and its footing do not rotate.
    stage=frame.copy()
    left,top,right,bottom=37,26,112,104
    cloth=stage.crop((left,top,right,bottom))
    stage.paste((0,0,0,0),(left,top,right,bottom))
    rise=(11,-4,5,-8)[beat]
    spread=(.79,.99,.88,1.)[beat]
    width=round(cloth.width*spread)
    cloth=cloth.resize((width,cloth.height), Image.Resampling.NEAREST)
    for x in range(width):
        t=x/(width-1)
        y=round(rise*t*t + (5 if beat%2 else -3)*t*(1-t)*4)
        stage.alpha_composite(cloth.crop((x,0,x+1,cloth.height)),(left+x,top+y))
    # At x=96 the original asymmetric flag cell planted its mast.
    return anchored(stage, 126)


def main():
    sheet=Image.open(ROOT/"docs/art-source/m1-field-mechanism-keys.png").convert("RGBA")
    W,H=sheet.size
    boundary_x,boundary_y=round(W*.528),round(H*.39)
    keys=[(0,0,boundary_x,boundary_y),(boundary_x,0,W,boundary_y),
          (0,boundary_y,boundary_x,H),(boundary_x,boundary_y,W,H)]
    atlas=Image.new("RGBA",(SIZE[0]*4,SIZE[1]*4))
    for row,(bounds,fit,paint) in enumerate(zip(keys,BODIES,(cover,grate,pump,pennant),strict=True)):
        body=sheet.crop(bounds)
        body.putalpha(body.getchannel("A").point(lambda a:255 if a>=190 else 0))
        body=register(body.crop(body.getbbox()),fit)
        for beat in range(4):
            atlas.alpha_composite(paint(body,beat),(beat*SIZE[0],row*SIZE[1]))
    atlas.save(ROOT/"assets/cohesion/field-mechanisms.png",optimize=True)


if __name__ == "__main__":
    main()
