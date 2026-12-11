"""Columns, arches, mouldings, railings, vaults and the atrium's dome. Dimensions match studio/museum/Plan.luau."""
import math

from kit import TAU, Kit, polar

STOREY = 26.0            # floor to floor
CLEAR = 24.0             # floor to ceiling
ROOF = 50.0              # top of the upper storey's walls
SPRING = 10.0            # height where every arch starts to curve

# Atrium radii
WELL = 47.0              # inner edge of the balcony
APOTHEM = 66.0           # flat walls of the octagon
DRUM = 57.0
DRUM_Z0, DRUM_Z1 = 56.0, 76.0
DOME_RISE = 38.0
OCULUS = 12.0


# ---------------------------------------------------------------- columns

def leaf(k, r, angle, z, height, width, curl):
    """An acanthus leaf standing on a capital and curling out at the tip."""
    points, widths = [], []
    for t in (0, 0.35, 0.7, 0.92, 1.0):
        out = curl * max(0, t - 0.45) ** 2 * 4
        points.append(polar(r + out, angle, z + height * (t if t < 0.95 else 0.86)))
        widths.append(width * (0.55 + 0.5 * math.sin(math.pi * min(t, 0.8))) * (1 if t < 0.95 else 0.35))
    with k.at():
        radial = polar(1, angle)
        rings = []
        side = polar(1, angle + 90)
        for p, w in zip(points, widths):
            rings.append([p - side * w, p + radial * 0.16 * width, p + side * w, p - radial * 0.12 * width])
        k.loft(rings)


def corinthian(name, height, r, shaft="MarbleWhite", crown="Brass", foot="Limestone", sides=40):
    k = Kit(name)
    cap = r * 2.5
    k.use(foot)
    k.box((r * 2.75, r * 2.75, r * 0.5), (0, 0, r * 0.25), 0.1)
    k.lathe([(r * 1.32, r * 0.5), (r * 1.4, r * 0.6), (r * 1.4, r * 0.78), (r * 1.3, r * 0.88), (r * 1.14, r * 0.95),
             (r * 1.12, r * 1.06), (r * 1.22, r * 1.14), (r * 1.22, r * 1.26), (r * 1.08, r * 1.34), (r, r * 1.5)], n=sides)
    k.use(shaft)
    z0, z1 = r * 1.4, height - cap
    n = 20 * 6
    k.lathe([(r * (1 - 0.14 * t ** 1.8), z0 + (z1 - z0) * t) for t in (0, 0.02, 0.35, 0.65, 0.98, 1)], n=n, flute=(20, r * 0.085))
    top = r * 0.86
    k.use(crown)
    k.torus((0, 0, z1), top * 1.04, r * 0.09, n=sides)
    k.lathe([(top * 0.98, z1), (top * 0.98, z1 + cap * 0.45), (top * 1.12, z1 + cap * 0.75), (top * 1.42, z1 + cap * 0.88)], n=sides)
    for row, (count, z, h) in enumerate(((8, 0.02, 0.42), (8, 0.22, 0.5))):
        for i in range(count):
            leaf(k, top * 1.0, 360 * (i + row * 0.5) / count, z1 + cap * z, cap * h, r * 0.3, r * 0.34)
    for i in range(4):                                   # volutes under the abacus corners
        a = 45 + 90 * i
        spiral = [polar(top * 1.1, a, z1 + cap * 0.45), polar(top * 1.3, a, z1 + cap * 0.72), polar(top * 1.72, a, z1 + cap * 0.86),
                  polar(top * 1.82, a, z1 + cap * 0.72), polar(top * 1.66, a, z1 + cap * 0.64), polar(top * 1.6, a, z1 + cap * 0.74)]
        k.tube(spiral, [r * 0.07, r * 0.1, r * 0.14, r * 0.13, r * 0.11, r * 0.08], 8, curve=3)
        k.ball(polar(top * 1.3, a + 45, z1 + cap * 0.9), r * 0.16, 8)
    k.use(foot)
    e = r * 1.36                                         # abacus with hollowed sides
    outline = []
    for i in range(4):
        with_corner = 45 + 90 * i
        outline += [polar(e * 1.3, with_corner - 5), polar(e * 1.3, with_corner + 5)]
        outline += [polar(e * 0.98, with_corner + 45 + d) for d in (-14, 0, 14)]
    k.extrude([(p.x, p.y) for p in outline], cap * 0.12, "Z", (0, 0, height - cap * 0.06))
    return k


def column_giant():
    return corinthian("Column_Giant", ROOF, 2.3)


def column_order():
    return corinthian("Column_Order", CLEAR, 1.25, sides=28)


def column_doric():
    k, r = Kit("Column_Doric"), 1.5
    k.use("Trim")
    k.box((4, 4, 0.7), (0, 0, 0.35), 0.08)
    k.lathe([(1.85, 0.7), (1.9, 0.9), (1.85, 1.15), (1.55, 1.3)], n=32)
    k.lathe([(r * (1 - 0.18 * t ** 1.7), 1.2 + 20.4 * t) for t in (0, 0.3, 0.6, 1)], n=80, flute=(16, 0.12))
    k.lathe([(1.25, 21.6), (1.34, 21.75), (1.25, 21.9), (1.3, 22.3), (1.85, 22.9), (1.9, 23.1)], n=32)
    k.box((4, 4, 0.9), (0, 0, 23.55), 0.08)
    return k


def column_iron():
    """Slender cast iron, with scroll brackets to the beams."""
    k = Kit("Column_Iron")
    k.use("PaintGreen")
    k.box((2.2, 2.2, 1.6), (0, 0, 0.8), 0.12)
    k.lathe([(0.95, 1.6), (0.7, 2.0), (0.62, 3.0), (0.58, 12), (0.5, 20), (0.62, 20.4), (0.95, 21.6), (0.9, 24)], n=16)
    for a in range(4):
        k.tube([polar(0.5, 90 * a, 18.6), polar(0.9, 90 * a, 20.4), polar(2.0, 90 * a, 22.4), polar(3.6, 90 * a, 23.7)], 0.17, 6, curve=4)
        with k.at(polar(1.7, 90 * a, 22.9), (90, 0, 90 * a)):
            k.torus((0, 0, 0), 0.55, 0.11, n=16, m=6)
    k.use("Gold")
    for z in (3.0, 12.0, 20.4):
        k.torus((0, 0, z), 0.62 if z < 20 else 0.6, 0.13, n=20, m=6)
    return k


def column_timber():
    k = Kit("Column_Timber")
    k.use("WoodDark")
    k.box((2.0, 2.0, 24), (0, 0, 12), 0.22)
    for a in range(4):
        with k.at(rot=(0, 0, 90 * a)):
            k.tube([(0.9, 0, 16), (1.8, 0, 19.4), (4.6, 0, 23.4)], [0.5, 0.55, 0.5], 4, curve=4)
    k.use("Iron")
    for z in (1.2, 15.4):
        k.box((2.2, 2.2, 0.5), (0, 0, z), 0.05)
    k.use("Granite")
    k.box((2.9, 2.9, 1.0), (0, 0, 0.5), 0.12)
    return k


