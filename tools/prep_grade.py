"""Converte uma grade de blocos do ChatGPT (4 colunas × 6 linhas, qualquer tamanho) em
assets/mundo/grade_<bioma>.png (256×384): corta as linhas entre quadrados, iguala o brilho
de cada linha e deixa as bordas emendáveis (mistura com a cópia deslocada em meio bloco).
uso: python3 tools/prep_grade.py entrada.png bioma [margem_px]"""
import sys, os
import numpy as np
from PIL import Image

src, bioma = sys.argv[1], sys.argv[2]
margem = float(sys.argv[3]) if len(sys.argv) > 3 else 0.02
im = Image.open(src).convert('RGB')
W, H = im.size
cw, chh = W / 4, H / 6
T = 64

def emendavel(a, so_x=False):
    # mistura o bloco com ele mesmo deslocado meio bloco; peso 1 no centro e 0 nas bordas
    n = a.shape[0]
    r = np.roll(a, n // 2, axis=1)
    if not so_x:
        r = np.roll(r, n // 2, axis=0)
    t = np.abs(np.linspace(-1, 1, n))
    wx = np.clip((1 - t) * 2.2, 0, 1)
    w = wx[None, :] if so_x else np.minimum(wx[None, :], wx[:, None])
    w = w[..., None]
    return a * w + r * (1 - w)

out = np.zeros((6 * T, 4 * T, 3))
for r in range(6):
    blocos = []
    for c in range(4):
        m = int(cw * margem)
        box = (int(c * cw) + m, int(r * chh) + m, int((c + 1) * cw) - m, int((r + 1) * chh) - m)
        b = np.asarray(im.crop(box).resize((T, T), Image.LANCZOS), dtype=float)
        blocos.append(b)
    media = np.mean([b.mean(axis=(0, 1)) for b in blocos], axis=0)
    for c, b in enumerate(blocos):
        b = b - b.mean(axis=(0, 1)) + media              # mesmo brilho em toda a linha
        b = b - (b.mean(axis=1, keepdims=True) - b.mean(axis=(0, 1)))  * (0 if r == 4 else 0.6)  # tira degradê vertical
        b = b - (b.mean(axis=0, keepdims=True) - b.mean(axis=(0, 1))) * 0.6  # tira degradê horizontal
        b = emendavel(b, so_x=(r == 4))  # a face do paredão só emenda para os lados
        out[r * T:(r + 1) * T, c * T:(c + 1) * T] = b
dst = os.path.join(os.path.dirname(__file__), '..', 'assets', 'mundo', 'grade_%s.png' % bioma)
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(dst)
print('salvo', dst)
