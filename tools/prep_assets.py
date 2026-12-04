"""Prepara as artes do pacote Faun World para o projeto Godot.
Uso: python3 prep_assets.py <pasta_pacote> <pasta_projeto>
"""
import sys, os
from PIL import Image, ImageFilter, ImageOps
from rembg import new_session, remove

SRC = sys.argv[1]
DST = sys.argv[2]
A = lambda *p: os.path.join(SRC, "artes", *p)
session = new_session("isnet-anime")
session_u2 = new_session("u2net")


def out(*p):
    path = os.path.join(DST, "assets", *p)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def cutout(im, max_side=None, upscale=1.0, sess=None):
    im = im.convert("RGB")
    if upscale != 1.0:
        im = im.resize((int(im.width * upscale), int(im.height * upscale)), Image.LANCZOS)
    res = remove(im, session=sess or session, post_process_mask=True)
    # limpa alfa residual baixo e despill leve
    r, g, b, a = res.split()
    a = a.point(lambda v: 0 if v < 24 else (255 if v > 235 else v))
    res = Image.merge("RGBA", (r, g, b, a))
    bbox = a.getbbox()
    if bbox:
        pad = 6
        bbox = (max(0, bbox[0] - pad), max(0, bbox[1] - pad), min(res.width, bbox[2] + pad), min(res.height, bbox[3] + pad))
        res = res.crop(bbox)
    if max_side:
        res.thumbnail((max_side, max_side), Image.LANCZOS)
    return res