def pilaster():
    k = Kit("Pilaster")
    k.use("Trim")
    k.box((3.4, 1.1, 1.6), (0, -0.55, 0.8), 0.1)
    k.box((3.0, 0.9, 0.5), (0, -0.45, 1.85), 0.1)
    section = [(-1.25, 0)]                              # fluted shaft, drawn from above
    for i in range(5):
        x = -1.0 + i * 0.5
        section += [(x - 0.2, -0.7), (x - 0.12, -0.56), (x, -0.5), (x + 0.12, -0.56), (x + 0.2, -0.7)]
    section += [(1.25, 0)]
    k.loft([[(x, y, z) for x, y in section] for z in (2.0, 20.6)])
    k.box((2.9, 0.95, 0.4), (0, -0.475, 20.8), 0.08)
    k.box((2.6, 0.8, 1.6), (0, -0.4, 21.8), 0.06, taper=1.12)
    for x in (-0.95, 0.95):
        with k.at((x, -0.85, 22.1), (90, 0, 0)):
            k.torus((0, 0, 0), 0.36, 0.16, n=16, m=6)
    k.box((3.4, 1.15, 1.2), (0, -0.575, 23.4), 0.1)
    return k


# ---------------------------------------------------------------- arches and mouldings

def arch_head(width):
    """Fills a wall from an arch's curve up to the 24-stud ceiling. Thickness (Y) is 1, to be scaled."""
    def build():
        k, r = Kit(f"ArchHead_{width}"), width / 2
        k.use("Wall")
        top, steps = CLEAR - SPRING, 20
        arc = [(-r * math.cos(math.pi * i / steps), r * math.sin(math.pi * i / steps)) for i in range(steps + 1)]
        for (x0, z0), (x1, z1) in zip(arc, arc[1:]):     # one convex slice per step
            k.loft([[(x0, y, z0), (x1, y, z1), (x1, y, top), (x0, y, top)] for y in (-0.5, 0.5)])
        return k
    return build


def arch_trim(width):
    """Moulded surround for one face of the wall; stands on the floor, wall face at Y = 0."""
    def build():
        k, r = Kit(f"ArchTrim_{width}"), width / 2
        band = 1.0 + width * 0.035
        k.use("Trim")
        profile = [(0, 0.25), (0, -0.45), (band * 0.3, -0.45), (band * 0.36, -0.6), (band * 0.75, -0.6),
                   (band * 0.82, -0.85), (band, -0.85), (band, 0.25)]   # (outwards, y)
        steps = 24
        rings = []
        for i in range(steps + 1):
            a = math.pi * i / steps
            rings.append([(-(r + o) * math.cos(a), y, SPRING + (r + o) * math.sin(a)) for o, y in profile])
        k.loft(rings)
        for s in (-1, 1):
            k.loft([[(s * (r + o), y, z) for o, y in profile] for z in (1.6, SPRING - 0.9)])
            k.span((s * (r - 0.05), -1.0, SPRING - 0.9), (s * (r + band + 0.15), 0.25, SPRING), 0.08)
            k.span((s * r, -1.0, 0), (s * (r + band + 0.15), 0.25, 1.6), 0.08)
        key = width * 0.045
        k.loft([[(-key, y, SPRING + r - 0.4), (key, y, SPRING + r - 0.4), (key * 1.6, y, SPRING + r + band + 0.5),
                 (-key * 1.6, y, SPRING + r + band + 0.5)] for y in (-1.2, 0.2)])
        with k.at((0, -1.2, SPRING + r + band * 0.5), (90, 0, 0)):
            k.use("Accent")
            k.cyl(key * 0.8, -0.05, 0.22, n=16)
        return k
    return build


def door_trim():
    """Surround with a pediment for an 8 x 10 doorway."""
    k = Kit("DoorTrim")
    k.use("Trim")
    for s in (-1, 1):
        k.span((s * 4, -0.6, 0), (s * 5.1, 0.2, 10), 0.1)
        k.span((s * 4, -0.8, 0), (s * 5.2, 0.2, 1.2), 0.08)
    k.span((-5.1, -0.6, 10), (5.1, 0.2, 11.2), 0.1)
    k.span((-5.9, -1.2, 11.2), (5.9, 0.2, 11.8), 0.12)
    for s in (-1, 1):
        k.loft([[(s * 5.9, y, 11.8), (s * 5.9, y, 12.3), (0, y, 14.6), (0, y, 14.0)] for y in (-1.2, 0.2)])
    k.use("Accent")
    k.extrude([(-4.9, 11.8), (4.9, 11.8), (0, 13.9)], 0.3, "Y", (0, -0.1, 0))
    return k


CROWN = [(0, 0), (-0.25, 0), (-0.3, 0.3), (-0.55, 0.45), (-0.55, 0.95), (-1.0, 1.1), (-1.15, 1.35), (-1.15, 1.6),
         (-1.5, 1.85), (-1.6, 2.2), (0, 2.2)]


def cornice():
    """12 studs of crown moulding with dentils; hangs from Z = 0, back at Y = 0."""
    k = Kit("Cornice")
    k.use("Trim")
    k.extrude([(y, z - 2.2) for y, z in CROWN], 12, "X")
    for i in range(16):
        k.box((0.42, 0.3, 0.4), (-6 + 0.375 + i * 0.75, -0.68, -1.5), 0)
    return k


def picture_rail():
    k = Kit("Rail")
    k.use("Trim")
    k.extrude([(0, 0), (-0.2, 0), (-0.35, 0.25), (-0.35, 0.45), (-0.15, 0.6), (0, 0.6)], 12, "X")
    return k


def baseboard():
    k = Kit("Baseboard")
    k.use("Trim")
    k.extrude([(0, 0), (-0.55, 0), (-0.55, 1.1), (-0.4, 1.35), (-0.2, 1.5), (0, 1.6)], 12, "X")
    return k


def panel_frame():
    """A raised frame for dividing walls up: 10 wide, 13 tall, centred."""
    k = Kit("PanelFrame")
    k.use("Trim")
    for s in (-1, 1):
        k.box((0.45, 0.4, 13), (s * 4.8, -0.2, 0), 0.12)
        k.box((10, 0.4, 0.45), (0, -0.2, s * 6.3), 0.12)
        k.box((0.16, 0.25, 11.6), (s * 4.2, -0.12, 0), 0.05)
        k.box((8.6, 0.25, 0.16), (0, -0.12, s * 5.7), 0.05)
    for x in (-1, 1):
        for z in (-1, 1):
            with k.at((x * 4.2, -0.2, z * 5.7), (90, 0, 0)):
                k.cyl(0.42, 0, 0.25, n=14)
    return k


# ---------------------------------------------------------------- railings

VASE = [(0.16, 0), (0.22, 0.1), (0.13, 0.3), (0.3, 0.85), (0.32, 1.05), (0.12, 1.75), (0.2, 1.95), (0.16, 2.1)]


def balustrade():
    """6 studs of stone balustrade, 3.4 tall."""
    k = Kit("Balustrade")
    k.use("Trim")
    k.span((-3, -0.5, 0), (3, 0.5, 0.5), 0.08)
    k.span((-3, -0.5, 2.6), (3, 0.5, 2.85), 0.06)
    k.span((-3, -0.65, 2.85), (3, 0.65, 3.4), 0.14)
    for i in range(6):
        k.lathe(VASE, (-2.5 + i, 0, 0.5), n=12)
    return k


