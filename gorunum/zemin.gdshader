shader_type canvas_item;
// Sabit saha: köşe rengi x malzeme dokusu x ışık. Malzeme numarası UV.x içinde (16'lık dilimler): 0 düz, 1 beton, 2 moloz, 3 ahşap.
#include "res://gorunum/isik.gdshaderinc"
uniform sampler2D doku : filter_linear, repeat_enable;
varying vec2 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	int m = int(floor(UV.x / 16.0));
	vec4 t = texture(doku, vec2(UV.x - float(m) * 16.0, UV.y));
	float k = 1.0;
	if (m == 1) {
		k = 0.69 + 0.64 * t.r + 0.12 * (t.a - 0.5);
	} else if (m == 2) {
		k = 0.42 + 1.05 * t.g;
	} else if (m == 3) {
		k = 0.62 + 0.72 * t.b;
	}
	vec3 l = isik(w);
	if (!gece) {
		// Yavaşça geçen bulut gölgesi.
		l *= mix(0.86, 1.05, smoothstep(0.30, 0.62, texture(doku, w / 2300.0 + vec2(TIME * 0.006, TIME * 0.003)).a));
	}
	COLOR = vec4(COLOR.rgb * k * l, COLOR.a);
}
