shader_type spatial;
render_mode cull_disabled;
#include "city.gdshaderinc"
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 1.7 + wp.x * 2.0 + wp.y) * 0.03 * (1.0 + raining);
	VERTEX.z += cos(TIME * 1.3 + wp.z * 2.0) * 0.03;
	NORMAL = normalize(NORMAL + vec3(0, 0.8, 0));
}
float leaf(vec2 p, float a) { p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); return length(p * vec2(1.0, 2.3)); }
void fragment() {
	vec2 q = UV * 3.0;
	vec2 c = floor(q);
	float r = fract(sin(dot(c, vec2(12.9, 78.2)) + COLOR.r * 50.0) * 43758.5);
	float l = leaf(fract(q) - 0.5, r * 6.28);
	float e = length(UV - 0.5);
	ALPHA = step(l, 0.5) * step(e + r * 0.12, 0.54);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = COLOR.rgb * (0.75 + 0.5 * r);
	ROUGHNESS = mix(0.8, 0.35, wetness);
	BACKLIGHT = COLOR.rgb * 0.5;
	AO = COLOR.a;
	EMISSION = ALBEDO * wall_light(wp) * 0.7 * COLOR.a;
}
