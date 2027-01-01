shader_type spatial;
render_mode unshaded;
uniform float state = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.44, 1.14);
	float a = smoothstep(0.165, 0.15, length(p - vec2(0.0, -0.3)));
	float bar = smoothstep(0.01, 0.0, abs(p.y + 0.3) - 0.045) * smoothstep(0.01, 0.0, abs(p.x) - 0.14);
	float g = smoothstep(0.165, 0.15, length(p - vec2(0.0, 0.3)));
	float grid = 0.75 + 0.25 * sin(p.x * 260.0) * sin(p.y * 260.0);
	vec3 c = vec3(0.012);
	c += a * vec3(0.03, 0.01, 0.01) + g * vec3(0.01, 0.03, 0.015);
	if (state > 0.5 && state < 1.5) c += bar * vec3(4.5, 0.35, 0.2) * grid;
	if (state > 1.5) c += g * vec3(0.15, 3.6, 1.1) * grid;
	ALBEDO = c;
}
