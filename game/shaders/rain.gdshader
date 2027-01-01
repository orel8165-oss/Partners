shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sheets of streaks around the camera, lit by the lamps they fall through.
#include "city.gdshaderinc"
uniform float layer = 0.0;
varying vec3 wp;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float cols = 210.0 + layer * 70.0;
	float x = UV.x * cols;
	float c = floor(x);
	float r = h1(c + layer * 17.0);
	float fall = fract(UV.y * (2.6 + layer) - 0.0 + TIME * (1.9 + r * 0.7) * -1.0 + r * 7.0);
	float len = 0.10 + 0.12 * h1(c + 3.0);
	float a = smoothstep(0.0, len, fall) * smoothstep(len + 0.02, len, fall);
	a *= smoothstep(0.5, 0.0, abs(fract(x) - 0.5) * (2.6 + layer * 1.5)) * step(0.6, r);
	a *= smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y);
	vec3 l = wall_light(wp) * 0.5 + vec3(0.10, 0.12, 0.16);
	ALBEDO = l * a * raining * (0.42 - layer * 0.07);
}
