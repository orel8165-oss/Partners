// Shared by everything in the city: weather and the baked night light map.
global uniform float wetness;
global uniform float raining;
global uniform float night;
global uniform float power;
global uniform sampler2D light_ground : source_color, filter_linear, repeat_disable;
global uniform sampler2D light_wall : source_color, filter_linear, repeat_disable;

vec2 light_uv(vec3 w) { return vec2((w.x + 440.0) / 800.0, (220.0 - w.z) / 1120.0); }
// The maps store the square root of light, so undo the sRGB step and square.
vec3 unpack_light(vec3 c) { vec3 s = pow(c, vec3(0.4545)); return s * s * 4.0; }
vec3 ground_light(vec3 w) { return unpack_light(texture(light_ground, light_uv(w)).rgb) * night * power; }
vec3 wall_light(vec3 w) { return unpack_light(texture(light_wall, light_uv(w)).rgb) * night * power; }
