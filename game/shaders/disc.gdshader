shader_type canvas_item;
// Keeps only what is inside a circle. Both values are in pixels of the screen.
uniform vec2 middle;
uniform float radius = 1000.0;
void fragment() { COLOR.a *= smoothstep(radius + 0.5, radius - 1.0, distance(FRAGCOORD.xy, middle)); }
