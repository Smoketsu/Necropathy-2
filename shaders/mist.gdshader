// Mist: soft flat sheets of mist lying in the terrain's hollows (half-pipe floors, bowls; GDD §15.0
// "Atmosphere and a finished world"), stacked a few deep at each spot, one mesh, one draw call.
// UV is the sheet's corner (-1..1), the vertex colour's red a random phase. Each sheet is a radial
// falloff broken by drifting noise; it fades near the camera (no flat plane in the face) and when
// seen edge-on. Plain alpha blend, unshaded, takes the fog; no screen or depth read.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Mist colour (alpha = the sheet's peak strength, 0..1).
uniform vec4 mist_color : source_color;

// The sheet's corner, -1..1.
varying vec2 corner;
// World position, m.
varying vec3 world_pos;
// Random phase of the sheet, 0..1.
varying float phase;

// A stable 0..1 value per integer cell (sine-free).
float hash2(vec2 c) {
	vec3 p3 = fract(vec3(c.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise, 0..1.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	corner = UV * 2.0 - 1.0;
	phase = COLOR.r;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(corner);
	float fall = 1.0 - smoothstep(0.2, 1.0, r);
	vec2 q = world_pos.xz * 0.12 + vec2(TIME * 0.05 + phase * 9.0, TIME * 0.03);
	float n = vnoise(q) * 0.6 + vnoise(q * 2.3 + 5.0) * 0.4;
	vec3 to_cam = CAMERA_POSITION_WORLD - world_pos;
	float edge_on = smoothstep(0.05, 0.3, abs(normalize(to_cam).y));  // a sheet seen edge-on is a line: hide it
	float near = smoothstep(3.0, 8.0, length(to_cam));
	ALBEDO = mist_color.rgb;
	ALPHA = mist_color.a * fall * fall * smoothstep(0.25, 0.75, n) * edge_on * near;
}
