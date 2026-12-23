shader_type canvas_item;
// Cisimler: yüzey yönü dokusuyla kabartma. Işık hep ekranın sol üstünden gelir; araç dönünce parlayan yanı değişir.
#include "res://gorunum/isik.gdshaderinc"
uniform sampler2D yonler : filter_linear_mipmap;
varying vec2 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 a = COLOR;                    // köşe rengi x doku
	vec3 n = texture(yonler, UV).rgb;
	vec3 l = isik(w);
	if (n.b > 0.012) {
		vec2 e = n.rg * 2.0 - 1.0;
		// Işık yönünü doku uzayına çevir (dünya koordinatının dokuya göre türevi).
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		vec2 wx = dFdx(w);
		vec2 wy = dFdy(w);
		vec2 isi = vec2(-0.63, -0.78);
		vec2 s = vec2(dot(isi, wx), dot(isi, wy));
		vec2 g = dx * s.x + dy * s.y;
		g = normalize(g / TEXTURE_PIXEL_SIZE + vec2(1e-6));
		float nz = sqrt(max(0.0, 1.0 - dot(e, e)));
		float d = max(0.0, dot(e, g) * 0.80 + nz * 0.60);
		float p = max(0.0, dot(e, g) * 0.45 + nz * 0.89);
		a.rgb = a.rgb * (0.50 + 0.86 * d) + vec3(n.b * pow(p, 26.0) * 0.5);
	}
	COLOR = vec4(a.rgb * l, a.a);
}