def balustrade_post():
    k = Kit("BalustradePost")
    k.use("Trim")
    k.span((-0.8, -0.8, 0), (0.8, 0.8, 0.8), 0.08)
    k.span((-0.65, -0.65, 0.8), (0.65, 0.65, 3.1), 0.06)
    k.span((-0.9, -0.9, 3.1), (0.9, 0.9, 3.7), 0.12)
    k.use("Accent")
    for a in range(4):
        with k.at(rot=(0, 0, 90 * a)):
            k.box((0.8, 0.1, 1.5), (0, -0.67, 1.95), 0.04)
    return k


def railing_glass():
    k = Kit("RailingGlass")
    k.use("Brass")
    k.tube([(-3, 0, 3.4), (3, 0, 3.4)], 0.16, 10)
    k.span((-3, -0.2, 0), (3, 0.2, 0.35), 0.05)
    for x in (-2.9, 0, 2.9):
        k.box((0.16, 0.3, 3.1), (x, 0, 1.8), 0.04)
    k.use("Glass")
    for s in (-1, 1):
        k.box((2.6, 0.1, 2.6), (s * 1.45, 0, 1.75), 0)
    return k


def railing_iron():
    k = Kit("RailingIron")
    k.use("PaintGreen")
    k.span((-3, -0.12, 0.3), (3, 0.12, 0.5), 0.03)
    k.span((-3, -0.1, 2.9), (3, 0.1, 3.05), 0.03)
    for i in range(6):
        x = -2.5 + i
        k.rod((x, 0, 0), (x, 0, 3.1), 0.07, 6)
        with k.at((x + 0.5 if i < 5 else -3, 0, 1.0), (90, 0, 0)):
            k.torus((0, 0, 0), 0.4, 0.05, n=14, m=5)
        with k.at((x + 0.5 if i < 5 else -3, 0, 2.2), (90, 0, 0)):
            k.torus((0, 0, 0), 0.4, 0.05, n=14, m=5)
    k.use("WoodRed")
    k.span((-3, -0.28, 3.05), (3, 0.28, 3.4), 0.12)
    return k


# ---------------------------------------------------------------- atrium

def tile_ring(k, r0, r1, count, gap, start=0.0, z0=0.0, z1=0.06, shape="sector"):
    """A ring of flush floor tiles. shape: sector, or diamond."""
    for i in range(count):
        a0, a1 = start + 360 * i / count, start + 360 * (i + 1) / count
        d = math.degrees(gap / ((r0 + r1) / 2)) / 2
        if shape == "diamond":
            mid, rm = (a0 + a1) / 2, (r0 + r1) / 2
            outline = [polar(r0 + gap, mid), polar(rm, a1 - d), polar(r1 - gap, mid), polar(rm, a0 + d)]
            outline = [(p.x, p.y) for p in outline]
        else:
            n = max(1, int((a1 - a0) / 4))
            outer = [polar(r1 - gap / 2, a0 + d + (a1 - a0 - 2 * d) * j / n) for j in range(n + 1)]
            inner = [polar(r0 + gap / 2, a1 - d - (a1 - a0 - 2 * d) * j / n) for j in range(n + 1)]
            outline = [(p.x, p.y) for p in outer + inner]
        k.loft([[(x, y, z) for x, y in outline] for z in (z0, z1)])


def ring_slab(k, r0, r1, z0, z1, n=96):
    k.loft([[polar(r, 360 * i / n, z) for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1))] for i in range(n)], loop=True)


def atrium_floor():
    """Inlaid marble: rings of sectors and diamonds around the platform, out to the columns."""
    k = Kit("Atrium_Floor")
    k.use("MarbleAmber")
    ring_slab(k, 19, 47, 0, 0.05)
    k.use("MarbleBlack")
    for r in (21.2, 27.4, 35.6, 45.6):
        ring_slab(k, r, r + 0.8, 0, 0.09)
    k.use("MarbleWhite")
    tile_ring(k, 22.4, 27.2, 24, 1.1, z1=0.09, shape="diamond")
    tile_ring(k, 28.8, 35.2, 32, 1.7, z1=0.09)
    tile_ring(k, 37.4, 44.6, 36, 1.6, 5, z1=0.09, shape="diamond")
    ring_slab(k, 47, 52.5, 0, 0.07)
    k.use("MarbleBlack")
    tile_ring(k, 24, 25.7, 24, 1.4, 7.5, z1=0.11, shape="diamond")
    tile_ring(k, 30.8, 33.2, 32, 3.4, z1=0.12)
    tile_ring(k, 39.9, 42.1, 36, 4.2, 5, z1=0.12, shape="diamond")
    k.use("MarbleGreen")
    tile_ring(k, 47.9, 51.6, 48, 1.0, z1=0.1)
    return k


def atrium_platform():
    """Two round steps with inlaid panels: the stage for the centrepiece."""
    k = Kit("Atrium_Platform")
    k.use("MarbleRose")
    k.lathe([(19, 0), (19, 0.55), (18.8, 0.75), (17.2, 0.75), (17.2, 0.9)], n=72)
    k.lathe([(16.6, 0.75), (16.9, 0.9), (16.9, 1.15), (16.5, 1.3)], n=72)
    k.lathe([(16.4, 3.2), (17.0, 3.35), (17.1, 3.6), (16.8, 3.8), (13.6, 3.8)], n=72)
    k.use("MarbleCream")
    k.lathe([(16.4, 1.2), (16.4, 3.3)], n=72)
    k.use("MarbleRose")
    for _ in k.radial(24):
        k.loft([[(16.3 + d, y * w, 2.25 + z * h) for y, z in ((-1, 0), (0, -1), (1, 0), (0, 1))]
                for d, w, h in ((0, 0.5, 0.75), (0.2, 0.42, 0.65))])
    k.use("MarbleGreen")
    k.lathe([(13.6, 3.7), (13.4, 3.86), (0, 3.86)], n=72)
    k.use("Brass")
    k.torus((0, 0, 3.84), 13.5, 0.14, n=72, m=6)
    k.torus((0, 0, 3.86), 9.5, 0.1, n=64, m=6)
    k.use("MarbleCream")
    for i in range(16):                                  # compass rose inlay
        a = 360 * i / 16
        length = 13 if i % 4 == 0 else 11.5 if i % 2 == 0 else 9.4
        half = polar(6.2, a + 11.25), polar(6.2, a - 11.25)
        tip = polar(length, a)
        k.loft([[(tip.x, tip.y, z), (half[0].x, half[0].y, z), (polar(5, a).x, polar(5, a).y, z), (half[1].x, half[1].y, z)]
                for z in (3.8, 3.92)])
    return k


def octagon_edge(a, apothem):
    """Distance to an octagon's edge at an angle within +-22.5 of a flat side's middle."""
    return apothem / math.cos(math.radians(a))


def sector_slab(k, inner, apothem, z0, z1, n=12):
    """45 degrees of floor between a round well and the octagon's flat wall, centred on angle 0."""
    rings = []
    for i in range(n + 1):
        a = -22.5 + 45 * i / n
        out = octagon_edge(a, apothem)
        rings.append([polar(inner, a, z0), polar(out, a, z0), polar(out, a, z1), polar(inner, a, z1)])
    k.loft(rings)


