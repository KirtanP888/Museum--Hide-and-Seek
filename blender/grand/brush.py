"""Turn the renders from paintings.py into oil paintings, and draw the three antique maps.

    python3 blender/grand/brush.py RENDER_DIR OUT_DIR
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont


def strokes(source, seed):
    """Layers of brush strokes, big to small, each following the edges in the picture."""
    rng = random.Random(seed)
    w, h = source.size
    canvas, height = source.filter(ImageFilter.GaussianBlur(14)), Image.new("L", source.size, 128)
    for radius, passes in ((15, 1.5), (8, 1.6), (4, 1.7), (2.2, 1.1)):
        guide = source.filter(ImageFilter.GaussianBlur(radius * 0.45))
        colors = np.asarray(guide).astype(int)
        gray = np.asarray(guide.convert("L").filter(ImageFilter.GaussianBlur(radius))).astype(float)
        gy, gx = np.gradient(gray)
        error = np.abs(colors - np.asarray(canvas).astype(int)).sum(axis=2)
        draw, relief = ImageDraw.Draw(canvas), ImageDraw.Draw(height)
        for _ in range(int(w * h / (radius * radius * 7) * passes)):
            x, y = rng.randrange(w), rng.randrange(h)
            if radius < 12 and error[y, x] < 30:         # already right: leave the broad stroke showing
                continue
            dx, dy = -gy[y, x], gx[y, x]
            size = math.hypot(dx, dy)
            angle = math.atan2(dy, dx) if size > 0.25 else 0.35 + rng.uniform(-0.5, 0.5)
            reach = radius * rng.uniform(1.6, 3.4)
            bend = rng.uniform(-0.25, 0.25)
            points = [(x + math.cos(angle + bend * t) * reach * t, y + math.sin(angle + bend * t) * reach * t) for t in (-1, -0.4, 0.4, 1)]
            shade, tint = rng.gauss(0, 6), [rng.gauss(0, 4) for _ in range(3)]
            color = tuple(int(min(255, max(0, c + shade + t))) for c, t in zip(colors[y, x], tint))
            draw.line(points, color, int(radius * 1.5), joint="curve")
            level = 128 + int(rng.gauss(0, 34))
            relief.line(points, level, int(radius * 1.5), joint="curve")
            off = radius * 0.55                           # ridge of paint along one side
            relief.line([(a - math.sin(angle) * off, b + math.cos(angle) * off) for a, b in points], min(255, level + 40), max(1, int(radius * 0.3)))
    bumps = np.asarray(height.filter(ImageFilter.GaussianBlur(0.8))).astype(float)
    light = np.roll(bumps, 1, (0, 1)) - bumps
    weave = np.sin(np.arange(w) * 1.9)[None, :] * np.sin(np.arange(h) * 1.9)[:, None]
    lit = np.asarray(canvas).astype(float) * (1 + (light * 0.45 + weave * 2)[..., None] / 255)
    return Image.fromarray(np.clip(lit, 0, 255).astype("uint8"))


def varnish(picture):
    """Old varnish: richer, warmer, darker towards the corners."""
    picture = ImageEnhance.Contrast(ImageEnhance.Color(picture).enhance(1.28)).enhance(1.12)
    w, h = picture.size
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    fall = 1 - 0.3 * np.clip(x * x + y * y - 0.5, 0, 1.5)
    return Image.fromarray(np.clip(np.asarray(picture) * fall[..., None] * (1.03, 1.0, 0.9), 0, 255).astype("uint8"))


def noise(w, h, cells, seed, octaves=6):
    rng = np.random.default_rng(seed)
    total = np.zeros((h, w))
    for o in range(octaves):
        n = cells * 2 ** o
        small = Image.fromarray(rng.random((max(2, n * h // w), n)).astype("float32"))
        total += np.asarray(small.resize((w, h), Image.BICUBIC)) / 2 ** o
    return (total - total.min()) / (total.max() - total.min())


def antique_map(kind, size, seed):
    w, h = size
    rng = random.Random(seed)
    paper = noise(w, h, 5, seed + 50)[..., None]
    image = np.array((216, 190, 142)) * (0.86 + 0.2 * paper)
    y, x = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    land = noise(w, h, 4, seed)
    if kind == "world":                                   # two hemispheres
        r = h * 0.35
        cx, cy = np.arange(w)[None, :], np.arange(h)[:, None]
        globe = np.minimum(np.hypot(cx - w * 0.28, cy - h / 2), np.hypot(cx - w * 0.72, cy - h / 2)) / r
        inside, level = globe < 1, 0.52
    else:
        inside = np.ones((h, w), bool)
        land = land - (x * x + y * y * 1.1) * (0.34 if kind == "island" else 0.16)
        level = 0.4 if kind == "island" else 0.45
    sea, ground = inside & (land <= level), inside & (land > level)
    image[sea] = image[sea] * (0.78, 0.9, 0.92)
    image[ground] = image[ground] * (1.04, 0.98, 0.8)
    for step in range(1, 6):                              # ripples round the coast
        ring = sea & (np.abs(land - (level - step * 0.016)) < 0.0022)
        image[ring] = image[ring] * 0.72
    coast = inside & (np.abs(land - level) < 0.006)
    image[coast] = (70, 44, 28)
    picture = Image.fromarray(np.clip(image, 0, 255).astype("uint8"))
    draw = ImageDraw.Draw(picture)
    ink, red = (74, 46, 28), (142, 44, 30)
    if kind == "world":
        for side in (0.28, 0.72):
            box = lambda a, b: [w * side - a, h / 2 - b, w * side + a, h / 2 + b]  # noqa: E731
            for k in (1, 0.66, 0.33):
                draw.ellipse(box(r * k, r), outline=ink, width=5 if k == 1 else 1)
            draw.ellipse(box(r + 12, r + 12), outline=red, width=3)
            for k in (-0.7, -0.36, 0, 0.36, 0.7):
                half = r * math.sqrt(1 - k * k)
                draw.line([w * side - half, h / 2 + k * r, w * side + half, h / 2 + k * r], red if k == 0 else ink, 1)
    else:
        for k in range(1, 8):
            draw.line([w * k / 8, 30, w * k / 8, h - 30], (150, 120, 84), 1)
        for k in range(1, 5):
            draw.line([30, h * k / 5, w - 30, h * k / 5], (150, 120, 84), 1)
    for _ in range(4000):                                 # mountains and woods inland
        a, b = rng.randrange(40, w - 40), rng.randrange(40, h - 40)
        if not ground[b, a] or land[b, a] < level + 0.07 or rng.random() > 0.07:
            continue
        s = rng.uniform(6, 13)
        if land[b, a] > level + 0.14:
            draw.polygon([(a - s, b), (a, b - s * 1.3), (a + s, b)], (206, 178, 122), ink)
            for t in (0.3, 0.55, 0.8):
                draw.line([a + s * t * 0.2, b - s * 1.1 * (1 - t), a + s * t, b - 1], ink, 1)
        else:
            draw.ellipse([a - s * 0.3, b - s * 0.9, a + s * 0.3, b - s * 0.3], (128, 136, 84), ink)
            draw.line([a, b - s * 0.3, a, b], ink, 1)
    if kind == "island":                                  # the route to the treasure
        path, (a, b) = [], (w * 0.27, h * 0.7)
        for i in range(16):
            path.append((a, b))
            a, b = a + w * 0.018, b - h * 0.02 + math.sin(i * 0.9) * h * 0.022
        for p, q in list(zip(path, path[1:]))[::2]:
            draw.line([p, q], red, 5)
        a, b = path[-1]
        for s in (-1, 1):
            draw.line([a - 16, b - 16 * s, a + 16, b + 16 * s], red, 8)
    cx, cy, size_ = (w / 2, h * 0.84, h * 0.09) if kind == "world" else (w * 0.86, h * 0.76, h * 0.13)
    draw.ellipse([cx - size_ * 0.6, cy - size_ * 0.6, cx + size_ * 0.6, cy + size_ * 0.6], outline=ink, width=2)
    for k in range(16):                                   # compass rose
        a, reach = k * math.pi / 8, size_ * (1 if k % 4 == 0 else 0.72 if k % 2 == 0 else 0.45)
        tip = (cx + math.sin(a) * reach, cy - math.cos(a) * reach)
        for side, fill in ((-1, ink), (1, (214, 190, 144))):
            b = a + side * 0.3
            draw.polygon([(cx, cy), (cx + math.sin(b) * size_ * 0.2, cy - math.cos(b) * size_ * 0.2), tip], fill, ink)
    title = {"world": "ORBIS TERRARUM", "coast": "OCEANUS OCCIDENTALIS", "island": "INSULA THESAURI"}[kind]
    font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Times New Roman Bold.ttf", int(h * 0.05))
    length = draw.textlength(title, font)
    tx, ty = (w / 2, h * 0.075) if kind == "world" else (w * 0.2 + 30, h * 0.12)
    draw.rectangle([tx - length / 2 - 18, ty - h * 0.04, tx + length / 2 + 18, ty + h * 0.04], (226, 204, 158), ink, 3)
    draw.text((tx, ty), title, ink, font, "mm")
    for inset, width, color in ((10, 7, ink), (22, 2, red), (28, 1, ink)):
        draw.rectangle([inset, inset, w - inset, h - inset], outline=color, width=width)
    stain = noise(w, h, 3, seed + 9)
    aged = np.asarray(picture) * (1 - 0.16 * np.clip(stain - 0.5, 0, 1) * 2)[..., None] * (1 - 0.24 * np.clip(x * x + y * y - 0.7, 0, 1))[..., None]
    return Image.fromarray(np.clip(aged, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.5))


def main(renders, out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    for file in sorted(Path(renders).glob("*.png")):
        varnish(strokes(ImageEnhance.Color(Image.open(file).convert("RGB")).enhance(1.15), file.stem)).save(out / f"{file.stem}.png")
    for i, (kind, size) in enumerate((("world", (1024, 640)), ("coast", (1024, 640)), ("island", (1000, 700)))):
        antique_map(kind, size, 11 + i * 4).save(out / f"Maps{i + 1}.png")


main(*sys.argv[1:])
