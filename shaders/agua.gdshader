shader_type canvas_item;
// Água/lava animada por bloco: ondula a textura (sem sair do quadrado de 64 px do atlas),
// brilhos de cáustica que passeiam e um leve pulso de cor.
uniform float bloco = 64.0;
uniform float ondas = 2.2;          // deslocamento máximo em px
uniform float velocidade = 1.0;
uniform float brilho = 0.28;        // intensidade das cáusticas
uniform vec4 cor_brilho : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float pulso = 0.05;         // variação de brilho geral (lava usa mais)
uniform vec4 cor_pulso : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float t = TIME * velocidade;
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	// mesma variação (coluna 0) em todos os blocos e coordenada do MUNDO: a água fica contínua, sem emendas
	vec2 base = vec2(0.0);  // a camada usa texturas só com a faixa de água (coluna 0 = 1ª variação)
	vec2 local = mundo;
	vec2 desl = vec2(sin(mundo.y * 0.045 + t * 1.6) + 0.5 * sin(mundo.y * 0.11 - t * 2.3),
	                 cos(mundo.x * 0.05 + t * 1.3) + 0.5 * cos(mundo.x * 0.13 + t * 1.9)) * ondas;
	local = clamp(mod(local + desl, bloco), vec2(0.75), vec2(bloco - 0.75));  // sem puxar pixels do bloco vizinho no atlas
	vec4 c = textureLod(TEXTURE, (base + local) * TEXTURE_PIXEL_SIZE, 0.0);  // sem mipmap: o salto do mod() não escurece a emenda
	// cáusticas: interferência de ondas que se movem em direções diferentes
	float k = sin(mundo.x * 0.071 + t * 1.1) + sin(mundo.y * 0.063 - t * 1.4)
	        + sin((mundo.x + mundo.y) * 0.047 + t * 0.8) + sin((mundo.x - mundo.y) * 0.083 - t * 1.2);
	float h = smoothstep(2.2, 3.4, k);
	c.rgb = mix(c.rgb, cor_brilho.rgb, h * brilho);
	float p = sin(t * 1.7 + mundo.x * 0.01 + mundo.y * 0.013) * 0.5 + 0.5;
	c.rgb = mix(c.rgb, c.rgb * cor_pulso.rgb * 1.25, p * pulso);
	COLOR = vec4(c.rgb, c.a * COLOR.a);  // COLOR já trazia a textura; usamos só a versão ondulada
}
