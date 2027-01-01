shader_type spatial;
// Cables. Blue ones carry a slow pulse of light towards the board.
uniform float pulse = 0.3;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.5;
	float blue = smoothstep(0.1, 0.5, COLOR.b - COLOR.r);
	float w = pow(0.5 + 0.5 * sin(wp.z * 1.6 + wp.x * 0.8 + TIME * 3.0), 6.0);
	EMISSION = COLOR.rgb * blue * (0.12 + w * 2.2) * pulse;
}
