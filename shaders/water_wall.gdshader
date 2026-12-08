// WaterWall: the Maelstrom's wall of standing water round the rim (GDD §15.0 "Acts: Act II, the Black Tide"):
// an open cylinder, see-through, its colour deepening toward the foot, with slow bands of light moving round and
// streaks running down it. Unshaded, blended, no textures, no screen read (the stage fog still applies).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The water's colour (alpha = opacity at the foot).
uniform vec4 water_color : source_color = vec4(0.12, 0.45, 0.48, 0.8);

// A stable 0..1 value per integer cell.
float cell_hash(vec2 c) {
	vec3 p3 = fract(vec3(c.xyx) * 0.1031);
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

void fragment() {
	// UV.x runs round the wall (0..1 once round), UV.y from the top (0) to the foot (1).
	float bands = vnoise(vec2(UV.x * 90.0 + TIME * 0.6, UV.y * 3.0));
	float streak = vnoise(vec2(UV.x * 400.0, UV.y * 6.0 - TIME * 1.5));
	float light = 0.6 + 0.5 * bands + 0.25 * streak;
	vec3 col = mix(water_color.rgb * 1.8, water_color.rgb * 0.6, UV.y) * light;
	ALBEDO = col;
	ALPHA = water_color.a * mix(0.55, 1.0, UV.y) * (0.85 + 0.15 * streak);
}
