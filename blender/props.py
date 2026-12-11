"""Standalone hideable props: base-centre pivot, front towards -Y, all in the Palette material.

Every prop has a visible front, because a thief has to face the same way to blend in.
"""
import math

from museum_lib import Builder, finish, module_root
from rooms import figure


def bench():
    b = Builder()
    for x in (-0.75, 0.75):
        b.box((0.08, 0.45, 0.42), (x, 0, 0.21), "iron")
        b.box((0.06, 0.06, 0.5), (x, 0.2, 0.66), "iron", rot=(-0.15, 0, 0))
    for y in (-0.16, 0.0, 0.16):
        b.box((1.8, 0.14, 0.06), (0, y, 0.45), "fur")
    for z in (0.62, 0.82):
        b.box((1.8, 0.05, 0.14), (0, 0.2 + (z - 0.5) * 0.15, z), "fur")
    return b


def potted_plant():
    b = Builder()
    b.box((0.7, 0.5, 0.5), (0, 0, 0.25), "ivory", taper=1.1)
    b.box((0.4, 0.04, 0.18), (0, -0.27, 0.28), "gold")      # plaque marks the front
    b.box((0.66, 0.46, 0.04), (0, 0, 0.5), "dirt")
    for k in range(11):
        a, lean = math.tau * k / 11, 0.3 + 0.2 * (k % 3)
        x, y, top = math.cos(a), math.sin(a) * 0.7, 1.7 - 0.22 * (k % 3)
        b.tube([(0, 0, 0.5), (x * lean * 0.5, y * lean * 0.5, 0.5 + (top - 0.5) * 0.7), (x * lean, y * lean, top),
                (x * lean * 1.5, y * lean * 1.5, top - 0.15)], [0.03, 0.07, 0.1, 0.01], "pine", 5, 0.3)
    return b


def suit_of_armor():
    b = Builder()
    b.box((0.7, 0.6, 0.12), (0, 0, 0.06), "fur_dark")
    b.matrix.translation = (0, 0, 0.12)
    figure(b, {"elbowR": (-0.34, -0.08, 1.16), "handR": (-0.2, -0.3, 1.1),
               "elbowL": (0.34, -0.08, 1.16), "handL": (0.2, -0.3, 1.1)}, "iron", "rock", "rock")
    for s in (-1, 1):
        b.ball((s * 0.23, 0, 1.47), (0.13, 0.13, 0.1), "rock", 1)
        b.ball((s * 0.11, -0.04, 0.5), (0.09, 0.1, 0.1), "iron", 1)
    b.lathe([(0.12, 1.52), (0.14, 1.62), (0.14, 1.76), (0.08, 1.87), (0.01, 1.92)], (0, -0.02, 0), "rock", 8)
    b.box((0.2, 0.04, 0.03), (0, -0.16, 1.71), "hair")                                   # visor slit
    b.tube([(0, 0.02, 1.9), (0, 0.16, 1.98), (0, 0.26, 1.72)], [0.04, 0.07, 0.01], "red", 5)  # plume
    b.lathe([(0.19, 1.02), (0.27, 0.78)], color="rock", sides=8)
    b.box((0.07, 0.025, 1.0), (0, -0.36, 0.56), "ivory", taper=1.3)                      # sword, point down
    b.box((0.32, 0.05, 0.05), (0, -0.36, 1.08), "gold")
    b.box((0.05, 0.05, 0.2), (0, -0.36, 1.2), "fur_dark")
    return b


def trash_receptacle():
    b = Builder()
    b.box((0.55, 0.5, 0.95), (0, 0, 0.475), "iron", taper=1.05)
    b.box((0.64, 0.58, 0.08), (0, 0, 0.98), "rock")
    b.box((0.5, 0.45, 0.2), (0, 0.02, 1.1), "iron", taper=0.6)
    b.box((0.36, 0.03, 0.2), (0, -0.26, 0.78), "hair")                                   # flap on the front
    b.box((0.3, 0.03, 0.22), (0, -0.255, 0.42), "foam")
    return b


PROPS = {"Bench": bench, "PottedPlant": potted_plant, "SuitOfArmor": suit_of_armor,
         "TrashReceptacle": trash_receptacle}


def build(name, location):
    root = module_root(name, location)
    finish(root, "Mesh", PROPS[name](), "Palette", smooth=0)
    return root
