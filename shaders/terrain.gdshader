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

// Surface family and trail edge colour from TrailData. UV is signed distance
// across and metres along the run. UV2 holds the half-width and feather.
// Stage lighting, disabled on Low. Rider is the interpolated position of the player.
uniform vec3 light_tint : source_color;
uniform vec3 shade_tint : source_color;
uniform float shade_amount = 0.0;
uniform vec3 rider;
// Static, single-channel scenery shade. No scene colour or depth buffer reads.
uniform sampler2D shade_map : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform float shade_span = 1.0;
uniform int ground_style = 0;
uniform vec3 inlay : source_color = vec3(0.65);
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
// z checker grid_mask, w the mist's drift (it moves with TIME).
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
	float wall = 1.0 - smoothstep(wall_ny_full, wall_ny_start, ny);
	float face = (1.0 - smoothstep(0.93, 0.985, ny)) * (1.0 - wall);
	col = mix(col, col * face_tint, face);
	col = mix(col, wall_color * (0.9 + 0.2 * n1), wall);
	// The outer rim.
	float rim = smoothstep(rim_start + 4.0, rim_start + 24.0, length(xz));
	col = mix(col, rim_color * (0.9 + 0.2 * n1), rim);
	// Coarse checker, faded out in the noise's patches (and on walls and the rim).
	vec2 coarse = floor(xz / checker_size);
	float grid_mask = smoothstep(1.0 - checker_patch, 1.0 - checker_patch + 0.15, big_noise.z);
	float dark = mix(checker_dark, 1.0, max(grid_mask, max(wall, rim) * 0.6));
	float checker = mod(coarse.x + coarse.y, 2.0) < 0.5 ? 1.0 : dark;
	float fade = 1.0 - smoothstep(fine_fade_near, fine_fade_far, length(VERTEX));
	float fine = 1.0 - fine_contrast * cell_hash(floor(xz / fine_size)) * fade;
	// Retain a weak distance grid, with stage-specific detail close to the rider.
	float road = UV2.y * (1.0 - wall) * (1.0 - rim);
	float detail = (1.0 - smoothstep(26.0, 68.0, length(VERTEX))) * (1.0 - max(wall, rim));
	col *= mix(1.0, checker, 0.21) * mix(1.0, fine, 0.47);
	if (detail > 0.0) {
		float edge = abs(UV.x);
		float along = UV.y;
		if (ground_style == 0) {
			// Moss pockets and a broken, staggered funeral path.
			vec2 block = vec2(UV.x * 0.82, along * 1.33);
			block.x += floor(block.y) * 0.5;
			vec2 seam = abs(fract(block) - 0.5);
			float tile = cell_hash(floor(block));
			float stone = smoothstep(0.01, 0.085, 0.5 - max(seam.x, seam.y)) * smoothstep(0.04, 0.21, tile);
			float moss = smoothstep(0.44, 0.72, vnoise(xz * 0.59) + (n2 - 0.5) * 0.45);
			col *= mix(vec3(1.0), vec3(0.76, 0.89, 0.78), moss * detail);
			col = mix(col, col * vec3(1.04, 1.01, 1.09) * (0.72 + stone * 0.42 + tile * 0.15), road * detail);
		} else if (ground_style == 1) {
			// Ruts follow the road rather than the world's axes.
			float clay = vnoise(xz * 0.48);
			float wheel = abs(edge - 1.24 + 0.11 * sin(along * 0.59));
			float ruts = 1.0 - smoothstep(0.09, 0.24, wheel);
			float tread = 1.0 - smoothstep(0.045, 0.13, abs(fract(along * 1.7) - 0.5));
			col *= 1.0 + detail * ((clay - 0.5) * 0.35 + road * (0.13 - ruts * (0.36 + tread * 0.18)));
		} else if (ground_style == 2) {
			// Limestone pavement, recessed joints and brass corner diamonds.
			vec2 tile = xz * 0.36;
			vec2 corner = abs(fract(tile + 0.5) - 0.5);
			float joint = 1.0 - smoothstep(0.002, 0.019, min(corner.x, corner.y));
			float inset = abs(corner.x + corner.y - 0.123);
			float brass = 1.0 - smoothstep(0.006, 0.022, inset);
			col *= 1.0 + detail * ((cell_hash(floor(tile)) - 0.5) * 0.15 - 0.27 * joint);
			col = mix(col, inlay, brass * detail * 0.68);
		} else if (ground_style == 3) {
			// Wind ripples in dry sand, darker bands at the tide line.
			float sand = vnoise(xz * 0.29);
			float ripple = sin(xz.y * 6.4 + xz.x * 1.6 + sand * 11.0);
			float wet = 1.0 - smoothstep(-1.65, 0.16, world_pos.y + sand * 0.82);
			col *= mix(vec3(1.0), vec3(0.61, 0.81, 0.91), wet * detail);
			col *= 1.0 + detail * (0.12 * road + ripple * 0.053 * fade + sand * 0.14);
		} else if (ground_style == 4) {
			// Short hull planks and timber fastenings only along actual runs.
			vec2 board = vec2(UV.x * 1.8, along * 0.25);
			board.y += 0.5 * floor(board.x);
			vec2 seam = abs(fract(board) - 0.5);
			float timber = cell_hash(floor(board));
			float cut = smoothstep(0.43, 0.49, max(seam.x, seam.y * 0.94));
			float peg = 1.0 - smoothstep(0.05, 0.11, length((seam - vec2(0.25, 0.44)) * vec2(1.0, 5.0)));
			col *= 0.92 + 0.16 * vnoise(xz * 0.5);
			col *= mix(vec3(1.0), vec3(1.3, 1.11, 0.91) * (0.97 + timber * 0.28 - cut * 0.42 - peg * 0.45), road * detail);
		} else {
			// Irregular silt rings around the exposed seabed, with pale foam in low spots.
			float wave = length(xz) * 2.2 + vnoise(xz * 0.24) * 6.0;
			float foam = smoothstep(0.84, 1.0, sin(wave));
			col *= 1.0 + detail * (0.066 * sin(wave) + 0.18 * road);
			col = mix(col, inlay, foam * detail * (0.08 + COLOR.a * 0.18));
		}
		// Broken edging points along the descent. It is paint, with no speed or damage effect.
		float stripe = 1.0 - smoothstep(0.065, 0.19, abs(edge - UV2.x + 0.34));
		float tooth = 1.0 - smoothstep(0.10, 0.27, abs(mod(along - edge * 0.83, 6.0) - 3.0));
		tooth *= smoothstep(UV2.x - 1.55, UV2.x - 1.22, edge) * (1.0 - smoothstep(UV2.x - 0.4, UV2.x, edge));
		float paint = max(tooth, stripe * smoothstep(0.05, 0.17, fract(along / 6.0)));
		col = mix(col, inlay, paint * road * detail * 0.86);
	}
	// Hollows: darker, with a pale mist drifting over their floor.
	float hollow = COLOR.a;
	col *= 1.0 - hollow * hollow_dark;
	float m = hollow * mist_color.a * smoothstep(0.2, 0.8, big_noise.w);
	ALBEDO = mix(col, mist_color.rgb, m);
	EMISSION = mist_color.rgb * m * mist_glow;  // mist is lifted out of the shade, not lit like the ground
	// Broad, slowly drifting highlights under the stage sky. Reuse both mist octaves.
	// Keep paint and visual warnings clear. The latter render in a later pass.
	if (shade_amount > 0.0) {
		float field = big_noise.w + 0.19 * (big_noise.z - 0.5);
		float patch_light = smoothstep(0.34, 0.68, field);
		float strength = (1.0 - wall) * (1.0 - rim) * (1.0 - road * 0.42);
		float beam = patch_light * patch_light * 0.085;
		if (ground_style == 1) {
			// Broken slashes of light between banks of dusk smoke.
			float slit = sin(dot(xz,vec2(0.31,0.16)) + 4.6 * field + TIME * 0.08);
			beam += 0.11 * smoothstep(0.44, 0.99, slit) * patch_light;
		} else if (ground_style == 2) {
			// The high windows cast shifting banks of gold with blue-violet margins.
			float shaft = abs(fract(dot(xz, vec2(0.047,-0.027)) + field * 0.16) - 0.5);
			float window = 1.0 - smoothstep(0.12, 0.24, shaft);
			patch_light = mix(patch_light, window, 0.68);
			beam = window * (0.08 + 0.14 * field);
			EMISSION += vec3(0.065,0.025,0.09) * strength * (1.0 - smoothstep(0.01,0.056,abs(shaft-0.21)));
		} else if (ground_style >= 3 && detail > 0.0) {
			// Wave light tightens into moving filaments over wet sand or the exposed seabed.
			vec2 uvw = xz * vec2(1.26,1.78) + 5.0 * field;
			float t = TIME * 0.66;
			float swell = sin(uvw.x + t) + 0.72 * cos(uvw.y - t) + 0.47 * sin(uvw.x + uvw.y + t);
			float thread = 1.0 - smoothstep(0.025, 0.25, abs(swell));
			if (ground_style == 5) {
				beam += detail * (thread * 0.14 + 0.065 * smoothstep(0.0, 1.7, swell));
			} else if (ground_style == 3) {
				float shoal = 1.0 - smoothstep(-1.8, 1.6, world_pos.y + 2.0 * (n2 - 0.5));
				EMISSION += vec3(0.045,0.135,0.154) * shoal * detail * thread * strength;
				beam += 0.05 * detail * smoothstep(0.8,1.5,swell);
			} else {
				// Wet timber and rain-swept troughs pick up the steel sky at grazing angles.
				float grazing = 1.0 - clamp(dot(NORMAL,VIEW), 0.0, 1.0);
				beam += detail * grazing * (0.13 + 0.08 * swell) * (0.2 + 0.8 * field);
			}
		}
		ALBEDO *= texture(shade_map, xz / shade_span + 0.5).r;
		ALBEDO *= mix(vec3(1.0), shade_tint, shade_amount * (1.0 - patch_light) * (1.0 - road * 0.4));
		EMISSION += light_tint * beam * strength;
		// Soft violet bounce under the rider. A jump naturally weakens its reach.
		vec3 rel = world_pos - rider;
		float bounce = max(0.0, 1.0 - dot(rel,rel) * 0.073);
		EMISSION += vec3(0.09,0.036,0.156) * bounce * bounce;
	}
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
