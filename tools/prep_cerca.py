"""Monta as 16 peças de cerca (conexões N=1, L=2, S=4, O=8) a partir da folha do ChatGPT
com 3 peças lado a lado: poste, trecho horizontal (2 tábuas) e trecho vertical.
As peças são achadas pelas colunas transparentes entre elas (as medidas em px do pedido não batem
com o tamanho real da imagem, então o recorte é automático).
uso: python3 tools/prep_cerca.py folha.png"""
import sys, os
import numpy as np
from PIL import Image

im = Image.open(sys.argv[1]).convert('RGBA')
a = np.asarray(im)[..., 3]
cols = a.max(axis=0) > 20
pecas, x = [], 0
while x < len(cols):
    if cols[x]:
        x0 = x
        while x < len(cols) and cols[x]:
            x += 1
        sub = im.crop((x0, 0, x, im.height))
        pecas.append(sub.crop(sub.getchannel('A').getbbox()))
    x += 1
pecas = [p for p in pecas if p.width * p.height > 400]
assert len(pecas) == 3, len(pecas)
poste, horiz, vert = pecas
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'cidade')

T, ALT, BASE = 64, 96, 90
def esc_alt(p, h):
    return p.resize((max(1, round(p.width * h / p.height)), h), Image.LANCZOS)
def esc(p, w, h):
    return p.resize((w, h), Image.LANCZOS)

P = esc_alt(poste, 62)
Hz = esc(horiz, 70, 40)  # duas tábuas
V = esc(vert, 11, 70)
sombra = Image.new('RGBA', (30, 10), (0, 0, 0, 0))
from PIL import ImageDraw
ImageDraw.Draw(sombra).ellipse((0, 0, 29, 9), fill=(0, 0, 0, 70))
cx = T // 2
y_trilho = BASE - 56
for m in range(16):
    f = Image.new('RGBA', (T, ALT), (0, 0, 0, 0))
    f.alpha_composite(sombra, (cx - 15, BASE - 6))
    if m & 1:  # para o fundo: tábua vertical até o poste de cima
        tab = esc(V, V.width, BASE - 22)
        f.alpha_composite(tab, (cx - tab.width // 2, 0))
    if m & 8:
        f.alpha_composite(Hz.crop((0, 0, cx + 3, Hz.height)), (0, y_trilho))
    if m & 2:
        f.alpha_composite(Hz.crop((Hz.width - (T - cx) - 3, 0, Hz.width, Hz.height)), (cx - 3, y_trilho))
    f.alpha_composite(P, (cx - P.width // 2, BASE - P.height))
    if m & 4:  # para a frente: pedacinho da tábua até a borda (o resto é do bloco de baixo)
        tab = esc(V, V.width, ALT - BASE + 6)
        f.alpha_composite(tab, (cx - tab.width // 2, BASE - 6))
    f.save(os.path.join(OUT, 'cerca_%d.png' % m))
print('cercas ok', P.size, Hz.size)
