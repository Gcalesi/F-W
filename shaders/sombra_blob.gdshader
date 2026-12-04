shader_type spatial;
// Sombra redonda e macia no chão (MultiMesh de quadrados deitados).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.05, 0.04, 0.06);
	ALPHA = (1.0 - smoothstep(0.35, 1.0, d)) * 0.38;
}