def arc_profile(k, section, z=0.0, n=12, half=22.5):
    k.sweep_arc([(r, z + h) for r, h in section], -half, half, n)


def atrium_balcony():
    """One of eight: floor, fascia and ceiling panels of the first-floor gallery. Top at Z = 26."""
    k = Kit("Atrium_Balcony")
    k.use("MarbleCream")
    sector_slab(k, WELL + 0.5, APOTHEM + 1, 24.4, STOREY)
    k.use("Trim")
    arc_profile(k, [(WELL, 24.0), (WELL + 1.4, 24.0), (WELL + 1.4, 26.02), (WELL - 0.1, 26.02), (WELL - 0.35, 25.7),
                    (WELL - 0.35, 25.2), (WELL - 0.05, 24.9), (WELL - 0.05, 24.3)])
    for a in range(-20, 21, 5):
        with k.at(rot=(0, 0, a)):
            k.box((0.5, 0.7, 0.5), (WELL + 0.1, 0, 24.65), 0.06)
    k.use("MarbleGreen")                                 # inlaid border on the floor
    arc_profile(k, [(WELL + 4.6, 26), (WELL + 5.6, 26), (WELL + 5.6, 26.05), (WELL + 4.6, 26.05)])
    k.use("Accent")                                      # ceiling panels below
    for a0 in (-21.5, -10.25, 1.0, 12.25):
        k.sweep_arc([(53.5, 24.2), (63, 24.2), (63, 24.45), (53.5, 24.45)], a0, a0 + 9.25, 5)
    k.use("Trim")
    arc_profile(k, [(52.4, 24.05), (53.2, 24.05), (53.2, 24.45), (52.4, 24.45)])
    return k


def curved_balustrade(k, r, a0, a1, z, count):
    k.sweep_arc([(r - 0.5, z), (r + 0.5, z), (r + 0.5, z + 0.5), (r - 0.5, z + 0.5)], a0, a1, 12)
    k.sweep_arc([(r - 0.65, z + 2.75), (r + 0.65, z + 2.75), (r + 0.72, z + 3.0), (r + 0.6, z + 3.4), (r - 0.6, z + 3.4),
                 (r - 0.72, z + 3.0)], a0, a1, 12)
    for i in range(count):
        p = polar(r, a0 + (a1 - a0) * (i + 0.5) / count)
        k.lathe([(w, h * 1.08) for w, h in VASE], (p.x, p.y, z + 0.5), n=10)
    for a in (a0, a1):
        with k.at(polar(r, a, z), (0, 0, a)):
            k.span((-0.8, -0.8, 0), (0.8, 0.8, 3.7), 0.1)


def atrium_rail():
    k = Kit("Atrium_Rail")
    k.use("Trim")
    curved_balustrade(k, WELL + 0.9, -22.5, 22.5, STOREY, 30)
    return k


def atrium_rail_gap():
    """The north side, open in the middle where the stairs arrive."""
    k = Kit("Atrium_RailGap")
    k.use("Trim")
    for s in (-1, 1):
        curved_balustrade(k, WELL + 0.9, s * 10.5, s * 22.5, STOREY, 8)
    return k


def atrium_entablature():
    """One of eight: the great cornice over the giant columns, and the floor of the gallery above. Top at Z = 56."""
    k = Kit("Atrium_Entablature")
    k.use("Trim")
    arc_profile(k, [(47.4, 50), (51.8, 50), (51.8, 51.2), (46.9, 51.2), (47.1, 50.6)])
    arc_profile(k, [(47.6, 53.4), (46.6, 53.7), (46.4, 54.2), (45.4, 54.6), (45.0, 55.2), (45.0, 56.0), (53, 56.0), (53, 53.4)], n=16)
    for i in range(24):
        with k.at(rot=(0, 0, -22.5 + 45 * (i + 0.5) / 24)):
            k.box((0.7, 0.8, 0.5), (46.6, 0, 53.6), 0)
    k.use("Accent")                                      # frieze
    arc_profile(k, [(47.5, 51.2), (51.6, 51.2), (51.6, 53.5), (47.5, 53.5)])
    k.use("Brass")
    for i in range(6):                                   # gilded wreaths on the frieze
        a = -22.5 + 45 * (i + 0.5) / 6
        k.torus(polar(47.35, a, 52.35), 0.75, 0.13, axis=polar(1, a), n=18, m=6)
        for d in (-1.9, 1.9):
            k.tube([polar(47.4, a + d * 0.55, 52.2), polar(47.3, a + d, 52.6), polar(47.4, a + d * 1.45, 52.2)], [0.1, 0.16, 0.05], 6, curve=3)
    k.use("MarbleCream")
    sector_slab(k, 52, APOTHEM + 1, 54, 55.95)
    k.use("Plaster")                                     # ceiling of the balcony below
    sector_slab(k, 51.5, APOTHEM + 1, 50, 51)
    k.use("Accent")
    for a0 in (-21.5, -10.25, 1.0, 12.25):
        k.sweep_arc([(53.5, 49.8), (63, 49.8), (63, 50.1), (53.5, 50.1)], a0, a0 + 9.25, 5)
    return k


def atrium_rail_top():
    k = Kit("Atrium_RailTop")
    k.use("Brass")
    r, z = 46.4, 56.0
    arc_profile(k, [(r - 0.15, 3.2), (r + 0.15, 3.2), (r + 0.15, 3.5), (r - 0.15, 3.5)], z)
    arc_profile(k, [(r - 0.08, 0.4), (r + 0.08, 0.4), (r + 0.08, 0.56), (r - 0.08, 0.56)], z)
    for i in range(18):
        p = polar(r, -22.5 + 45 * (i + 0.5) / 18)
        k.rod((p.x, p.y, z), (p.x, p.y, z + 3.2), 0.07, 6)
    for i in range(6):
        a = -22.5 + 45 * (i + 0.5) / 6
        k.torus(polar(r, a, z + 1.9), 0.9, 0.07, axis=polar(1, a), n=20, m=5)
    return k


