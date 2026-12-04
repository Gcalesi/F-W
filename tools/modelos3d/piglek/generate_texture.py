"""Pintura do Piglek (bebê): cores tiradas da arte oficial do Faun World."""
from __future__ import annotations

from pathlib import Path
import math
import sys

for _root in Path(__file__).resolve().parents:
    if (_root / "Tools" / "__init__.py").is_file():
        sys.path.insert(0, str(_root))
        break

import numpy as np

from Tools.TexturePainter import TexturePainter
from Tools.recipe_context import recipe_paths

PELO = (60, 42, 36, 255)
PELO_CLARO = (84, 60, 50, 255)
PELO_ESCURO = (38, 26, 24, 255)
MARINHO = (34, 42, 86, 255)
AMARELO = (244, 192, 44, 255)
FOCINHO = (176, 110, 100, 255)
NARINA = (70, 34, 34, 255)
PRESA = (236, 224, 196, 255)
ORELHA_DENTRO = (150, 96, 92, 255)
OLHO_AZUL = (40, 110, 210, 255)


def raio(w=96, h=128):
    """Raio amarelo (zigue-zague), igual às marcas da arte."""
    from PIL import Image, ImageDraw
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(0.55, 0.0), (0.15, 0.48), (0.45, 0.48), (0.2, 1.0), (0.85, 0.38), (0.55, 0.38), (0.85, 0.0)]
    d.polygon([(x * w, y * h) for x, y in pts], fill=AMARELO)
    return img


def paint():
    paths = recipe_paths(__file__)
    p = TexturePainter.from_bbmodel(paths.model)
    nomes = [e.name for e in p.all_elements()]

    def cada(prefixo):
        return [n for n in nomes if n.startswith(prefixo)]

    # pelo com leve variação (mais claro em cima, mais escuro na barriga)
    for n in ("torso", "skull") + tuple(cada("limb_")):
        el = p.element(n)

        def pelo(rows, _n=n):
            pos = rows.model_position
            y = pos[:, 1]
            t = np.clip((y - 4.0) / 14.0, 0, 1)[:, None]
            base = np.array(PELO_ESCURO, float) * (1 - t) + np.array(PELO_CLARO, float) * t
            ruido = (np.sin(pos[:, 0] * 3.1 + pos[:, 2] * 2.3) * np.sin(pos[:, 1] * 2.7 - pos[:, 2] * 1.9))[:, None]
            cor = np.clip(base + ruido * 7.0, 0, 255)
            cor[:, 3] = 255
            return cor

        el.paint_surface_arrays(pelo)

    for n in cada("hoof_"):
        p.element(n).fill_all(MARINHO)
    for n in cada("tusk_"):
        p.element(n).fill_all(PRESA)

    # focinho rosado e nariz com narinas
    p.element("snout").fill_all(FOCINHO)

    def nariz(rows):
        pos = rows.model_position
        cor = np.tile(np.array(FOCINHO, float), (len(pos), 1))
        for sx in (-1.0, 1.0):
            d = np.hypot(pos[:, 0] - sx * 0.95, (pos[:, 1] - 10.0) * 0.8)
            cor[d < 0.62] = NARINA
        frente = rows.model_normal[:, 2] < 0.5
        cor[frente] = np.array(FOCINHO, float) * 0.85
        cor[:, 3] = 255
        return cor

    p.element("nose").paint_surface_arrays(nariz)

    # olhos: branco, íris azul, pupila e brilho
    for n, cx in (("eye_L", 2.7), ("eye_R", -2.7)):
        def olho(rows, cx=cx):
            pos = rows.model_position
            centro = np.array([cx, 13.4, 14.2])
            olhar = np.array([0.32 * np.sign(cx), 0.05, 1.0])
            olhar /= np.linalg.norm(olhar)
            v = pos - centro
            v /= np.linalg.norm(v, axis=1, keepdims=True)
            ang = np.degrees(np.arccos(np.clip(v @ olhar, -1, 1)))
            cor = np.tile(np.array([250, 250, 252, 255], float), (len(pos), 1))
            iris = ang < 52
            t = np.clip(ang / 52.0, 0, 1)[:, None]
            azul = np.array(OLHO_AZUL, float) * (1.15 - 0.45 * t)
            cor[iris] = np.clip(azul[iris], 0, 255)
            cor[ang < 24] = (14, 18, 34, 255)
            # brilho
            brilho = np.array([cx - 0.55 * np.sign(cx) + 0.35, 14.3, 15.7])
            cor[np.linalg.norm(pos - brilho, axis=1) < 0.42] = (255, 255, 255, 255)
            cor[:, 3] = 255
            return cor

        p.element(n).paint_surface_arrays(olho)

    # orelhas: escuras por fora, rosadas por dentro (lado da frente)
    for n in cada("ear_shell_"):
        def orelha(rows):
            nz = rows.model_normal[:, 2]
            cor = np.tile(np.array(PELO, float), (len(nz), 1))
            cor[nz > 0.35] = ORELHA_DENTRO
            cor[:, 3] = 255
            return cor
        p.element(n).paint_surface_arrays(orelha)

    # moicano marinho com pontas amarelas
    for n in cada("spike_") + ["tail_tuft"]:
        el = p.element(n)

        def espinho(rows):
            pos = rows.model_position
            y = pos[:, 1]
            lo, hi = y.min(), y.max()
            t = (y - lo) / max(hi - lo, 1e-3)
            cor = np.tile(np.array(MARINHO, float), (len(y), 1))
            cor[t > 0.8] = AMARELO
            cor[:, 3] = 255
            return cor

        el.paint_surface_arrays(espinho)
    p.element("tail_stem").fill_all(PELO)

    # raios amarelos: flancos, bochechas e testa
    img = raio()
    torso = p.element("torso")
    torso.project_decal(img, side="east", center=(0.35, 0.55), size=(0.28, 0.42), filtering="bilinear",
                        layers="front")
    torso.project_decal(img, side="west", center=(0.65, 0.55), size=(0.28, 0.42), filtering="bilinear",
                        layers="front")
    cranio = p.element("skull")
    cranio.project_decal(img, side="front", center=(0.84, 0.47), size=(0.14, 0.17), filtering="bilinear",
                         layers="front")
    cranio.project_decal(img, side="front", center=(0.16, 0.47), size=(0.14, 0.17), filtering="bilinear",
                         layers="front")
    cranio.project_decal(img, side="front", center=(0.42, 0.86), size=(0.1, 0.17), filtering="bilinear",
                         layers="front")
    cranio.project_decal(img, side="front", center=(0.58, 0.86), size=(0.1, 0.17), filtering="bilinear",
                         layers="front")

    # sombra suave onde as partes se encostam
    campo = p.contacts(tolerance=0.3) | p.creases(max_internal_angle=100)
    campo.paint(lambda hit: (0, 0, 0, int(110 * (1.0 - hit.normalized_distance))), blend="multiply")

    p.save(paths.texture, edge_dilation=4)
    print(f"[texture] Saved to {paths.texture}")


if __name__ == "__main__":
    paint()
