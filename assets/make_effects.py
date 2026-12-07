"""Generates the textures for the object effects (NpcSonar/EffectStyles.lua).

  python make_effects.py ../NpcSonar/Media

White shapes on transparency, tinted in code with SetVertexColor. The solid
ones (arrow, chevron, corner, scope) have a black outline: tinting leaves black
black, so they stay readable on snow and sand, where additive light washes out.
Textures the addon rotates (scope, sweep) keep inside the circle that fits the
square, because rotating would cut the corners off.
"""
import math
import pathlib
import sys

from png_to_tga import write_tga

OUTLINE = 2.5   # px


def clamp(v):
    return max(0.0, min(1.0, v))


def segment(x, y, x0, y0, x1, y1):
    """Distance from a point to a line segment."""
    dx, dy = x1 - x0, y1 - y0
    t = clamp(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy))
    return math.hypot(x - x0 - t * dx, y - y0 - t * dy)


def polygon(x, y, pts):
    """Signed distance to a polygon, negative inside."""
    d, inside = 1e9, False
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
        d = min(d, segment(x, y, x0, y0, x1, y1))
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            inside = not inside
    return -d if inside else d


def solid(d):
    """White fill with a black outline, from a signed distance."""
    fill, body = clamp(0.5 - d), clamp(0.5 - (d - OUTLINE))
    return (fill / body if body else 0.0), body


def light(a):
    return 1.0, clamp(a)


def arrow(x, y):      # points down
    return solid(polygon(x, y, [(24, 5), (40, 5), (40, 30), (56, 30), (32, 59), (8, 30), (24, 30)]))


def chevron(x, y):    # points down
    return solid(min(segment(x, y, 9, 22, 32, 43), segment(x, y, 32, 43, 55, 22)) - 5)


def corner(x, y):     # top left of a frame
    return solid(min(segment(x, y, 8, 8, 40, 8), segment(x, y, 8, 8, 8, 40)) - 4.5)


def scope(x, y):      # 128 px
    dx, dy = x - 64, y - 64
    r = math.hypot(dx, dy)
    d = abs(r - 48) - 2.2
    for along, across in ((abs(dx), abs(dy)), (abs(dy), abs(dx))):
        # Hair from outside the ring towards the middle, thin near the centre.
        d = min(d, max(across - 1.1, 12 - along, along - 34))
        d = min(d, max(across - 2.6, 34 - along, along - 59))
        d = min(d, max(across - 5, abs(along - 24) - 0.9))
    return solid(d)


def sweep(x, y):      # 128 px, bright edge pointing up, trail behind it
    dx, dy = x - 64, y - 64
    r = math.hypot(dx, dy)
    behind = (-math.atan2(dx, -dy)) % (2 * math.pi)     # how long ago it passed here
    trail = max(0.0, 1 - behind / 1.9) ** 1.6
    return light(1.2 * trail * clamp((60 - r) / 2) * (0.6 + 0.4 * r / 60))


def glow(x, y):
    r = math.hypot(x - 32, y - 32) / 32
    return light(max(0.0, 1 - r) ** 2 * 1.1)


def star(x, y):
    dx, dy = abs(x - 32) / 32, abs(y - 32) / 32
    r = math.hypot(dx, dy)
    rays = math.exp(-(dy / 0.035) ** 2 / 2) * max(0, 1 - dx) ** 2 + math.exp(-(dx / 0.035) ** 2 / 2) * max(0, 1 - dy) ** 2
    return light(rays + math.exp(-(r / 0.11) ** 2 / 2) + 0.25 * max(0.0, 1 - r) ** 3)


def beam(x, y):       # 64x128, fades out towards the top
    dx = abs(x - 32) / 32
    core = math.exp(-(dx / 0.13) ** 2 / 2) + 0.45 * math.exp(-(dx / 0.34) ** 2 / 2)
    return light(core * clamp((1 - dx) * 6) * (y / 128) ** 0.8 * clamp((128 - y) / 6))


TEXTURES = {
    "fx_arrow": (arrow, 64, 64), "fx_chevron": (chevron, 64, 64), "fx_corner": (corner, 64, 64),
    "fx_scope": (scope, 128, 128), "fx_sweep": (sweep, 128, 128), "fx_glow": (glow, 64, 64),
    "fx_star": (star, 64, 64), "fx_beam": (beam, 64, 128),
}

out = pathlib.Path(sys.argv[1])
for name, (shape, w, h) in TEXTURES.items():
    rows = []
    for py in range(h):
        line = bytearray()
        for px in range(w):
            shade, alpha = shape(px + 0.5, py + 0.5)
            line += bytes([round(255 * shade)] * 3 + [round(255 * alpha)])
        rows.append(line)
    write_tga(out / (name + ".tga"), w, h, rows)
    print(f"wrote {name}.tga ({w}x{h})")
