shader_type sky;
// Painted western sky (warm look, DayNight drives every uniform): three-stop gradient, soft sun halo,
// flat two-tone streaky clouds near the horizon. No TIME: the sky only redraws when DayNight changes it.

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

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(17.0, 9.0);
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
		// streaky clouds on a flat ceiling, faded at the horizon and the zenith
		vec2 uv = d.xz / (d.y + 0.3);
		float n = fbm(uv * vec2(0.5, 1.25) + vec2(3.0, 1.0));
		float band = smoothstep(0.09, 0.2, d.y) * (1.0 - smoothstep(0.38, 0.7, d.y));
		float c = smoothstep(0.64 - cloud_amount * 0.2, 0.69 - cloud_amount * 0.2, n) * band;
		float lit = step(0.5, fbm(uv * vec2(0.5, 1.25) + vec2(3.12, 0.94)) - n + 0.5 + sd * 0.3);
		vec3 cc = mix(cloud_shade, cloud_lit, lit);
		col = mix(col, cc, c * 0.85);
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, 0.06, -d.y));
	}
	col += sun_color * (pow(sd, 8.0) * 0.28 + pow(sd, 90.0) * 0.45) * sun_glow;
	col = mix(col, sun_color * 1.6 + vec3(0.25), smoothstep(0.99955, 0.9997, sd) * sun_glow);
	COLOR = col;
}
