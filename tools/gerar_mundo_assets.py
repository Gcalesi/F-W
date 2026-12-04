"""Arte PROVISÓRIA do mundo aberto, derivada do kit do Cânion de Gah.
Recolore a grade de blocos e os objetos para cada bioma e desenha água, lava, calçamento e a cidade.
Uso: python3 gerar_mundo_assets.py <pasta_projeto>
Saída: assets/mundo/atlas_mundo.png (4 colunas x 42 linhas de 64 px) e objetos em assets/mundo/
"""
import sys, os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = sys.argv[1]
SRC = os.path.join(RAIZ, "assets", "mapa")
DST = os.path.join(RAIZ, "assets", "mundo")
os.makedirs(DST, exist_ok=True)
T = 64
random.seed(3)

# Ordem dos biomas no atlas (índice usado pelo jogo)
BIOMAS = ["cidade", "floresta", "vale", "lagoa", "penhascos", "caldeira", "canion"]
LINHAS = ["chao", "trilha", "capim", "topo", "face", "especial"]  # 6 linhas por bioma

PAL = {
    "cidade":    {"chao": None, "trilha": [(150,140,120),(196,186,160),(232,224,204)], "capim": [(52,110,40),(88,160,60),(150,205,95)], "topo": [(40,92,42),(72,132,58),(118,176,84)], "face": [(120,108,98),(172,160,146),(214,204,190)]},
    "floresta":  {"chao": [(52,104,38),(88,146,56),(140,190,90)], "trilha": [(104,74,44),(150,110,66),(196,156,104)], "capim": [(34,88,32),(64,130,48),(118,178,78)], "topo": [(58,88,50),(94,124,70),(140,166,100)], "face": [(78,88,78),(120,130,114),(166,176,156)]},
    "vale":      {"chao": [(124,136,56),(170,178,80),(214,210,120)], "trilha": [(150,120,80),(192,162,112),(228,204,152)], "capim": [(150,108,30),(206,160,50),(242,208,104)], "topo": [(78,84,110),(116,122,148),(162,168,194)], "face": [(82,88,110),(124,130,152),(172,178,198)]},
    "lagoa":     {"chao": [(178,158,118),(214,194,150),(242,228,194)], "trilha": [(150,150,148),(192,192,186),(228,228,222)], "capim": [(38,118,98),(68,164,128),(122,206,172)], "topo": [(108,114,120),(150,156,162),(196,202,208)], "face": [(88,98,110),(130,140,152),(176,186,198)]},
    "penhascos": {"chao": [(146,156,168),(190,200,210),(230,236,242)], "trilha": [(200,206,216),(230,236,242),(250,252,255)], "capim": [(78,128,118),(120,170,150),(172,212,192)], "topo": [(186,198,214),(224,232,242),(252,254,255)], "face": [(98,104,120),(140,146,162),(182,188,204)]},
    "caldeira":  {"chao": [(38,28,28),(70,52,48),(108,82,72)], "trilha": [(88,40,30),(132,66,46),(174,98,68)], "capim": [(108,38,20),(172,70,30),(232,122,52)], "topo": [(28,24,24),(54,44,44),(86,72,66)], "face": [(58,24,20),(100,46,36),(142,72,56)]},
}
CAPIM_PAL = {"cidade": [(40,110,40),(80,170,60),(160,220,100)], "floresta": [(30,90,30),(60,150,50),(140,210,90)],
             "vale": None, "canion": None, "lagoa": [(30,110,95),(60,170,135),(140,225,190)],
             "penhascos": [(120,150,150),(180,205,200),(240,250,250)], "caldeira": [(110,30,15),(200,70,25),(255,170,70)]}


def lum(img):
    a = np.asarray(img.convert("RGB")).astype(float)
    return 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]


def mapear(img, pal, alfa=None, contraste=1.0):
    """Mapa de gradiente: mantém a textura (luminância) e troca as cores."""
    L = lum(img)
    lo, hi = np.percentile(L, 2), np.percentile(L, 98)
    t = np.clip((L - lo) / max(1.0, hi - lo), 0, 1)
    t = 0.5 + (t - 0.5) * contraste
    c0, c1, c2 = [np.array(c, float) for c in pal]
    t3 = t[..., None]
    out = np.where(t3 < 0.5, c0 + (c1 - c0) * (t3 / 0.5), c1 + (c2 - c1) * ((t3 - 0.5) / 0.5))
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    if alfa is not None:
        res = res.convert("RGBA")
        res.putalpha(alfa)
    return res


