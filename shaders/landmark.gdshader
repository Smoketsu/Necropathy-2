// The glTF stores linear vertex colours with faceted lighting and crevice shading.
// Dither away the whole instance if it crosses the orbit camera's line to the player.
// Opaque depth, no screen texture, physics or moving shadow.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec2 player_xz;
uniform float radius;
// Metres. Landmarks stay on the horizon, clutter fades within each culling region.
uniform float far_range = 0.0;
varying float coverage;

void vertex() {
	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 ray = player_xz - cam;
	vec2 off = MODEL_MATRIX[3].xz - cam;
	float t = clamp(dot(off, ray) / max(dot(ray, ray), 0.001), 0.0, 1.0);
	float r = radius * length(MODEL_MATRIX[0].xyz);
	coverage = r > 0.0 ? smoothstep(r + 0.25, r + 2.4, length(off - t * ray)) : 1.0;
	if (far_range > 0.0) {
		coverage *= 1.0 - smoothstep(far_range * 0.8, far_range, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
	}
	// Fully faded instances in a partly visible batch need no rasterization.
	if (coverage <= 0.0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	if (coverage < 1.0) {
		float threshold = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (coverage <= threshold) { discard; }
	}
	vec3 c = COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)) : c;
}
