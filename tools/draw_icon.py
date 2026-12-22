"""Draws the launcher icons with Pillow: icon/icon_192.png plus the adaptive foreground, background and
monochrome (themed icon) layers at 432."""
import os
from PIL import Image, ImageDraw

BG = (217, 115, 63, 255)
INK = (40, 30, 26, 255)
WOOD = (192, 138, 82, 255)
STONE = (154, 163, 173, 255)
IRON = (93, 107, 122, 255)
GOLD = (242, 193, 78, 255)
KEEP = (90, 94, 108, 255)
WHITE = (255, 255, 255, 255)


def mark(d, s):
    u = s / 12.0
    w = max(1, int(0.25 * u))
    d.rectangle([3.0 * u, 8.6 * u, 9.0 * u, 10.2 * u], fill=KEEP, outline=INK, width=w)
    for i, (col, half, off) in enumerate([(IRON, 2.0, 0.0), (STONE, 2.3, 0.35), (WOOD, 2.6, 0.7)]):
        y = 8.6 - (i + 1) * 1.3
        cx = 6.0 + off
        d.rectangle([(cx - half) * u, y * u, (cx + half) * u, (y + 1.3) * u], fill=col, outline=INK, width=w)
    cx, base = 6.7, 4.7
    d.polygon([((cx - 1.4) * u, base * u), ((cx - 1.4) * u, (base - 1.6) * u), ((cx - 0.7) * u, (base - 0.8) * u),
               (cx * u, (base - 1.8) * u), ((cx + 0.7) * u, (base - 0.8) * u), ((cx + 1.4) * u, (base - 1.6) * u),
               ((cx + 1.4) * u, base * u)], fill=GOLD, outline=INK)


def mono_mark(d, s):
    """The same stack in one colour: gaps stand in for the outlines, since Android tints only the alpha."""
    u = s / 12.0
    g = 0.2 * u
    d.rectangle([3.0 * u, 8.6 * u + g, 9.0 * u, 10.2 * u], fill=WHITE)
    for i, (half, off) in enumerate([(2.0, 0.0), (2.3, 0.35), (2.6, 0.7)]):
        y = 8.6 - (i + 1) * 1.3
        cx = 6.0 + off
        d.rectangle([(cx - half) * u, y * u + g, (cx + half) * u, (y + 1.3) * u - g], fill=WHITE)
    cx, base = 6.7, 4.7
    d.polygon([((cx - 1.4) * u, base * u - g), ((cx - 1.4) * u, (base - 1.6) * u), ((cx - 0.7) * u, (base - 0.8) * u),
               (cx * u, (base - 1.8) * u), ((cx + 0.7) * u, (base - 0.8) * u), ((cx + 1.4) * u, (base - 1.6) * u),
               ((cx + 1.4) * u, base * u - g)], fill=WHITE)


def draw(out):
    os.makedirs(out, exist_ok=True)
    s = 192
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, s - 1, s - 1], radius=s // 5, fill=BG)
    mark(d, s)
    img.save(os.path.join(out, "icon_192.png"))
    big = 432
    Image.new("RGBA", (big, big), BG).save(os.path.join(out, "background.png"))
    fg = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    inner = Image.new("RGBA", (int(big * 0.66), int(big * 0.66)), (0, 0, 0, 0))
    mark(ImageDraw.Draw(inner), inner.size[0])
    o = (big - inner.size[0]) // 2
    fg.paste(inner, (o, o), inner)
    fg.save(os.path.join(out, "foreground.png"))
    mono = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    inner = Image.new("RGBA", inner.size, (0, 0, 0, 0))
    mono_mark(ImageDraw.Draw(inner), inner.size[0])
    mono.paste(inner, (o, o), inner)
    mono.save(os.path.join(out, "monochrome.png"))


if __name__ == "__main__":
    draw(os.path.join(os.path.dirname(__file__), "..", "icon"))
