"""Reduz as texturas embutidas num .glb (ex.: modelos do Tripo vêm com 4096 px).
uso: python3 tools/reduzir_glb.py modelo.glb [lado=1024]"""
import sys, json, struct, io
from PIL import Image
caminho = sys.argv[1]; lado = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
b = open(caminho, 'rb').read()
jl = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + jl])
p = 20 + jl; bl = struct.unpack('<I', b[p:p + 4])[0]; binc = b[p + 8:p + 8 + bl]
views = j['bufferViews']; img_views = {im['bufferView']: im for im in j.get('images', []) if 'bufferView' in im}
novo = bytearray()
for i, v in enumerate(views):
    dado = binc[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
    if i in img_views:
        im = Image.open(io.BytesIO(dado)); print('textura', im.size, end=' -> ')
        im.thumbnail((lado, lado), Image.LANCZOS)
        out = io.BytesIO(); im.convert('RGB').save(out, 'JPEG', quality=88); dado = out.getvalue()
        img_views[i]['mimeType'] = 'image/jpeg'; print(im.size, len(dado))
    while len(novo) % 4: novo += b'\0'
    v['byteOffset'] = len(novo); v['byteLength'] = len(dado); novo += dado
while len(novo) % 4: novo += b'\0'
j['buffers'][0]['byteLength'] = len(novo)
js = json.dumps(j, separators=(',', ':')).encode()
while len(js) % 4: js += b' '
total = 12 + 8 + len(js) + 8 + len(novo)
out = struct.pack('<III', 0x46546C67, 2, total) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(novo), 0x004E4942) + bytes(novo)
open(caminho, 'wb').write(out); print(caminho, len(b), '->', len(out))
