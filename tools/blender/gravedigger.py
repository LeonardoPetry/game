# What the gravedigger brings to the bench: the shovel of her portrait (card #198),
# standing at her right with that hand on its grip, and where her arms go. Its tip
# goes under the floor: on the boards it stands, on the refuge's ground it is stuck.
# Her body is Tripo's since card #213: tripo_body.py builds it and calls this.
import os
import sys

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import lamplighter as man  # noqa: E402
import women  # noqa: E402
from lamplighter import smooth, texels, tube  # noqa: E402

WOOD_RECT = (512, 640, 128, 256)
METAL_RECT = (640, 640, 192, 128)
BLADE_RECT = (832, 640, 192, 256)
W = {"portrait": "coveira.webp"}


# The shovel, in metres of the seated figure (her right on -x, up y, ahead z): the
# middle of the grip, and where the shaft would meet the floor.
# Drawn back to her hip: farther ahead, the player's lantern goes through the hand
# (tests/game/test_lantern_low.gd).
# And close to her side, turned half edge-on: the next seat is 0.5 m away, and
# wider it goes through the neighbour's foot (tests/game/test_bench_riders.gd).
GRIP = np.array([-0.235, 0.665, 0.19])
FOOT = np.array([-0.245, 0.0, 0.30])
TWIST = np.radians(-50)
# Under the floor, and the blade's length over its tip.
STUCK, BLADE = 0.05, 0.25


def add_shovel(fig):
    door = women.portrait(W)
    up = (GRIP - FOOT) / np.linalg.norm(GRIP - FOOT)
    across = np.array([1.0, 0.0, 0.0]) - up * up[0]
    across /= np.linalg.norm(across)
    ahead = np.cross(across, up)
    across, ahead = (across * np.cos(TWIST) + ahead * np.sin(TWIST), ahead * np.cos(TWIST) - across * np.sin(TWIST))
    length = np.linalg.norm(GRIP - FOOT)

    def at(x, y, z):
        """From the foot: across, along the shaft and ahead of it, in metres."""
        q = FOOT + np.multiply.outer(x, across) + np.multiply.outer(y, up) + np.multiply.outer(z, ahead)
        return np.moveaxis(women.seated(q[..., 0], q[..., 1], q[..., 2]), 0, -1)

    def rod(points, radii, rect, turns=9, steps=9):
        line = [at(np.array(x), np.array(y), np.array(0.0)) for x, y in points]
        u, v = np.meshgrid(np.linspace(0, 1, turns), np.linspace(0, 1, steps))
        p, middle = tube(line, {k: r / man.SCALE for k, r in radii.items()})(u, v)
        fig.skin(p, u, v, rect, {"leant": 1.0}, middle)

    rod([(0, length - 0.13), (0, BLADE - 0.09)], {0: 0.0125, 1: 0.0125}, WOOD_RECT, steps=5)
    # The socket, the two arms of the yoke and the bar between them.
    rod([(0, length - 0.075), (0, length - 0.15)], {0: 0.010, 0.2: 0.0155, 0.95: 0.0165, 1: 0.012}, METAL_RECT)
    for s in (1, -1):
        rod([(0, length - 0.085), (s * 0.024, length - 0.07), (s * 0.044, length - 0.04), (s * 0.05, length + 0.008)],
            {0: 0.008, 1: 0.0065}, METAL_RECT)
    rod([(-0.05, length), (0.05, length)], {0: 0.0095, 1: 0.0095}, WOOD_RECT, steps=5)
    # The blade's own socket, and the blade: hollow, its shoulders square, its tip round.
    rod([(0, BLADE + 0.05), (0, BLADE - 0.10)], {0: 0.014, 0.6: 0.0165, 1: 0.004}, METAL_RECT)
    u, v = np.meshgrid(np.linspace(0, 1, 13), np.linspace(0, 1, 15))
    wide = 0.078 * np.sqrt(np.clip(1 - np.clip((v - 0.55) / 0.45, 0, 1) ** 2.4, 0, 1)) * (0.96 + 0.04 * v)
    x = (2 * u - 1) * wide
    y = BLADE - v * (BLADE + STUCK)
    hollow = 0.022 * (2 * u - 1) ** 2 + 0.012 * np.sin(np.pi * v)
    for side in (1, -1):
        # Two sheets, back to back: one alone is lit from one side only.
        fig.skin(at(x, y, hollow + side * 0.002), u, v, BLADE_RECT, {"leant": 1.0}, at(x, y, hollow - side * 0.05))

    # Lighter than her portrait: at its own tone the shovel was lost in the dark cabin.
    u, v = texels(WOOD_RECT)
    fig.paint(WOOD_RECT, women.seen_at(door, 418 + 30 * np.abs(2 * u - 1), 985 + 160 * v), 1.5)
    u, v = texels(METAL_RECT)
    fig.paint(METAL_RECT, women.seen_at(door, 416 + 34 * np.abs(2 * u - 1), 932 + 18 * v), 2.0)
    # Worn iron, with the earth of her apron dried on it, more to the tip.
    u, v = texels(BLADE_RECT)
    iron = women.seen_at(door, 417 + 32 * u, 934 + 14 * v)
    earth = women.seen_at(door, 490 + 50 * u, 1040 + 100 * v)
    dirt = np.clip(smooth(0.25, 0.95, v + 0.12 * np.sin(9 * u) + 0.06 * np.sin(23 * u + 5 * v)), 0, 0.85)[..., None]
    edge = 1 + 0.35 * smooth(0.9, 1.0, np.abs(2 * u - 1))[..., None]
    fig.paint(BLADE_RECT, np.clip((iron * (1 - dirt) + earth * dirt) * edge * 1.8, 0, 255))


def arms(name, s, at, turns, head):
    """The right hand on the shovel's grip, the left at rest on her lap."""
    if name == "R":
        way = Vector((0.1, 0.75, -0.6))
        return Vector((0.227, 0.105, 0.73)), Vector((0.3, -0.6, -0.75)), (-0.6, 0.4, 0.8), (way, (-0.2, 0.6, 0.75))
    wrist = Vector((s * 0.085, 0.27, 0.635))
    out = Vector((s * 0.7, -0.35, -0.6))
    return wrist, out, (-s * 0.3, 0.6, 0.75), (Vector((-s * 0.75, 0.6, -0.25)), (-s * 0.2, 0.4, 0.9))
