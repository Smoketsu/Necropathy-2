// Fx: the view's cheap combat effects in one additive, unshaded MultiMesh (WorldFx).
// Shapes are drawn procedurally from the quad's UV, so no texture is loaded. Every
// instance is a 2 × 2 quad placed and scaled by its transform (the CPU faces it to the
// camera or lays it on the ground); its colour (alpha = strength, fade included) comes
// from the instance colour, its shape from INSTANCE_CUSTOM:
//   x  shape + 8 * spell motif (0 for ordinary effects). Shape IDs: 0 soft dot (flash, spark, puff), 1 ring (band at the rim), 2 crescent
//      (a swept arc ahead, +y), 3 streak (a trail along +x, brightest at the head),
//      4 bolt (a jagged lightning line along x, end to end; its jags from z),
//      5 beam (a straight, even line along x, end to end, with a hot core);
//      6 and 7 enemy diamond and wake, exempt from crowd dimming.
//   y  age, 0..1 of the effect's life (the crescent's sweep);
//   z  ring / crescent: band width as a share of the radius; crescent: z = inner edge;
//      bolt: the jag seed (re-jagged once mid-life);
//   w  crescent: half-angle of the arc, rad; else unused.
// Reads no screen (no screen texture, no back buffer).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Share of the life the crescent's leading edge takes to sweep across its arc (FxData.SLASH_SWEEP_SHARE).
uniform float pressure = 0.0;
uniform float sweep_share = 0.55;

// The instance's custom data, handed from vertex() to fragment().
varying vec4 cd;

void vertex() {
	cd = INSTANCE_CUSTOM;
}

// Time in seconds from WorldFx. Advancing with the view keeps the shapes still on pause.
uniform float phase_seconds = 0.0;

// Soft-edged stripe on a signed distance. Avoid filling the whole spell footprint.
float stripe(float d, float width) {
	return 1.0 - smoothstep(width*0.30, width, abs(d));
}

// Lateral profiles for trails and links. x runs from -1 at the source to +1 at the tip.
float ribbon(int spell, float evo, vec2 p, float t, float seed) {
	float x = p.x;
	float y = p.y;
	float h = x * 0.5 + 0.5;
	float taper = max(0.0, 1.0 - x*x);
	float end_fade = 1.0 - smoothstep(0.96, 1.0, abs(x));
	float d = abs(y);
	float a = 0.0;
	if (spell == 1) { // Shadow Bolt / Void Barrage. A split comet.
		float curl = (1.0-h) * (0.48 + 0.24*sin(8.0*x - t*11.0));
		a = stripe(d - curl, 0.18 + 0.32*h) * h + evo*stripe(y, 0.13)*h;
		a += 0.57 * stripe(y, 0.83)*h*h;
	} else if (spell == 2) { // Bone Spear / Ossuary Lance. Barbs converge toward the point.
		float bevel = abs(x - 0.87 + 0.72*d);
		a = stripe(y, 0.14 + 0.18*h) + stripe(bevel, 0.093)*(1.0-d);
		a += evo*stripe(x+0.06+0.44*d, 0.10)*(1.0-d);
	} else if (spell == 4) { // Orb Shield / Eclipse Ward. Short, tapered wake.
		a = stripe(d - evo*0.36*taper, 0.11+0.43*h)*h;
	} else if (spell == 5) { // Soul Chains / Chains of the Damned. Pinned, linked flashes.
		float jag = taper*0.32*(sin(7.0*x+seed) + 0.44*sin(19.0*x+seed*2.0));
		float dy = abs(y-jag);
		float link = taper*0.24*abs(sin((4.0+2.0*evo)*3.141593*h));
		a = stripe(dy-link, 0.155) + 0.33*stripe(dy, 0.55);
		a += evo*stripe(dy, 0.09);
	} else if (spell == 7) { // Death Ray / Event Horizon. Hot rail with a travelling pulse.
		float pulse = pow(max(0.0, cos(x*6.0-t*15.0)), 4.0);
		a = stripe(y, 0.19+0.08*pulse) + 0.35*stripe(y, 0.87);
		a += (0.22 + 0.43*evo)*stripe(d - 0.49-0.1*pulse, 0.096);
	} else if (spell == 11) { // Soul Siphon / Soul Rapture. Flow back toward the caster.
		float flow = sin(8.0*x+t*9.0);
		float bend = taper*(0.29*flow + 0.15*sin(3.0*x+seed*0.027));
		a = stripe(y-bend, 0.19)*(0.64+0.31*flow) + 0.23*stripe(y-bend, 0.52);
		a += evo*0.55*stripe(y+bend, 0.134);
	} else if (spell == 13) { // Undertow / Maelstrom. Crest, then foam.
		float wave = 0.26*sin(6.0*x-t*4.0)+0.11*sin(13.0*x+t*6.0);
		a = stripe(y-wave, 0.19)+0.25*stripe(y-wave+0.26, 0.37);
		a += evo*0.53*stripe(y+wave+0.44, 0.094);
	} else if (spell == 14) { // The live trip line of Killing Ground.
		a = 0.58*stripe(y, 0.24) + stripe(y, 0.46)*pow(max(0.0, cos(x*17.0-t*6.0)), 6.0);
	} else if (spell == 16) { // Bone Wall / Charnel Bastion. Connected teeth.
		float tooth = 1.0 - abs(fract((x+1.0)*(3.5+evo))*2.0-1.0);
		a = stripe(y, 0.22)+0.8*stripe(y-0.71*tooth, 0.16)+evo*0.55*stripe(y+0.58*tooth, 0.14);
	} else { // Hero's Fist / Doomsday. A thrust with trailing speed lines.
		a = stripe(d-0.52*(1.0-h), 0.10+0.16*h) + 0.52*stripe(y, 0.41)*h;
		a += evo*stripe(d-0.73, 0.09)*taper;
	}
	if (spell == 1 || spell == 2) {
		float tip = 1.0 - smoothstep(0.75, 1.0, x);
		a *= (0.10 + 0.90*tip) * smoothstep(-1.0, -0.38, x);
		a += stripe(length(vec2((x-0.86)*4.7,y)),0.53);
	}
	return a*end_fade;
}