def ruido_periodico(w, h, cel, seed):
    r = np.random.default_rng(seed)
    gx, gy = w // cel, h // cel
    g = r.random((gy, gx))
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / cel, ys / cel
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx = tx * tx * (3 - 2 * tx); ty = ty * ty * (3 - 2 * ty)
    x1, y1 = (x0 + 1) % gx, (y0 + 1) % gy
    x0, y0 = x0 % gx, y0 % gy
    a = g[y0, x0] * (1 - tx) + g[y0, x1] * tx
    b = g[y1, x0] * (1 - tx) + g[y1, x1] * tx
    return a * (1 - ty) + b * ty


def fbm(w, h, seed):
    return sum(ruido_periodico(w, h, c, seed + i) * p for i, (c, p) in enumerate(zip((64, 32, 16, 8), (0.45, 0.28, 0.17, 0.1)))) / 1.0


def agua(seed, c_fundo, c_meio, c_brilho):
    n = fbm(256, 64, seed)
    c0, c1 = np.array(c_fundo, float), np.array(c_meio, float)
    img = c0 + (c1 - c0) * n[..., None]
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    for _ in range(26):
        x, y = r.randrange(256), r.randrange(64)
        w = r.randint(8, 20)
        for dx in (-256, 0, 256):
            d.arc((x + dx - w, y - 3, x + dx + w, y + 3), 200, 340, fill=c_brilho, width=2)
    return [im.crop((c * T, 0, c * T + T, T)) for c in range(4)]


def calcamento(seed):
    im = Image.new("RGB", (256, 64), (120, 112, 104))
    d = ImageDraw.Draw(im)
    r = random.Random(seed)
    for row in range(4):
        off = 8 if row % 2 else 0
        for col in range(-1, 17):
            x = col * 16 + off + r.randint(-1, 1)
            y = row * 16 + r.randint(-1, 1)
            v = r.randint(150, 196)
            d.rounded_rectangle((x + 1, y + 1, x + 15, y + 15), radius=4, fill=(v, v - 6, v - 16), outline=(96, 88, 80))
            d.line((x + 3, y + 3, x + 10, y + 3), fill=(min(255, v + 25),) * 3, width=1)
    return [im.crop((c * T, 0, c * T + T, T)) for c in range(4)]


grade = Image.open(os.path.join(SRC, "canion_grade.png")).convert("RGB")
base = {LINHAS[r]: [grade.crop((c * T, r * T, c * T + T, r * T + T)) for c in range(4)] for r in range(5)}

linhas_atlas = []
for b in BIOMAS:
    for ln in LINHAS:
        if ln == "especial":
            if b == "caldeira":
                tiles = agua(40, (150, 20, 10), (255, 110, 20), (255, 230, 120))
            elif b in ("lagoa", "floresta", "cidade"):
                tiles = agua(20 + len(b), (30, 110, 190), (70, 175, 230), (210, 245, 255))
            elif b == "penhascos":
                tiles = agua(33, (70, 120, 170), (150, 200, 230), (240, 250, 255))
            else:
                tiles = agua(11, (40, 100, 170), (80, 160, 220), (210, 240, 255))
        elif b == "canion":
            tiles = base[ln]
        elif b == "cidade" and ln == "chao":
            tiles = calcamento(5)
        else:
            tiles = [mapear(t, PAL[b][ln], None, 0.55 if ln != "face" else 0.9) for t in base[ln]]
        linhas_atlas.append(tiles)
atlas = Image.new("RGB", (4 * T, len(linhas_atlas) * T))
for r, tiles in enumerate(linhas_atlas):
    for c, t in enumerate(tiles):
        atlas.paste(t, (c * T, r * T))
atlas.save(os.path.join(DST, "atlas_mundo.png"))
print("atlas", atlas.size)


# ---------- objetos por bioma ----------
def recolor_obj(path, pal, so_verde=False):
    im = Image.open(path).convert("RGBA")
    a = im.getchannel("A")
    if pal is None:
        return im
    if not so_verde:
        return mapear(im, pal, a)
    # só a folhagem (pixels esverdeados) muda de cor
    arr = np.asarray(im).astype(float)
    r, g, bb = arr[..., 0], arr[..., 1], arr[..., 2]
    folha = (g > r * 0.9) & (g > bb)
    rec = np.asarray(mapear(im, pal, a)).astype(float)
    arr[folha] = rec[folha]
    return Image.fromarray(arr.astype(np.uint8))


