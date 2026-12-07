shader_type canvas_item;
// Dark floors: everything outside a square of tiles around the hero is black (DW style torch light).
uniform vec2 rect_size = vec2(360.0, 420.0);
uniform vec2 hero_px = vec2(0.0);
uniform float tile_px = 32.0;
uniform float radius = 0.0;

void fragment() {
	vec2 p = UV * rect_size;
	vec2 rel = floor((p - hero_px) / tile_px);
	float d = max(abs(rel.x), abs(rel.y));
	COLOR = vec4(0.0, 0.0, 0.0, d <= radius ? 0.0 : 1.0);
}
