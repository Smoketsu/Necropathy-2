// Ghost billboard: the same upright camera-facing quad as billboard.gdshader, drawn
// additive and translucent in one tint (soul-teal) so the host reads as spectral
// and never hides the enemies behind it (GDD §11).
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

// The sprite sheet, sampled nearest-neighbour.
uniform sampler2D tex : source_color, filter_nearest;
// Ghost colour; alpha scales the glow.
uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.85, 0.8);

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
	float lum = dot(c.rgb, vec3(0.3, 0.5, 0.2));
	ALBEDO = tint.rgb * (0.45 + lum) * c.a * tint.a;
	ALPHA = c.a;
}
