"""Gera o atlas de blocos e os objetos do mapa explorável do Cânion Ancestral.
Arte PROPOSTA (procedural, paleta da carta do bioma) para Gah avaliar/substituir.
Uso: python3 gerar_tiles_canion.py <pasta_projeto>
Saída: assets/mapa/canion_atlas.png (64px; 4 colunas) e objetos em assets/mapa/*.png
"""
import sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DST = os.path.join(sys.argv[1], "assets", "mapa")
os.makedirs(DST, exist_ok=True)
T = 64
rng = np.random.default_rng(7)
random.seed(7)


def ruido_periodico(w, h, cel, seed):
    """Ruído de valor periódico (repete em w e h)."""
    r = np.random.default_rng(seed)
    gx, gy = w // cel, h // cel
    g = r.random((gy, gx))
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / cel, ys / cel
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx = tx * tx * (3 - 2 * tx)
    ty = ty * ty * (3 - 2 * ty)
    x1, y1 = (x0 + 1) % gx, (y0 + 1) % gy
    x0, y0 = x0 % gx, y0 % gy
    a = g[y0, x0] * (1 - tx) + g[y0, x1] * tx
    b = g[y1, x0] * (1 - tx) + g[y1, x1] * tx
    return a * (1 - ty) + b * ty


def fbm(w, h, seed, cels=(64, 32, 16, 8, 4), pesos=(0.4, 0.25, 0.17, 0.11, 0.07)):
    out = np.zeros((h, w))
    for i, (c, p) in enumerate(zip(cels, pesos)):
        out += ruido_periodico(w, h, c, seed + i) * p
    return out / sum(pesos)


def colorir(n, c0, c1):
    c0, c1 = np.array(c0, float), np.array(c1, float)
    return (c0[None, None, :] * (1 - n[..., None]) + c1[None, None, :] * n[..., None])


def pedrinhas(img, qtd, cor, seed, tam=(2, 5)):
    r = random.Random(seed)
    d = ImageDraw.Draw(img)
    W, H = img.size
    for _ in range(qtd):
        x, y = r.randrange(W), r.randrange(H)
        s = r.randint(*tam)
        for dx in (-W, 0, W):
            for dy in (-H, 0, H):
                d.ellipse((x + dx - s, y + dy - s * 0.7, x + dx + s, y + dy + s * 0.7), fill=cor)
                d.ellipse((x + dx - s * 0.5, y + dy - s * 0.6, x + dx + s * 0.2, y + dy - s * 0.1), fill=tuple(min(255, c + 45) for c in cor))
    return img


def rachaduras(img, qtd, cor, seed):
    r = random.Random(seed)
    d = ImageDraw.Draw(img)
    W, H = img.size
    for _ in range(qtd):
        x, y = r.uniform(0, W), r.uniform(0, H)
        ang = r.uniform(0, math.tau)
        pts = [(x, y)]
        for _ in range(r.randint(4, 9)):
            ang += r.uniform(-0.7, 0.7)
            x += math.cos(ang) * r.uniform(5, 12)
            y += math.sin(ang) * r.uniform(5, 12)
            pts.append((x, y))
        for dx in (-W, 0, W):
            for dy in (-H, 0, H):
                d.line([(p[0] + dx, p[1] + dy) for p in pts], fill=cor, width=2)
    return img


def textura(seed, c0, c1, pedras, rach, contraste=1.0):
    n = fbm(256, 256, seed)
    n = np.clip((n - 0.5) * contraste + 0.5, 0, 1)
    img = Image.fromarray(colorir(n, c0, c1).astype(np.uint8))
    if rach:
        img = rachaduras(img, rach, tuple(int(c * 0.72) for c in c0), seed + 50)
    if pedras:
        img = pedrinhas(img, pedras, tuple(int(c * 0.8) for c in c0), seed + 60)
    return img


