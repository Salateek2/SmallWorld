"""Makes the rainy day art:
  assets/weather/puddles.png   3 puddles side by side (16 x 10 each)
  assets/forage/eel.png        the fish that only bites in the rain (12 x 12)
Run: python tools/make_weather.py
"""
import os
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets")
COLORS = {
    ".": (0, 0, 0, 0),
    "e": (90, 140, 190, 170),  # puddle: edge, water, shine
    "w": (120, 178, 222, 190),
    "h": (214, 240, 255, 220),
    "k": (38, 43, 68, 255),  # eel: outline, body, belly, eye
    "g": (62, 137, 72, 255),
    "l": (142, 209, 79, 255),
    "o": (255, 255, 255, 255),
}
PUDDLES = [
    ["................", "....eeeeee......", "..eewwwwwwee....", ".ewwhhwwwwwwee..", ".ewwwwwwwwwwwwe.",
     ".ewwwwwwwhhwwwe.", "..eewwwwwwwwee..", "....eeeeeeee....", "................", "................"],
    ["................", "................", ".....eeeeeee....", "...eewwwwwwwe...", "..ewhhwwwwwwwe..",
     "..ewwwwwwwwwe...", "...eeewwwwee....", "......eeee......", "................", "................"],
    ["................", "..eeee..........", ".ewwwwee........", ".ewhwwwweee.....", "..ewwwwwwwwee...",
     "...eewwwwhhwwe..", ".....ewwwwwwwe..", "......eeewwee...", ".........ee.....", "................"],
]
EEL = [
    "............",
    ".......kkkk.",
    "......kgggok",
    "......kglllk",
    ".....kglkkk.",
    "..kkkkglk...",
    ".kggggglk...",
    ".kglllllk...",
    ".kglkkkk....",
    "..kglk......",
    "..kgggk.....",
    "...kkk......",
]


def picture(rows):
    image = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            image.putpixel((x, y), COLORS[c])
    return image


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "weather"), exist_ok=True)
    sheet = Image.new("RGBA", (48, 10))
    for i, rows in enumerate(PUDDLES):
        sheet.paste(picture(rows), (i * 16, 0))
    sheet.save(os.path.join(ROOT, "weather", "puddles.png"))
    picture(EEL).save(os.path.join(ROOT, "forage", "eel.png"))
