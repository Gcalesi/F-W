"""Gera o layout inicial do Cânion (data/mapas/canion.txt). Depois disso, edite o .txt à mão.
Legenda: # paredão  . chão  , trilha  " capim seco (encontros)  o pedra  * cristal
         S placa  ! pista  P início do explorador
"""
import sys, os, math, random
from collections import deque

W, H = 40, 30
random.seed(11)
g = [["#"] * W for _ in range(H)]


def elipse(cx, cy, rx, ry, ch=".", rug=0.18):
    for y in range(H):
        for x in range(W):
            a = math.atan2(y - cy, x - cx)
            r = 1 + rug * math.sin(a * 3 + cx) + rug * 0.6 * math.sin(a * 5 + cy)
            if ((x - cx) / (rx * r)) ** 2 + ((y - cy) / (ry * r)) ** 2 <= 1:
                if 0 < x < W - 1 and 0 < y < H - 1:
                    g[y][x] = ch


def ret(x0, y0, x1, y1, ch="."):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 < x < W - 1 and 0 < y < H and g[y][x] in "#.\",":
                g[y][x] = ch


# áreas abertas
ret(17, 23, 22, 29)                 # entrada sul (aberta no fim do mapa)
elipse(20, 20, 8, 4)                # praça
elipse(9, 15, 6.5, 6)               # bacia oeste
ret(10, 19, 14, 21)                 # ligação praça-oeste
elipse(31, 13, 6, 7)                # bosque de cristais leste
ret(26, 17, 29, 19)                 # ligação praça-leste
ret(17, 7, 23, 17)                  # corredor norte
elipse(20, 5, 10, 3.2)              # mirante norte
ret(6, 6, 8, 9)                     # passagem oeste-norte
elipse(9, 6, 3, 2.5)
# capim
for y in range(H):
    for x in range(W):
        if g[y][x] != ".":
            continue
        if (x - 8) ** 2 / 30 + (y - 15) ** 2 / 22 < 1:
            g[y][x] = '"'                       # bacia oeste quase toda de capim
        elif 17 <= x <= 23 and 11 <= y <= 14:
            g[y][x] = '"'                       # faixa obrigatória no corredor norte
        elif (x - 32) ** 2 / 12 + (y - 15) ** 2 / 10 < 1:
            g[y][x] = '"'                       # bosque leste
        elif (x - 24) ** 2 / 6 + (y - 21) ** 2 / 3 < 1:
            g[y][x] = '"'                       # tufo na praça
# trilhas
def trilha(pts):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            x = round(x0 + (x1 - x0) * i / n)
            y = round(y0 + (y1 - y0) * i / n)
            for dx in (0, 1):
                if g[y][x + dx] == ".":
                    g[y][x + dx] = ","
trilha([(19, 29), (19, 22), (19, 16), (19, 9), (19, 4)])
trilha([(19, 21), (13, 20), (11, 19)])
trilha([(20, 18), (27, 18), (29, 16)])
# objetos
objs = {(14, 22): "o", (26, 21): "o", (11, 9): "o", (24, 4): "o", (5, 12): "o", (16, 18): "o",
        (34, 9): "*", (35, 12): "*", (28, 9): "*", (33, 18): "*", (13, 4): "*", (27, 5): "*", (4, 17): "*",
        (21, 3): "S", (15, 5): "!", (20, 27): "P"}
for (x, y), c in objs.items():
    if g[y][x] == "#":
        print("objeto em paredão, ignorado:", (x, y, c)); continue
    g[y][x] = c

# validação: tudo andável alcançável a partir de P
andavel = set('.,"!P')
start = next((x, y) for y in range(H) for x in range(W) if g[y][x] == "P")
vis = {start}
q = deque([start])
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in vis and g[ny][nx] in andavel:
            vis.add((nx, ny))
            q.append((nx, ny))
tot = sum(1 for y in range(H) for x in range(W) if g[y][x] in andavel)
print("andáveis:", tot, "alcançáveis:", len(vis), "capim:", sum(r.count('"') for r in g))
out = os.path.join(sys.argv[1], "data", "mapas", "canion.txt")
os.makedirs(os.path.dirname(out), exist_ok=True)
open(out, "w", encoding="utf-8").write("\n".join("".join(r) for r in g) + "\n")
print("\n".join("".join(r) for r in g))
