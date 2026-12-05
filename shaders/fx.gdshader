// Fx: the view's cheap combat effects in one additive, unshaded MultiMesh (WorldFx).
// Shapes are drawn procedurally from the quad's UV, so no texture is loaded. Every
// instance is a 2 × 2 quad placed and scaled by its transform (the CPU faces it to the
// camera or lays it on the ground); its colour (alpha = strength, fade included) comes
// from the instance colour, its shape from INSTANCE_CUSTOM:
//   x  shape: 0 soft dot (flash, spark, puff), 1 ring (band at the rim), 2 crescent
//      (a swept arc ahead, +y), 3 streak (a trail along +x, brightest at the head),
//      4 bolt (a jagged lightning line along x, end to end; its jags from z),
//      5 beam (a straight, even line along x, end to end, with a hot core);
//   y  age, 0..1 of the effect's life (the crescent's sweep);
//   z  ring / crescent: band width as a share of the radius; crescent: z = inner edge;
//      bolt: the jag seed (re-jagged once mid-life);
//   w  crescent: half-angle of the arc, rad; else unused.
// Reads no screen (no screen texture, no back buffer).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Share of the life the crescent's leading edge takes to sweep across its arc (FxData.SLASH_SWEEP_SHARE).
uniform float sweep_share = 0.55;

// The instance's custom data, handed from vertex() to fragment().
varying vec4 cd;

void vertex() {
	cd = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // x right, y ahead (the quad's +y)
	float r = length(p);
	float a = 0.0;
	if (cd.x < 0.5) {
		float k = clamp(1.0 - r, 0.0, 1.0);
		a = 1.1 * k * k + 0.7 * pow(k, 6.0);  // soft glow and a hot core
	} else if (cd.x < 1.5) {
		float w = max(cd.z, 0.01);
		a = 1.0 - smoothstep(0.0, w, abs(r - (1.0 - w)));
	} else if (cd.x < 2.5) {
		float half_arc = cd.w;
		float ang = atan(p.x, p.y);  // 0 straight ahead, + to the right
		float lead = -half_arc + 2.0 * half_arc * clamp(cd.y / sweep_share, 0.0, 1.0);
		float behind = lead - ang;  // how far this point trails the leading edge, rad
		float band = smoothstep(cd.z, cd.z + 0.12, r) * (1.0 - smoothstep(0.88, 1.0, r));
		float trail = behind < 0.0 ? 0.0 : exp(-behind * 1.6);
		float edge = 0.55 + 0.45 * smoothstep(cd.z, 1.0, r);  // brightest at the blade's outer edge
		a = band * trail * edge * step(abs(ang), half_arc);
	} else if (cd.x < 3.5) {
		float head = clamp(p.x * 0.5 + 0.5, 0.0, 1.0);  // 0 at the tail, 1 at the head
		float across = 1.0 - smoothstep(0.0, 1.0, abs(p.y));
		a = across * head * head * (1.0 - smoothstep(0.85, 1.0, p.x));
	} else if (cd.x > 4.5) {
		float dy = abs(p.y);
		a = (1.2 * (1.0 - smoothstep(0.12, 0.3, dy)) + 0.5 * exp(-dy * 4.0)) * (1.0 - smoothstep(0.92, 1.0, abs(p.x)));
	} else {
		float s = cd.z + floor(cd.y * 2.0) * 13.0;  // a new jag pattern halfway through
		float x = p.x;
		float taper = 1.0 - x * x;  // pinned at both ends
		float yc = taper * 0.6 * (0.5 * sin(x * 9.0 + s * 1.7) + 0.3 * sin(x * 23.0 + s * 4.1) + 0.2 * sin(x * 47.0 + s * 7.3));
		float dy = abs(p.y - yc);
		float core = 1.0 - smoothstep(0.06, 0.16, dy);
		float glow = 0.45 * exp(-dy * 5.0);
		a = (1.3 * core + glow) * (1.0 - smoothstep(0.94, 1.0, abs(x)));
	}
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(a * COLOR.a, 0.0, 1.0);
}