for b in BIOMAS:
    pal_c = CAPIM_PAL[b]
    for i in range(3):
        recolor_obj(os.path.join(SRC, f"capim_{i}.png"), pal_c).save(os.path.join(DST, f"capim_{b}_{i}.png"))
    folhagem = {"floresta": [(20, 80, 30), (50, 140, 50), (140, 210, 90)], "lagoa": [(20, 90, 70), (50, 150, 110), (140, 220, 170)],
                "penhascos": [(150, 170, 180), (215, 228, 238), (255, 255, 255)], "caldeira": [(40, 20, 15), (80, 40, 30), (140, 70, 40)],
                "cidade": [(30, 100, 40), (70, 160, 60), (150, 220, 100)]}.get(b)
    arv = recolor_obj(os.path.join(SRC, "arvore.png"), folhagem, so_verde=True)
    if b == "caldeira":
        arv = mapear(arv, [(25, 15, 12), (60, 35, 28), (120, 70, 50)], arv.getchannel("A"))
    arv.save(os.path.join(DST, f"arvore_{b}.png"))
    recolor_obj(os.path.join(SRC, "arbusto.png"), folhagem, so_verde=True).save(os.path.join(DST, f"arbusto_{b}.png"))
    pal_pedra = None if b == "canion" else ([(60, 30, 26), (90, 50, 40), (140, 80, 60)] if b == "caldeira" else [(80, 84, 92), (130, 136, 146), (190, 196, 206)])
    for i in range(2):
        recolor_obj(os.path.join(SRC, f"pedra_{i}.png"), pal_pedra).save(os.path.join(DST, f"pedra_{b}_{i}.png"))
    pal_cr = {"vale": [(20, 60, 150), (70, 150, 255), (210, 240, 255)], "lagoa": [(20, 110, 140), (80, 210, 230), (220, 255, 255)],
              "caldeira": [(120, 10, 10), (230, 50, 30), (255, 180, 120)], "penhascos": [(90, 120, 170), (170, 210, 245), (250, 255, 255)],
              "floresta": [(30, 110, 40), (100, 220, 110), (220, 255, 210)]}.get(b)
    for i in range(2):
        recolor_obj(os.path.join(SRC, f"cristal_{i}.png"), pal_cr).save(os.path.join(DST, f"cristal_{b}_{i}.png"))
print("objetos por bioma ok")


# ---------- cidade ----------
def sup(w, h):
    return Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))


