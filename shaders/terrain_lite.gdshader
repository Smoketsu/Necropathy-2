// Browser fallback. Keep the real hills, their baked contact shading and the slide routes.
// Omit procedural noise, drifting mist, animated glints and per-stage fragment patterns.
shader_type spatial;
render_mode cull_back;

uniform vec3 inlay : source_color = vec3(0.65);
uniform vec3 wall_color : source_color = vec3(0.3);
uniform float wall_ny_start;
uniform float wall_ny_full;
uniform float hollow_dark;

void vertex() {
	float cliff = 1.0 - smoothstep(wall_ny_full, wall_ny_start, NORMAL.y);
	COLOR.rgb = mix(COLOR.rgb, wall_color, cliff) * (1.0 - COLOR.a * hollow_dark);
}

void fragment() {
	float line = 1.0 - smoothstep(0.04, 0.22, abs(abs(UV.x) - UV2.x + 0.34));
	ALBEDO = mix(COLOR.rgb, inlay, line * UV2.y * 0.86);
}
