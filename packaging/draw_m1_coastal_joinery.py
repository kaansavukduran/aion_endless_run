"""Register the original illustrated wharf joinery at two texels per world unit."""
from pathlib import Path

from PIL import Image, ImageOps

from draw_m1_field_density import register

ROOT = Path(__file__).resolve().parents[1]
KEYS = ROOT / 'docs/art-source/m1-coastal-joinery-keys.png'


def artwork():
    sheet = Image.open(KEYS).convert('RGBA')
    # The source contains an asymmetrical contact sheet. Boxes isolate each object.
    bounds = ((10,50,1072,534), (1250,0,1470,542), (12,668,1075,850), (1285,563,1468,955))
    pieces = []
    for box in bounds:
        piece = sheet.crop(box)
        pieces.append(piece.crop(piece.getchannel('A').getbbox()))
    return pieces


def make_wall():
    facade, gauge, _, _ = artwork()
    atlas = Image.new('RGBA',(896,460))
    atlas.alpha_composite(register(facade,(800,460)),(0,0))
    atlas.alpha_composite(register(gauge,(76,176)),(814,0))
    atlas.save(ROOT/'assets/m1-pier-house.png',optimize=True)


def make_platform():
    _, gauge, plank, pile = artwork()
    atlas = Image.new('RGBA',(384,192))
    deck = register(plank,(384,48))
    # Three adjacent, full-resolution grain lengths. Sample the straighter
    # middle span and leave the two copper casting ends in their own cells.
    atlas.alpha_composite(deck.crop((72,0,264,48)),(96,0))
    atlas.alpha_composite(deck.crop((0,0,24,48)).resize((16,48),Image.Resampling.NEAREST),(288,0))
    atlas.alpha_composite(deck.crop((360,0,384,48)).resize((16,48),Image.Resampling.NEAREST),(0,0))
    # Repeat only the sawn length of the pile; the cap and foot are unique.
    pw,ph = pile.size
    timber = pile.crop((0,round(ph*.12),round(pw*.87),round(ph*.89)))
    atlas.alpha_composite(register(timber,(24,64)),(304,0))
    gw,gh = gauge.size
    atlas.alpha_composite(register(gauge.crop((0,round(gh*.88),gw,gh)),(40,16)),(328,0))
    diagonal = register(timber,(12,79)).rotate(-44,Image.Resampling.NEAREST,expand=True)
    brace = ImageOps.contain(diagonal,(64,64),Image.Resampling.NEAREST)
    atlas.alpha_composite(brace,(96,64))
    atlas.alpha_composite(ImageOps.mirror(brace),(160,64))
    atlas.save(ROOT/'assets/campaign-timber.png',optimize=True)


if __name__ == '__main__':
    make_wall()
    make_platform()
