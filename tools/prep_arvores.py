"""Recorta as árvores de uma folha do ChatGPT (fundo transparente, lado a lado) e salva
assets/mundo/arvore_<bioma>_<n>.png com altura padronizada (grande, média, pequena)
e uma sombra oval no pé.
uso: python3 tools/prep_arvores.py folha.png bioma [alturas, ex.: 300,250,175] [vão mínimo entre árvores em px]"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

src, bioma = sys.argv[1], sys.argv[2]
alturas = [int(a) for a in (sys.argv[3] if len(sys.argv) > 3 else '300,250,175').split(',')]
im = Image.open(src).convert('RGBA')
a = np.asarray(im)[..., 3]
cols = a.max(axis=0) > 20
# grupos de colunas ocupadas, juntando vãos menores que 4% da largura (folhas soltas, cipós)
vao = int(sys.argv[4]) if len(sys.argv) > 4 else max(8, im.width // 25)
idx = np.where(cols)[0]
grupos, ini, ant = [], idx[0], idx[0]
for c in idx[1:]:
    if c - ant > vao:
        grupos.append((ini, ant + 1)); ini = c
    ant = c
grupos.append((ini, ant + 1))
pecas = []
for x0, x1 in grupos:
    sub = im.crop((x0, 0, x1, im.height))
    bb = sub.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox()
    if bb and (bb[2] - bb[0]) * (bb[3] - bb[1]) > 2000:
        pecas.append(sub.crop(bb))
print('árvores encontradas:', len(pecas))
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'mundo')
for n, p in enumerate(pecas):
    h = alturas[min(n, len(alturas) - 1)]
    p = p.resize((round(p.width * h / p.height), h), Image.LANCZOS)
    # largura do pé do tronco: pixels opacos nas últimas linhas
    al = np.asarray(p)[..., 3]
    linha = np.where(al[-6:].max(axis=0) > 40)[0]
    cx = int(linha.mean()) if len(linha) else p.width // 2
    pe = max(30, int((linha.max() - linha.min()) * 2.2)) if len(linha) else 60
    pe = min(pe, int(p.width * 0.5), 150)
    marg = 12
    larg = 2 * max(cx, p.width - cx) + 2
    tela = Image.new('RGBA', (larg, h + marg), (0, 0, 0, 0))
    ox = larg // 2 - cx
    sombra = Image.new('RGBA', tela.size, (0, 0, 0, 0))
    ImageDraw.Draw(sombra).ellipse((larg // 2 - pe // 2, h - 10, larg // 2 + pe // 2, h + 8), fill=(0, 0, 0, 80))
    sombra = sombra.filter(ImageFilter.GaussianBlur(3))
    tela.alpha_composite(sombra)
    tela.alpha_composite(p, (ox, 0))
    tela.save(os.path.join(OUT, 'arvore_%s_%d.png' % (bioma, n)))
    print(n, tela.size)
