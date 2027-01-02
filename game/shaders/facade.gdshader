shader_type spatial;
// Stone, brick, metal and cloth, mapped by world position so blocks need no unwrapping.
#include "city.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float scale = 0.4;
uniform float rough = 0.85;
uniform float metallic = 0.0;
uniform float bump = 1.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	TANGENT = abs(wn.y) > 0.7 ? vec3(1, 0, 0) : normalize(cross(vec3(0, 1, 0), wn));
	BINORMAL = cross(NORMAL, TANGENT);
}

void fragment() {
	vec2 uv = abs(wn.y) > 0.7 ? wp.xz : (abs(wn.x) > abs(wn.z) ? vec2(wp.z, -wp.y) : vec2(wp.x, -wp.y));
	vec4 t = texture(albedo_tex, uv * scale);
	float big = texture(albedo_tex, uv * scale * 0.13 + 0.37).a;
	float grime = smoothstep(3.0, 0.0, wp.y) * 0.22 + (big - 0.5) * 0.3;
	vec3 c = t.rgb * COLOR.rgb * (1.0 - grime);
	float wet = wetness * (abs(wn.y) > 0.5 ? 1.0 : 0.55) * (0.5 + 0.5 * big);
	c *= mix(1.0, 0.62, wet * (1.0 - metallic));
	ALBEDO = c;
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(rough, 0.38, wet * 0.6);
	METALLIC = metallic;
	SPECULAR = 0.3;
	NORMAL_MAP = texture(normal_tex, uv * scale).rgb;
	NORMAL_MAP_DEPTH = bump;
	float h = exp(-max(wp.y - 2.2, 0.0) * 0.17);
	float face = mix(0.75, 1.0, step(-0.3, wn.y));
	EMISSION = c * wall_light(wp + wn * 0.7) * h * face * COLOR.a * 0.95;
}
