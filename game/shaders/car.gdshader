shader_type spatial;
// A whole vehicle in one draw call. Colour and surface are packed per vertex when the vehicle loads:
// UV is roughness and metal, UV2 is glow and part (1 body paint, 2 beacon A, 3 beacon B, 4 brake light, 5 metal, 6 window, 7 lamp cover).
// CUSTOM0 is the wheel's axle, CUSTOM1 is the place in the baked shading map (far versions: x = -1 - light).
#include "city.gdshaderinc"
instance uniform vec3 paint : source_color = vec3(0.5);
instance uniform float roll = 0.0;
instance uniform float steer = 0.0;
instance uniform float beacon = 0.0;
instance uniform float brake = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D shade_tex : filter_linear_mipmap, repeat_disable;
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
varying vec2 su;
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
	su = CUSTOM1.xy;
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float h2(vec2 p) { return fract(sin(dot(p, vec2(91.7, 37.3))) * 4375.3); }

// What the street would show in the bodywork: the lit fronts on both sides, their windows, and the wet road below.
vec3 street(vec3 r) {
	float ax = max(abs(r.x), 0.06);
	float t = min((13.0 - wp.x * sign(r.x)) / ax, 90.0);
	t = max(t, 2.0);
	vec3 h = wp + r * t;
	vec3 wall = wall_light(vec3(h.x, 0.0, h.z));
	vec2 cell = vec2(h.z / 3.2, h.y / 3.4);
	vec2 f = abs(fract(cell) - 0.5);
	float soft = clamp(t * 0.02, 0.03, 0.4);
	float win = smoothstep(0.34 + soft, 0.34 - soft, f.x) * smoothstep(0.3 + soft, 0.3 - soft, f.y) * step(0.55, h2(floor(cell))) * night;
	float up = smoothstep(26.0, 14.0, h.y) * smoothstep(-0.02, 0.05, r.y);
	vec3 c = (wall * (0.35 + 0.65 * smoothstep(7.0, 1.0, h.y)) + vec3(1.0, 0.72, 0.42) * win * 0.55) * up;
	float td = min(wp.y / max(-r.y, 0.03), 30.0);
	return c + ground_light(wp + r * td) * smoothstep(0.02, -0.1, r.y) * (0.12 + 0.3 * wetness);
}

void fragment() {
	float part = floor(UV2.y + 0.5);
	vec3 c = part == 1.0 ? paint : COLOR.rgb;
	float ao = smoothstep(0.0, 0.85, su.x < -0.5 ? -1.0 - su.x : texture(shade_tex, su).r);
	float n1 = texture(noise_tex, op.zy * vec2(0.31, 0.5) + op.xx * 0.2).r;
	float dirt = smoothstep(0.85, 0.12, op.y + (n1 - 0.5) * 0.35) * 0.4 * step(part, 5.5);
	ao = part == 5.0 ? mix(ao, 1.0, 0.45) : ao;
	float shine = 1.0 - UV.x;
	float gloss = step(0.5, shine) * (1.0 - dirt);
	c = mix(c, vec3(0.05, 0.045, 0.04), dirt);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// paint is a little deeper where you look straight at it
	if (part == 1.0) c *= mix(1.12, 0.82, ndv);
	float bead = texture(noise_tex, op.xz * 2.3 + op.yy * 1.7).b;
	ALBEDO = c * mix(0.55, 1.0, ao);
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	METALLIC = UV.y * (1.0 - dirt);
	ROUGHNESS = mix(mix(UV.x, 0.7, dirt), 0.1, wetness * 0.7 * step(0.5, shine) * (1.0 - dirt)) + smoothstep(0.55, 0.7, bead) * 0.2 * wetness * step(0.5, shine);
	SPECULAR = 0.6;
	float up = clamp(wn.y, 0.0, 1.0);
	vec3 wl = wall_light(wp);
	float fres = pow(1.0 - ndv, 4.0);
	EMISSION = c * wl * (0.3 + 0.6 * up) * 0.8 * ao + wl * up * 0.04 * mix(0.4, 1.0, wetness) * gloss;
	if (gloss > 0.3) {
		vec3 r = reflect(-normalize(CAMERA_POSITION_WORLD - wp), normalize(wn));
		vec3 k = part == 5.0 ? COLOR.rgb * 0.55 : vec3(mix(part == 1.0 ? 0.075 : 0.11, 0.85, fres));
		EMISSION += street(r) * k * gloss * ao;
	}
	float g = UV2.x;
	if (part == 2.0) g *= 0.25 + beacon * 9.0 * step(0.5, fract(TIME * 1.9)) * (0.4 + 0.6 * step(0.5, fract(TIME * 9.0)));
	if (part == 3.0) g *= 0.25 + beacon * 9.0 * step(fract(TIME * 1.9), 0.5) * (0.4 + 0.6 * step(0.5, fract(TIME * 9.0)));
	if (part == 4.0) g *= 1.0 + brake * 1.1;
	if (part == 6.0 && g > 0.1) {
		// a lit cabin: ceiling lights, seat backs and a few heads
		float row = op.z / 0.86;
		float id = h2(vec2(floor(row), step(0.0, op.x) + floor(MODEL_MATRIX[3].x * 0.1)));
		float fx = (fract(row) - 0.5) * 0.86;
		float seat = smoothstep(0.02, -0.02, op.y - 1.72 - 0.05 * cos(fx * 7.0)) * smoothstep(0.3, 0.26, abs(fx));
		float head = smoothstep(0.02, -0.02, length(vec2(fx * 1.25, op.y - 1.9)) - 0.125) * step(0.45, id);
		g *= mix(0.4, 1.25, smoothstep(1.3, 2.55, op.y)) * (1.0 - 0.82 * max(seat, head));
	}
	EMISSION += COLOR.rgb * g;
}
