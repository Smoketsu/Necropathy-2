// Billboard: a camera-facing pixel sprite locked upright (turns about y only), for
// MultiMesh quads whose origin is at the sprite's feet. INSTANCE_CUSTOM.x < 0
// mirrors the sprite (one facing, mirrored left / right; GDD §11).
shader_type spatial;
render_mode unshaded, cull_disabled;

// The sprite sheet, sampled nearest-neighbour so pixels stay square.
uniform sampler2D tex : source_color, filter_nearest;

void vertex() {
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 back = vec3(-right.z, 0.0, right.x);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(back, 0.0), MODEL_MATRIX[3]);
	if (INSTANCE_CUSTOM.x < 0.0) {
		UV.x = 1.0 - UV.x;
	}
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
