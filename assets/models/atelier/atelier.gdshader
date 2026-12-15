/* Cloth and bone studio lighting for the optional comparison scene. */
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D glow_map : source_color, filter_linear_mipmap, hint_default_black;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool has_albedo = false;
uniform bool has_glow = false;
void fragment() {
    vec3 n = normalize(NORMAL);
    if (n.z < 0.0) { n = -n; }
    vec3 base = base_color.rgb;
    if (has_albedo) { base *= texture(albedo_map, UV).rgb; }
    vec3 glow = vec3(0.0);
    if (has_glow) { glow = texture(glow_map, UV).rgb; }
    float d = dot(n, normalize(vec3(-0.42,0.73,0.55)));
    vec3 light = mix(vec3(0.46,0.46,0.65), vec3(0.94,0.89,0.99), smoothstep(0.16,0.20,d));
    light += vec3(0.22,0.20,0.18)*smoothstep(0.68,0.72,d);
    float edge = smoothstep(0.055,0.135,abs(n.z));
    if (OUTPUT_IS_SRGB) { light = sqrt(light); }
    ALBEDO = base*light*mix(0.24,1.0,edge) + glow*0.88 + vec3(0.09,0.07,0.1)*smoothstep(0.935,0.95,d);
}
