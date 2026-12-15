// Cel lighting on each hero surface, with a shared damage flash across the outfit.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
uniform sampler2D glow : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(0.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) { n = -n; }
	float d = dot(n, normalize(vec3(-0.42, 0.73, 0.55)));
	vec3 light = mix(vec3(0.49, 0.49, 0.65), vec3(0.94, 0.91, 0.99), smoothstep(0.16, 0.20, d));
	light += vec3(0.22, 0.20, 0.18) * smoothstep(0.68, 0.72, d);
	if (OUTPUT_IS_SRGB) { light = sqrt(light); }
	float edge = smoothstep(0.055, 0.135, abs(dot(n, VIEW)));
	ALBEDO = base.rgb * texture(tex, UV).rgb * light * mix(0.24, 1.0, edge)
		+ vec3(0.29, 0.94, 0.81) * (1.0 - smoothstep(0.02, 0.24, abs(dot(n, VIEW))))
		+ texture(glow, UV).rgb * 0.88 + flash.rgb;
}