def atrium_drum(name="Atrium_Drum", door=False):
    """One of eight: wall with two tall arched windows between pilasters, Z 56 to 76. door opens both to the floor."""
    k = Kit(name)
    k.use("Wall")
    half_angle, half_window = 11.25, 5.6                 # degrees; window half-width in degrees of arc
    r0, r1 = DRUM, DRUM + 1.5
    sill, spring, steps = DRUM_Z0 + 0.05 if door else 60.0, 68.0, 14
    head = math.radians(half_window) * DRUM
    for c in (-11.25, 11.25):
        for a0, a1 in ((c - half_angle, c - half_window), (c + half_window, c + half_angle)):
            k.sweep_arc([(r0, DRUM_Z0), (r1, DRUM_Z0), (r1, DRUM_Z1), (r0, DRUM_Z1)], a0, a1, 2)
        k.sweep_arc([(r0, DRUM_Z0), (r1, DRUM_Z0), (r1, sill), (r0, sill)], c - half_window, c + half_window, 4)
        for i in range(steps):
            t0, t1 = math.pi * i / steps, math.pi * (i + 1) / steps
            a0, a1 = c - half_window * math.cos(t0), c - half_window * math.cos(t1)
            z0, z1 = spring + head * math.sin(t0), spring + head * math.sin(t1)
            k.loft([[polar(r, a0, z0), polar(r, a1, z1), polar(r, a1, DRUM_Z1), polar(r, a0, DRUM_Z1)] for r in (r0, r1)])
    for c in (-11.25, 11.25):
        k.use("Trim")
        rings = []
        for i in range(steps + 1):                       # archivolt
            t = math.pi * i / steps
            rings.append([polar(r, c - (half_window + o) * math.cos(t), spring + (head + o * 0.995) * math.sin(t))
                          for r, o in ((r0 - 0.5, 0), (r0 - 0.5, 1.1), (r0 + 0.2, 1.1), (r0 + 0.2, 0))])
        k.loft(rings)
        for s in (-1, 1):
            k.sweep_arc([(r0 - 0.5, sill), (r0 + 0.2, sill), (r0 + 0.2, spring), (r0 - 0.5, spring)],
                        *sorted((c + s * half_window, c + s * (half_window + 1.1))), 1)
        if door:
            continue
        k.sweep_arc([(r0 - 0.8, sill - 0.7), (r0 + 0.2, sill - 0.7), (r0 + 0.2, sill), (r0 - 0.8, sill)],
                    c - half_window - 1.4, c + half_window + 1.4, 5)
        k.use("BrassDark")                               # glazing bars
        for d in (-2, 2):
            top = spring + head * math.sqrt(1 - (d / half_window) ** 2)
            k.rod(polar(r0 + 0.7, c + d, sill), polar(r0 + 0.7, c + d, top), 0.13, 6)
        for z in (62.6, 65.3, 68.0):
            k.sweep_arc([(r0 + 0.58, z - 0.12), (r0 + 0.82, z - 0.12), (r0 + 0.82, z + 0.12), (r0 + 0.58, z + 0.12)],
                        c - half_window, c + half_window, 4)
        k.use("GlassSky")
        k.sweep_arc([(r0 + 0.8, sill), (r0 + 0.9, sill), (r0 + 0.9, spring + head), (r0 + 0.8, spring + head)],
                    c - half_window, c + half_window, 6)
    k.use("Trim")
    for a in (-22.5, 0):
        with k.at(rot=(0, 0, a)):
            k.box((1.2, 2.2, 1.4), (DRUM - 0.4, 0, 56.7), 0.1)
            k.box((0.8, 1.7, 15), (DRUM - 0.25, 0, 64.8), 0.1)
            k.box((1.2, 2.3, 1.2), (DRUM - 0.4, 0, 72.8), 0.12, taper=1.15)
    arc_profile(k, [(DRUM, 73.4), (DRUM - 0.9, 73.6), (DRUM - 1.0, 74.4), (DRUM - 1.7, 74.9), (DRUM - 1.9, 75.6), (DRUM - 1.9, 76),
                    (DRUM + 1.5, 76), (DRUM + 1.5, 73.4)])
    return k


def dome_point(phi, a, inset=0.0):
    """Point on the dome: phi 0 at the springing to 90 at the crown; inset moves it outwards."""
    p = math.radians(phi)
    return polar((DRUM - 0.6 + inset) * math.cos(p), a, DRUM_Z1 + (DOME_RISE + inset) * math.sin(p))


def atrium_dome():
    """One of eight: three columns of stepped coffers between ribs, up to the oculus."""
    k = Kit("Atrium_Dome")
    top = math.degrees(math.acos(OCULUS / (DRUM - 0.6)))
    rows, columns = 6, 3
    edges = [top * (1 - (1 - j / rows) ** 1.25) for j in range(rows + 1)]   # rows shrink towards the crown
    step = 45 / columns

    def patch(p0, p1, a0, a1, inset, inset2=None):
        """Quad strip facing into the dome."""
        n = 3
        inset2 = inset if inset2 is None else inset2
        verts = [dome_point(p, a0 + (a1 - a0) * i / n, d) for p, d in ((p0, inset), (p1, inset2)) for i in range(n + 1)]
        k.add(verts, [(i, i + 1, n + 2 + i, n + 1 + i)[::-1] for i in range(n)])

    def frame(outer, inner, inset):
        """The flat border between two nested cells, then the step down to the next."""
        (p0, p1, a0, a1), (q0, q1, b0, b1) = outer, inner
        ring = []
        for (u0, u1, v0, v1), d in (((p0, p1, a0, a1), inset), ((q0, q1, b0, b1), inset), ((q0, q1, b0, b1), inset + 0.8)):
            n = 3
            loop = [dome_point(u0, v0 + (v1 - v0) * i / n, d) for i in range(n)]
            loop += [dome_point(u0 + (u1 - u0) * i / n, v1, d) for i in range(n)]
            loop += [dome_point(u1, v1 - (v1 - v0) * i / n, d) for i in range(n)]
            loop += [dome_point(u1 - (u1 - u0) * i / n, v0, d) for i in range(n)]
            ring.append(loop)
        m = len(ring[0])
        verts = [p for loop in ring for p in loop]
        k.add(verts, [(r * m + i, r * m + (i + 1) % m, (r + 1) * m + (i + 1) % m, (r + 1) * m + i)[::-1] for r in range(2) for i in range(m)])

    for c in range(columns):
        a0, a1 = -22.5 + step * c, -22.5 + step * (c + 1)
        for j in range(rows):
            p0, p1 = edges[j], edges[j + 1]
            dp, da = (p1 - p0) * 0.13, step * 0.13
            cell = (p0, p1, a0, a1)
            first = (p0 + dp, p1 - dp, a0 + da, a1 - da)
            second = (p0 + 2 * dp, p1 - 2 * dp, a0 + 2 * da, a1 - 2 * da)
            k.use("Plaster")
            frame(cell, first, 0)
            k.use("Trim")
            frame(first, second, 0.8)
            k.use("Accent")
            patch(second[0], second[1], second[2], second[3], 1.6)
            k.use("Brass")                               # rosette
            mid = dome_point((p0 + p1) / 2, (a0 + a1) / 2, 1.4)
            inwards = mid - dome_point((p0 + p1) / 2, (a0 + a1) / 2, 0)
            size = (p1 - p0) / 12
            k.torus(mid, 1.3 * size, 0.2 * size, axis=inwards, n=14, m=5)
            k.ball(mid, 0.5 * size, 8)
    k.use("Brass")
    for a in (-22.5,):                                   # gilded rib at the seam between sectors
        k.tube([dome_point(top * i / 14, a, -0.15) for i in range(15)], [0.42] * 10 + [0.34, 0.3, 0.26, 0.22, 0.2], 6)
    return k


def atrium_oculus():
    """Moulded ring and glass lantern at the crown."""
    k = Kit("Atrium_Oculus")
    z = DRUM_Z1 + DOME_RISE * math.sin(math.acos(OCULUS / (DRUM - 0.6)))
    k.use("Trim")
    k.loft([[polar(r, 360 * i / 64, z + h) for r, h in ((11.0, -0.6), (12.6, -0.9), (13.2, -0.3), (13.2, 5.5), (11.6, 5.5), (11.6, 0.4))]
            for i in range(64)], loop=True)
    k.use("Brass")
    k.torus((0, 0, z - 0.6), 11.9, 0.35, n=64)
    k.torus((0, 0, z + 5.5), 11.9, 0.35, n=64)
    for i in range(16):
        a = 360 * i / 16
        k.tube([polar(11.9, a, z + 5.5), polar(8.5, a, z + 9.5), polar(1.2, a, z + 12.4)], 0.2, 6, curve=4)
    k.ball((0, 0, z + 12.4), 1.3, 12)
    k.use("GlassSky")
    k.lathe([(11.8, z + 5.5), (8.4, z + 9.4), (1.0, z + 12.3)], n=32)
    return k


