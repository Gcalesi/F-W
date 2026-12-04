shader_type canvas_item;
// Quebra a repetição dos blocos: manchas grandes e suaves de luz/cor espalhadas pelo mundo,
// como variação natural do terreno (umidade, terra mais escura, áreas mais secas).
uniform float forca = 0.10;
uniform float escala = 520.0;   // tamanho das manchas em px
varying vec2 mundo;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 c = COLOR;  // no Godot 4, COLOR já é textura × cor do vértice
	float n = ruido(mundo / escala) * 0.65 + ruido(mundo / (escala * 0.37) + 17.0) * 0.35;
	float m = ruido(mundo / (escala * 1.7) + 91.0);
	c.rgb *= 1.0 + (n - 0.5) * 2.0 * forca;                       // claro/escuro
	c.rgb = mix(c.rgb, c.rgb * vec3(1.06, 1.0, 0.9), (m - 0.5) * 12.0 * forca);  // mais quente / mais frio
	COLOR = c;
}
