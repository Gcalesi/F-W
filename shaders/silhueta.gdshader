shader_type canvas_item;
// Mistura a arte com uma cor sólida (silhueta luminosa da ascensão).
uniform float branco : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	vec4 c = COLOR;
	COLOR = vec4(mix(c.rgb, cor.rgb, branco), c.a);
}
