shader_type spatial;
// Window grid in world units, lit at random. Colours come per building.
uniform float night = 0.0;
varying vec3 wpos;
varying vec3 wnrm;
varying flat vec3 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = COLOR.rgb;
}

void fragment() {
	float side = step(abs(wnrm.y), 0.5);
	float along = abs(wnrm.x) > 0.5 ? wpos.z : wpos.x;
	vec2 cell = vec2(along / 2.4, wpos.y / 3.2);
	vec2 f = fract(cell);
	float win = step(0.14, f.x) * step(f.x, 0.86) * step(0.22, f.y) * step(f.y, 0.84) * side;
	float lit = step(0.68, hash(floor(cell + 0.01) + floor(tint.rg * 64.0)));
	ALBEDO = mix(tint * 0.55, vec3(0.05, 0.07, 0.10), win);
	ROUGHNESS = mix(0.8, 0.12, win);
	METALLIC = mix(0.0, 0.5, win);
	vec3 glow = mix(vec3(1.0, 0.72, 0.38), vec3(0.3, 0.85, 1.0), step(0.8, hash(floor(cell + 0.01) * 1.7)));
	EMISSION = glow * win * lit * mix(0.03, 0.75, night);
}