// Rings preserve the gameplay radius. The central area stays clear for enemies.
float perimeter(int spell, float evo, vec2 p, float t, float width) {
	float r = length(p);
	float a = atan(p.y, p.x+0.00001);
	float w = clamp(width*0.46, 0.036, 0.107);
	float rim = stripe(r-1.0+w, w);
	float ink = 0.75*rim;
	if (spell == 3) { // Shadow Blast / Abyssal Detonation. Lobed shock front.
		float flare = pow(0.5+0.5*cos((6.0+evo*4.0)*a-t*3.0), 4.0);
		ink += stripe(r-0.88+0.13*flare, 0.064)*(0.44+0.49*flare);
		ink += evo*0.47*stripe(r-0.69, 0.042);
	} else if (spell == 8) { // Meteor Call / Extinction Event. Inward targeting chevrons.
		float point = max(0.0, cos((4.0+evo*2.0)*a+t*0.6));
		ink += stripe(r-0.93+0.233*pow(point, 6.0), 0.061)*point;
	} else if (spell == 9) { // Plague Cloud / Pestilence. Rolling, scalloped lip.
		ink = 0.48*rim+stripe(r-0.854-0.084*sin(a*(5.0+3.0*evo)-t*1.8), 0.086)*0.69;
	} else if (spell == 10) { // Wither / Necrotic Blight. Slowly closing thorns.
		float thorn = pow(max(0.0, cos(a*(6.0+3.0*evo)-t)), 10.0);
		ink += stripe(r-0.88+0.19*thorn, 0.053)*(0.24+thorn);
	} else if (spell == 12) { // Corpse Explosion / Grave Eruption. Broken inward shards.
		float shards = max(0.0, cos(a*(5.0+3.0*evo)+3.0*r));
		ink += stripe(r-0.77, 0.198)*shards*shards;
	} else if (spell == 13) { // Maelstrom vortex.
		ink += 0.73*stripe(sin(2.0*a+5.0*r+t*4.0), 0.35)*stripe(r-0.69, 0.29);
	} else if (spell == 14) { // Bone Mines / Killing Ground. A diamond latch.
		ink += stripe(abs(p.x)+abs(p.y)-0.55, 0.114);
		ink += evo*stripe(r-0.68, 0.069)*max(0.0, cos(a*4.0));
	} else if (spell == 17) { // Doomsday impact.
		ink += pow(max(0.0, cos(7.0*a)), 5.0)*stripe(r-0.68, 0.23);
	}
	return ink+0.12*stripe(r-0.90, 0.24);
}