STAIR = {"start": 104.0, "end": 168.0, "inner": 36.0, "outer": 46.0, "steps": 36}   # degrees round from the south


def atrium_stair(side, name):
    """A sweeping flight on one side of the centrepiece, rising to the north landing.

    Angles run from the south (-Y) towards the east for side = 1, and the west for side = -1.
    """
    def build():
        k = Kit(name)
        s = STAIR
        count, r0, r1 = s["steps"], s["inner"], s["outer"]

        def turn(a):                                     # museum angle to Blender angle
            return -90 + side * a
        span = (s["end"] - s["start"]) / count
        rise = STOREY / count
        k.use("MarbleWhite")
        for i in range(count):
            a0, a1 = turn(s["start"] + span * i - 0.25), turn(s["start"] + span * (i + 1))
            top = rise * (i + 1)
            k.sweep_arc([(r0 + 0.6, top - 0.28), (r1 - 0.6, top - 0.28), (r1 - 0.6, top), (r0 + 0.6, top)], *sorted((a0, a1)), 1)
        k.use("MarbleRose")                              # carpet runner
        for i in range(count):
            a0, a1 = turn(s["start"] + span * i - 0.25), turn(s["start"] + span * (i + 1))
            top = rise * (i + 1)
            k.use("VelvetRed")
            k.sweep_arc([(r0 + 2.6, top - 0.1), (r1 - 2.6, top - 0.1), (r1 - 2.6, top + 0.07), (r0 + 2.6, top + 0.07)], *sorted((a0, a1)), 1)
            k.sweep_arc([(r0 + 2.6, top - rise), (r1 - 2.6, top - rise), (r1 - 2.6, top), (r0 + 2.6, top)],
                        *sorted((a0, a0 + side * 0.12)), 1)
        n = 24                                           # sloping soffit and strings
        def at(t):
            return turn(s["start"] + (s["end"] - s["start"]) * t), STOREY * t
        k.use("Plaster")
        k.loft([[polar(r, at(i / n)[0], max(0, at(i / n)[1] + h)) for r, h in
                 ((r0 + 0.5, -1.9), (r1 - 0.5, -1.9), (r1 - 0.5, 0.35), (r0 + 0.5, 0.35))] for i in range(n + 1)])
        k.use("Trim")
        for r in (r0 + 0.35, r1 - 0.35):
            k.loft([[polar(r + d, at(i / n)[0], max(0, at(i / n)[1] + h)) for d, h in ((-0.45, -2.2), (0.45, -2.2), (0.45, 1.5), (-0.45, 1.5))]
                    for i in range(n + 1)])
            k.loft([[polar(r + d, at(i / n)[0], at(i / n)[1] + h) for d, h in ((-0.6, 4.0), (0.6, 4.0), (0.66, 4.25), (0.5, 4.6), (-0.5, 4.6), (-0.66, 4.25))]
                    for i in range(n + 1)])
            balusters = 34
            for i in range(balusters):
                a, z = at((i + 0.5) / balusters)
                p = polar(r, a)
                k.lathe([(w * 1.1, h * 1.2) for w, h in VASE], (p.x, p.y, z + 1.45), n=8)
            p = polar(r, turn(s["start"] - 0.8))         # newel with a lamp
            k.box((1.8, 1.8, 5.4), (p.x, p.y, 2.7), 0.12, rot=(0, 0, turn(s["start"])))
            k.box((2.2, 2.2, 0.5), (p.x, p.y, 5.5), 0.1, rot=(0, 0, turn(s["start"])))
            k.use("Brass")
            k.lathe([(0.5, 5.7), (0.3, 5.9), (0.16, 6.4), (0.16, 8.2), (0.45, 8.5), (0.2, 8.7)], (p.x, p.y, 0), n=14)
            k.use("GlowSoft")
            k.ball((p.x, p.y, 9.5), 0.85, 14)
            k.use("Trim")
        return k
    return build


def atrium_landing():
    """The shared landing between the two flights, joined to the balcony on the north side (+Y)."""
    k = Kit("Atrium_Landing")
    a0, a1 = 90 - 12.5, 90 + 12.5
    k.use("MarbleCream")
    k.sweep_arc([(35.4, 24.4), (48.5, 24.4), (48.5, 25.98), (35.4, 25.98)], a0, a1, 10)
    k.use("Plaster")
    k.sweep_arc([(36, 23.4), (48, 23.4), (48, 24.4), (36, 24.4)], a0, a1, 10)
    k.use("Trim")
    k.sweep_arc([(35.0, 23.2), (35.8, 23.2), (35.8, 26.02), (35.0, 26.02)], a0, a1, 10)
    curved_balustrade(k, 36.2, a0 + 0.6, a1 - 0.6, 26, 12)
    k.use("MarbleGreen")
    k.sweep_arc([(38.5, 25.9), (39.3, 25.9), (39.3, 26.04), (38.5, 26.04)], a0, a1, 10)
    return k


# ---------------------------------------------------------------- roofs

def ellipse(half, rise, t):
    return -half * math.cos(math.pi * t), rise * math.sin(math.pi * t)


def glass_vault(name, span, rise, length, frame, bars=7):
    """One bay of an iron and glass roof. Spans Y, runs along X, springs at Z = 0."""
    def build():
        k = Kit(name)
        half = span / 2
        k.use(frame)
        n = 24
        def outline(scale, n=n):
            return [(0, y * scale, z * scale) for y, z in (ellipse(half, rise, i / n) for i in range(n + 1))]
        for x in (-length / 2,):                         # the truss at one end of the bay; the next bay brings the other
            with k.at((x, 0, 0)):
                k.tube(outline(0.995), 0.5, 6, up=(1, 0, 0))
                k.tube(outline(0.925), 0.3, 6, up=(1, 0, 0))
                outer, inner = outline(0.995), outline(0.925)
                for i in range(n):
                    a, b = (outer, inner) if i % 2 else (inner, outer)
                    k.rod(a[i], b[i + 1], 0.12, 5)
                for i in range(1, n, 2):                 # rings in the spandrels
                    mid = (kit_mid(outer[i], inner[i]))
                    k.torus(mid, span * 0.022, 0.08, axis=(1, 0, 0), n=12, m=5)
        for i in range(1, bars):                         # purlins
            y, z = ellipse(half, rise, i / bars)
            k.rod((-length / 2, y, z), (length / 2, y, z), 0.22, 6)
        for j in range(1, 4):                            # thin glazing bars
            x = -length / 2 + length * j / 4
            k.tube([(x, y, z) for _, y, z in outline(1.0, 16)], 0.1, 4, up=(1, 0, 0))
        k.rod((-length / 2, 0, rise), (length / 2, 0, rise), 0.4, 6)
        k.use("GlassSky")
        pts = outline(1.003, 20)
        k.add([(x, y, z) for x in (-length / 2, length / 2) for _, y, z in pts],
              [(i, i + 1, 21 + i + 1, 21 + i) for i in range(20)])
        return k
    return build


