// Ghost model: the soul-teal spectral look of ghost.gdshader for a 3D mesh (baked walk
// frames of a summon class's model). One translucent tint, brighter and more opaque at the
// silhouette edge (a view-angle rim), so the host reads as spectral and never hides the
// enemies behind it (GDD §11). It writes depth so only the ghost's front surface shows (an
// additive mesh adds its far side too and reads as noise). Reads no screen.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_back;

// The model's colour texture, for a little surface detail in the glow.
uniform sampler2D tex : source_color, filter_linear_mipmap;
// Ghost opacity at its centre (alpha); its colour comes from the instance colour (COLOR: soul-teal,
// or the evolved form's own colour), so one crowd draws both forms.
uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.85, 0.5);
// Glow everywhere before the texture's brightness is added, share (0..1).
uniform float base = 0.25;
// Extra glow (and opacity) at the silhouette edge, share (0..2).
uniform float rim = 1.1;
// Sharpness of the edge glow, exponent.
uniform float rim_power = 2.0;

void fragment() {
	float lum = dot(texture(tex, UV).rgb, vec3(0.3, 0.5, 0.2));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = COLOR.rgb * (base + lum + rim * edge);
	ALPHA = clamp(tint.a + rim * edge * 0.5, 0.0, 1.0);
}
