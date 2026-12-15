// Snap the instance grid to existing terrain vertices. Heights come from the same
// CPU samples as the visible mesh and are fetched once per vertex, never per pixel.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform float grid_step;
uniform float reach;
varying vec2 offset_m;
varying float visibility;

vec3 on_ground(vec3 center, vec3 vertex, float fade) {
	vec2 cell = floor(center.xz / grid_step + 0.5) + vertex.xz;
	vec2 world = cell * grid_step;
	if (fade <= 0.0) { return center; }
	ivec2 dims = textureSize(heights, 0);
	ivec2 at = clamp(ivec2(cell) + dims / 2, ivec2(0), dims - ivec2(1));
	float h = texelFetch(heights, at, 0).r;
	return vec3(world.x, h + 0.032, world.y);
}
