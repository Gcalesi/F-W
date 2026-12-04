"""Gera os atlas de blocos usados pela cena editável do mapa (assets/editor/)."""
from PIL import Image, ImageDraw, ImageFont
import random, os, sys
R = sys.argv[1] if len(sys.argv) > 1 else "."
T = 64
out = os.path.join(R, "assets/editor")
os.makedirs(out, exist_ok=True)
fonte = None
for f in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"]:
    if os.path.exists(f): fonte = ImageFont.truetype(f, 13)

def rotulo(d, txt, cor=(255, 255, 255, 230)):
    return  # sem texto nos blocos: no mapa inteiro ficaria poluído
    d.text((4, 2), txt, fill=cor, font=fonte, stroke_width=2, stroke_fill=(0, 0, 0, 200))

# --- terreno: # . , " g ~
def terreno():
    tiles = []
    rnd = random.Random(7)
    def base(c):
        im = Image.new("RGBA", (T, T), c); return im, ImageDraw.Draw(im)
    im, d = base((92, 86, 80, 255))  # paredão
    for y in range(0, T, 16):
        off = 0 if (y // 16) % 2 == 0 else 16
        for x in range(-16, T, 32):
            d.rectangle([x + off + 1, y + 1, x + off + 30, y + 14], fill=(122, 114, 104, 255), outline=(60, 55, 50, 255))
    rotulo(d, "Paredão"); tiles.append(im)
    im, d = base((196, 176, 136, 255))  # chão
    for _ in range(40):
        x, y = rnd.randrange(T), rnd.randrange(T); d.point((x, y), fill=(160, 140, 104, 255))
    rotulo(d, "Chão"); tiles.append(im)
    im, d = base((214, 186, 130, 255))  # trilha
    for _ in range(14):
        x, y = rnd.randrange(4, T - 4), rnd.randrange(4, T - 4); d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=(170, 140, 96, 255))
    rotulo(d, "Trilha"); tiles.append(im)
    im, d = base((120, 168, 72, 255))  # capim
    for _ in range(26):
        x, y = rnd.randrange(T), rnd.randrange(14, T)
        d.line([x, y, x + rnd.randint(-3, 3), y - rnd.randint(8, 14)], fill=(64, 120, 40, 255), width=2)
    rotulo(d, "Capim"); tiles.append(im)
    im, d = base((132, 196, 96, 255))  # gramado
    for _ in range(30):
        x, y = rnd.randrange(T), rnd.randrange(T); d.point((x, y), fill=(100, 170, 70, 255))
    rotulo(d, "Gramado"); tiles.append(im)
    im, d = base((44, 120, 200, 255))  # água
    for y in range(10, T, 14):
        for x in range(0, T, 16):
            d.arc([x, y, x + 16, y + 8], 200, 340, fill=(150, 210, 255, 255), width=2)
    rotulo(d, "Água"); tiles.append(im)
    atl = Image.new("RGBA", (T * len(tiles), T))
    for i, t in enumerate(tiles): atl.paste(t, (i * T, 0))
    atl.save(os.path.join(out, "tiles_terreno.png"))

# --- biomas (camada por cima, meio transparente)
def biomas():
    cores = [("Cidade", (217, 207, 184)), ("Floresta", (92, 201, 58)), ("Vale", (242, 194, 48)), ("Lagoa", (63, 169, 245)),
             ("Penhascos", (169, 220, 255)), ("Caldeira", (255, 90, 42)), ("Cânion", (217, 138, 58)), ("Mar", (20, 60, 140))]
    atl = Image.new("RGBA", (T * len(cores), T))
    for i, (n, c) in enumerate(cores):
        im = Image.new("RGBA", (T, T), c + (255,))
        d = ImageDraw.Draw(im)
        d.rectangle([0, 0, T - 1, T - 1], outline=(0, 0, 0, 60))
        pass  # d.text((4, T - 18), n, fill=(255, 255, 255, 255), font=fonte, stroke_width=2, stroke_fill=(0, 0, 0, 220))
        atl.paste(im, (i * T, 0))
    atl.save(os.path.join(out, "tiles_biomas.png"))

# --- objetos: T o * b
def objetos():
    fontes = ["assets/mundo/arvore_floresta_0.png", "assets/mundo/pedra_floresta_0.png", "assets/mundo/cristal_lagoa_0.png", "assets/mundo/arbusto_floresta.png"]
    nomes = ["Árvore", "Pedra", "Cristal", "Arbusto"]
    atl = Image.new("RGBA", (T * 4, T))
    for i, f in enumerate(fontes):
        p = os.path.join(R, f)
        im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
        if os.path.exists(p):
            s = Image.open(p).convert("RGBA"); s.thumbnail((T - 4, T - 4), Image.LANCZOS)
            im.paste(s, ((T - s.width) // 2, T - s.height - 2), s)
        else:
            ImageDraw.Draw(im).ellipse([8, 8, 56, 56], fill=(80, 80, 80, 255))
        d = ImageDraw.Draw(im); rotulo(d, nomes[i])
        atl.paste(im, (i * T, 0))
    atl.save(os.path.join(out, "tiles_objetos.png"))

# --- cercas: [V cerca, V portão] e [H cerca, H portão]
def cercas():
    atl = Image.new("RGBA", (T * 2, T * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(atl)
    # vertical (linha no meio do bloco = borda real, pois a camada é deslocada meio bloco)
    d.rectangle([29, 0, 35, T - 1], fill=(120, 72, 36, 255), outline=(60, 34, 14, 255))
    d.rectangle([T + 27, 0, T + 37, 14], fill=(240, 190, 40, 255)); d.rectangle([T + 27, T - 15, T + 37, T - 1], fill=(240, 190, 40, 255))
    d.line([T + 32, 16, T + 32, T - 17], fill=(240, 190, 40, 200), width=2)
    # horizontal
    d.rectangle([0, T + 29, T - 1, T + 35], fill=(120, 72, 36, 255), outline=(60, 34, 14, 255))
    d.rectangle([T, T + 27, T + 14, T + 37], fill=(240, 190, 40, 255)); d.rectangle([2 * T - 15, T + 27, 2 * T - 1, T + 37], fill=(240, 190, 40, 255))
    d.line([T + 16, T + 32, 2 * T - 17, T + 32], fill=(240, 190, 40, 200), width=2)
    atl.save(os.path.join(out, "tiles_cercas.png"))

terreno(); biomas(); objetos(); cercas()
print("ok", os.listdir(out))
