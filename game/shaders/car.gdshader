shader_type spatial;
// A whole vehicle in one draw call. Colour and surface are packed per vertex when the vehicle loads:
// UV is roughness and metal, UV2 is glow and part (1 body paint, 2 beacon A, 3 beacon B, 4 brake light, 5 glass or chrome).
#include "city.gdshaderinc"
instance uniform vec3 paint : source_color = vec3(0.5);
instance uniform float roll = 0.0;
instance uniform float steer = 0.0;
instance uniform float beacon = 0.0;
instance uniform float brake = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
void vertex() {
	if (CUSTOM0.w > 0.5) {
		vec3 c = CUSTOM0.xyz;
		vec3 v = VERTEX - c;
		float s = sin(roll); float k = cos(roll);
		v.yz = vec2(v.y * k - v.z * s, v.y * s + v.z * k);
		NORMAL.yz = vec2(NORMAL.y * k - NORMAL.z * s, NORMAL.y * s + NORMAL.z * k);
		if (c.z > 0.0) {
			s = sin(steer); k = cos(steer);
			v.xz = vec2(v.x * k + v.z * s, -v.x * s + v.z * k);
			NORMAL.xz = vec2(NORMAL.x * k + NORMAL.z * s, -NORMAL.x * s + NORMAL.z * k);
		}
		VERTEX = v + c;
	}
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float part = floor(UV2.y + 0.5);
	vec3 c = part == 1.0 ? paint : COLOR.rgb;
	float dirt = smoothstep(0.75, 0.15, op.y) * 0.45;
	float shine = 1.0 - UV.x;
	c = mix(c, vec3(0.05, 0.045, 0.04), dirt);
	float bead = texture(noise_tex, op.xz * 2.3 + op.yy * 1.7).b;
	ALBEDO = c;
	METALLIC = UV.y * (1.0 - dirt);
	ROUGHNESS = mix(mix(UV.x, 0.7, dirt), 0.1, wetness * 0.7 * step(0.5, shine) * (1.0 - dirt)) + smoothstep(0.55, 0.7, bead) * 0.2 * wetness * step(0.5, shine);
	SPECULAR = 0.6;
	float up = clamp(wn.y, 0.0, 1.0);
	vec3 wl = wall_light(wp);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	EMISSION = c * wl * (0.25 + 0.6 * up) * 0.8 + wl * (rim * 0.22 + up * 0.05) * mix(0.4, 1.0, wetness) * step(0.5, shine);
	float g = UV2.x;
	if (part == 2.0) g *= 0.25 + beacon * 9.0 * step(0.5, fract(TIME * 1.9)) * (0.4 + 0.6 * step(0.5, fract(TIME * 9.0)));
	if (part == 3.0) g *= 0.25 + beacon * 9.0 * step(fract(TIME * 1.9), 0.5) * (0.4 + 0.6 * step(0.5, fract(TIME * 9.0)));
	if (part == 4.0) g *= 1.0 + brake * 1.1;
	EMISSION += COLOR.rgb * g;
}
