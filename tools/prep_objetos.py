"""Recorta a folha de objetos de um bioma (fundo transparente; linha 1: 3 capins + arbusto,
linha 2: 2 pedras + 2 cristais) e salva em assets/mundo/ com os tamanhos usados no mapa.
uso: python3 tools/prep_objetos.py folha.png bioma"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, bioma = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')
# folha em grade 4 × 2: cada célula tem um objeto; dentro dela fica só o que é ligado à maior mancha
# (descarta poeira e halos soltos do fundo)
a = np.asarray(im)[..., 3] > 60
cw, chh = im.width / 4, im.height / 2
l1, l2 = [], []
for r in range(2):
    for c in range(4):
        x0, y0, x1, y1 = int(c * cw), int(r * chh), int((c + 1) * cw), int((r + 1) * chh)
        cel = ndimage.binary_dilation(a[y0:y1, x0:x1], iterations=max(2, im.width // 200))
        lab, n = ndimage.label(cel)
        tam = ndimage.sum(cel, lab, range(1, n + 1))
        k = int(np.argmax(tam)) + 1
        ys, xs = np.where(lab == k)
        (l1 if r == 0 else l2).append((x0 + xs.min(), y0 + ys.min(), x0 + xs.max() + 1, y0 + ys.max() + 1))
nomes = [('capim_%s_0', 110), ('capim_%s_1', 110), ('capim_%s_2', 110), ('arbusto_%s', 92),
         ('pedra_%s_0', 76), ('pedra_%s_1', 76), ('cristal_%s_0', 96), ('cristal_%s_1', 80)]
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'mundo')
for (nome, alt), c in zip(nomes, l1 + l2):
    p = im.crop(c)
    p = p.crop(p.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox())
    p = p.resize((max(1, round(p.width * alt / p.height)), alt), Image.LANCZOS)
    tela = Image.new('RGBA', (p.width + 4, alt + 2), (0, 0, 0, 0))
    tela.alpha_composite(p, (2, 0))
    tela.save(os.path.join(OUT, (nome % bioma) + '.png'))
    print(nome % bioma, tela.size)
