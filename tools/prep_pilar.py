"""Monta os pilares de portão por bioma a partir da folha (pilar sem estandarte + estandarte branco):
pinta o estandarte com a cor do bioma, tinge levemente o orbe e pendura o estandarte no gancho.
uso: python3 tools/prep_pilar.py folha.png"""
import sys, os, json
import numpy as np
from PIL import Image
from scipy import ndimage

im = Image.open(sys.argv[1]).convert('RGBA')
a = np.asarray(im)[..., 3] > 40
lab, n = ndimage.label(ndimage.binary_dilation(a, iterations=6))
tam = ndimage.sum(a, lab, range(1, n + 1))
ordem = np.argsort(tam)[::-1][:2]
pecas = []
for k in ordem:
    sl = ndimage.find_objects(lab)[k]
    pecas.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
pecas.sort()
pil_box, ban_box = pecas
pilar = im.crop(pil_box)
banner = im.crop(ban_box)
ALT = 176
f = ALT / pilar.height
pilar = pilar.resize((round(pilar.width * f), ALT), Image.LANCZOS)
banner = banner.resize((round(banner.width * f), round(banner.height * f)), Image.LANCZOS)
# gancho: faixa metálica (cinza-azulado escuro) no terço de cima do pilar
pa = np.asarray(pilar).astype(int)
cx = pilar.width // 2
gancho_y = int(ALT * 0.36)
# orbe: região acima do capitel (alto do pilar), bem clara
orbe = np.zeros(pa.shape[:2], bool)
orbe[: int(ALT * 0.24), :] = (pa[: int(ALT * 0.24), :, :3].mean(axis=2) > 175) & (pa[: int(ALT * 0.24), :, 3] > 100)
ba = np.asarray(banner).astype(float)
barra = int(banner.height * 0.14)  # haste e argola ficam prateadas
biomas = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'data', 'biomas.json')))
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'cidade')
def hexrgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
for bid in biomas['ordem'] + ['cidade']:
    cor = hexrgb(biomas[bid]['cor']) if bid in biomas else np.array([90, 170, 80], float)
    b = ba.copy()
    lum = b[barra:, :, :3].mean(axis=2, keepdims=True) / 255.0
    b[barra:, :, :3] = np.clip(cor * (0.35 + 0.75 * lum), 0, 255)
    p = pa.copy().astype(float)
    p[orbe, :3] = p[orbe, :3] * 0.55 + cor * 0.45 * (p[orbe, :3].mean(axis=1, keepdims=True) / 255.0 + 0.35)
    tela = Image.new('RGBA', (max(pilar.width, banner.width) + 8, ALT), (0, 0, 0, 0))
    ox = (tela.width - pilar.width) // 2
    tela.alpha_composite(Image.fromarray(np.clip(p, 0, 255).astype(np.uint8)), (ox, 0))
    bi = Image.fromarray(np.clip(b, 0, 255).astype(np.uint8))
    tela.alpha_composite(bi, (tela.width // 2 - bi.width // 2, gancho_y - 3))
    tela.save(os.path.join(OUT, 'pilar_%s.png' % bid))
print('ok', tela.size)
