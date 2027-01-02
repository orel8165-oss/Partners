shader_type spatial;
// Windows with rooms behind them. The room is worked out from the view direction, so it costs no extra shapes.
#include "city.gdshaderinc"
uniform sampler2D rooms : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 wp;
varying vec3 vd;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 d = wp - CAMERA_POSITION_WORLD;
	vec3 t = cross(vec3(0, 1, 0), n);
	vd = vec3(dot(d, t), d.y, -dot(d, n));
}

float h1(float x) { return fract(sin(x * 91.7) * 4375.3); }

void fragment() {
	// stepped, because a value carried across a triangle is never exactly the same in two pixels
	float seed = floor(COLOR.r * 200.0 + 0.5) / 200.0;
	float lit = floor(COLOR.g * 100.0 + 0.5) / 100.0;
	float kind = floor(COLOR.b * 4.0 + 0.02);
	float H = floor(COLOR.a * 400.0 + 0.5) / 50.0;
	float W = kind > 1.5 && kind < 2.5 ? 5.0 : 4.0;
	float D = kind > 1.5 && kind < 2.5 ? 5.0 : 3.6;
	float cell = floor((UV.x + 1.1) / W);
	vec3 p = vec3(mod(UV.x + 1.1, W), UV.y, 0.0);
	vec3 d = normalize(vd);
	d = vec3(abs(d.x) < 1e-3 ? 1e-3 : d.x, abs(d.y) < 1e-3 ? 1e-3 : d.y, max(d.z, 1e-3));
	vec3 tt = vec3(((d.x > 0.0 ? W : 0.0) - p.x) / d.x, ((d.y > 0.0 ? H : 0.0) - p.y) / d.y, D / d.z);
	float t = min(tt.x, min(tt.y, tt.z));
	vec3 hit = p + d * t;
	float s = h1(seed + floor(cell + 0.5) * 0.37);
	vec2 tile = vec2(floor((kind > 1.5 && kind < 2.5 ? seed : s) * 3.99), kind);
	vec3 room;
	bool back = tt.z <= tt.x && tt.z <= tt.y;
	if (back) {
		vec2 q = clamp(vec2(hit.x / W, 1.0 - hit.y / H), 0.01, 0.99);
		room = textureLod(rooms, (tile + q) * 0.25, clamp(length(vd) / 30.0, 0.0, 3.0)).rgb;
	} else {
		vec3 wall = textureLod(rooms, (tile + vec2(0.04, 0.3)) * 0.25, 5.0).rgb;
		vec3 side = textureLod(rooms, (tile + clamp(vec2(hit.z / D, 1.0 - hit.y / H), 0.02, 0.98)) * 0.25, 1.5).rgb;
		room = tt.y < tt.x ? (d.y > 0.0 ? wall * 1.25 + 0.06 : wall * 0.4) : side * 0.72;
	}
	room *= mix(1.0, 0.45, hit.z / D);
	// blinds and curtains
	float blind = step(H * (1.0 - h1(s * 7.0) * 0.7), UV.y) * step(0.55, h1(s * 3.0)) * step(kind, 1.5);
	room = mix(room, vec3(0.62, 0.56, 0.47) * (0.75 + 0.25 * step(0.25, fract(UV.y * 9.0))), blind * 0.9);
	vec3 warm = mix(vec3(1.0, 0.8, 0.55), vec3(0.78, 0.9, 1.0), step(0.72, h1(s * 5.0)) * step(kind, 0.5));
	float on = step(0.05, lit) * step(h1(s * 11.0), 0.9);
	ALBEDO = vec3(0.012, 0.015, 0.018);
	ROUGHNESS = 0.07;
	SPECULAR = 0.75;
	METALLIC = 0.25;
	float amount = on * lit * mix(0.22, 1.05, night) * mix(0.03, 1.0, power);
	EMISSION = room * warm * amount + room * 0.035 * (1.0 - night * 0.8);
}
