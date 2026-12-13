"""A low-detail night city for the distance, so the helicopter's flight is not over empty space. Units are studs, Z up.

Every piece stands with its middle at X = Y = 0 and its foot at Z = 0. The `Windows` part is the glow (Surroundings.luau
makes it Neon); everything else is plain and dark. Pieces are cheap on purpose: a few hundred triangles each.
"""
from kit import Kit, polar


def _windows(k, w, d, h, rng, floor=9.0, first=6.0, lit=0.55, cols=None):
    """Rows of lit windows on all four sides; some are left dark so the tower looks lived in."""
    k.use("Glow")
    with k.part("Windows"):
        rows = int((h - first - 4) // floor)
        for side in range(4):
            across = w if side % 2 == 0 else d
            out = (d if side % 2 == 0 else w) / 2 + 0.15
            n = cols or max(2, int(across // 9))
            pitch = across / n
            for r in range(rows):
                z = first + r * floor + 2.5
                for c in range(n):
                    if rng.random() > lit:
                        continue
                    u = -across / 2 + pitch * (c + 0.5)
                    size = (pitch * 0.55, 0.3, 4.2)
                    if side == 0:
                        k.box(size, (u, -out, z), 0.0)
                    elif side == 1:
                        k.box((0.3, size[0], size[2]), (out, u, z), 0.0)
                    elif side == 2:
                        k.box(size, (u, out, z), 0.0)
                    else:
                        k.box((0.3, size[0], size[2]), (-out, u, z), 0.0)


def tower_a():
    """A tall slab with a stepped crown and a mast."""
    k = Kit("TowerA")
    w, d, h = 38.0, 30.0, 190.0
    k.use("Slate")
    k.box((w, d, h), (0, 0, h / 2), 0.0)
    k.box((w * 0.7, d * 0.7, 18.0), (0, 0, h + 9), 0.0)
    k.use("Concrete")
    k.box((w + 2, d + 2, 3.0), (0, 0, h + 1.5), 0.0)
    k.rod((0, 0, h + 18), (0, 0, h + 44), 0.7, n=6)
    _windows(k, w, d, h, k.rng)
    return k


def tower_b():
    """A narrower tower with two setbacks."""
    k = Kit("TowerB")
    k.use("Slate")
    k.box((32.0, 32.0, 90.0), (0, 0, 45), 0.0)
    k.box((24.0, 24.0, 60.0), (0, 0, 120), 0.0)
    k.box((15.0, 15.0, 40.0), (0, 0, 170), 0.0)
    k.use("Concrete")
    k.box((34.0, 34.0, 2.0), (0, 0, 91), 0.0)
    k.box((26.0, 26.0, 2.0), (0, 0, 151), 0.0)
    _windows(k, 32.0, 32.0, 88.0, k.rng, cols=3)
    k.use("Glow")
    with k.part("Windows"):
        for z in (100.0, 112.0, 124.0, 136.0):
            for s in (-1, 1):
                k.box((18.0, 0.3, 4.0), (0, s * 12.15, z), 0.0)
    return k


def block_a():
    """A wide, low office block."""
    k = Kit("BlockA")
    w, d, h = 70.0, 44.0, 48.0
    k.use("Concrete")
    k.box((w, d, h), (0, 0, h / 2), 0.0)
    k.use("Slate")
    k.box((w + 2, d + 2, 2.0), (0, 0, h + 1.0), 0.0)
    k.box((14.0, 12.0, 6.0), (10, 5, h + 5.0), 0.0)
    _windows(k, w, d, h, k.rng, floor=8.0, first=5.0, lit=0.5)
    return k


def block_b():
    """A mid-rise with a gabled-looking top."""
    k = Kit("BlockB")
    w, d, h = 46.0, 46.0, 70.0
    k.use("WoodRed")
    k.box((w, d, h), (0, 0, h / 2), 0.0)
    k.use("Slate")
    k.box((w + 2, d + 2, 2.5), (0, 0, h + 1.2), 0.0)
    k.box((w * 0.5, d * 0.5, 10.0), (0, 0, h + 7.0), 0.0, taper=0.7)
    _windows(k, w, d, h, k.rng, floor=8.5, first=5.0, lit=0.5)
    return k


def tree():
    """A round-topped tree for the gardens."""
    k = Kit("Tree")
    k.use("WoodDark")
    k.rod((0, 0, 0), (0, 0, 9), 0.7, n=6, r2=0.45)
    k.use("LeafDark")
    k.ball((0, 0, 14), 6.0, n=10)
    k.use("Leaf")
    k.ball((2.5, 1.0, 17.5), 4.2, n=10)
    k.ball((-2.5, -1.5, 11.5), 3.6, n=8)
    return k


def bamboo():
    """A clump of tall slim canes, as in the garden photo."""
    k = Kit("Bamboo")
    k.use("LeafLight")
    for i in range(9):
        c = polar(1.0 + 1.4 * (i % 3), 40 * i)
        h = 24.0 + 10.0 * k.rng.random()
        k.tube([(c.x, c.y, 0), (c.x * 1.4, c.y * 1.4, h * 0.5), (c.x * 1.9, c.y * 1.9, h)], [0.28, 0.22, 0.1], n=5)
    k.use("Leaf")
    for i in range(5):
        c = polar(2.6, 72 * i)
        k.ball((c.x, c.y, 20 + 3 * (i % 2)), 2.4, n=8)
    return k


FILES = {"City": [tower_a, tower_b, block_a, block_b, tree, bamboo]}
