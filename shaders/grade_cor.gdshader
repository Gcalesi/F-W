shader_type canvas_item;
// Correção de cor da tela por bioma: une artes de origens diferentes numa mesma "luz".
// Tinge sombras e luzes separadamente, controla saturação e contraste e põe uma vinheta leve.
uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform vec4 sombras : source_color = vec4(0.5, 0.5, 0.5, 1.0);  // 0.5 = neutro
uniform vec4 luzes : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float saturacao = 1.0;
uniform float contraste = 1.0;
uniform float vinheta = 0.18;
uniform float forca = 1.0;

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	vec3 o = c;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	// saturação: segura os excessos (cores "gritando" deixam cara de imagem gerada)
	c = mix(vec3(l), c, saturacao);
	// contraste em curva suave em volta do meio-tom
	c = (c - 0.5) * contraste + 0.5;
	// tinta separada para sombras e luzes (split toning)
	vec3 ts = (sombras.rgb - 0.5) * 0.35;
	vec3 tl = (luzes.rgb - 0.5) * 0.25;
	c += ts * (1.0 - smoothstep(0.0, 0.55, l)) + tl * smoothstep(0.45, 1.0, l);
	// vinheta suave
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - vinheta * smoothstep(0.25, 0.75, length(d * vec2(1.0, 0.8)));
	COLOR = vec4(mix(o, clamp(c, 0.0, 1.0), forca), 1.0);
}
