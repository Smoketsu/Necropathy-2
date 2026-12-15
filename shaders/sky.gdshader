// Sky: each stage's sky (GDD §15.0 "Atmosphere and a finished world"): a gradient from the fog
// colour at the horizon (so the fogged rim meets it seamlessly) through a mid band to the zenith,
// a moon or sun disc with a halo, optional stars, slow cloud / smoke bands and light shafts from
// the disc, an optional vortex of cloud round the zenith and lightning flashes (Act II). No textures, no screen read; the cheap gradient alone in the radiance pass.
shader_type sky;

// Fog colour = the horizon and everything below it.
uniform vec3 horizon_color : source_color;
// The sky about 20° up.
uniform vec3 mid_color : source_color;
// The sky straight up.
uniform vec3 zenith_color : source_color;
// The disc colour (alpha = strength, 0..1).
uniform vec4 body_color : source_color;
// The halo colour (alpha = strength, 0..1).
uniform vec4 glow_color : source_color;
// Unit direction toward the disc's centre.
uniform vec3 body_dir = vec3(0.0, 0.3, -1.0);
// Angular radius of the disc, rad.
uniform float body_size = 0.04;
// Star strength, 0..1.
uniform float stars = 0.0;
// Cloud / smoke band colour (alpha = strength, 0..1).
uniform vec4 cloud_color : source_color;
// Elevation (sine) above which the clouds fade out, 0..1.
uniform float cloud_height = 0.5;
// Light shaft strength, 0..1.
uniform float shafts = 0.0;
// Lightning flash now, 0..1 (set every frame by Atmosphere; 0 = none).
uniform float flash = 0.0;
// Strength of the vortex: cloud arms spiralling round the zenith in cloud_color, 0..1 (0 = none).
uniform float vortex = 0.0;

// A stable 0..1 value per integer cell (sine-free, holds on weak GPUs).
float hash2(vec2 c) {
	vec3 p3 = fract(vec3(c.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise, 0..1.
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float e = EYEDIR.y;  // sine of the elevation
	vec3 col = horizon_color;
	if (e > 0.0) {
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.34, e));
		col = mix(col, zenith_color, smoothstep(0.25, 1.0, e));
	}
	if (!AT_CUBEMAP_PASS && e > -0.05) {
		float d = acos(clamp(dot(EYEDIR, body_dir), -1.0, 1.0));  // angle from the disc, rad
		// Clouds: a flat layer projected on the sky (no azimuth seam), stretched along x into bands.
		vec2 cp = EYEDIR.xz / (e + 0.12);
		float band = vnoise(vec2(cp.x * 1.2 + TIME * 0.01, cp.y * 4.0)) * 0.65 + vnoise(vec2(cp.x * 3.1 - TIME * 0.015, cp.y * 9.0 + 5.0)) * 0.35;
		float cl = smoothstep(0.5, 0.75, band) * (1.0 - smoothstep(cloud_height * 0.3, cloud_height, e)) * smoothstep(0.0, 0.06, e) * cloud_color.a;
		// Stars: a sparse hashed field on 3D cells of the direction, faint near the horizon.
		if (stars > 0.0 && e > 0.0) {
			vec3 sc = floor(EYEDIR * 220.0);
			float h = hash2(sc.xy + sc.z * 37.0);
			float s = step(0.996, h) * (0.4 + 0.6 * hash2(sc.zx + 7.0));
			col += vec3(s) * stars * smoothstep(0.05, 0.35, e) * (1.0 - cl);
		}
		// The halo and the disc (a cloud band passes in front of both).
		float glow = exp(-d * 9.0) * 0.8 + exp(-d * 2.2) * 0.25;
		col += glow_color.rgb * glow_color.a * glow * (1.0 - cl * 0.6);
		// Shafts: soft rays radiating from the disc.
		if (shafts > 0.0) {
			vec3 side = normalize(cross(body_dir, vec3(0.0, 1.0, 0.0)));
			vec3 up = cross(side, body_dir);
			vec2 rd = normalize(vec2(dot(EYEDIR, side), dot(EYEDIR, up)) + 1e-5);  // direction around the disc (periodic: no seam)
			float ray = vnoise(rd * 6.0 + vec2(TIME * 0.05, 0.0)) * vnoise(rd * 14.0 + 3.0);
			col += glow_color.rgb * smoothstep(0.2, 0.7, ray) * ray * exp(-d * 2.4) * shafts * smoothstep(-0.02, 0.1, e);
		}
		col = mix(col, cloud_color.rgb, cl);
		// The vortex: a spiral of cloud arms turning round the zenith, its eye dark (the Maelstrom).
		if (vortex > 0.0 && e > 0.0) {
			float ang = atan(EYEDIR.x, EYEDIR.z) + (1.0 - e) * 7.0 - TIME * 0.12;
			float rr = 1.0 - e;
			vec2 sp = vec2(cos(ang), sin(ang)) * (1.5 + rr * 5.0);
			float arms = 0.5 + 0.5 * sin(ang * 3.0 + rr * 4.0) * 0.6 + (vnoise(sp * 1.7) - 0.5) * 0.8;
			float vk = smoothstep(0.45, 0.85, arms) * smoothstep(0.02, 0.2, e) * (1.0 - smoothstep(0.75, 1.0, e)) * vortex;
			col = mix(col, cloud_color.rgb * (0.8 + 0.6 * rr), vk);
			col = mix(col, zenith_color, smoothstep(0.82, 0.97, e) * vortex);
		}
		// Lightning: the whole sky lights for a moment, brightest overhead.
		col += vec3(0.75, 0.82, 1.0) * flash * (0.35 + 0.65 * smoothstep(0.0, 0.5, e));
		float disc = 1.0 - smoothstep(body_size * 0.88, body_size, d);
		col = mix(col, body_color.rgb, disc * body_color.a * (1.0 - cl * 0.7));
	}
	COLOR = col;
}
