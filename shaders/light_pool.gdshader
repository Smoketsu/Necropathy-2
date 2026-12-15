// Local light spill, one batch for the whole stage.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "res://shaders/ground_patch.gdshaderinc"
#include "res://shaders/lamp_pulse.gdshaderinc"
varying float power;
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	visibility = 1.0 - smoothstep(reach * 0.67, reach, distance(CAMERA_POSITION_WORLD, center));
	VERTEX = on_ground(center, VERTEX - center, visibility);
	offset_m = VERTEX.xz - center.xz;
	offset_m /= min(INSTANCE_CUSTOM.x, grid_step * 3.5);
	power = visibility * pulse(center, TIME);
}
void fragment() {
	float spill = max(0.0, 1.0 - length(offset_m));
	ALBEDO = glow * power * spill * spill * 0.46;
}
