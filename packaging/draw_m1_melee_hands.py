"""Author the six heroes' gameplay-scale strike overlays for moving melee."""

from pathlib import Path

from PIL import Image, ImageDraw


CELL = (46, 22)
POSES = [(0, 0), (-2, -2), (6, -2), (18, 0), (10, 3), (2, 1)]
# Outline, sleeve shade, sleeve light, paw shade, paw light, knuckle
HEROES = [
    ("aion", ("#522e4a", "#a5b3df", "#eef4ff", "#cc5b84", "#f895a9", "#ffd0c7")),
    ("sheep", ("#563338", "#b78267", "#ffe2ba", "#66413b", "#9a684b", "#d99a67")),
    ("rabbit", ("#4a2c39", "#c0a694", "#faf0d4", "#96604d", "#d79866", "#f7cb93")),
    ("eren", ("#3d252c", "#26464b", "#548178", "#915137", "#ca8454", "#ffc894")),
    ("armadillo", ("#472932", "#a47b55", "#e6b881", "#804a36", "#b57143", "#efa867")),
    ("frog", ("#263324", "#65533c", "#ceb777", "#50642f", "#8ca143", "#c7ce6d")),
]


def cel(hero, colors, pose):
    ink, sleeve_shadow, sleeve_light, shade, paw, highlight = colors
    reach, rise = pose
    x = 15 + reach
    y = 10 + rise
    image = Image.new("RGBA", CELL)
    d = ImageDraw.Draw(image)
    d.polygon([(5, 8), (8, 6), (x-6, y-4), (x-1, y-3), (x, y+3),
               (x-6, y+6), (9, 15), (5, 13)], fill=ink)
    d.polygon([(6, 9), (9, 7), (x-5, y-3), (x-2, y), (x-6, y+5),
               (9, 14), (6, 12)], fill=sleeve_shadow)
    d.line([(7, 9), (10, 8), (x-5, y-2)], fill=sleeve_light)
    d.polygon([(x-3, y-5), (x+1, y-7), (x+5, y-7), (x+9, y-4),
               (x+10, y+1), (x+7, y+5), (x+1, y+5), (x-3, y+2)], fill=ink)
    d.polygon([(x-2, y-4), (x+1, y-6), (x+5, y-6), (x+8, y-4),
               (x+9, y+1), (x+6, y+4), (x+1, y+4), (x-2, y+2)], fill=shade)
    d.polygon([(x-1, y-4), (x+2, y-5), (x+5, y-5), (x+8, y-3),
               (x+8, y), (x+3, y+2), (x, y+1)], fill=paw)
    d.line([(x+1, y-4), (x+5, y-4), (x+7, y-3)], fill=highlight)
    if hero == "frog":
        # Rounded webbed knuckles catch two close strips of wet light.
        d.line([(x+5, y-3), (x+5, y-1)], fill=shade)
        d.point((x+7, y-2), fill=highlight)
    elif hero == "sheep":
        d.line([(x+5, y-2), (x+6, y+1), (x+5, y+3)], fill=ink)
        d.ellipse((x-3, y-5, x, y-2), fill=sleeve_light)
    else:
        d.line([(x+1, y+1), (x+3, y), (x+6, y+1)], fill=shade)
        if hero == "armadillo":
            d.line([(x+1, y-3), (x+2, y-1)], fill=shade)
            d.point((x+6, y-2), fill=highlight)
    return image


def main():
    atlas = Image.new("RGBA", (len(POSES) * CELL[0], len(HEROES) * CELL[1]))
    for row, (hero, colors) in enumerate(HEROES):
        for index, pose in enumerate(POSES):
            atlas.paste(cel(hero, colors, pose), (index * CELL[0], row * CELL[1]))
    path = Path(__file__).resolve().parents[1] / "assets/m1-melee-hands.png"
    atlas.save(path)


if __name__ == "__main__":
    main()