def kit_mid(a, b):
    return tuple((p + q) / 2 for p, q in zip(a, b))


def barrel_vault():
    """One bay of the west hall's roof: painted panels with a long skylight along the crown."""
    span, rise, length = 88.0, 26.0, 19.0
    half = span / 2
    k = Kit("Vault_Barrel")
    n = 48

    def point(t, x, out=0.0):
        y, z = ellipse(half + out, rise + out, t)
        return (x, y, z)

    def shell(t0, t1, x0, x1, out, steps, flip=False):
        verts = [point(t0 + (t1 - t0) * i / steps, x, out) for x in (x0, x1) for i in range(steps + 1)]
        faces = [(i, i + 1, steps + 2 + i, steps + 1 + i) for i in range(steps)]
        k.add(verts, [f[::-1] if not flip else f for f in faces])

    k.use("Plaster")
    for t0, t1 in ((0, 0.36), (0.64, 1)):
        k.loft([[point(t0 + (t1 - t0) * i / 20, x, out) for x, out in
                 ((-length / 2, 0.9), (length / 2, 0.9), (length / 2, 1.6), (-length / 2, 1.6))] for i in range(21)])
    k.use("Trim")                                        # the great rib
    for t0, t1 in ((0, 1),):
        k.loft([[point(t0 + (t1 - t0) * i / n, x, out) for x, out in
                 ((-length / 2 - 1.3, 0.95), (-length / 2 - 1.3, -0.9), (-length / 2 - 0.7, -1.3), (-length / 2 + 0.7, -1.3),
                  (-length / 2 + 1.3, -0.9), (-length / 2 + 1.3, 0.95))] for i in range(n + 1)])
    for t in (0.36, 0.64):                               # edge of the skylight
        y, z = ellipse(half, rise, t)
        k.box((length, 1.6, 1.6), (0, y, z + 0.2), 0.2)
    k.use("Brass")
    k.tube([point(i / n, -length / 2, -1.35) for i in range(n + 1)], 0.2, 6, up=(1, 0, 0))
    for side in (0, 1):                                  # two framed panels on each side
        for lo, hi in ((0.04, 0.17), (0.2, 0.33)):
            t0, t1 = (lo, hi) if side == 0 else (1 - hi, 1 - lo)
            x0, x1 = -length / 2 + 2.8, length / 2 - 2.8
            k.use("Accent")
            k.loft([[point(t0 + (t1 - t0) * i / 8, x, out) for x, out in ((x0, 0.6), (x1, 0.6), (x1, 0.95), (x0, 0.95))] for i in range(9)])
            k.use("Brass")
            border = [point(t0 + (t1 - t0) * i / 8, x0, 0.55) for i in range(9)] + [point(t1 - (t1 - t0) * i / 8, x1, 0.55) for i in range(9)]
            k.tube(border, 0.16, 5, loop=True)
            mid = (t0 + t1) / 2                          # scrollwork: a spine and paired curls
            k.tube([point(t0 + (t1 - t0) * (0.12 + 0.76 * i / 10), 0, 0.5) for i in range(11)], 0.09, 5)
            for q in (0.24, 0.5, 0.76):
                for s in (-1, 1):
                    tq = t0 + (t1 - t0) * q
                    d = (t1 - t0)
                    curl = [(0, 0), (1.6, 0.05), (3.4, 0.1), (4.6, 0.0), (4.4, -0.11), (3.4, -0.12), (3.1, -0.03), (3.7, 0.02)]
                    k.tube([point(tq + d * v, s * u, 0.5) for u, v in curl], lerp_small(len(curl)), 5, curve=3)
            k.ball(point(mid, 0, 0.5), (0.7, 0.7, 0.4), 8)
    k.use("BrassDark")                                   # skylight bars
    for i in range(1, 6):
        y, z = ellipse(half, rise, 0.36 + 0.28 * i / 6)
        k.rod((-length / 2, y, z + 0.4), (length / 2, y, z + 0.4), 0.18, 6)
    for j in range(1, 5):
        x = -length / 2 + length * j / 5
        k.tube([point(0.36 + 0.28 * i / 8, x, 0.4) for i in range(9)], 0.14, 5, up=(1, 0, 0))
    k.use("GlassSky")
    shell(0.36, 0.64, -length / 2, length / 2, 0.7, 10)
    return k


def lerp_small(n):
    return [0.11 * (1 - 0.5 * i / n) + 0.02 for i in range(n)]


def vault_end():
    """Solid wall filling the end of an 88-stud vault (a half ellipse 26 tall), with a fan window. Thickness 1.

    Doubles as the end of the iron vault, which is 2 studs lower.
    """
    k = Kit("VaultEnd")
    half, rise, r, n = 44.6, 26.6, 15.0, 32
    k.use("Wall")
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        (a0, b0), (a1, b1) = ellipse(half, rise, t0), ellipse(half, rise, t1)
        (c0, d0), (c1, d1) = ellipse(r, r, t0), ellipse(r, r, t1)
        k.loft([[(x, a0, b0), (x, a1, b1), (x, c1, d1 + 2), (x, c0, d0 + 2)] for x in (-0.5, 0.5)])
    k.loft([[(x, -half, 0), (x, half, 0), (x, r, 2), (x, -r, 2)] for x in (-0.5, 0.5)])
    k.use("Trim")
    k.loft([[(x, *add2(ellipse(q, q, i / n), (0, 2))) for x, q in ((-1.1, r - 0.4), (-1.1, r + 1.2), (1.1, r + 1.2), (1.1, r - 0.4))]
            for i in range(n + 1)])
    k.box((2.4, 2 * r + 4, 1.0), (0, 0, 1.6), 0.15)
    k.use("BrassDark")
    for i in range(1, 8):
        y, z = ellipse(r, r, i / 8)
        k.rod((0, y * 0.25, z * 0.25 + 2), (0, y, z + 2), 0.18, 6)
    for q in (0.25, 0.62):
        k.tube([(0, *add2(ellipse(r * q, r * q, i / 20), (0, 2))) for i in range(21)], 0.18, 6, up=(1, 0, 0))
    k.use("GlassSky")
    k.loft([[(x, *add2(ellipse(r, r, i / 20), (0, 2))) for i in range(21)] for x in (-0.06, 0.06)])
    return k


def add2(a, b):
    return a[0] + b[0], a[1] + b[1]


def coffer():
    """12 x 12 ceiling bay; hangs from Z = 0."""
    k = Kit("Coffer")
    k.use("Trim")
    for s in (-1, 1):
        k.box((12, 0.9, 1.5), (0, s * 5.55, -0.75), 0.14)
        k.box((0.9, 10.2, 1.5), (s * 5.55, 0, -0.75), 0.14)
        k.box((10.2, 0.5, 0.7), (0, s * 4.9, -0.35), 0.12)
        k.box((0.5, 9.4, 0.7), (s * 4.9, 0, -0.35), 0.12)
    k.use("Accent")
    k.box((9.6, 9.6, 0.2), (0, 0, -0.1), 0)
    k.use("Brass")
    k.lathe([(1.5, -0.2), (1.5, -0.35), (1.0, -0.45), (0.5, -0.8), (0, -0.85)], n=16)
    for a in range(8):
        with k.at(rot=(0, 0, 45 * a)):
            k.ball((1.5, 0, -0.3), (0.7, 0.32, 0.18), 8)
    return k


