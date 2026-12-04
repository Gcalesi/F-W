"""Animações do Piglek: parado (respira, orelhas e rabo), andar (trote em diagonal) e ataque (investida)."""
from __future__ import annotations

from pathlib import Path
import math
import sys

for _root in Path(__file__).resolve().parents:
    if (_root / "Tools" / "__init__.py").is_file():
        sys.path.insert(0, str(_root))
        break

from lib.animation import AnimationEditor
from Tools.recipe_context import recipe_paths

FPS = 24


def animate():
    ed = AnimationEditor.from_bbmodel(recipe_paths(__file__).model)

    # ---- parado ----
    d = 2.0
    idle = ed.animation("idle", duration=d, loop=True)
    idle.group("body").sample("position", 0, d, FPS, lambda t: (0, 0.18 * math.sin(2 * math.pi * t / d), 0))
    idle.group("head").sample("rotation", 0, d, FPS,
                              lambda t: (2.5 * math.sin(2 * math.pi * t / d + 0.6), 0, 0))
    idle.group("tail").sample("rotation", 0, d, FPS,
                              lambda t: (0, 0, 18 * math.sin(4 * math.pi * t / d)))
    for lado, fase in (("ear_L", 0.0), ("ear_R", 1.3)):
        idle.group(lado).sample("rotation", 0, d, FPS,
                                lambda t, f=fase: (0, 0, 6 * max(0.0, math.sin(2 * math.pi * t / d + f)) ** 6))
    idle.group("mane").sample("rotation", 0, d, FPS, lambda t: (1.5 * math.sin(2 * math.pi * t / d), 0, 0))

    # ---- andar: trote, pernas em pares diagonais ----
    d = 0.6
    walk = ed.animation("walk", duration=d, loop=True)
    walk.group("body").sample("position", 0, d, FPS,
                              lambda t: (0, 0.35 * abs(math.sin(2 * math.pi * t / d)), 0))
    walk.group("body").sample("rotation", 0, d, FPS, lambda t: (0, 0, 2.5 * math.sin(2 * math.pi * t / d)))
    walk.group("head").sample("rotation", 0, d, FPS, lambda t: (4 * math.sin(4 * math.pi * t / d), 0, 0))
    walk.group("tail").sample("rotation", 0, d, FPS, lambda t: (0, 0, 25 * math.sin(2 * math.pi * t / d)))
    for perna, fase in (("leg_front_L", 0.0), ("leg_back_R", 0.0), ("leg_front_R", math.pi), ("leg_back_L", math.pi)):
        walk.group(perna).sample("rotation", 0, d, FPS,
                                 lambda t, f=fase: (28 * math.sin(2 * math.pi * t / d + f), 0, 0))
    for lado in ("ear_L", "ear_R"):
        walk.group(lado).sample("rotation", 0, d, FPS, lambda t: (-8 * abs(math.sin(2 * math.pi * t / d)), 0, 0))

    # ---- ataque: recua, investe com a cabeça baixa e volta ----
    d = 0.9
    atk = ed.animation("attack", duration=d, loop=False)

    def avanco(t):
        if t < 0.3:
            return -1.2 * math.sin(math.pi * 0.5 * t / 0.3)
        if t < 0.45:
            s = (t - 0.3) / 0.15
            return -1.2 + 5.2 * s
        s = (t - 0.45) / 0.45
        return 4.0 * (1 - s) * (1 - s)

    atk.group("body").sample("position", 0, d, FPS, lambda t: (0, 0, avanco(t)))
    atk.group("head").sample("rotation", 0, d, FPS,
                             lambda t: (14 * math.sin(math.pi * min(t, 0.6) / 0.6), 0, 0))
    atk.group("mane").sample("rotation", 0, d, FPS,
                             lambda t: (-10 * math.sin(math.pi * min(t, 0.6) / 0.6), 0, 0))
    for perna, s in (("leg_front_L", 1), ("leg_front_R", 1), ("leg_back_L", -1), ("leg_back_R", -1)):
        atk.group(perna).sample("rotation", 0, d, FPS,
                                lambda t, s=s: (s * 22 * math.sin(math.pi * min(t, 0.6) / 0.6), 0, 0))

    ed.save()
    print("[animation] idle, walk, attack salvos")


if __name__ == "__main__":
    animate()
