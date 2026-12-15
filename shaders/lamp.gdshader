// Depth-tested, camera-facing bloom around an existing flame or a wandering soul.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
#include "res://shaders/lamp_pulse.gdshaderinc"
uniform float reach;
varying float power;
void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 p = (VIEW_MATRIX * vec4(center,1.0)).xyz;
	float d = length(p);
	float f = pulse(center, TIME);
	power = f * smoothstep(2.0, 5.0, d) * (1.0 - smoothstep(0.67 * reach, reach, d));
	p.xy += VERTEX.xy * INSTANCE_CUSTOM.y * (1.2 + f);
	p.z += 0.21;
	VERTEX = p;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = dot(q,q);
	float halo = max(0.0, 1.0 - r);
	float hot = max(0.0, 1.0 - r * 85.0);
	ALBEDO = power * (glow * halo * halo / (1.6 + 15.0 * r) + (glow + 0.42) * hot);
}
