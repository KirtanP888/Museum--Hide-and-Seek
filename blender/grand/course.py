"""Pieces for the lobby's training course (T68): the golden idol on its plinth, and a stepping platform. Units are studs,
Z up, front towards -Y; feet at Z = 0."""
from kit import Kit


def idol():
    """A squat golden idol with a big head and crossed arms, on a black marble plinth. About 7 studs tall."""
    k = Kit("Idol")
    k.use("MarbleBlack")
    k.box((3.4, 3.4, 2.0), (0, 0, 1.0), 0.15)
    k.box((2.6, 2.6, 0.4), (0, 0, 2.2), 0.08)
    k.use("Gold")
    k.lathe([(0.9, 0), (1.15, 0.5), (0.95, 1.6), (0.7, 2.2), (0.55, 2.4)], center=(0, 0, 2.4), n=20)   # the body
    k.ball((0, 0, 5.6), 0.95, n=18)                                                                     # the head
    k.box((1.5, 0.5, 0.35), (0, -0.55, 4.0), 0.08)                                                      # crossed arms
    k.box((0.3, 0.3, 0.9), (0, -0.85, 6.1), 0.05)                                                       # a crest
    k.use("Ruby")
    k.ball((-0.35, -0.8, 5.75), 0.17, n=8)
    k.ball((0.35, -0.8, 5.75), 0.17, n=8)
    return k


def platform():
    """A round wooden stepping platform on a black post, 8 studs across."""
    k = Kit("Platform")
    k.use("WoodOak")
    k.cyl(4.0, -1.0, 0.0, n=24, bevel=0.12)
    k.use("Iron")
    k.cyl(0.8, -8.0, -1.0, n=10)
    k.torus((0, 0, -0.5), 4.0, 0.18, n=32, m=6)
    return k


FILES = {"Course": [idol, platform]}
