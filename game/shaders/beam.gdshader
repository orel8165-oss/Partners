shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Soft light under a street lamp, seen through rain.
#include "city.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.42);
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0; f = normalize(f);
	vec3 r = vec3(f.z, 0.0, -f.x);
	wp = o + r * VERTEX.x + vec3(0, VERTEX.y, 0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	float y = 1.0 - UV.y;
	float w = mix(0.5, 0.07, y);
	float x = abs(UV.x - 0.5);
	float a = smoothstep(w, 0.0, x) * pow(y, 1.6);
	float streak = texture(noise_tex, vec2(wp.x * 0.9 + wp.z * 0.9, wp.y * 0.06 + TIME * 1.3)).b;
	a *= mix(0.5, 0.35 + 1.3 * streak, raining);
	float near = smoothstep(1.5, 8.0, length(VERTEX));
	ALBEDO = color * a * night * power * (0.05 + 0.13 * raining) * near;
}
