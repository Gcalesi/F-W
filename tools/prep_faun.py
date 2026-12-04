"""Tira o fundo de uma arte de Faun (cor chapada: magenta, verde, cinza ou já transparente),
limpa a franja da cor do fundo e recorta. uso: python3 tools/prep_faun.py entrada.png saida.png [lado]"""
import sys
import numpy as np
from PIL import Image
from collections import deque

src, dst = sys.argv[1], sys.argv[2]
lado = int(sys.argv[3]) if len(sys.argv) > 3 else 900
im = Image.open(src).convert('RGBA')
a = np.asarray(im).astype(int)
h, w = a.shape[:2]
if a[2, 2, 3] > 200:
    cantos = np.array([a[2, 2, :3], a[2, w - 3, :3], a[h - 3, 2, :3], a[h - 3, w - 3, :3]])
    fundo = np.median(cantos, axis=0)
    dist = np.sqrt(((a[..., :3] - fundo) ** 2).sum(axis=2))
    tol = 60
    vis = np.zeros((h, w), bool)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if dist[y, x] < tol: vis[y, x] = True; q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if dist[y, x] < tol and not vis[y, x]: vis[y, x] = True; q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not vis[ny, nx] and dist[ny, nx] < tol:
                vis[ny, nx] = True; q.append((ny, nx))
    a[vis, 3] = 0
    # franja: pixels opacos vizinhos do fundo perdem a cor do fundo (alfa parcial)
    from scipy import ndimage
    borda = ndimage.binary_dilation(vis, iterations=2) & ~vis
    t = np.clip((dist - 20) / (tol + 60), 0, 1)
    a[borda, 3] = (a[borda, 3] * t[borda]).astype(int)
    # tira o tom do fundo dos pixels da borda
    for c in range(3):
        a[borda, c] = np.clip(a[borda, c] + (a[borda, c] - fundo[c]) * 0.3 * (1 - t[borda]), 0, 255)
out = Image.fromarray(a.astype(np.uint8))
out = out.crop(out.getchannel('A').point(lambda v: 255 if v > 30 else 0).getbbox())
out.thumbnail((lado, lado), Image.LANCZOS)
out.save(dst)
print(dst, out.size)
