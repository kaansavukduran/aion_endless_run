"""Place the Elder's four drawings on the same authored stage anchor."""

from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
CELL = 256
FLOOR = 250
SUPPORT_X = 89


def main():
    source = Image.open(ROOT / "docs/art-source/m1-workshop-elder-poses.png").convert("RGBA")
    out = Image.new("RGBA",(4*CELL,CELL))
    artworks = []
    for index in range(4):
        cel = source.crop((index*source.width//4,0,(index+1)*source.width//4,source.height))
        mask = cel.getchannel("A").filter(ImageFilter.MedianFilter(3))
        cel.putalpha(mask.point(lambda value:255 if value>=172 else 0))
        bounds = cel.getbbox()
        artworks.append(cel.crop(bounds))
    scale = min(242/max(art.height for art in artworks),
                218/max(art.width for art in artworks))
    for index,art in enumerate(artworks):
        width,height = round(art.width*scale),round(art.height*scale)
        pose = art.resize((width,height),Image.Resampling.LANCZOS)
        pose.putalpha(pose.getchannel("A").point(lambda value:255 if value>=151 else 0))
        toned = ImageEnhance.Color(pose.convert("RGB")).enhance(.9).convert("RGBA")
        toned.putalpha(pose.getchannel("A"))
        sole = pose.getchannel("A").crop((0,height-4,width,height)).getbbox()
        left = min(CELL-width-4,max(4,SUPPORT_X-sole[0]))
        out.alpha_composite(toned,(index*CELL+left,FLOOR-height))
    out.save(ROOT / "assets/workshop-elder.png",optimize=True)


if __name__ == "__main__":
    main()
