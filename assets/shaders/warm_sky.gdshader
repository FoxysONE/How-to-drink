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
	col += sun_color * (pow(sd, 8.0) * 0.28 + pow(sd, 90.0) * 0.45) * sun_glow;
	col = mix(col, sun_color * 1.6 + vec3(0.25), smoothstep(0.99955, 0.9997, sd) * sun_glow);
	COLOR = col;
}
