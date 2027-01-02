shader_type spatial;
render_mode unshaded;
#include "city.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	ALBEDO = c * mix(0.75, 2.1, night) * mix(0.03, 1.0, power);
}
