"""Prepara os kits da Cidade Central (ChatGPT) para o jogo: recorta, redimensiona e
gera retratos dos NPCs, cercas de madeira (16 conexões) e pilares de portão por bioma.
uso: python3 tools/prep_cidade.py KIT1_DIR KIT2_DIR"""
import sys, os, json
from PIL import Image, ImageDraw

k1, k2 = sys.argv[1], sys.argv[2]
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'cidade')
os.makedirs(OUT, exist_ok=True)

def carregar(p):
    im = Image.open(p).convert('RGBA')
    bb = im.getchannel('A').getbbox()
    return im.crop(bb) if bb else im

def salvar(im, nome, larg=None, alt=None):
    if larg:
        alt2 = round(im.height * larg / im.width); im = im.resize((larg, alt2), Image.LANCZOS)
    elif alt:
        larg2 = round(im.width * alt / im.height); im = im.resize((larg2, alt), Image.LANCZOS)
    im.save(os.path.join(OUT, nome + '.png'))
    return im

# terreno (4 variações de grama na linha 0 e de terra na linha 1)
Image.open(os.path.join(k1, 'terreno', 'grade_64.png')).convert('RGBA').save(os.path.join(OUT, 'grade_cidade.png'))

for c in ['ameixa', 'azul', 'terracota', 'turquesa', 'verde_folha']:
    salvar(carregar(os.path.join(k1, 'casas', c + '.png')), 'casa_' + c, larg=312)
for j in ['arbusto_alto', 'arbusto_redondo', 'campanulas', 'cerca_viva', 'lirios', 'margaridas']:
    salvar(carregar(os.path.join(k1, 'jardim', j + '.png')), j)

salvar(carregar(os.path.join(k2, 'edificios', 'Arena_Faun.png')), 'arena', larg=448)
salvar(carregar(os.path.join(k2, 'edificios', 'Loja_de_cartas.png')), 'loja_cartas', larg=352)
salvar(carregar(os.path.join(k2, 'edificios', 'Casa_de_Trocas.png')), 'casa_trocas', larg=300)

praca = {'Fonte': ('fonte', 230, None), 'Banco': ('banco', 128, None), 'Floreira': ('floreira', 150, None),
         'Lixeira': ('lixeira', 50, None), 'Marcador_de_Retorno': ('marcador', 170, None),
         'Poste': ('poste', None, 175), 'Totem': ('totem', None, 150), 'Bicicletario': ('bicicletario', 128, None)}
for k, (n, l, a) in praca.items():
    salvar(carregar(os.path.join(k2, 'praca', k + '.png')), n, larg=l, alt=a)

npcs = {'Atendente_Loja': 'npc_loja', 'Atendente_Trocas': 'npc_trocas', 'Exploradora_Fogo': 'npc_exploradora',
        'Jardineira': 'npc_jardineira', 'Recepcionista_Arena': 'npc_arena'}
for k, n in npcs.items():
    im = carregar(os.path.join(k2, 'npcs', k + '.png'))
    salvar(im, n, alt=128)
    # retrato: quadrado do topo (cabeça e ombros)
    lado = int(im.width * 0.8)
    cx = im.width // 2
    ret = im.crop((cx - lado // 2, 0, cx + lado // 2, lado)).resize((256, 256), Image.LANCZOS)
    ret.save(os.path.join(OUT, n + '_retrato.png'))

# ---------- cercas de madeira: 16 variações por conexão (N=1, L=2, S=4, O=8) ----------
T = 64
MAD, MAD_C, MAD_E, CONT = (176, 118, 66), (214, 160, 98), (122, 76, 40), (58, 34, 20)
def poste(d, x, y_top, y_bot):
    d.rounded_rectangle((x - 7, y_top, x + 7, y_bot), 3, fill=MAD, outline=CONT, width=3)
    d.line((x - 2, y_top + 5, x - 2, y_bot - 4), fill=MAD_C, width=3)
    d.polygon([(x - 7, y_top + 2), (x, y_top - 6), (x + 7, y_top + 2)], fill=MAD_C, outline=CONT)
def trilho_h(d, x0, x1, y):
    d.rectangle((x0, y, x1, y + 7), fill=MAD, outline=CONT, width=2)
    d.line((x0 + 1, y + 2, x1 - 1, y + 2), fill=MAD_C, width=2)
for m in range(16):
    im = Image.new('RGBA', (T, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, base = T // 2, 88
    d.ellipse((cx - 14, base - 6, cx + 14, base + 4), fill=(0, 0, 0, 60))
    if m & 1:  # norte: trilhos subindo (vista de cima → postes ligados por tábuas verticais)
        d.rectangle((cx - 4, 0, cx + 4, base - 30), fill=MAD_E, outline=CONT, width=2)
    if m & 8:
        trilho_h(d, 0, cx, base - 44); trilho_h(d, 0, cx, base - 24)
    if m & 2:
        trilho_h(d, cx, T - 1, base - 44); trilho_h(d, cx, T - 1, base - 24)
    if m & 4:
        d.rectangle((cx - 4, base - 30, cx + 4, 95), fill=MAD_E, outline=CONT, width=2)
    poste(d, cx, base - 58, base)
    im.save(os.path.join(OUT, 'cerca_%d.png' % m))

# ---------- pilar de portão com estandarte na cor do bioma ----------
biomas = json.load(open(os.path.join(os.path.dirname(__file__), '..', 'data', 'biomas.json')))
def hexcor(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
PEDRA, PEDRA_C, PEDRA_E = (160, 150, 140), (196, 188, 178), (110, 100, 92)
for bid in biomas['ordem'] + ['cidade']:
    cor = hexcor(biomas[bid]['cor']) if bid in biomas else (90, 170, 80)
    im = Image.new('RGBA', (72, 168), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 152, 64, 166), fill=(0, 0, 0, 70))
    d.rounded_rectangle((14, 40, 58, 160), 4, fill=PEDRA, outline=CONT, width=3)
    for y in range(52, 156, 18):
        d.line((16, y, 56, y), fill=PEDRA_E, width=2)
    d.line((20, 44, 20, 156), fill=PEDRA_C, width=3)
    d.rounded_rectangle((8, 26, 64, 46), 4, fill=PEDRA_C, outline=CONT, width=3)
    d.ellipse((24, 4, 48, 28), fill=cor, outline=CONT, width=3)  # orbe
    d.ellipse((30, 9, 37, 16), fill=(255, 255, 255, 180))
    esc = tuple(max(0, c - 60) for c in cor)
    d.polygon([(20, 50), (52, 50), (52, 118), (36, 106), (20, 118)], fill=cor, outline=CONT)
    d.polygon([(20, 50), (52, 50), (52, 58), (20, 58)], fill=esc)
    d.line((36, 66, 36, 96), fill=(255, 255, 255, 200), width=3)
    d.line((26, 80, 46, 80), fill=(255, 255, 255, 200), width=3)
    im.save(os.path.join(OUT, 'pilar_%s.png' % bid))
print('ok', len(os.listdir(OUT)), 'arquivos')
