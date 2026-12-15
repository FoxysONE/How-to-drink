shader_type sky;
// Painted western sky (warm look, DayNight drives every uniform): three-stop gradient, soft sun halo,
// flat two-tone clouds on a sky ceiling. No TIME: DayNight drives the drift.

uniform vec3 top_color : source_color = vec3(0.9, 0.55, 0.2);
uniform vec3 mid_color : source_color = vec3(0.96, 0.66, 0.25);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.78, 0.38);
uniform vec3 ground_color : source_color = vec3(0.85, 0.6, 0.38);
uniform vec3 sun_color : source_color = vec3(1.0, 0.7, 0.35);
uniform vec3 sun_dir = vec3(0.0, 0.2, -1.0);
uniform float sun_glow = 1.0;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.82, 0.48);
uniform vec3 cloud_shade : source_color = vec3(0.85, 0.42, 0.17);
uniform float cloud_amount = 0.5;
uniform vec2 cloud_offset = vec2(0.0); // wind drift, advanced by DayNight

// sin-free hash (Dave Hoskins): sin() of large arguments is imprecise on GPUs and cut the clouds
// along the noise grid into straight seams
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

// three octaves: soft, large cloud shapes
float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.57;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.01 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 sd_n = normalize(sun_dir);
	float sd = max(dot(d, sd_n), 0.0);
	vec3 col;
	if (d.y >= 0.0) {
		float t = pow(d.y, 0.55);
		col = mix(horizon_color, mid_color, smoothstep(0.0, 0.32, t));
		col = mix(col, top_color, smoothstep(0.3, 0.9, t));
		// the side of the sky facing the sun burns warmer
		col = mix(col, horizon_color, pow(sd, 3.0) * 0.35 * (1.0 - smoothstep(0.0, 0.6, d.y)));
		// clouds on a flat ceiling: true plane projection (uv = xz / y) so shapes keep their proportions and
		// shrink with perspective. Low-frequency noise only (big calm shapes, no shredded bits); two flat
		// tones: cloud_lit core, cloud_shade rim, slightly more lit on the sun side.
		vec2 uv = d.xz / max(d.y, 0.08) * 0.42 + cloud_offset;
		vec2 warp = vec2(fbm3(uv * 0.5 + vec2(7.0, 2.0)), fbm3(uv * 0.5 + vec2(1.0, 9.0)));
		float n = fbm3(uv + warp * 0.6);
		float th = 0.53 - cloud_amount * 0.16;
		float band = smoothstep(0.1, 0.24, d.y) * (1.0 - smoothstep(0.75, 0.98, d.y));
		float edge = 0.035 + 0.03 * clamp(0.2 / d.y - 1.0, 0.0, 2.0); // softer near the horizon: no stair-stepping
		float c = smoothstep(th, th + edge, n) * band;
		float tone = smoothstep(th + 0.06, th + 0.09, n + sd * 0.05);
		vec3 cc = mix(cloud_shade, cloud_lit, tone);
		col = mix(col, cc, c * 0.85);
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, 0.06, -d.y));
	}
	// low sun: 1 on the horizon, 0 once it is 17 deg up or down (sunset drama, afterglow)
	float low = 1.0 - smoothstep(0.0, 0.3, abs(sd_n.y));
	// a band of fire along the horizon under the sun, lasting into dusk after the disc has gone
	vec2 az = normalize(d.xz + vec2(1e-5)) ;
	float face = max(dot(az, normalize(sd_n.xz + vec2(1e-5))), 0.0);
	// low-sun light is tinted deep orange: adding plain sun colour washed the sky to cream under the filmic tonemap
	vec3 fire = mix(sun_color, sun_color * vec3(1.0, 0.55, 0.18), low);
	col = mix(col, col * vec3(1.08, 0.78, 0.5), low * 0.55 * (1.0 - smoothstep(0.0, 0.7, d.y)) * sun_glow);
	col += fire * pow(face, 6.0) * (1.0 - smoothstep(0.0, 0.22, abs(d.y))) * low * 0.5 * sun_glow;
	col += fire * (pow(sd, 8.0) * (0.28 - 0.18 * low) + pow(sd, 90.0) * 0.45) * sun_glow;
	// the disc: a huge poster sun when low (western sunset down Main Street), small at noon; the horizon
	// and the mesas cut it, so it sinks instead of fading
	float r = mix(0.03, 0.21, low * low);
	float ang = acos(clamp(dot(d, sd_n), -1.0, 1.0));
	col += fire * (1.0 - smoothstep(r, r * 2.2, ang)) * 0.35 * low * sun_glow; // corona hugging the rim
	float disc = 1.0 - smoothstep(r * 0.985, r, ang);
	disc *= smoothstep(-0.002, 0.002, d.y);
	// flat yellow core, warming to orange at the rim and at the bottom (poster look). HDR values: the
	// filmic tonemap (white 2.6) turns a plain 1.0 yellow into pale cream
	vec3 core = mix(sun_color * 1.5 + vec3(0.25), vec3(2.3, 1.75, 0.22), low);
	vec3 rim = mix(core, vec3(2.3, 0.95, 0.12), low);
	vec3 disc_col = mix(core, rim, smoothstep(0.55, 1.0, ang / r) * 0.6 + clamp((sd_n.y - d.y) / r, 0.0, 1.0) * 0.4);
	col = mix(col, disc_col, disc * min(sun_glow * 2.0, 1.0));
	// long flat streaks low over the horizon, drawn over the sun like a western poster; their underside
	// catches gold when the sun is low. Azimuth noise sampled twice with opposite seams and crossfaded.
	float sband = smoothstep(0.012, 0.04, d.y) * (1.0 - smoothstep(0.15, 0.26, d.y));
	if (sband > 0.0) {
		float a1 = atan(d.z, d.x);
		float a2 = atan(-d.z, -d.x);
		float w = 0.5 + 0.5 * cos(a1); // zero on a1's seam, one on a2's
		vec2 o = vec2(cloud_offset.x * 40.0, 0.0);
		float n1 = mix(fbm3(vec2(a2 * 2.2, d.y * 26.0) + o), fbm3(vec2(a1 * 2.2 + 31.0, d.y * 26.0) + o), w);
		float y2 = d.y - 0.012;
		float n2 = mix(fbm3(vec2(a2 * 2.2, y2 * 26.0) + o), fbm3(vec2(a1 * 2.2 + 31.0, y2 * 26.0) + o), w);
		float sth = 0.6 - 0.1 * cloud_amount;
		float sc = smoothstep(sth, sth + 0.025, n1) * sband;
		float under = sc * (1.0 - smoothstep(sth, sth + 0.025, n2)); // cloud here, open sky just below
		vec3 scol = mix(cloud_shade, cloud_lit * (1.0 + 0.5 * low), max(under, 0.2) * (0.4 + 0.6 * max(low, face * 0.5)));
		col = mix(col, scol, sc * 0.9);
	}
	COLOR = col;
}
