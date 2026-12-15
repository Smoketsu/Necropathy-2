// Enemy tells share one mesh. UV2 holds the shape and actual windup fraction.
// Plain vertex colours preserve fonts, safe zones, shields and active damage.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

void fragment() {
	vec4 ink = COLOR;
	float kind = UV2.x;
	if (kind > 3.5) {
		float radius = length(UV);
		float inner = kind - 4.0;
		ink.a *= step(inner, radius) * step(radius, 1.0) * step(UV2.y * radius, UV.y);
	} else if (kind > 0.5) {
		float time_left = 1.0 - UV2.y;
		vec3 edge = mix(vec3(1.0, 0.29, 0.16), vec3(1.0, 0.90, 0.53), 1.0 - smoothstep(0.0, 0.32, time_left));
		vec3 dark = vec3(0.16, 0.015, 0.05);
		if (kind < 2.5) {
			bool lane = kind > 1.5;
			float travel = lane ? UV.y : length(UV);
			float border = lane ? min(1.0 - abs(UV.x), 6.0 * min(UV.y, 1.0 - UV.y)) : 1.0 - travel;
			float rim = lane ? 0.13 : 0.063;
			float width = lane ? 0.024 : 0.046;
			float pulse = 1.0 - smoothstep(0.0, width, abs(travel - UV2.y));
			float stripe = 0.0;
			if (lane) {
				float chevron = fract(5.0 * UV.y + 0.33 * abs(UV.x));
				stripe = (1.0 - smoothstep(0.04, 0.15, abs(chevron - 0.55))) * (1.0 - smoothstep(0.46, 0.63, abs(UV.x)));
			}
			ink.a += 0.25 * step(travel, UV2.y);
			ink = mix(ink, vec4(edge, 0.94), max(pulse, 0.76 * stripe));
			ink = mix(ink, vec4(dark, 0.85), 1.0 - smoothstep(rim, 1.55 * rim, border));
			ink = mix(ink, vec4(edge, 1.0), 1.0 - smoothstep(0.72 * rim, rim, border));
		} else {
			float tick = step(0.68, fract(10.0 * UV.y));
			ink = mix(vec4(dark, 0.74), vec4(mix(COLOR.rgb, vec3(1.0,0.84,0.52), tick), 0.97), 1.0 - smoothstep(0.34,0.68,abs(UV.x)));
		}
	}
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
