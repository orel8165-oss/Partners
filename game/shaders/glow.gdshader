shader_type spatial;
render_mode unshaded;
#include "city.gdshaderinc"
void fragment() { ALBEDO = COLOR.rgb * mix(0.35, 2.4, night); }