def beam_truss():
    """Open timber truss spanning 56 along Y; its feet are at Z = 0 and its ridge at 15."""
    k = Kit("Truss_Timber")
    k.use("WoodDark")
    half = 28
    for s in (-1, 1):
        k.tube([(0, s * half, 0.3), (0, 0, 15)], 0.95, 4)
        k.tube([(0, s * half, -8), (0, s * 22, -1.2), (0, s * 12, 2.6)], 0.62, 6, curve=5)
        k.box((1.2, 16, 1.3), (0, s * 20, 0), 0.15)
        k.box((1.1, 1.1, 9.4), (0, s * 12.5, 4.0), 0.12)
        k.tube([(0, s * 12, 2.4), (0, s * 7.5, 7), (0, 0, 8.8)], 0.5, 6, curve=5)
        k.lathe([(0.1, -1.9), (0.65, -1.3), (0.75, -0.8), (0.5, -0.4)], (0, s * 12.5, 0), n=10)
    k.box((1.1, 18, 1.2), (0, 0, 9), 0.12)
    k.box((1.0, 1.0, 6), (0, 0, 12), 0.1)
    return k


def north_ceiling():
    """The north hall's roof: a round glass eye in a web of slim white beams. Underside at Z = 0."""
    k = Kit("North_Ceiling")
    r = 30.0
    k.use("PaintWhite")
    k.band((0, 0, 0.5), r, r + 2.2, 1.5, n=96)
    k.band((0, 0, 5.6), 9.6, 10.6, 0.5, n=64)
    for i in range(24):
        a = 15 * i
        k.tube([polar(r + 0.4, a, 0.8), polar(20, a, 4.2), polar(10, a, 5.6)], 0.28, 6, curve=3)
    for q, z in ((24.5, 2.9), (17, 4.8)):
        k.torus((0, 0, z), q, 0.14, n=72, m=5)
    k.use("GlassSky")
    k.lathe([(r, 1.2), (24.5, 3.2), (17, 5.1), (10, 5.9), (0.01, 6.2)], n=48)
    return k


def ring_walk():
    """Round walkway hung from the north hall's roof. Floor top at Z = 0, radii 24 to 33."""
    k = Kit("Ring_Walk")
    k.use("PaintWhite")
    k.loft([[polar(r, 360 * i / 96, z) for r, z in ((24, -0.2), (24, -1.2), (24.5, -1.9), (32.5, -1.9), (33, -1.2), (33, -0.2))] for i in range(96)], loop=True)
    k.use("WoodPale")
    ring_slab(k, 24.2, 32.8, -0.25, 0)
    k.use("Steel")
    for i in range(24):
        with k.at(rot=(0, 0, 15 * i + 7.5)):
            k.box((8, 0.5, 0.8), (28.5, 0, -2.2), 0.08)
    for i in range(12):
        for r in (24.3, 32.7):
            p = polar(r, 30 * i + 7.5)
            k.rod((p.x, p.y, -0.5), (p.x, p.y, 24), 0.1, 6)
    k.use("GlowSoft")
    k.band((0, 0, -2.0), 28.2, 28.8, 0.08, n=96)
    return k


def ring_rail(name, r, gaps):
    """Brass and glass railing of the ring walk, with gaps (degrees) where bridges meet it."""
    def build():
        k = Kit(name)
        edges, a = [], 0
        stops = sorted(gaps)
        if not stops:
            edges = [(0, 360)]
        for i, (mid, half) in enumerate(stops):
            after = stops[(i + 1) % len(stops)]
            end = after[0] + (360 if i + 1 == len(stops) else 0)
            edges.append((mid + half, end - after[1]))
        for a0, a1 in edges:
            n = max(2, int((a1 - a0) / 5))
            full = a1 - a0 >= 360
            k.use("Brass")
            k.sweep_arc([(r - 0.16, 3.3), (r + 0.16, 3.3), (r + 0.16, 3.6), (r - 0.16, 3.6)], a0, a1, n * 2, full)
            k.sweep_arc([(r - 0.12, 0), (r + 0.12, 0), (r + 0.12, 0.3), (r - 0.12, 0.3)], a0, a1, n * 2, full)
            for i in range(n + (0 if full else 1)):
                with k.at(rot=(0, 0, a0 + (a1 - a0) * i / n)):
                    k.box((0.25, 0.18, 3.3), (r, 0, 1.65), 0.03)
            k.use("Glass")
            k.sweep_arc([(r - 0.04, 0.4), (r + 0.04, 0.4), (r + 0.04, 3.2), (r - 0.04, 3.2)], a0, a1, n * 2, full)
        return k
    return build


def spiral_stair(name, rise, turns, hand=1):
    """Iron spiral, radius 6, climbing `rise` over `turns`. Starts towards +X."""
    def build():
        k = Kit(name)
        count = round(rise / 0.82)
        k.use("PaintGreen")
        k.cyl(0.55, 0, rise + 3.4, n=14)
        k.ball((0, 0, rise + 3.8), 0.75, 12)
        step = 360 * turns / count
        for i in range(count):
            a, top = hand * step * i, rise * (i + 1) / count
            outline = [polar(0.5, a - step * 0.6), polar(6, a - step * 0.55), polar(6, a + step * 0.55), polar(0.5, a + step * 0.6)]
            k.use("PaintGreen")
            k.loft([[(p.x, p.y, z) for p in outline] for z in (top - 0.22, top)])
            p = polar(5.8, a)
            k.rod((p.x, p.y, top), (p.x, p.y, top + 3.2), 0.07, 5)
        k.use("WoodRed")
        k.tube([polar(5.8, hand * step * i, rise * (i + 1) / count + 3.3) for i in range(count)], 0.2, 8)
        return k
    return build


FILES = {"Architecture": [
    column_giant, column_order, column_doric, column_iron, column_timber, pilaster,
    arch_head(22), arch_head(12), arch_trim(22), arch_trim(12), door_trim, cornice, picture_rail, baseboard, panel_frame,
    balustrade, balustrade_post, railing_glass, railing_iron,
    atrium_floor, atrium_platform, atrium_balcony, atrium_rail, atrium_rail_gap, atrium_entablature, atrium_rail_top,
    atrium_drum, lambda: atrium_drum("Atrium_DrumDoor", True), atrium_dome, atrium_oculus, atrium_stair(1, "Atrium_StairEast"), atrium_stair(-1, "Atrium_StairWest"), atrium_landing,
], "Roofs": [
    glass_vault("Vault_Iron", 88.0, 24.0, 19.0, "PaintGreen", 9), glass_vault("Vault_Garden", 53.0, 17.0, 19.0, "PaintWhite", 7),
    barrel_vault, vault_end, coffer, beam_truss, north_ceiling, ring_walk,
    ring_rail("Ring_RailInner", 24.4, []), ring_rail("Ring_RailOuter", 32.6, [(0, 13), (180, 13), (270, 13)]),
    spiral_stair("Spiral_Lower", 26.0, 1.25), spiral_stair("Spiral_Upper", 30.0, 1.75),
]}
