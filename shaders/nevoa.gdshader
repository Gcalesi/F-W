shader_type canvas_item;
// Névoa escura sobre biomas bloqueados. A textura é uma máscara (1 pixel por bloco):
// branco = bloqueado. A borda é suave e se mexe devagar como neblina.
uniform vec4 cor : source_color = vec4(0.05, 0.04, 0.09, 1.0);
uniform float densidade = 0.93;
varying vec2 mundo;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return ruido(p) * 0.55 + ruido(p * 2.1 + 7.3) * 0.3 + ruido(p * 4.3 + 1.7) * 0.15; }

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float m = texture(TEXTURE, UV).r;
	float t = TIME * 0.05;
	float n = fbm(mundo / 260.0 + vec2(t, t * 0.6));
	float n2 = fbm(mundo / 120.0 - vec2(t * 1.4, t * 0.3));
	float borda = smoothstep(0.5, 0.88, m + (n - 0.5) * 0.25);
	float a = borda * densidade * (0.82 + 0.18 * n2);
	vec3 c = cor.rgb + vec3(0.05, 0.04, 0.08) * (n2 - 0.5);
	COLOR = vec4(c, a);
}
