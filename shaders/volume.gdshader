shader_type canvas_item;
// "Efeito 3D" para personagens e Fauns desenhados em 2D: estima um relevo arredondado a partir da
// silhueta (alfa amostrado em 3 raios) e ilumina como volume — luz de cima à esquerda, lado oposto
// mais escuro, brilho de borda por dentro do contorno (rim light) e sombra própria embaixo.
uniform vec2 luz = vec2(-0.6, -0.8);
uniform float raio_px = 7.0;        // passo da amostragem em pixels de tela (3 anéis: 1×, 2×, 3×)
uniform float forca = 1.0;
uniform float relevo_interno = 0.25;
uniform float contraste = 0.58;
uniform vec4 cor_borda : source_color = vec4(1.0, 0.96, 0.85, 1.0);
uniform vec2 quadros = vec2(1.0, 1.0);   // folha de animação: colunas, linhas
uniform float volume = 1.0;              // quanto o corpo inteiro "arredonda" (elipsoide)

uniform float giro = 0.0;   // >0: arte de frente "vira" 3/4 para o lado direito da textura (oponente)
varying vec4 cor_vertice;

void vertex() {
	cor_vertice = COLOR;
}

// remapeia o U dentro do quadro: o lado de trás encolhe e o da frente alarga (perspectiva)
vec2 virar(vec2 uv) {
	if (giro == 0.0) return uv;
	vec2 q0 = floor(uv * quadros) / quadros;
	vec2 l = (uv - q0) * quadros;
	float u = pow(clamp(l.x, 0.0, 1.0), 1.0 / (1.0 + giro));
	float enc = 1.0 - giro * 0.22 * (1.0 - l.x);   // o lado de trás fica um pouco mais baixo
	float v = 1.0 - (1.0 - l.y) / enc;   // encolhe a partir dos pés (a base fica no chão)
	return q0 + vec2(u, v) / quadros;
}

float alt(sampler2D t, vec2 uv) {
	vec4 c = texture(t, uv);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	return c.a * (1.0 + relevo_interno * (lum - 0.5));
}

void fragment() {
	vec2 UVv = virar(UV);
	vec4 c = giro == 0.0 ? COLOR : texture(TEXTURE, UVv) * cor_vertice;
	if (UVv.y < 0.0) c.a = 0.0;
	if (c.a > 0.01) {
		vec2 d = fwidth(UV) * raio_px;
		float hx = 0.0;
		float hy = 0.0;
		float media = 0.0;
		for (int k = 1; k <= 3; k++) {
			float f = float(k);
			vec2 dx = vec2(d.x * f, 0.0);
			vec2 dy = vec2(0.0, d.y * f);
			float w = 1.0 / f;
			float r = alt(TEXTURE, UVv + dx), l = alt(TEXTURE, UVv - dx);
			float b = alt(TEXTURE, UVv + dy), u = alt(TEXTURE, UVv - dy);
			hx += (r - l) * w;
			hy += (b - u) * w;
			media += (r + l + b + u) * 0.25 * w;
		}
		media /= 1.8333;
		float borda = 1.0 - smoothstep(0.45, 0.98, media);
		// posição dentro do quadro (-1..1): o corpo é tratado como um volume arredondado
		vec2 q = fract(UVv * quadros) * 2.0 - 1.0;
		vec3 n_corpo = normalize(vec3(q.x * 0.9, q.y * 0.55, 1.0));
		vec3 n = normalize(vec3(-hx, -hy, 0.55) + n_corpo * volume * 1.4);
		vec3 L = normalize(vec3(luz, 0.6));
		float dif = dot(n, L);
		vec3 base = c.rgb;
		// brilho médio preservado: o centro fica com a cor original, o lado da luz clareia
		// e o lado oposto escurece pouco (o personagem não fica mais escuro no geral)
		float rel = dif - L.z;
		vec3 il = base * (1.0 + contraste * rel * (rel > 0.0 ? 1.1 : 0.45));
		il += cor_borda.rgb * pow(max(dif, 0.0), 2.0) * 0.5 * borda;          // brilho do lado da luz
		il = mix(il, il * vec3(0.85, 0.87, 0.97), borda * max(-dif, 0.0) * 0.5); // lado da sombra, frio
		il *= 1.0 - 0.07 * smoothstep(0.65, 1.0, q.y);   // oclusão perto dos pés
		c.rgb = mix(base, il, forca);
	}
	COLOR = c;
}
