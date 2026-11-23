#!/usr/bin/env python3
"""Build the collector sprites and package them for Project Zomboid."""

import io
import struct
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1] / "42.22" / "media"
SHEET = "cjs_animal_collectors_01"


def draw_collector(colors, product):
    image = Image.new("RGBA", (128, 256))
    draw = ImageDraw.Draw(image)
    top, left, right, trim = colors
    draw.ellipse((24, 179, 106, 218), fill=(8, 12, 10, 40))
    draw.polygon([(16, 157), (63, 135), (112, 158), (64, 181)], fill=top)
    draw.polygon([(16, 157), (64, 181), (64, 218), (16, 194)], fill=left)
    draw.polygon([(64, 181), (112, 158), (112, 196), (64, 218)], fill=right)
    draw.line([(16, 156), (64, 179), (112, 157)], fill=trim, width=4)
    draw.line([(16, 192), (64, 215), (112, 193)], fill="#282d25", width=4)
    for offset in (9, 19, 29):
        draw.line([(21, 158 + offset), (60, 178 + offset)], fill=trim, width=1)
    draw.polygon([(75, 183), (101, 170), (101, 187), (75, 200)], fill=trim)
    if product == "milk":
        draw.ellipse((43, 124, 83, 155), fill="#333f42")
        draw.rectangle((47, 118, 79, 143), fill="#899c9b")
        draw.ellipse((47, 109, 79, 125), fill="#b4c9c2", outline="#537171", width=2)
        draw.line([(70, 127), (70, 141), (84, 147), (85, 153)], fill="#c7b777", width=5)
    elif product == "eggs":
        draw.polygon([(28, 155), (63, 139), (99, 156), (64, 173)], fill="#59462c")
        for x, y in [(51, 150), (64, 146), (66, 155), (79, 151)]:
            draw.ellipse((x - 6, y - 10, x + 6, y + 3), fill="#efdab1", outline="#a48461")
    elif product == "byproducts":
        draw.polygon([(27, 156), (64, 137), (103, 156), (63, 173)], fill="#463e29")
        draw.ellipse((47, 143, 81, 165), fill="#785e3b", outline="#3d3125", width=2)
        draw.line([(57, 157), (79, 120)], fill="#e3d9b7", width=4)
        draw.polygon([(60, 151), (66, 130), (83, 119), (83, 134)], fill="#ede1c3")
    elif product == "freezer":
        draw.polygon([(16, 152), (63, 129), (112, 152), (64, 176)], fill=top, outline=trim, width=3)
        draw.line([(70, 187), (95, 175)], fill="#29373d", width=4)
    else:
        for x, y in [(45, 153), (57, 144), (67, 156), (77, 148), (87, 155), (61, 152)]:
            draw.ellipse((x - 12, y - 12, x + 12, y + 6), fill="#ede2ca", outline="#ad9e87", width=2)
    return image


def integers(*values):
    return struct.pack("<" + "i" * len(values), *values)


def text(value):
    encoded = value.encode()
    return integers(len(encoded)) + encoded


def build():
    sprites = [
        draw_collector(("#6f8280", "#4e6768", "#354c50", "#9eb8b1"), "milk"),
        draw_collector(("#c69a5d", "#957145", "#665131", "#d3af72"), "eggs"),
        draw_collector(("#98816c", "#755c4e", "#58453c", "#baa58c"), "wool"),
        draw_collector(("#969879", "#71754a", "#555940", "#afb488"), "byproducts"),
        draw_collector(("#b6c6cb", "#829399", "#64797f", "#d2dedf"), "freezer"),
    ]
    props = {"solidtrans": "solidtrans", "Material": "Wood"}
    tiles = b"tdef" + integers(1, 1) + f"{SHEET}\n{SHEET}.png\n".encode() + integers(8, 16, 1, len(sprites))
    for index in range(len(sprites)):
        tile_props = props if index not in (0, 4) else {**props, "Material": "Metal"}
        tiles += integers(len(tile_props))
        for key, value in tile_props.items():
            tiles += f"{key}\n{value}\n".encode()
    (ROOT / "CjsAnimalCollectors.tiles").write_bytes(tiles)

    atlas = Image.new("RGBA", (1024, 256))
    pack = b"PZPK" + integers(1, 1) + text(SHEET) + integers(len(sprites), 1)
    for index, sprite in enumerate(sprites):
        left, top, right, bottom = sprite.getbbox()
        x = index * 128
        atlas.paste(sprite.crop((left, top, right, bottom)), (x, 0))
        pack += text(f"{SHEET}_{index}") + integers(x, 0, right - left, bottom - top, left, top, 128, 256)
    png = io.BytesIO()
    atlas.save(png, "PNG")
    payload = png.getvalue()
    directory = ROOT / "texturepacks"
    directory.mkdir(exist_ok=True)
    (directory / "CjsAnimalCollectors.pack").write_bytes(pack + integers(len(payload)) + payload)


if __name__ == "__main__":
    build()
