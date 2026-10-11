#!/usr/bin/env python3
"""Renders the text-art sprites in scripts/core/sprites.gd to a PNG sheet.

    python3 tools/preview_sprites.py out.png [scale]
"""

import os
import re
import sys

from PIL import Image

SRC = os.path.join(os.path.dirname(__file__), "..", "scripts", "core", "sprites.gd")
BG = (249, 184, 107, 255)


def main() -> None:
    out = sys.argv[1] if len(sys.argv) > 1 else "sprites.png"
    scale = int(sys.argv[2]) if len(sys.argv) > 2 else 8
    src = open(SRC).read()
    pal = {k: v for k, v in re.findall(r'"(.)": Color\("([0-9a-f]{6})"\)', src)}
    blocks = re.findall(r'(?:const (\w+) := \[|"(\w+)": \[)\n((?:\t+"[^"\n]*",\n)+)', src)
    sprites = []
    for a, b, body in blocks:
        rows = re.findall(r'"([^"\n]*)"', body)
        sprites.append((a or b, rows))
    upper = dict(sprites)["UPPER"]
    for name, rows in list(sprites):
        if len(rows) == 5 and name not in ("UPPER",) and len(rows[0]) == 14:
            frame = ["." * 14] * 18
            frame[: len(upper)] = upper
            for i, leg in enumerate(rows):
                frame[13 + i] = "".join(f if l == "." else l for f, l in zip(frame[13 + i], leg))
            sprites.append(("jack_" + name, frame))
    sprites = [s for s in sprites if s[0] not in ("UPPER",) and not (len(s[1]) == 5 and len(s[1][0]) == 14)]

    pad = 2
    w = sum(len(r[0]) + pad for _, r in sprites) + pad
    h = max(len(r) for _, r in sprites) + pad * 2
    img = Image.new("RGBA", (w, h), BG)
    x = pad
    for _, rows in sprites:
        for yy, row in enumerate(rows):
            for xx, ch in enumerate(row):
                if ch != ".":
                    c = pal[ch]
                    img.putpixel((x + xx, pad + yy), (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), 255))
        x += len(rows[0]) + pad
    img.resize((w * scale, h * scale), Image.NEAREST).save(out)
    print(out, [n for n, _ in sprites])


if __name__ == "__main__":
    main()
