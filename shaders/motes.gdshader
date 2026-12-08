// Motes: the stage's ambient motes (soul wisps, embers and ash, dust and light motes; GDD §15.0
// "Atmosphere and a finished world"), one mesh of quads, one draw call. Each quad carries four
// random numbers in its vertex colour (view-only randomness, made once) and its corner in UV; the
// vertex shader places it from those, the wind and TIME, wrapped into a box around the camera, so
// the CPU writes nothing per frame. At speed each mote is stretched along the camera's velocity
// into a streak. Additive, unshaded, no fog (they live near the camera), no screen read.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

// Side of the box around the camera, m.
uniform float box = 36.0;
// Drift, m/s.
uniform vec3 wind = vec3(0.0, 0.3, 0.0);
// Sideways wander amplitude, m.
uniform float wobble = 0.5;
// Mote radius, m.
uniform float size = 0.06;
// The camera's velocity, m/s (set by the view each frame).
uniform vec3 cam_vel = vec3(0.0);
// Seconds of velocity a mote is stretched along, s.
uniform float streak_time = 0.05;
// The motes' own drift streaks them too, × of the wind (rain; 0 = they streak only with the camera's motion).
uniform float wind_streak = 0.0;
// Longest streak, m.
uniform float streak_max = 2.0;
// Motes nearer than this fade out, m.
uniform float near_fade = 2.0;
// First and second colours (alpha = strength).
uniform vec4 color_a : source_color;
// See color_a.
uniform vec4 color_b : source_color;

// The quad's corner, -1..1 across and 0..1 along the streak.
varying vec2 corner;
// This mote's colour and strength after the fades.
varying vec4 tint;

void vertex() {
	vec4 r = COLOR;  // four random numbers, 0..1
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	float ph = r.a * 6.2832;
	vec3 p = r.rgb * box + wind * (0.6 + 0.8 * r.a) * TIME
		+ wobble * vec3(sin(TIME * 0.7 + ph), 0.5 * sin(TIME * 1.1 + ph * 2.0), cos(TIME * 0.6 + ph * 3.0));
	p = mod(p - cam + box * 0.5, box) + cam - box * 0.5;
	vec3 vc = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 s = (wind * wind_streak - cam_vel) * streak_time;
	float sl = length(s);
	if (sl > streak_max) {
		s *= streak_max / sl;
		sl = streak_max;
	}
	vec3 sv = (VIEW_MATRIX * vec4(s, 0.0)).xyz;
	vec2 dir = length(sv.xy) > 0.001 ? normalize(sv.xy) : vec2(0.0, 1.0);
	vec2 side = vec2(-dir.y, dir.x);
	corner = vec2(UV.x * 2.0 - 1.0, UV.y);
	// Across: the radius; along: from the mote back along the streak, padded by the radius at both ends.
	vec3 v = vc + vec3(side * corner.x * size, 0.0) + sv * corner.y + vec3(dir * size * (corner.y * 2.0 - 1.0), 0.0);
	VERTEX = v;
	float dist = length(vc);
	float fade = smoothstep(near_fade, near_fade * 2.0, dist) * (1.0 - smoothstep(box * 0.32, box * 0.5, dist));
	tint = r.b > 0.5 ? color_a : color_b;
	tint.a *= fade * size / (size + sl * 0.35);  // a long streak spreads the same light
}

void fragment() {
	float a = (1.0 - abs(corner.x)) * (1.0 - abs(corner.y * 2.0 - 1.0));
	ALBEDO = tint.rgb * tint.a * a * a * 2.0;
}
