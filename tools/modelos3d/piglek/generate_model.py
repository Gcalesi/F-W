"""Piglek (bebê) — javali elétrico chibi do Faun World, feito a partir da arte oficial.

Frente do modelo = +Z. Unidades: ~20 de altura. Partes separadas em grupos para animar
(cabeça, quatro pernas, rabo).
"""
from __future__ import annotations

from pathlib import Path
import sys

for _root in Path(__file__).resolve().parents:
    if (_root / "Tools" / "__init__.py").is_file():
        sys.path.insert(0, str(_root))
        break

from lib import ModelBuilder, Profile, SegmentSection, Placement
from Tools.recipe_context import recipe_paths

ASSET_BUILD_GEOMETRY = "recipe"

W = "world"


def at(x, y, z):
    return Placement.at((x, y, z), space=W)


def build_piglek_model() -> ModelBuilder:
    b = ModelBuilder("piglek", modeling_mode="free", require_integer_dimensions=False)
    b.add_group("root")
    b.add_transform_group("body", "root", pivot=(0, 9, 0))

    # ---- tronco: barril peludo, mais largo no meio ----
    b.add_segment("torso", "body", start=(0, 9.5, -6.5), end=(0, 9.5, 6.0), sections=(
        SegmentSection("rump_cap", profile=Profile.oval(1.6, 1.6, 1.4, segments=16), t=0),
        SegmentSection("rump_round", profile=Profile.oval(4.0, 3.9, 3.4, segments=16), distance=0.7),
        SegmentSection("rump", profile=Profile.oval(5.2, 5.0, 4.4, segments=16), distance=2.0),
        SegmentSection("belly", profile=Profile.oval(5.9, 5.6, 5.2, segments=16), distance=6.0),
        SegmentSection("chest", profile=Profile.oval(5.4, 5.4, 4.8, segments=16), distance=10.4),
        SegmentSection("neck", profile=Profile.oval(3.6, 3.8, 3.2, segments=16), t=1),
    ))

    # ---- cabeça grande (chibi) ----
    b.add_transform_group("head", "body", pivot=(0, 11, 6))
    b.add_uv_sphere("skull", "head", radius=6.2, segments=16, rings=10, placement=at(0, 12.6, 9.4))
    b.add_cylinder("snout", "head", radius=2.5, height=1.8, segments=14, axis="Z",
                   placement=at(0, 10.2, 15.2), no_overlap_check=True)
    b.add_cylinder("nose", "head", radius=2.7, height=0.6, segments=14, axis="Z",
                   placement=at(0, 10.2, 16.2), no_overlap_check=True)
    # olhos grandes
    b.add_uv_sphere("eye_L", "head", radius=1.75, segments=14, rings=8, placement=at(2.7, 13.4, 14.2),
                    no_overlap_check=True)
    b.mirror("eye_L")
    # presas
    b.add_cone("tusk_L", "head", radius=0.55, height=1.6, segments=8, placement=at(2.6, 9.6, 15.6),
               no_overlap_check=True)
    b.mirror("tusk_L")
    # orelhas
    b.add_transform_group("ear_L", "head", pivot=(4.0, 16.8, 8.6))
    b.add_cone("ear_shell_L", "ear_L", radius=1.9, height=4.2, segments=8, placement=at(4.6, 18.6, 8.6),
               no_overlap_check=True)
    b.rotate_element("ear_shell_L", (0, 0, -28))
    b.mirror("ear_L")

    # ---- moicano: espinhos da testa até as costas ----
    b.add_transform_group("mane", "body", pivot=(0, 17, 6))
    espinhos = [  # (y, z, altura, inclinação para trás, raio)
        (18.4, 11.6, 5.4, -14, 1.35),
        (19.0, 9.8, 7.0, -26, 1.6),
        (18.8, 7.8, 7.6, -38, 1.7),
        (17.8, 5.6, 7.2, -50, 1.7),
        (16.5, 3.4, 6.2, -60, 1.6),
        (15.2, 1.2, 5.0, -68, 1.4),
        (14.5, -1.0, 3.8, -74, 1.2),
    ]
    for i, (y, z, h, inc, r) in enumerate(espinhos):
        for dx, nome in ((0.0, f"spike_{i}"), (0.9, f"spike_{i}_L"), (-0.9, f"spike_{i}_R")):
            if dx != 0.0 and i in (0, 6):
                continue
            hh = h if dx == 0.0 else h * 0.78
            b.add_cone(nome, "mane", radius=r * (1.0 if dx == 0.0 else 0.85), height=hh, segments=6,
                       placement=at(dx, y, z), no_overlap_check=True)
            b.rotate_element(nome, (inc, 0, -dx * 14))

    # ---- pernas curtas ----
    for nome, x, z in (("leg_front_L", 3.4, 3.6), ("leg_back_L", 3.6, -3.8)):
        b.add_transform_group(nome, "body", pivot=(x, 6.0, z))
        b.add_frustum(f"limb_{nome[4:-2]}_L", nome, bottom_radius=1.55, top_radius=2.0, height=5.2, segments=12,
                      placement=at(x, 3.0, z), no_overlap_check=True)
        b.add_cylinder(f"hoof_{nome[4:-2]}_L", nome, radius=1.65, height=1.0, segments=12,
                       placement=at(x, 0.5, z + 0.15), no_overlap_check=True)
        b.mirror(nome)

    # ---- rabinho com tufo ----
    b.add_transform_group("tail", "body", pivot=(0, 11.5, -6.6))
    b.add_cylinder("tail_stem", "tail", radius=0.45, height=3.2, segments=8, placement=at(0, 13.0, -7.6),
                   no_overlap_check=True)
    b.rotate_element("tail_stem", (-35, 0, 0))
    b.add_cone("tail_tuft", "tail", radius=1.1, height=2.2, segments=6, placement=at(0, 14.6, -8.8),
               no_overlap_check=True)
    b.rotate_element("tail_tuft", (-50, 0, 0))
    return b


def main():
    model_path = recipe_paths(__file__).model
    builder = build_piglek_model()
    builder.export_bbmodel(model_path)
    print(f"[model] Exported to {model_path}")


if __name__ == "__main__":
    main()
