shader_type spatial;
// Skin for the brothers. Light wraps a little past the edge of the shadow and turns red there, which is most of what
// makes skin look alive, and it costs almost nothing on a phone.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 scatter = vec3(0.34, 0.11, 0.06);

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	ALBEDO = c;
	// lips, nose and forehead catch a softer shine than the cheeks
	ROUGHNESS = mix(0.68, 0.5, smoothstep(0.02, 0.2, c.r - c.g));
	// stubble, scalp and creases do not shine
	SPECULAR = 0.35 * smoothstep(0.08, 0.42, c.r);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO *= mix(vec3(1.0), vec3(1.05, 0.94, 0.9), edge);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	vec3 w = clamp((vec3(nl) + scatter) / (1.0 + scatter), 0.0, 1.0);
	DIFFUSE_LIGHT += w * mix(w, vec3(1.0), 0.55) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float d = a / max((nh * nh * (a * a - 1.0) + 1.0), 0.001);
	SPECULAR_LIGHT += min(d * d, 12.0) * 0.0035 * SPECULAR_AMOUNT * clamp(nl, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR;
}
