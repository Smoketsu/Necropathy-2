// A soft boot contact plus a longer projection away from the key light.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "res://shaders/ground_patch.gdshaderinc"
uniform vec2 cast_dir;
varying float radius;
varying float hero;
varying float lift;
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	radius = clamp(INSTANCE_CUSTOM.x, 0.45, 1.32);
	hero = INSTANCE_CUSTOM.y;
	visibility = 1.0 - smoothstep(reach * 0.67, reach, distance(CAMERA_POSITION_WORLD, center));
	VERTEX = on_ground(center, VERTEX - center, visibility);
	offset_m = VERTEX.xz - center.xz;
	lift = center.y - VERTEX.y;
}
void fragment() {
	vec2 p = offset_m / radius;
	float airborne = smoothstep(0.35, 3.5, lift);
	float core = 1.0 - smoothstep(0.09, 1.3, dot(p,p));
	vec2 tail = vec2(dot(p,cast_dir) - 0.72, dot(p,vec2(-cast_dir.y,cast_dir.x)));
	float penumbra = 1.0 - smoothstep(0.03, 1.0, dot(tail * tail, vec2(0.45,1.64)));
	ALBEDO = vec3(0.025,0.021,0.062);
	ALPHA = (0.43 * core + 0.26 * penumbra) * visibility * (1.0 - airborne) * (0.82 + 0.18 * hero);
}
