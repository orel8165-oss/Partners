shader_type spatial;
// A whole wall in one shape. The windows, their depth, the frames and the rooms behind them are all worked out here.
// UV counts windows across and floors up. UV2.x is the kind of wall. COLOR is the wall colour, and a seed in alpha.
#include "city.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rooms : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 wp;
varying vec3 wn;
varying vec3 vd;
// bay width, floor height, window width and height as a share of them
const vec4 SIZE[8] = { vec4(3.2, 3.2, 0.4, 0.52), vec4(3.0, 3.6, 0.44, 0.54), vec4(1.6, 3.9, 0.92, 0.74), vec4(4.5, 3.3, 0.86, 0.5), vec4(6.0, 5.0, 0.55, 0.16), vec4(3.1, 3.7, 0.5, 0.58), vec4(1.5, 4.0, 0.9, 0.9), vec4(1.0, 1.0, 0.0, 0.0) };
// sill height as a share of the floor, depth of the window, share of lit rooms, metal
const vec4 MORE[8] = { vec4(0.24, 0.18, 0.4, 0.0), vec4(0.26, 0.24, 0.42, 0.0), vec4(0.22, 0.05, 0.34, 0.5), vec4(0.3, 0.16, 0.5, 0.0), vec4(0.72, 0.1, 0.25, 0.3), vec4(0.22, 0.3, 0.42, 0.0), vec4(0.06, 0.04, 0.4, 0.6), vec4(0.0, 0.0, 0.0, 0.0) };

float h2(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 4375.3); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = abs(wn.y) > 0.9 ? vec3(1, 0, 0) : normalize(cross(vec3(0, 1, 0), wn));
	TANGENT = t;
	BINORMAL = cross(NORMAL, TANGENT);
	vec3 d = wp - CAMERA_POSITION_WORLD;
	vd = vec3(dot(d, t), d.y, -dot(d, wn));
}

