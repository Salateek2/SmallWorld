"""Makes the old mine's art in assets/mine:
  stone, coal, copper, shard .png   ore icons, cut out of the pack's tileset (without their shadow)
  entrance.png    timber-framed way in, drawn over a cliff face (32 x 32)
  door.png        the stone door with the mark on it (2 frames of 32 x 32: dull, glowing)
  names.png       the wall of names (48 x 32)
  torch.png       a wall torch without its flame (8 x 12)
  light.png       soft round light for the lanterns and crystals (128 x 128)
Run: python tools/make_mine.py
"""
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
TILESET = os.path.join(ROOT, "Sunnyside_World_Assets", "Tileset", "spr_tileset_sunnysideworld_16px.png")
OUT = os.path.join(ROOT, "mine")
ORES = {"stone": (55, 30), "coal": (55, 24), "shard": (55, 26), "copper": (55, 28)}

# the pack's colours
DARK = (38, 24, 34, 255)
HOLE = (24, 16, 26, 255)
OUTLINE = (79, 41, 47, 255)
WOOD = (184, 111, 80, 255)
WOOD_LIGHT = (228, 166, 114, 255)
WOOD_SHADE = (134, 74, 62, 255)
STONE = (90, 105, 136, 255)
STONE_LIGHT = (139, 155, 180, 255)
STONE_SHADE = (58, 68, 102, 255)
STONE_LINE = (38, 43, 68, 255)
GLOW = (44, 232, 245, 255)
GLOW_LIGHT = (214, 252, 255, 255)

# The mark: a swirly eye with lines coming out
MARK = [
    "......#......",
    "..#...#...#..",
    "...#.....#...",
    "....#####....",
    "..##.....##..",
    ".#...###...#.",
    "#...#...#...#",
    "#...#.#.#...#",
    ".#..#.###..#.",
    "..#..#....#..",
    "...#######...",
    "..#.......#..",
    ".#....#....#.",
]


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def draw_mark(image, x, y, colour, middle=None):
    for row, line in enumerate(MARK):
        for col, c in enumerate(line):
            if c == "#":
                inner = 4 <= col <= 8 and 5 <= row <= 9
                image.putpixel((x + col, y + row), middle if middle and inner else colour)


def ore(tile):
    sheet = Image.open(TILESET).convert("RGBA")
    x, y = tile[0] * 16, tile[1] * 16
    image = sheet.crop((x, y, x + 16, y + 16))
    for px in range(16):
        for py in range(16):
            if image.getpixel((px, py))[3] < 255:  # the shadow is see-through
                image.putpixel((px, py), (0, 0, 0, 0))
    return image.crop(image.getbbox())


def entrance():
    image = new(32, 32)
    d = ImageDraw.Draw(image)
    d.rectangle([5, 7, 26, 31], fill=HOLE)
    d.rectangle([8, 10, 23, 31], fill=DARK)
    d.rectangle([10, 14, 21, 31], fill=HOLE)
    for x in (3, 24):  # posts
        d.rectangle([x, 6, x + 4, 31], fill=WOOD, outline=OUTLINE)
        d.line([x + 1, 8, x + 1, 30], fill=WOOD_LIGHT)
        d.line([x + 3, 8, x + 3, 30], fill=WOOD_SHADE)
    d.rectangle([0, 3, 31, 9], fill=WOOD, outline=OUTLINE)  # lintel
    d.line([1, 4, 30, 4], fill=WOOD_LIGHT)
    d.line([1, 8, 30, 8], fill=WOOD_SHADE)
    for x in (5, 26):  # nails
        image.putpixel((x, 6), OUTLINE)
    return image


def slab(w, h):
    """A dressed stone slab with a worn edge."""
    image = new(w, h)
    d = ImageDraw.Draw(image)
    d.rectangle([1, 0, w - 2, h - 1], fill=STONE, outline=STONE_LINE)
    d.rectangle([0, 2, w - 1, h - 1], fill=STONE, outline=STONE_LINE)
    d.rectangle([1, 1, w - 2, 1], fill=STONE_LIGHT)
    d.line([1, 2, 1, h - 3], fill=STONE_LIGHT)
    d.line([w - 2, 2, w - 2, h - 3], fill=STONE_SHADE)
    d.rectangle([1, h - 3, w - 2, h - 2], fill=STONE_SHADE)
    return image


def door():
    image = new(64, 32)
    for frame in range(2):
        s = slab(32, 32)
        d = ImageDraw.Draw(s)
        d.line([16, 2, 16, 28], fill=STONE_SHADE)  # where the two halves meet
        d.ellipse([6, 5, 25, 24], fill=STONE_SHADE, outline=STONE_LINE)
        draw_mark(s, 9, 8, GLOW if frame else STONE_LINE, GLOW_LIGHT if frame else None)
        image.paste(s, (frame * 32, 0))
    return image


def names():
    s = slab(48, 32)
    d = ImageDraw.Draw(s)
    draw_mark(s, 17, 3, GLOW, GLOW_LIGHT)
    for row in range(4):  # rows of carved names, too small to read
        y = 19 + row * 3
        for x, length in ((5, 5), (12, 4), (18, 6), (27, 5), (34, 3), (39, 4)):
            if row == 3 and x > 18:
                break
            d.line([x, y, x + length - 1 - (row + x) % 2, y], fill=STONE_LINE)
    d.line([18, 28, 23, 28], fill=GLOW)  # the last one
    return s


def torch():
    image = new(8, 12)
    d = ImageDraw.Draw(image)
    d.rectangle([2, 0, 5, 3], fill=STONE_SHADE, outline=STONE_LINE)
    d.rectangle([3, 4, 4, 11], fill=WOOD, outline=OUTLINE)
    return image


def light():
    size = 128
    image = new(size, size)
    for y in range(size):
        for x in range(size):
            far = math.hypot(x - 63.5, y - 63.5) / 63.5
            v = max(0.0, 1.0 - far)
            v = v * v * (3 - 2 * v)
            v = round(v * 10) / 10  # in steps, like pixel art
            image.putpixel((x, y), (int(v * 255),) * 3 + (255,))
    return image


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pictures = {name: ore(tile) for name, tile in ORES.items()}
    pictures.update(entrance=entrance(), door=door(), names=names(), torch=torch(), light=light())
    for name, picture in pictures.items():
        picture.save(os.path.join(OUT, name + ".png"))
        print(name, picture.size)
