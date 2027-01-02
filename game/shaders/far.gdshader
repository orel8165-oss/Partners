shader_type spatial;
// Cheap buildings for the sides, back rows and skyline.
#include "city.gdshaderinc"
varying vec3 wp;
float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = UV / vec2(2.6, 3.7);
	vec2 f = fract(g);
	vec2 w = fwidth(g) * 0.75;
	float aa = clamp(1.0 - max(w.x, w.y) * 1.4, 0.0, 1.0);
	float win = smoothstep(0.2 - w.x, 0.2 + w.x, f.x) * smoothstep(0.8 + w.x, 0.8 - w.x, f.x) * smoothstep(0.25 - w.y, 0.25 + w.y, f.y) * smoothstep(0.82 + w.y, 0.82 - w.y, f.y);
	win = mix(0.34, win, aa);
	float r = h2(floor(g) + floor(COLOR.a * 97.0));
	float lit = mix(0.2, step(0.72, r), aa);
	ALBEDO = mix(COLOR.rgb * 0.75, vec3(0.03, 0.04, 0.055), win);
	ROUGHNESS = mix(0.85, 0.15, win);
	SPECULAR = 0.5;
	vec3 c = mix(vec3(1.0, 0.72, 0.4), vec3(0.7, 0.86, 1.0), step(0.86, r));
	EMISSION = c * win * lit * mix(0.06, 0.62, night) * power + COLOR.rgb * wall_light(wp) * exp(-max(wp.y - 2.2, 0.0) * 0.17) * (1.0 - win) * 0.7;
}