def despill(im, key):
    """Reduz franja colorida do chroma key nas bordas semitransparentes."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if key == "green" and g > max(r, b) + 30 and a < 250:
                g = max(r, b)
            elif key == "magenta" and min(r, b) > g + 60 and a < 250:
                r = b = g + 30
            px[x, y] = (r, g, b, a)
    return im


# ---------- Fauns ----------
FAUN_ART = {
    "piglek": ("fauns/iniciais/Piglek_Bebe.png", None),
    "forjagro": ("fauns/iniciais/Bebê Forjagro com braços incandescentes(1).png", "green"),
    "ponchetos": ("fauns/iniciais/Ponchetos-Bebe.png", "green"),
    "cotilim": ("fauns/iniciais/Cotilim-bebe.png", "magenta"),
    "bullmor": ("fauns/iniciais/Bullmor Bebê, pequeno touro fofo(1).png", None),
    "hanabum": ("fauns/iniciais/Hanabum bebê, fauno de fogo mágico(1).png", "green"),
    "viridonte": ("fauns/selvagens/Viridonte-bebe.png", "magenta"),
    "soru": ("fauns/selvagens/Soru, bebê nadador de barro (1)(1).png", "magenta"),
    "nimbaru": ("fauns/selvagens/Nimbaru.png", "magenta"),
    "pluvim": ("fauns/selvagens/Pluvim Bebê, a Gota Mágica.png", "green"),
    "pearlum": ("fauns/selvagens/Pearlum-bebê.png", None),
    "brasata": ("fauns/selvagens/Brasatã Baby, filhote alado de fogo.png", "green"),
    "carvoque": ("fauns/selvagens/Carvoque, bebê fauno das brasas.png", "green"),
}
PROG_ART = {
    "brasata_jovem": ("fauns/progressao/Brasatã jovem em ascensão.png", "green"),
    "brasata_adulto": ("fauns/progressao/Brasatã, guardião alado das chamas.png", "green"),
    "carvoque_jovem": ("fauns/progressao/Carvoque em salto de brasas.png", "green"),
    "carvoque_adulto": ("fauns/progressao/Carvoque adulto_ coroa de carvão incandescente.png", "green"),
    "pluvim_jovem": ("fauns/progressao/Pluvim jovem surfando a correnteza mágica.png", "green"),
    "pluvim_adulto": ("fauns/progressao/Pluvim adulto_ fera da monção.png", "green"),
    "pearlum_jovem": ("fauns/progressao/Pearlum-Jovem,.png", None),
    "pearlum_adulto": ("fauns/progressao/Pearlun adulta, armadilha de pérola.png", None),
    "gelokai": ("fauns/progressao/Gelokai, BOSS dragão de gelo lutador.png", "green"),
}

# Cartas individuais de selvagens (745x1040)
WILD_CARD_FILES = {
    "sinfonix": "cartas/selvagens/TABLE-TOP-CARDS-01.jpg",
    "taturocha": "cartas/selvagens/TABLE-TOP-CARDS-04.jpg",
    "soru": "cartas/selvagens/TABLE-TOP-CARDS-07.jpg",
    "monolisco": "cartas/selvagens/TABLE-TOP-CARDS-11.jpg",
    "viridonte": "cartas/selvagens/TABLE-TOP-CARDS-13.jpg",
}
# Posições (linha, coluna) das cartas bebê na prancha 7x6
PRANCHA_POS = {
    "buterock": (0, 0), "monolisco": (0, 3), "trovandu": (0, 6), "quivolt": (1, 2),
    "viridonte": (1, 5), "bamburu": (2, 1), "brasata": (2, 4), "carvoque": (3, 0),
    "pluvim": (3, 3), "pearlum": (3, 6), "ecolito": (4, 2), "sinfonix": (4, 5),
    "taturocha": (5, 1), "soru": (5, 4),
}
prancha = Image.open(A("cartas/selvagens/WhatsApp Image 2026-09-11 at 19.22.10.jpeg")).convert("RGB")


def prancha_card(r, c):
    x0 = 12 + c * 192.9
    y0 = 12 + r * 265.4
    return prancha.crop((int(x0), int(y0), int(x0 + 177), int(y0 + 252)))


def main():
    only = set(sys.argv[3:])
    def want(k):
        return not only or k in only

    # Fauns com arte avulsa
    for fid, (path, key) in FAUN_ART.items():
        if not want(fid):
            continue
        im = cutout(Image.open(A(path)), 640)
        if key:
            im = despill(im, key)
        im.save(out("fauns", fid + ".png"))
        print("faun", fid, im.size)
    for fid, (path, key) in PROG_ART.items():
        if not want(fid):
            continue
        im = cutout(Image.open(A(path)), 420)
        if key:
            im = despill(im, key)
        im.save(out("fauns", "progressao", fid + ".png"))
        print("prog", fid, im.size)

    # Fauns sem arte avulsa: janela ilustrada da carta individual ou da prancha
    for fid in ["monolisco", "taturocha", "sinfonix"]:
        if not want(fid):
            continue
        card = Image.open(A(WILD_CARD_FILES[fid])).convert("RGB")
        w, h = card.size
        art = card.crop((int(w * 0.08), int(h * 0.12), int(w * 0.92), int(h * 0.66)))
        im = cutout(art, 640)
        im.save(out("fauns", fid + ".png"))
        print("faun(carta)", fid, im.size)
    for fid in ["buterock", "trovandu", "quivolt", "bamburu", "ecolito"]:
        if not want(fid):
            continue
        r, c = PRANCHA_POS[fid]
        card = prancha_card(r, c)
        art = card.crop((14, 26, 163, 152))
        art = art.resize((art.width * 4, art.height * 4), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 60, 2))
        im = cutout(art, 520, sess=session_u2)
        im.save(out("fauns", fid + ".png"))
        print("faun(prancha)", fid, im.size)

    # Cartas
    if want("cartas"):
        for fid in ["piglek", "forjagro", "ponchetos", "cotilim", "bullmor", "hanabum"]:
            Image.open(A("cartas/iniciais", fid + ".png")).convert("RGB").save(out("cartas", fid + ".jpg"), quality=92)
        for fid, p in WILD_CARD_FILES.items():
            im = Image.open(A(p)).convert("RGB")
            im.thumbnail((645, 900), Image.LANCZOS)
            im.save(out("cartas", fid + ".jpg"), quality=92)
        for fid, (r, c) in PRANCHA_POS.items():
            if fid in WILD_CARD_FILES:
                continue
            im = prancha_card(r, c)
            im = im.resize((im.width * 3, im.height * 3), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 50, 2))
            im.save(out("cartas", fid + ".jpg"), quality=92)
        print("cartas ok")

    # Personagens
    if want("personagens"):
        P = {
            "felps": "Doutor Felps, pesquisador de campo(1).png",
            "gah": "Gah, protagonista anime de Faun World(1).png",
            "jux": "Jux, exploradora de overol amarelo(1).png",
            "luke": "Luk em versão compacta e casual.png",
            "faunpedia": "Faunpedia, tablet andante amigável(1).png",
        }
        for k, f in P.items():
            im = cutout(Image.open(A("personagens", f)), 900)
            im.save(out("personagens", k + ".png"))
            print("pers", k, im.size)
            # retrato (cabeça e ombros)
            if k != "faunpedia":
                w, h = im.size
                side = int(w * 0.62)
                cx = w // 2
                por = im.crop((max(0, cx - side // 2), 0, min(w, cx + side // 2), side))
                bg = Image.new("RGBA", por.size, (0, 0, 0, 0))
                bg.alpha_composite(por)
                bg.thumbnail((320, 320), Image.LANCZOS)
                bg.save(out("personagens", k + "_retrato.png"))

    # Biomas: paisagem central de cada carta
    if want("biomas"):
        sheet = Image.open(A("biomas/Cartas_Bioma_Conjunto_Preview.png")).convert("RGB")
        # caixas (x0,y0) da área ilustrada abaixo do título
        boxes = {
            "floresta": (150, 140), "canion": (1066, 140),
            "lagoa": (150, 806), "penhascos": (1066, 806),
            "vale": (150, 1472), "caldeira": (1066, 1472),
        }
        for k, (x, y) in boxes.items():
            land = sheet.crop((x, y, x + 618, y + 490))
            land.save(out("biomas", k + "_carta.jpg"), quality=92)
            # fundo 1280x720: escala para cobrir a largura e mantém a parte de baixo (trilha)
            scale = 1280 / land.width
            big = land.resize((1280, int(land.height * scale)), Image.LANCZOS)
            big = big.filter(ImageFilter.UnsharpMask(2, 40, 2))
            top = big.height - 720 - 20
            big.crop((0, top, 1280, top + 720)).save(out("biomas", k + ".jpg"), quality=90)
        # carta completa de cada bioma (para referência na Faunpedia)
        full = {"floresta": (20, 20), "canion": (936, 20), "lagoa": (20, 686), "penhascos": (936, 686), "vale": (20, 1352), "caldeira": (936, 1352)}
        for k, (x, y) in full.items():
            sheet.crop((x, y, x + 878, y + 628)).save(out("biomas", k + "_bioma_carta.jpg"), quality=90)
        print("biomas ok")

    # Ícones de elementos
    if want("elementos"):
        for el, f in {"terra": "Terra", "folha": "Folha", "raio": "Raio", "ar": "Ar", "fogo": "Fogo", "agua": "Agua"}.items():
            im = Image.open(A("elementos", f"Icone_{f}(1).png")).convert("RGBA")
            im = im.crop(im.getchannel("A").getbbox())
            im.thumbnail((128, 128), Image.LANCZOS)
            im.save(out("elementos", el + ".png"))
        print("elementos ok")

    # Laboratório
    if want("lab"):
        lab = Image.open(A("laboratorio/Laboratório naturalista e mapa das regiões.png")).convert("RGB")
        lab.resize((1280, 720), Image.LANCZOS).save(out("lab", "laboratorio.jpg"), quality=92)
        print("lab ok")

    # Bots
    if want("bots"):
        im = cutout(Image.open(A("bots/1000288793.jpg")), 640)
        im.save(out("bots", "bot_peralum.png"))
        print("bot peralum", im.size)


main()
