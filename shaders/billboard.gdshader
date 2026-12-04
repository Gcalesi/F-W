shader_type spatial;
// Imagens 2D de pé no mundo 3D (árvores, pedras, cercas, prédios), viradas para a câmera só no
// eixo horizontal. Usado com MultiMesh: INSTANCE_CUSTOM = (espelho ±1, vento, centro_x, centro_y).
render_mode unshaded, cull_disabled, skip_vertex_transform;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float vento = 0.0;   // balanço no topo, em unidades de mundo

varying vec4 cor;

void vertex() {
	vec3 origem = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	vec2 local = (VERTEX.xy + INSTANCE_CUSTOM.zw) * vec2(sx, sy);
	if (INSTANCE_CUSTOM.x < 0.0) UV.x = 1.0 - UV.x;
	float topo = clamp(local.y / max(sy, 0.001), 0.0, 1.0);
	float fase = origem.x * 0.83 + origem.z * 1.31;
	float t = TIME;
	float rajada = 0.65 + 0.35 * sin(t * 0.37 + fase * 0.5);
	local.x += (sin(t * 1.3 + fase) + 0.35 * sin(t * 2.9 + fase * 1.7)) * vento * INSTANCE_CUSTOM.y * pow(topo, 1.6) * rajada;
	vec3 direita = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 mundo = origem + direita * local.x + vec3(0.0, 1.0, 0.0) * local.y;
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	cor = COLOR;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * cor.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