def casa(seed, parede, telhado, larg=180, alt=200):
    r = random.Random(seed)
    img = sup(larg, alt)
    d = ImageDraw.Draw(img)
    S = 2
    W, H = larg * S, alt * S
    base_y = H - 10
    corpo_h = int(H * 0.45)
    x0, x1 = 20, W - 20
    d.ellipse((x0, base_y - 24, x1, base_y + 10), fill=(0, 0, 0, 70))
    d.rectangle((x0 + 10, base_y - corpo_h, x1 - 10, base_y), fill=parede, outline=(60, 45, 35), width=6)
    for k in range(1, 6):  # tábuas/tijolos
        y = base_y - corpo_h + k * corpo_h // 6
        d.line((x0 + 14, y, x1 - 14, y), fill=tuple(max(0, c - 25) for c in parede), width=3)
    topo = base_y - corpo_h
    d.polygon([(x0 - 14, topo + 10), (W // 2, topo - int(H * 0.42)), (x1 + 14, topo + 10)], fill=telhado, outline=(50, 30, 25))
    for k in range(1, 6):
        yy = topo + 10 - k * int(H * 0.42) // 6
        frac = k / 6
        xa = x0 - 14 + (W // 2 - (x0 - 14)) * frac
        xb = x1 + 14 - ((x1 + 14) - W // 2) * frac
        d.line((xa, yy, xb, yy), fill=tuple(max(0, c - 35) for c in telhado), width=4)
    d.line([(x0 - 14, topo + 10), (W // 2, topo - int(H * 0.42)), (x1 + 14, topo + 10)], fill=(50, 30, 25), width=7)
    pw = 56
    d.rounded_rectangle((W // 2 - pw // 2, base_y - 110, W // 2 + pw // 2, base_y), radius=18, fill=(110, 66, 34), outline=(50, 30, 15), width=5)
    d.ellipse((W // 2 + 12, base_y - 60, W // 2 + 22, base_y - 50), fill=(240, 200, 80))
    for wx in (x0 + 50, x1 - 50 - 60):
        d.rectangle((wx, base_y - corpo_h + 40, wx + 60, base_y - corpo_h + 100), fill=(180, 225, 255), outline=(60, 45, 35), width=5)
        d.line((wx + 30, base_y - corpo_h + 40, wx + 30, base_y - corpo_h + 100), fill=(60, 45, 35), width=4)
    if r.random() < 0.7:
        cx = int(x1 - 70)
        d.rectangle((cx, topo - int(H * 0.25), cx + 28, topo - int(H * 0.08)), fill=(140, 90, 70), outline=(50, 30, 25), width=4)
    return img.resize((larg, alt), Image.LANCZOS)


casas = [((222, 200, 160), (196, 70, 50)), ((200, 222, 230), (60, 110, 180)), ((236, 214, 150), (90, 140, 70)), ((214, 190, 210), (140, 80, 150))]
for i, (p, t) in enumerate(casas):
    casa(10 + i, p, t).save(os.path.join(DST, f"casa_{i}.png"))


def laboratorio():
    W, H = 300, 280
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    S = 2
    w, h = W * S, H * S
    base_y = h - 12
    d.ellipse((30, base_y - 30, w - 30, base_y + 12), fill=(0, 0, 0, 70))
    d.rectangle((50, base_y - 230, w - 50, base_y), fill=(236, 230, 214), outline=(70, 60, 50), width=7)
    for k in range(1, 7):
        y = base_y - 230 + k * 33
        d.line((54, y, w - 54, y), fill=(206, 198, 180), width=3)
    d.rectangle((30, base_y - 260, w - 30, base_y - 222), fill=(60, 110, 160), outline=(30, 50, 80), width=6)
    d.chord((w // 2 - 170, base_y - 470, w // 2 + 170, base_y - 130), 180, 360, fill=(150, 220, 255, 230), outline=(40, 80, 120), width=7)
    for k in range(-2, 3):
        d.line((w // 2 + k * 68, base_y - 300, w // 2 + k * 40, base_y - 450 + abs(k) * 40), fill=(40, 80, 120), width=4)
    d.rounded_rectangle((w // 2 - 50, base_y - 140, w // 2 + 50, base_y), radius=20, fill=(90, 60, 40), outline=(40, 25, 15), width=6)
    for wx in (90, w - 90 - 80):
        d.rectangle((wx, base_y - 190, wx + 80, base_y - 110), fill=(180, 230, 255), outline=(70, 60, 50), width=5)
    d.polygon([(w // 2, base_y - 210), (w // 2 + 16, base_y - 180), (w // 2, base_y - 150), (w // 2 - 16, base_y - 180)], fill=(150, 80, 220), outline=(80, 30, 140))
    return img.resize((W, H), Image.LANCZOS)


laboratorio().save(os.path.join(DST, "laboratorio.png"))


def fonte():
    W, H = 200, 170
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    w, h = W * 2, H * 2
    d.ellipse((20, h - 140, w - 20, h - 10), fill=(150, 145, 140), outline=(80, 75, 70), width=7)
    d.ellipse((50, h - 120, w - 50, h - 34), fill=(70, 160, 220), outline=(40, 100, 160), width=4)
    d.rectangle((w // 2 - 22, h - 230, w // 2 + 22, h - 80), fill=(170, 165, 160), outline=(80, 75, 70), width=6)
    d.ellipse((w // 2 - 70, h - 260, w // 2 + 70, h - 210), fill=(160, 155, 150), outline=(80, 75, 70), width=6)
    for k in range(-3, 4):
        d.arc((w // 2 - 30 + k * 18, h - 330, w // 2 + 30 + k * 18, h - 200), 200, 340, fill=(200, 240, 255), width=5)
    return img.resize((W, H), Image.LANCZOS)


fonte().save(os.path.join(DST, "fonte.png"))


def poste():
    W, H = 40, 120
    img = sup(W, H)
    d = ImageDraw.Draw(img)
    w, h = W * 2, H * 2
    d.ellipse((10, h - 16, w - 10, h - 2), fill=(0, 0, 0, 80))
    d.rectangle((w // 2 - 6, 50, w // 2 + 6, h - 8), fill=(50, 50, 60))
    d.rounded_rectangle((w // 2 - 22, 16, w // 2 + 22, 60), radius=8, fill=(255, 230, 140), outline=(50, 50, 60), width=5)
    return img.resize((W, H), Image.LANCZOS)


poste().save(os.path.join(DST, "poste.png"))
print("cidade ok")
