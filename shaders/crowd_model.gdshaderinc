// Crowd model body (included by crowd_model.gdshader and crowd_corpse.gdshader): the lit
// textured look of the imported StandardMaterial3D (colour, normal map, roughness from the ORM
// texture's green, metallic from its blue, as the glTF importer sets them) for an enemy's baked
// walk frames, plus per-instance reactions:
//   COLOR (instance colour) × the colour texture: a tint (an elite is gilded);
//   INSTANCE_CUSTOM.x  hit flash, 0..1 (adds flash_color as emission);
//   INSTANCE_CUSTOM.y  edge glow strength, 0..2 (adds rim_color at the silhouette, an elite);
//   INSTANCE_CUSTOM.z  opacity, 0..1 (corpse shader only: a dithered fade, still opaque).
// Reads no screen (FRAGCOORD is only the pixel's own coordinate, for the dither).
render_mode cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
// The source material's roughness and metallic factors (× the ORM texture).
uniform float roughness = 1.0;
uniform float metallic = 0.0;
// The source material's specular share.
uniform float specular = 0.5;
// Colour of the hit flash at full strength (added as emission).
uniform vec4 flash_color : source_color = vec4(1.0);
// Colour of the edge glow (an elite's gold rim).
uniform vec4 rim_color : source_color = vec4(1.0, 0.75, 0.25, 1.0);
// Sharpness of the edge glow, exponent.
uniform float rim_power = 2.5;

// The instance's custom data, handed from vertex() to fragment().
varying vec4 cd;

void vertex() {
	cd = INSTANCE_CUSTOM;
}

void fragment() {
#ifdef CORPSE
	// Interleaved gradient noise against the opacity: fades without blending or sorting.
	float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (noise >= cd.z) {
		discard;
	}
#endif
	ALBEDO = texture(albedo_tex, UV).rgb * COLOR.rgb;
	vec4 orm = texture(orm_tex, UV);
	ROUGHNESS = orm.g * roughness;
	METALLIC = orm.b * metallic;
	SPECULAR = specular;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	EMISSION = flash_color.rgb * cd.x + rim_color.rgb * cd.y * edge;
}
