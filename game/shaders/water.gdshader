shader_type spatial;
#include "city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.012, 0.022, 0.03);
uniform float size = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1, 0, 0); BINORMAL = vec3(0, 0, -1); }
void fragment() {
	vec2 a = texture(noise_tex, wp.xz * 0.02 * size + TIME * 0.008).ga;
	vec2 b = texture(noise_tex, wp.xz * 0.047 * size - TIME * 0.011).ga;
	NORMAL_MAP = vec3((a + b) * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	ALBEDO = tint;
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
	float k = smoothstep(1.12, 1.45, a.x + b.y);
	EMISSION = vec3(1.0, 0.7, 0.4) * k * 0.09 * night;
}
