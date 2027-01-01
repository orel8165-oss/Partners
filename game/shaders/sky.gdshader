shader_type sky;
uniform vec3 top : source_color = vec3(0.16, 0.3, 0.6);
uniform vec3 horizon : source_color = vec3(1.0, 0.62, 0.36);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.7, 0.5);
uniform vec3 cloud_dark : source_color = vec3(0.35, 0.3, 0.42);
uniform float cover = 0.45;
uniform float energy = 1.0;
uniform vec3 sun_dir = vec3(0.4, 0.2, -0.8);
uniform vec3 sun_col : source_color = vec3(1.0, 0.75, 0.45);
uniform float sun_amount = 1.0;
uniform vec2 drift = vec2(0.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(h, 0.45));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * sun_amount * (pow(s, 6.0) * 0.35 + pow(s, 90.0) * 0.8 + smoothstep(0.9994, 0.9998, s) * 8.0);
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.13) * 0.16 + drift;
		float n = texture(noise_tex, p).g * 0.62 + texture(noise_tex, p * 2.7 + 0.3).g * 0.27 + texture(noise_tex, p * 6.1).b * 0.11;
		float a = smoothstep(1.0 - cover - 0.14, 1.0 - cover + 0.2, n + 0.08) * smoothstep(0.01, 0.16, d.y);
		float edge = texture(noise_tex, p + normalize(sun_dir).xz * 0.014).g;
		vec3 k = mix(cloud_lit, cloud_dark, clamp((n - 0.42) * 2.6 + (edge - 0.5) * 1.4, 0.0, 1.0));
		k += sun_col * sun_amount * pow(s, 5.0) * 0.5;
		c = mix(c, k, a);
	}
	COLOR = c * energy;
}
