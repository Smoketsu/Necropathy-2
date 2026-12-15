// Ground and luminous core use the same phase even when the camera moves.
uniform vec3 glow : source_color;
float pulse(vec3 center, float t) {
	float phase = dot(center.xz, vec2(0.87,0.53));
	return 0.9 + 0.065 * sin(t * 3.6 + phase) + 0.035 * sin(t * 8.4 - phase * 0.7);
}
