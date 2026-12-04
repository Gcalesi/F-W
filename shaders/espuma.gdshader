shader_type canvas_item;
// Espuma da beira: pulsa como ondinhas batendo na margem.
uniform float velocidade = 1.0;
varying vec2 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float t = TIME * velocidade;
	float a = 0.45 + 0.55 * (0.5 + 0.5 * sin(t * 2.2 + mundo.x * 0.035 + mundo.y * 0.041));
	COLOR.a *= a;
}
