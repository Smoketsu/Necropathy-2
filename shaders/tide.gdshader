shader_type spatial;
// Each rigid vertex belongs to one joint. Each row stores one pose shared
// by every crew member of this kind, selected per instance in the fourth channel.
render_mode cull_back;
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 flash_color : source_color;
uniform vec4 rim_color : source_color;
uniform float rim_power;
varying vec3 reaction;

void vertex() {
	int col = int(UV2.x + 0.5) * 3;
	int frame = int(INSTANCE_CUSTOM.w + 0.5);
	vec4 x = texelFetch(poses, ivec2(col, frame), 0);
	vec4 y = texelFetch(poses, ivec2(col + 1, frame), 0);
	vec4 z = texelFetch(poses, ivec2(col + 2, frame), 0);
	vec4 v = vec4(VERTEX, 1.0);
	VERTEX = vec3(dot(x, v), dot(y, v), dot(z, v));
	NORMAL = normalize(vec3(dot(x.xyz, NORMAL), dot(y.xyz, NORMAL), dot(z.xyz, NORMAL)));
	reaction = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	if (reaction.z < 1.0) {
		float noise = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (noise >= reaction.z) { discard; }
	}
	ALBEDO = texture(albedo_tex, UV).rgb * COLOR.rgb;
	ROUGHNESS = 0.85;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = flash_color.rgb * reaction.x + rim_color.rgb * reaction.y * edge;
}
