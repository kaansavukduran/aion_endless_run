"""Fit the three four-drawing hive effect strips to a compact fixed atlas."""

from pathlib import Path

from PIL import Image, ImageChops, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
CELL = (96,80)


def clean(sprite):
    red, green, blue, alpha = sprite.split()
    fringe = ImageChops.multiply(red.point(lambda v: 255 if v>218 else 0),
                                 green.point(lambda v: 255 if v<75 else 0))
    fringe = ImageChops.multiply(fringe,blue.point(lambda v: 255 if v<65 else 0))
    alpha = ImageChops.subtract(alpha,fringe).filter(ImageFilter.MedianFilter(3))
    sprite.putalpha(alpha.point(lambda v: 0 if v<151 else 255))
    return sprite.crop(sprite.getbbox())


def main():
    source = Image.open(ROOT / "docs/art-source/m1-hive-fx-keys.png").convert("RGBA")
    atlas = Image.new("RGBA",(CELL[0]*4,CELL[1]*3))
    for row in range(3):
        for col in range(4):
            width,height=source.size
            sprite = clean(source.crop((col*width//4+4,row*height//3+4,
                                       (col+1)*width//4-4,(row+1)*height//3-4)))
            sprite.thumbnail((88,72),Image.Resampling.LANCZOS)
            sprite.putalpha(sprite.getchannel("A").point(lambda v:255 if v>156 else 0))
            base = (row+1)*CELL[1]-4 if row==2 else row*CELL[1]+(CELL[1]+sprite.height)//2
            atlas.alpha_composite(sprite,(col*CELL[0]+(CELL[0]-sprite.width)//2,base-sprite.height))
    atlas.save(ROOT / "assets/m1-hive-particles.png",optimize=True)


if __name__ == "__main__":
    main()
