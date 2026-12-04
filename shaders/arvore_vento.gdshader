shader_type canvas_item;
// Vento nas árvores: o topo balança devagar (o pé do tronco fica parado) e a copa
// tremula em ondinhas, cada árvore num ritmo diferente.
uniform float balanco = 7.0;      // px no topo
uniform float tremor = 1.6;       // px de ondulação das folhas
uniform float velocidade = 1.0;
varying float fase;

void vertex() {
	vec2 pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	fase = pos.x * 0.013 + pos.y * 0.021;
	float t = TIME * velocidade;
	float topo = pow(1.0 - UV.y, 1.6);  // 1 no topo, 0 no pé
	float rajada = 0.65 + 0.35 * sin(t * 0.37 + fase * 0.5);
	VERTEX.x += (sin(t * 1.3 + fase) + 0.35 * sin(t * 2.9 + fase * 1.7)) * balanco * topo * rajada;
}

void fragment() {
	float t = TIME * velocidade;
	float copa = smoothstep(0.75, 0.15, UV.y);  // só a parte de cima (folhas) tremula
	vec2 off = vec2(sin(UV.y * 55.0 + t * 3.4 + fase * 3.0), cos(UV.x * 48.0 + t * 2.7 + fase * 2.0))
	         * TEXTURE_PIXEL_SIZE * tremor * copa;
	vec4 c = texture(TEXTURE, UV + off);
	COLOR = c;  // árvores usam modulate branco; a amostra deslocada substitui a original
}