// Small camera-facing cores, plus restrained washes for the few ground discs.
float glyph(int spell, float evo, vec2 p, float t) {
	float r = length(p);
	float mist = max(0.0, 1.0-r);
	if (spell == 4) {
		float crescent = stripe(length(p-vec2(0.08*sin(t*3.0),0.0))-0.62,0.133);
		return 0.56*mist*mist+crescent*(0.55+0.30*p.y)+0.47*evo*stripe(r-0.84,0.08);
	}
	if (spell == 15) { // Wheel of Eyes / Ophanim. Always-upright eye and orbiting rim.
		float lid = stripe(abs(p.y)+p.x*p.x*0.85-0.29, 0.096)*step(abs(p.x),0.62);
		float pupil = stripe(length(p*vec2(1.8,1.0)), 0.22);
		float orbit = 0.67+0.33*cos(6.0*atan(p.y,p.x+0.00001)-t*6.0);
		return lid + pupil + stripe(r-0.74,0.11)*orbit + 0.55*evo*stripe(r-0.91,0.069);
	}
	if (spell == 9) {
		float drift = sin(p.x*8.0+t*1.7)*cos(p.y*7.0-t*1.3);
		return 0.41*mist + stripe(r-0.58+0.07*drift,0.26)*(0.16+0.12*evo);
	}
	if (spell == 8 || spell == 10 || spell == 13) {
		return 0.42*mist*mist+0.18*stripe(r-0.74,0.22);
	}
	return mist*mist + 0.42*stripe(abs(p.x)+abs(p.y)*0.54,0.27);
}

float spell_light(int spell, float evo, int kind, vec2 p, vec4 data, float t) {
	if (kind == 0) { return glyph(spell,evo,p,t); }
	if (kind == 1) { return perimeter(spell,evo,p,t,data.z); }
	if (kind == 2) { // Flaming Sword / Sword at the Gate. A cutting edge and a curling wake.
		float angle = atan(p.x,p.y+0.00001);
		float lead = data.w*(2.0*clamp(data.y/sweep_share,0.0,1.0)-1.0);
		float behind = lead-angle;
		float r = length(p);
		float blade = stripe(r-0.91,0.074)+0.43*stripe(r-0.81+0.076*sin(behind*11.0-t*5.0),0.134);
		blade += evo*0.67*stripe(r-0.68,0.051);
		return blade*step(0.0,behind)*step(abs(angle),data.w)*exp(-max(behind,0.0)*0.82)*smoothstep(data.z-0.04,data.z+0.04,r);
	}
	return ribbon(spell,evo,p,t,data.z+floor(data.y*2.0)*13.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);  // x right, y ahead (the quad's +y)
	float r = length(p);
	float a = 0.0;
	int packed_id = int(cd.x + 0.5);
	int motif = packed_id / 8;
	float hot = 0.0;
	if (motif > 0) {
		int spell = (motif+1)/2;
		float evo = float((motif-1)%2);
		a = spell_light(spell,evo,packed_id%8,p,cd,phase_seconds);
		hot = 0.44*smoothstep(0.45,1.15,a);
		a *= 0.86;
	} else if (packed_id == 6) {
		// The bright outer diamond stays recognisable on a head-on shot with no trail.
		float diamond = abs(p.x) + abs(p.y);
		hot = 1.0 - smoothstep(0.12, 0.38, r);
		a = hot + 0.94 * (1.0 - smoothstep(0.035, 0.145, abs(diamond - 0.73)));
	} else if (cd.x < 0.5) {
		float k = clamp(1.0 - r, 0.0, 1.0);
		a = 1.1 * k * k + 0.7 * pow(k, 6.0);  // soft glow and a hot core
		// One quad per impact or departing soul, even in a full wave.
		if (cd.w > 1.5) {
			vec2 wisp = vec2(p.x + 0.15 * sin(5.0*p.y + cd.y*4.0), p.y);
			float taper = 0.28 * (1.0 - abs(p.y));
			a = 1.55 * (1.0 - smoothstep(0.0, taper + 0.01, abs(wisp.x))) * (1.0 - abs(p.y));
			a += 0.55 * k;
		} else if (cd.w > 0.5) {
			float flash = min(abs(p.x),abs(p.y));
			a = k*k + 1.4 * k * (1.0 - smoothstep(0.0,0.085,flash));
			hot = k * (1.0 - cd.y);
		}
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
	} else if (cd.x < 3.5 || packed_id == 7) {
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
	ALBEDO = mix(COLOR.rgb, vec3(1.0), hot);
	float fade = (packed_id == 6 || packed_id == 7) ? 0.0 : pressure;
	float soft = (packed_id % 8 == 0 || packed_id % 8 == 3) ? 0.53 : 0.25;
	ALPHA = clamp(a * COLOR.a, 0.0, 1.0) * (1.0 - soft * fade);
}

