shader_type spatial;
// Wet asphalt: worn paint, puddles, rain rings, and a mirror image of the street.
#include "city.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror_tex : source_color, filter_linear, repeat_disable;
uniform float mirror = 0.0;
uniform bool paving = false;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	TANGENT = vec3(1, 0, 0);
	BINORMAL = vec3(0, 0, -1);
}

float line(float x, float c, float w) { float a = fwidth(x) + 0.004; return smoothstep(w + a, w - a, abs(x - c)); }

float paint(vec2 u, float kind) {
	float ax = abs(u.x);
	float p = 0.0;
	if (kind > 0.75) {
		// cross street: u.x across, u.y is world x
		float d = abs(u.y);
		p = max(line(ax, 0.0, 0.07) * step(0.45, fract(u.y / 6.0)), line(ax, 5.7, 0.06)) * step(13.0, d);
		float cw = step(7.9, d) * step(d, 10.9);
		p = max(p, cw * smoothstep(0.02, 0.06, abs(fract(u.x / 1.1) - 0.5) - 0.22));
		p = max(p, line(d, 12.0, 0.2));
		return p;
	}
	float z = mod(-u.y + 57.5, 115.0) - 57.5;
	float d = kind > 0.25 || u.y < -712.0 ? 50.0 : abs(z);
	float open = step(11.0, d);
	p = max(line(ax, 0.14, 0.05), line(ax, 6.75, 0.06));
	p = max(p, line(ax, 3.5, 0.06) * step(0.5, fract(u.y / 7.0))) * open;
	float cw = step(7.0, d) * step(d, 10.0);
	p = max(p, cw * smoothstep(0.02, 0.06, abs(fract(u.x / 1.1) - 0.5) - 0.22));
	return max(p, line(d, 11.2, 0.2));
}

vec2 rings(vec2 p, float t) {
	vec2 sum = vec2(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (i == 0 ? 2.6 : 3.7) + float(i) * 5.3;
		vec2 c = floor(q);
		float r = fract(sin(dot(c, vec2(12.9, 78.2))) * 43758.5);
		float a = fract(t * 1.3 + r);
		vec2 o = fract(q) - 0.5 - (vec2(r, fract(r * 57.3)) - 0.5) * 0.45;
		float l = length(o);
		float w = sin((l - a * 0.42) * 46.0) * smoothstep(0.07, 0.0, abs(l - a * 0.42)) * (1.0 - a);
		sum += o / max(l, 0.01) * w;
	}
	return sum;
}

void fragment() {
	vec2 uv = paving ? wp.xz * 0.28 : wp.xz * 0.24;
	vec4 t = texture(albedo_tex, uv);
	vec3 n = texture(normal_tex, uv).rgb;
	float big = texture(noise_tex, wp.xz * 0.021).r;
	float fine = texture(noise_tex, wp.xz * 0.11).b;
	vec3 c = t.rgb * (paving ? vec3(0.62, 0.59, 0.55) : vec3(0.42, 0.42, 0.44)) * (0.8 + 0.4 * big);
	if (!paving) {
		// tyre tracks and paint
		float lane = abs(abs(abs(UV.x) - 3.5) - 1.75);
		c *= 1.0 - 0.16 * smoothstep(0.55, 0.0, abs(lane - 0.75)) * (COLOR.r < 0.75 ? 1.0 : 0.0);
		float p = paint(UV, COLOR.r) * smoothstep(0.24, 0.5, fine + 0.18 * t.a + 0.04);
		float jz = abs(mod(-UV.y + 57.5, 115.0) - 57.5);
		vec3 pc = COLOR.r < 0.75 && abs(UV.x) < 0.4 && (jz > 11.45 || UV.y < -712.0) ? vec3(0.78, 0.5, 0.12) : vec3(0.72, 0.72, 0.68);
		c = mix(c, pc, p * 0.82);
	}
	float curbside = paving ? 0.0 : smoothstep(5.2, 6.9, abs(UV.x)) * 0.12 * (COLOR.r < 0.75 ? 1.0 : 0.0);
	float puddle = smoothstep(0.53, 0.64, big + curbside + (t.a - 0.5) * 0.12 - (paving ? 0.07 : 0.0) + wetness * 0.06 - 0.06) * wetness;
	float dist = length(VERTEX);
	float damp = wetness * (0.72 + 0.28 * t.a);
	c *= mix(1.0, 0.5, damp);
	vec2 rip = vec2(0.0);
	if (raining > 0.0 && dist < 16.0) rip = raining * rings(wp.xz, TIME) * smoothstep(16.0, 4.0, dist);
	vec3 nm = mix(n, vec3(0.5, 0.5, 1.0), puddle * 0.97);
	nm.xy += rip * 0.16 * max(puddle, damp * 0.35);
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.1;
	float rough = mix(0.9, 0.42, damp);
	rough = mix(rough, 0.05, puddle);
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	ALBEDO = c * (1.0 - puddle * 0.35);
	vec3 gl = ground_light(wp);
	vec3 em = ALBEDO * gl * 1.15;
	if (mirror > 0.0) {
		vec2 wob = (nm.xy - 0.5) * mix(0.16, 0.035, puddle) + rip * 0.018;
		vec2 m = vec2(SCREEN_UV.x + wob.x, 1.0 - SCREEN_UV.y);
		// damp asphalt smears lights into long vertical streaks, puddles are clear
		float sm = mix(0.05, 0.0, puddle);
		float jit = (fract(52.98 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584)))) - 0.5) * 0.5;
		vec3 r = vec3(0.0);
		for (int i = 0; i < 5; i++) {
			float k = (float(i) - 2.0 + jit) * 0.5;
			r += textureLod(mirror_tex, clamp(m + vec2(wob.y * 0.3, wob.y * 0.6 + k * sm), 0.002, 0.998), 0.0).rgb;
		}
		r /= 5.0;
		float fres = 0.05 + 0.95 * pow(1.0 - clamp(dot(vec3(0, 1, 0), normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)), 0.0, 1.0), 4.0);
		float k = clamp(mix(damp * (0.18 + 0.5 * fres), 0.3 + 0.7 * fres, puddle), 0.0, 1.0) * mirror * smoothstep(0.9, 0.2, abs(wp.y));
		em += r * k * 1.25;
		ALBEDO *= 1.0 - k * 0.6;
		SPECULAR *= 1.0 - k;
	}
	EMISSION = em;
}
