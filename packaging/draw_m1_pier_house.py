"""Build the original Fener Junction wall and canal support at world pixel scale."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


ATLAS = Path(__file__).resolve().parent.parent / "assets/m1-pier-house.png"
WIDTH, HEIGHT = 400, 230
image = Image.new("RGBA", (448, 230))
draw = ImageDraw.Draw(image)
rng = Random(4290)


def rect(x, y, w, h, color):
    draw.rectangle((x, y, x + w - 1, y + h - 1), fill=color)


def arch(x, y, w, h, color, inset=14):
    draw.polygon(
        [(x, y + inset), (x + inset, y), (x + w - inset - 1, y),
         (x + w - 1, y + inset), (x + w - 1, y + h - 1), (x, y + h - 1)],
        fill=color,
    )


def bolt(x, y):
    rect(x, y, 4, 4, "#272c34")
    rect(x + 1, y, 2, 2, "#8d8f79")
    rect(x + 1, y, 1, 1, "#b8ae91")


def woodwork():
    rect(0, 0, WIDTH, HEIGHT, "#302c32")
    colors = ("#503e38", "#554035", "#514137", "#5e473a", "#483937")
    darks = ("#4a3a36", "#413435", "#473a39", "#514139")
    for row, y in enumerate(range(12, 216, 12)):
        for x in range(-44 + row % 2 * 26, WIDTH, 52):
            left, right = max(0, x), min(WIDTH, x + 50)
            rect(left, y, right - left, 10, rng.choice(darks if y > 160 else colors))
            rect(left, y, right - left, 2, "#83634b" if y < 156 else "#665144")
            rect(left, y + 9, right - left, 1, "#342e33")
            for _ in range(3):
                start = rng.randrange(left, right)
                width = min(rng.randrange(5, 25), right - start)
                rect(start, y + rng.randrange(3, 9), width, 1,
                     rng.choice(("#614939", "#705441", "#443b39")))
            if 8 < left < WIDTH - 8:
                rect(left + 2, y + 5, 2, 2, "#302d32")


def timber_post(x):
    rect(x, 8, 19, 211, "#342d33")
    rect(x + 3, 9, 13, 207, "#725646")
    rect(x + 3, 11, 3, 203, "#ab8061")
    rect(x + 7, 9, 2, 207, "#886552")
    rect(x + 14, 9, 2, 207, "#564238")
    for y in (11, 129, 196):
        rect(x + 1, y, 18, 10, "#414a4a")
        rect(x + 1, y, 18, 2, "#818978")
        bolt(x + 5, y + 4)
        bolt(x + 12, y + 4)


def window(x, y, w=78):
    # Staggered inset cuts read as an opening in the wall at 1×, even on mobile.
    arch(x + 3, y + 5, w, 72, "#352e33")
    arch(x, y, w, 69, "#35373a")
    arch(x + 3, y + 2, w - 6, 65, "#907259")
    arch(x + 6, y + 5, w - 12, 61, "#5f6255", 12)
    arch(x + 8, y + 9, w - 16, 53, "#392e31", 11)
    arch(x + 10, y + 10, w - 20, 50, "#a87144", 11)
    arch(x + 14, y + 11, w - 28, 44, "#d19354", 10)
    rect(x + 17, y + 28, w - 34, 27, "#b87846")
    rect(x + 22, y + 17, w - 44, 18, "#f3bf73")
    rect(x + 24, y + 16, w - 49, 5, "#ffe0a0")
    for i in range(12):
        px = rng.randrange(x + 16, x + w - 22)
        py = rng.randrange(y + 21, y + 53)
        rect(px, py, rng.randrange(2, 6), 1, rng.choice(("#c08b55", "#ebb275", "#fac87f")))
    rect(x + w // 2 - 2, y + 9, 5, 52, "#4d4440")
    rect(x + w // 2 - 2, y + 10, 1, 49, "#9f8260")
    for bar_y in (y + 30, y + 46):
        rect(x + 9, bar_y, w - 18, 4, "#574739")
        rect(x + 11, bar_y, w - 24, 1, "#ad8a63")
    rect(x - 2, y + 64, w + 4, 6, "#49433c")
    rect(x - 2, y + 64, w + 4, 2, "#ba8d63")
    bolt(x + 5, y + 59)
    bolt(x + w - 9, y + 59)


def vent(x, y):
    arch(x + 3, y + 3, 88, 60, "#332e34", 10)
    arch(x, y, 88, 59, "#3f494b", 10)
    arch(x + 2, y + 1, 84, 56, "#788677", 10)
    arch(x + 7, y + 6, 74, 46, "#303c41", 8)
    rect(x + 9, y + 15, 70, 35, "#28353b")
    for row in range(5):
        py = y + 17 + row * 7
        rect(x + 11, py, 66, 5, "#485555")
        rect(x + 11, py, 65, 1, "#879382")
        rect(x + 15 + row * 9, py + 1, 9 + row, 1, "#6c796d")
    for dx in (3, 80):
        for dy in (11, 49):
            bolt(x + dx, y + dy)


def lamp(x, y):
    rect(x + 3, y - 4, 14, 23, "#352c32")
    rect(x + 5, y - 2, 10, 18, "#866342")
    rect(x + 7, y + 2, 6, 11, "#ffd691")
    rect(x + 8, y + 2, 3, 8, "#ffeab0")
    rect(x + 6, y + 6, 8, 2, "#93714d")
    rect(x + 4, y - 1, 12, 2, "#646d65")


woodwork()
for post in (0, 116, 266, 381):
    timber_post(post)
window(29, 39)
window(289, 48)
vent(155, 47)
# Faceted structural diagonal timber, not merely horizontal wall paper.
for x in (22, 282):
    draw.polygon([(x, 172), (x + 8, 172), (x + 59, 132), (x + 59, 124)], fill="#382e32")
    draw.polygon([(x + 1, 169), (x + 4, 172), (x + 59, 128), (x + 57, 125)], fill="#91674f")
    draw.line((x + 3, 168, x + 56, 127), fill="#bb8966")
    bolt(x + 3, 166)
# Weathered copper pipe intersects the center vent and anchors to the sill.
rect(189, 109, 18, 56, "#383538")
rect(193, 109, 11, 54, "#796456")
rect(194, 109, 3, 54, "#be9070")
rect(200, 109, 3, 54, "#534640")
rect(191, 145, 15, 12, "#4a5351")
rect(192, 145, 14, 2, "#879181")
rect(199, 164, 46, 11, "#514240")
rect(199, 164, 41, 2, "#a67e60")
rect(240, 170, 10, 45, "#5d4c46")
rect(241, 174, 2, 40, "#a48169")
for x in (29, 347):
    lamp(x, 197)
rect(0, 212, WIDTH, 18, "#373135")
rect(0, 214, WIDTH, 8, "#765e4c")
rect(0, 214, WIDTH, 2, "#a17c5c")
rect(0, 221, WIDTH, 3, "#5e4e45")
rect(0, 228, WIDTH, 2, "#282c32")
rect(0, 0, WIDTH, 10, "#504739")
rect(0, 0, WIDTH, 2, "#a38964")
rect(0, 4, WIDTH, 1, "#816c55")
for x in range(12, WIDTH - 4, 46):
    bolt(x, 220)
    rect(x, 1, 2, 2, "#c4a47c")

# Stanchion tile for the drained channel. Its base is on pixel y=87.
x = 407
rect(x + 8, 0, 22, 7, "#33383f")
rect(x + 5, 1, 26, 3, "#979078")
rect(x + 11, 7, 14, 76, "#3a4249")
rect(x + 12, 7, 11, 76, "#606a68")
rect(x + 12, 8, 2, 73, "#a1a28a")
rect(x + 16, 8, 2, 73, "#787e73")
rect(x + 21, 9, 2, 70, "#485455")
for y in (26, 55, 71):
    rect(x + 9, y, 17, 5, "#766551")
    rect(x + 10, y, 14, 1, "#b48b6d")
    bolt(x + 19, y + 1)
rect(x + 5, 80, 28, 8, "#44454a")
rect(x + 7, 80, 23, 2, "#8e7d67")
rect(x + 9, 83, 19, 2, "#70645c")

image.save(ATLAS, optimize=True)
