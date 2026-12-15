// Keep the painted armour, bone and cloth visible under a spectral silhouette.
// Depth writes keep the far side of the same skin from brightening the front.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D glow : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.85, 1.0);

// Fade only the portion between the camera and the centre of the hero.
uniform vec3 hero_center;
varying vec3 hero_view;

void vertex() {
	hero_view = (VIEW_MATRIX * vec4(hero_center, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 2.5);
	float d = dot(n, normalize(vec3(-0.42, 0.73, 0.55)));
	float light = mix(0.64, 1.08, smoothstep(0.12, 0.24, d));
	vec3 paint = texture(tex, UV).rgb * light;
	ALBEDO = paint + texture(glow, UV).rgb + tint.rgb * (0.05 + edge * 0.43);
	vec3 ray = normalize(hero_view);
	float along = dot(VERTEX, ray);
	// Project onto the hero plane so nearer spirits leave the same clear area.
	vec3 delta = (VERTEX - ray * along) * length(hero_view) / max(along, 0.1);
	float separation = length(delta * vec3(1.36, 0.90, 1.0));
	float cover = (1.0 - smoothstep(0.82, 1.60, separation))
		* smoothstep(-0.25, 0.22, length(hero_view) - along);
	if (cover > 0.94) { discard; }
	ALPHA = (0.58 + 0.23 * edge) * (1.0 - cover);
}
