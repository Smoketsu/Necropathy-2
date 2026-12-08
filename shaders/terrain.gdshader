// Terrain: the ground, lit, coloured by its vertex colours (floor / feature earth from the stage
// row; alpha = how deep a hollow the vertex sits in, 0..1, measured on the CPU when the mesh is
// built). On top, all from the world position and normal, no textures (GDD §15.0 "Atmosphere and
// a finished world"): the ground's slope picks its tone (rideable faces a worn lighter tint, walls
// steeper than WALL_GRADE_LO their own darker colour so a wall reads as a wall), the outer rim
// blends to the rim colour, a stepped large-scale noise makes patches of brightness and a second
// earth tone and fades the coarse checker out in places, hollows darken and hold a pale drifting
// mist. The coarse checker (lets the eye read distance) and a fine hashed cell pattern near the
// camera that whips past at speed (faded with distance so it never shimmers far away) stay.
// The stage fog comes from the Environment. Reads no screen.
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
// Wall colour (ground steeper than a wall).
uniform vec3 wall_color : source_color = vec3(0.3);
// Multiplier of the rideable faces' colour.
uniform vec3 face_tint = vec3(1.0);
// Rim colour.
uniform vec3 rim_color : source_color = vec3(0.3);
// Radius where the rim starts to curve up, m.
uniform float rim_start = 218.0;
// Second ground tone the noise patches blend toward.
uniform vec3 tint_color : source_color = vec3(0.4);
// How far the patches go toward tint_color, 0..1.
uniform float tint_amount = 0.0;
// Brightness swing of the noise, ± share.
uniform float noise_amount = 0.0;
// Share of the ground where the checker fades out, 0..1.
uniform float checker_patch = 0.0;
// Cell of the coarse noise octave, m.
uniform float noise_scale = 46.0;
// Steps the noise is cut into.
uniform float noise_steps = 5.0;
// Darkening of a full-depth hollow, share 0..1.
uniform float hollow_dark = 0.0;
// Mist colour on the ground of hollows (alpha = peak strength, 0..1; 0 = no mist).
uniform vec4 mist_color : source_color = vec4(0.0);
// Share of the mist colour that glows on its own (so mist in a shaded hollow still reads), 0..1.
uniform float mist_glow = 0.35;
// Normal y below which the ground is fully wall (grade WALL_GRADE_HI), 0..1.
uniform float wall_ny_full = 0.725;
// Normal y above which there is no wall tone (grade WALL_GRADE_LO), 0..1.
uniform float wall_ny_start = 0.781;

// Gold specks glinting on the ground near the camera (spilled treasure, Act II), strength 0..1 (0 = none).
uniform float glitter = 0.0;

// World position of the fragment, m.
varying vec3 world_pos;
// World normal of the fragment.
varying vec3 world_n;
// The large-scale noises, made per vertex (their cells are 17-90 m, the mesh's quads 2 m, so the
// vertex rate is plenty and the fragments stay cheap on weak GPUs): x brightness, y second tone,
// z checker patch, w the mist's drift (it moves with TIME).
varying vec4 big_noise;

// A stable 0..1 value per integer cell.
float cell_hash(vec2 c) {
	vec3 p3 = fract(vec3(c.xyx) * 0.1031);  // sine-free, so it holds on weak GPUs
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise, 0..1.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell_hash(i), cell_hash(i + vec2(1.0, 0.0)), f.x), mix(cell_hash(i + vec2(0.0, 1.0)), cell_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 xz = world_pos.xz;
	// Large-scale noise: two octaves, cut into steps for a chunky look.
	float n1 = vnoise(xz / noise_scale) * 0.65 + vnoise(xz / (noise_scale * 0.37) + 17.0) * 0.35;
	float n2 = vnoise(xz / (noise_scale * 1.9) + 41.0);
	big_noise.x = floor(n1 * noise_steps) / noise_steps;
	big_noise.y = floor(n2 * noise_steps) / noise_steps;
	big_noise.z = vnoise(xz / (noise_scale * 0.6) + 83.0);
	big_noise.w = vnoise(xz * 0.08 + vec2(TIME * 0.04, TIME * 0.025)) * 0.6 + vnoise(xz * 0.21 - vec2(TIME * 0.03, 0.0)) * 0.4;
}

void fragment() {
	vec2 xz = world_pos.xz;
	float n1 = big_noise.x;
	float n2 = big_noise.y;
	vec3 col = mix(COLOR.rgb, tint_color, smoothstep(0.35, 0.8, n2) * tint_amount);
	col *= 1.0 + (n1 - 0.45) * 2.0 * noise_amount;
	// Slope: faces a worn tint, walls their own colour.
	float ny = normalize(world_n).y;
	float wall = smoothstep(wall_ny_start, wall_ny_full, ny);
	float face = smoothstep(0.985, 0.93, ny) * (1.0 - wall);
	col = mix(col, col * face_tint, face);
	col = mix(col, wall_color * (0.9 + 0.2 * n1), wall);
	// The outer rim.
	float rim = smoothstep(rim_start + 4.0, rim_start + 24.0, length(xz));
	col = mix(col, rim_color * (0.9 + 0.2 * n1), rim);
	// Coarse checker, faded out in the noise's patches (and on walls and the rim).
	vec2 coarse = floor(xz / checker_size);
	float patch = smoothstep(1.0 - checker_patch, 1.0 - checker_patch + 0.15, big_noise.z);
	float dark = mix(checker_dark, 1.0, max(patch, max(wall, rim) * 0.6));
	float checker = mod(coarse.x + coarse.y, 2.0) < 0.5 ? 1.0 : dark;
	float fade = 1.0 - smoothstep(fine_fade_near, fine_fade_far, length(VERTEX));
	float fine = 1.0 - fine_contrast * cell_hash(floor(xz / fine_size)) * fade;
	col *= checker * fine;
	// Hollows: darker, with a pale mist drifting over their floor.
	float hollow = COLOR.a;
	col *= 1.0 - hollow * hollow_dark;
	float m = hollow * mist_color.a * smoothstep(0.2, 0.8, big_noise.w);
	ALBEDO = mix(col, mist_color.rgb, m);
	EMISSION = mist_color.rgb * m * mist_glow;  // mist is lifted out of the shade, not lit like the ground
	if (glitter > 0.0) {
		// Small cells (~17 cm), a rare few lit, each twinkling on its own beat: specks, not patches.
		vec2 gp = xz * 6.0;
		float gh = cell_hash(floor(gp) + 91.0);
		vec2 gf = fract(gp) - 0.5;
		float dot_ = 1.0 - smoothstep(0.12, 0.3, length(gf));
		float spark = step(0.993, gh) * dot_ * pow(0.5 + 0.5 * sin(TIME * 2.5 + gh * 60.0), 4.0) * fade * (1.0 - wall);
		EMISSION += vec3(1.0, 0.8, 0.3) * spark * glitter * 3.0;
	}
}