void fragment() {
	int kind = clamp(int(UV2.x + 0.5), 0, 7);
	vec4 a = SIZE[kind];
	vec4 b = MORE[kind];
	vec2 wall_uv = abs(wn.y) > 0.7 ? wp.xz : (abs(wn.x) > abs(wn.z) ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec4 tex = texture(albedo_tex, wall_uv * 0.25);
	vec3 c = COLOR.rgb * mix(1.0, tex.r * 1.25, kind == 2 || kind == 6 || kind == 7 ? 0.25 : 1.0);
	vec3 n = texture(normal_tex, wall_uv * 0.25).rgb;
	float ao = 1.0;
	float metal = b.w;
	float rough = mix(0.84, 0.35, b.w);
	vec3 glow = vec3(0.0);
	float win = 0.0;
	vec2 w = fwidth(UV);
	float near = clamp(1.3 - max(w.x, w.y) * 2.2, 0.0, 1.0);
	if (kind == 1) {
		// bricks, until they are too small to see
		vec2 q = wall_uv * vec2(4.0, 13.0);
		q.x += 0.5 * step(1.0, mod(q.y, 2.0));
		vec2 f = fract(q), e = fwidth(q);
		float m = max(smoothstep(0.06 + e.x, 0.02, f.x), smoothstep(0.16 + e.y, 0.06, f.y)) * clamp(1.2 - max(e.x, e.y) * 2.5, 0.0, 1.0);
		c = mix(c * (0.86 + 0.28 * h2(floor(q)) * clamp(1.5 - e.y * 2.0, 0.0, 1.0)), vec3(0.3, 0.27, 0.24), m * 0.5);
	} else if (kind == 4) {
		float e = fwidth(wall_uv.x * 3.0);
		c *= 0.8 + 0.3 * smoothstep(0.1, 0.9, abs(fract(wall_uv.x * 3.0) - 0.5) * 2.0) * clamp(1.0 - e, 0.0, 1.0);
	}
	if (kind != 7) {
		vec2 cell = floor(UV);
		vec2 p = (fract(UV) - vec2(0.5, b.x + a.w * 0.5)) * a.xy;  // metres from the middle of the window
		vec2 h = a.zw * a.xy * 0.5;
		vec2 px = w * a.xy;
		vec2 inside = smoothstep(h + px * 0.5, h - px * 0.5, abs(p));
		win = inside.x * inside.y;
		float seed = h2(cell + floor(COLOR.a * 255.0 + 0.5) * 1.37);
		float lit = step(seed, b.z);
		// shutters, trim around the window, and a shadow line at each floor
		vec2 rim = smoothstep(h + 0.13 + px, h + 0.13 - px, abs(p));
		float trim = rim.x * rim.y * (1.0 - win) * step(b.w, 0.1);
		c = mix(c, COLOR.rgb * 1.25 + 0.05, trim * 0.7);
		if (kind == 0) {
			float sh = smoothstep(px.x, -px.x, abs(abs(p.x) - h.x - 0.34) - 0.28) * inside.y * step(0.35, h2(cell * 1.7 + COLOR.a));
			vec3 tone = COLOR.a < 0.35 ? vec3(0.06, 0.13, 0.18) : (COLOR.a < 0.7 ? vec3(0.22, 0.07, 0.05) : vec3(0.1, 0.14, 0.1));
			c = mix(c, tone * (0.8 + 0.4 * step(0.5, fract(p.y * 9.0)) * near), sh);
		}
		c *= 1.0 - 0.25 * smoothstep(0.07, 0.0, abs(fract(UV.y + 0.5) - 0.5)) * near * step(b.w, 0.4);
		vec3 warm = mix(vec3(1.0, 0.76, 0.48), vec3(0.72, 0.87, 1.0), step(0.78, h2(cell * 2.3 + 7.0)));
		vec3 gl = vec3(0.014, 0.018, 0.022);
		if (near > 0.01 && win > 0.01) {
			vec3 d = normalize(vd);
			d = vec3(abs(d.x) < 1e-3 ? 1e-3 : d.x, abs(d.y) < 1e-3 ? 1e-3 : d.y, max(d.z, 0.02));
			vec2 q = p + d.xy * (b.y / d.z);
			vec2 frame = smoothstep(h - 0.05, h - 0.07, abs(q));
			float open = frame.x * frame.y * (kind == 2 || kind == 6 ? 1.0 : smoothstep(0.02, 0.035, abs(q.x)));
			float side = step(h.x, abs(q.x)) + step(h.y, abs(q.y));
			// the room behind the glass
			vec3 R = vec3(4.0, a.y * 0.9, 3.6);
			vec3 o = vec3(q.x + R.x * 0.5, q.y + h.y + b.x * a.y * 0.8, 0.0);
			vec3 tt = vec3(((d.x > 0.0 ? R.x : 0.0) - o.x) / d.x, ((d.y > 0.0 ? R.y : 0.0) - o.y) / d.y, R.z / d.z);
			float t = min(abs(tt.x), min(abs(tt.y), tt.z));
			vec3 hit = o + d * t;
			vec2 tile = vec2(floor(h2(cell * 3.1 + 2.0) * 3.99), kind == 0 || kind == 1 ? 1.0 : (seed > 0.3 && kind != 3 ? 0.0 : 1.0));
			vec3 room = t >= tt.z - 1e-4 ? textureLod(rooms, (tile + clamp(vec2(hit.x / R.x, 1.0 - hit.y / R.y), 0.02, 0.98)) * 0.25, clamp(length(vd) / 26.0, 0.0, 4.0)).rgb
				: textureLod(rooms, (tile + vec2(0.05, 0.3)) * 0.25, 5.0).rgb * (abs(tt.y) < abs(tt.x) && d.y > 0.0 ? 1.1 : 0.55);
			room *= 1.0 - 0.5 * hit.z / R.z;
			float blind = step(h.y * (1.0 - 1.6 * h2(cell * 5.0)), q.y) * step(0.5, h2(cell * 4.0));
			room = mix(room, vec3(0.6, 0.53, 0.43), blind * 0.85);
			vec3 inner = room * warm * mix(0.03, mix(0.24, 1.0, night), lit);
			vec3 reveal = COLOR.rgb * 0.45;
			vec3 near_em = side > 0.5 ? vec3(0.0) : inner * open;
			glow = mix(warm * lit * mix(0.06, 0.5, night), near_em, near);
			gl = mix(gl, side > 0.5 ? reveal : mix(vec3(0.05), gl, open), near);
		} else {
			glow = warm * lit * mix(0.06, 0.5, night);
		}
		float far = clamp(max(w.x, w.y) * 1.2 - 0.6, 0.0, 1.0);
		win = mix(win, a.z * a.w, far);
		glow = mix(glow, warm * b.z * mix(0.06, 0.5, night), far);
		c = mix(c, gl, win);
		rough = mix(rough, 0.1, win);
		metal = mix(metal, 0.2, win);
		n = mix(n, vec3(0.5, 0.5, 1.0), win);
		glow *= win * mix(0.05, 1.0, power);
		ao = mix(1.0, 0.8, trim);
	}
	float wet = wetness * 0.5 * (1.0 - win);
	float wash = exp(-max(wp.y - 2.2, 0.0) * 0.17);
	c *= mix(1.0, 0.7, wet);
	ALBEDO = c;
	AO = ao;
	ROUGHNESS = mix(rough, 0.4, wet * 0.5);
	METALLIC = metal;
	SPECULAR = mix(0.3, 0.7, win);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.8;
	EMISSION = glow + c * wall_light(wp + wn * 0.7) * wash * (1.0 - win) * 0.95;
}