chao = textura(1, (176, 104, 58), (224, 156, 92), 70, 10, 1.4)
trilha = textura(2, (214, 158, 98), (240, 196, 134), 14, 4, 1.1)
capim_chao = textura(3, (150, 104, 52), (190, 140, 74), 30, 4, 1.3)
topo = textura(4, (128, 66, 42), (190, 104, 62), 40, 26, 1.8)

# Face do paredão: faixa 256x64 periódica na horizontal, estratos e gradiente vertical
fw = np.zeros((64, 256, 3))
n = fbm(256, 64, 9, cels=(64, 32, 16, 8, 4))
for y in range(64):
    t = y / 63
    base = np.array((136, 70, 44)) * (1 - t) + np.array((70, 34, 24)) * t
    estr = 0.85 + 0.15 * math.sin(y * 0.9 + 1.3) + 0.08 * math.sin(y * 2.7)
    fw[y] = base[None, :] * (estr * (0.75 + 0.5 * n[y][:, None]))
face = Image.fromarray(np.clip(fw, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(face)
for k in range(5):
    yy = 10 + k * 11
    pts = [(x, yy + 2 * math.sin(x / 256 * math.tau * (k + 1) + k)) for x in range(0, 257, 8)]
    d.line(pts, fill=(60, 30, 20), width=2)
d.line([(0, 1), (256, 1)], fill=(214, 140, 90), width=3)  # aresta iluminada no topo

# Atlas: 4 colunas x N linhas de 64px
linhas = []
for tex in (chao, trilha, capim_chao, topo):
    for r in range(4):
        linhas.append([tex.crop((c * T, r * T, c * T + T, r * T + T)) for c in range(4)])
linhas.append([face.crop((c * T, 0, c * T + T, T)) for c in range(4)])
atlas = Image.new("RGB", (4 * T, len(linhas) * T))
for r, linha in enumerate(linhas):
    for c, t in enumerate(linha):
        atlas.paste(t, (c * T, r * T))
atlas.save(os.path.join(DST, "canion_atlas.png"))
print("atlas", atlas.size, "linhas:", len(linhas))


# ---------- objetos ----------
def sup(w, h):
    return Image.new("RGBA", (w * 4, h * 4), (0, 0, 0, 0))


def reduzir(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def capim(seed):
    r = random.Random(seed)
    W, H = 72, 84
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    cores = [(214, 176, 82), (190, 150, 60), (230, 198, 110), (160, 140, 60), (176, 160, 72)]
    laminas = []
    for _ in range(26):
        bx = r.uniform(10, W - 10) * 4
        by = (H - r.uniform(2, 10)) * 4
        alt = r.uniform(34, 66) * 4
        curva = r.uniform(-16, 16) * 4
        larg = r.uniform(4, 7) * 4
        laminas.append((by, bx, alt, curva, larg, r.choice(cores)))
    laminas.sort()
    for by, bx, alt, curva, larg, cor in laminas:
        ponta = (bx + curva, by - alt)
        meio = (bx + curva * 0.4, by - alt * 0.5)
        poly = [(bx - larg / 2, by), meio[0] - larg / 3, meio[1]], [ponta, (meio[0] + larg / 3, meio[1]), (bx + larg / 2, by)]
        pts = [(bx - larg / 2, by), (meio[0] - larg / 3, meio[1]), ponta, (meio[0] + larg / 3, meio[1]), (bx + larg / 2, by)]
        d.polygon(pts, fill=cor, outline=(92, 66, 30))
        d.line([(bx, by), meio, ponta], fill=tuple(min(255, c + 30) for c in cor), width=3)
    return reduzir(img, W, H)


def cristal(seed, escala=1.0):
    r = random.Random(seed)
    W, H = 80, 112
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    d.ellipse((10 * 4, (H - 14) * 4, (W - 10) * 4, (H - 2) * 4), fill=(40, 20, 10, 110))
    prismas = []
    for i in range(r.randint(3, 5)):
        cx = r.uniform(22, W - 22)
        alt = r.uniform(40, 92) * escala
        larg = r.uniform(12, 20)
        incl = r.uniform(-14, 14)
        prismas.append((alt, cx, larg, incl))
    prismas.sort(reverse=True)
    for alt, cx, larg, incl in prismas:
        base = H - 8
        topo_ = base - alt
        pts = [(cx - larg / 2, base), (cx - larg / 2 + incl * 0.8, topo_ + 10), (cx + incl, topo_), (cx + larg / 2 + incl * 0.8, topo_ + 10), (cx + larg / 2, base)]
        P = [(x * 4, y * 4) for x, y in pts]
        d.polygon(P, fill=(242, 140, 48), outline=(120, 52, 18))
        meio = [(cx * 4, base * 4), (cx * 4 + incl * 0.8 * 4, (topo_ + 10) * 4), ((cx + incl) * 4, topo_ * 4), ((cx + larg / 2 + incl * 0.8) * 4, (topo_ + 10) * 4), ((cx + larg / 2) * 4, base * 4)]
        d.polygon(meio, fill=(255, 190, 90))
        d.line([((cx - larg / 4) * 4, (base - 6) * 4), ((cx - larg / 4 + incl * 0.7) * 4, (topo_ + 14) * 4)], fill=(255, 238, 190), width=6)
        d.line(P + [P[0]], fill=(110, 46, 16), width=5)
    img = reduzir(img, W, H)
    brilho = img.filter(ImageFilter.GaussianBlur(6))
    bl = Image.new("RGBA", img.size, (255, 160, 60, 0))
    bl.putalpha(brilho.getchannel("A").point(lambda v: int(v * 0.45)))
    out = Image.alpha_composite(bl, img)
    return out


def pedra(seed):
    r = random.Random(seed)
    W, H = 72, 60
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    d.ellipse((6 * 4, (H - 14) * 4, (W - 6) * 4, (H - 2) * 4), fill=(40, 20, 10, 120))
    pts = []
    for i in range(10):
        a = math.pi + i / 9 * math.pi
        rr = r.uniform(0.85, 1.05)
        pts.append(((W / 2 + math.cos(a) * 30 * rr) * 4, (H - 10 + math.sin(a) * 40 * rr) * 4))
    pts += [((W / 2 + 30) * 4, (H - 8) * 4), ((W / 2 - 30) * 4, (H - 8) * 4)]
    d.polygon(pts, fill=(160, 92, 58), outline=(70, 36, 22))
    d.polygon([(p[0] * 0.75 + W * 4 * 0.12, p[1] * 0.8 + 4) for p in pts[:7]], fill=(196, 122, 78))
    d.line(pts + [pts[0]], fill=(70, 36, 22), width=6)
    return reduzir(img, W, H)


def placa():
    W, H = 64, 80
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    d.ellipse((14 * 4, (H - 10) * 4, 50 * 4, (H - 2) * 4), fill=(40, 20, 10, 120))
    d.rectangle((28 * 4, 34 * 4, 36 * 4, (H - 5) * 4), fill=(110, 66, 34), outline=(50, 28, 14), width=6)
    d.rounded_rectangle((6 * 4, 8 * 4, 58 * 4, 40 * 4), radius=16, fill=(176, 116, 62), outline=(60, 34, 16), width=8)
    for k in range(3):
        d.line([(14 * 4, (17 + k * 7) * 4), (50 * 4, (17 + k * 7) * 4)], fill=(110, 66, 34), width=6)
    return reduzir(img, W, H)


for i in range(3):
    capim(100 + i).save(os.path.join(DST, f"capim_{i}.png"))
for i in range(2):
    cristal(200 + i).save(os.path.join(DST, f"cristal_{i}.png"))
for i in range(2):
    pedra(300 + i).save(os.path.join(DST, f"pedra_{i}.png"))
placa().save(os.path.join(DST, "placa.png"))
print("objetos ok")
