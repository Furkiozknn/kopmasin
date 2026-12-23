// Ortak ışık: gündüz tek renk ton, gecede üç lamba ve iki far (dünya koordinatı).
uniform bool gece = false;
uniform vec3 ortam = vec3(1.0);
uniform vec3 lamba[3];
uniform vec4 far[2];

vec3 isik(vec2 w) {
	vec3 l = ortam;
	if (gece) {
		for (int i = 0; i < 3; i++) {
			float d = distance(w, lamba[i].xy) / 105.0;
			l += vec3(1.0, 0.76, 0.42) * lamba[i].z * max(0.0, 1.0 / (1.0 + d * d) - 0.055);
		}
		for (int i = 0; i < 2; i++) {
			vec2 v = w - far[i].xy;
			float x = dot(v, far[i].zw);
			float y = abs(v.y * far[i].z - v.x * far[i].w);
			l += vec3(1.0, 0.93, 0.74) * smoothstep(0.62, 0.12, y / max(x + 10.0, 0.01)) * smoothstep(300.0, 10.0, x) * step(-10.0, x) * 1.15;
		}
	}
	return l;
}
