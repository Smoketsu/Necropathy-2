// Terrain: the grey-box ground, lit, coloured by its vertex colours (hills / ramps).
// Two patterns from the world position, no textures: the coarse checker (lets the
// eye read distance) and a fine hashed cell pattern near the camera that whips past
// at speed, faded out with distance so it never shimmers far away. Reads no screen.
shader_type spatial;
render_mode cull_back;

// Side of one coarse checker square, m.
uniform float checker_size = 4.0;
// Brightness of the darker coarse squares, x.
uniform float checker_dark = 0.86;
// Side of one fine cell, m.
uniform float fine_size = 0.5;
// Darkest a fine cell gets, share of the colour (0..1).
uniform float fine_contrast = 0.16;
// Camera distance where the fine pattern starts to fade, m.
uniform float fine_fade_near = 14.0;
// Camera distance past which the fine pattern is gone, m.
uniform float fine_fade_far = 34.0;

// World position of the fragment, m.
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A stable 0..1 value per integer cell.
float cell_hash(vec2 c) {
	vec3 p3 = fract(vec3(c.xyx) * 0.1031);  // sine-free, so it holds on weak GPUs
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 coarse = floor(world_pos.xz / checker_size);
	float checker = mod(coarse.x + coarse.y, 2.0) < 0.5 ? 1.0 : checker_dark;
	float fade = 1.0 - smoothstep(fine_fade_near, fine_fade_far, length(VERTEX));
	float fine = 1.0 - fine_contrast * cell_hash(floor(world_pos.xz / fine_size)) * fade;
	ALBEDO = COLOR.rgb * checker * fine;
}
