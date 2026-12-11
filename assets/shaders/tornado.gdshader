shader_type spatial;
// Tornado funnel (GDD 4.2), drawn on an open CylinderMesh (wide top, narrow foot): dusty bands that wind
// up and around the cone, ragged edges, denser at the foot. Warm-palette dust tinted by the green sky.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 dust_color : source_color = vec3(0.55, 0.5, 0.36);
uniform vec3 dark_color : source_color = vec3(0.25, 0.27, 0.2);
uniform float spin = 1.6;     // turns of the bands per second
uniform float opacity = 0.85;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// value noise that repeats every `per` cells along x: no seam where the cylinder's UV wraps
float noise(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, per);
	float x1 = mod(i.x + 1.0, per);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), u.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), u.x), u.y);
}

void fragment() {
	// UV.x goes around the cylinder (wraps), UV.y from top (0) to foot (1)
	float a = UV.x * 6.0 + UV.y * 2.5 - TIME * spin;
	float bands = noise(vec2(a * 2.0, UV.y * 9.0 - TIME * 0.7), 12.0) * 0.65 + noise(vec2(a * 5.0, UV.y * 22.0), 30.0) * 0.35;
	float streak = smoothstep(0.35, 0.75, bands);
	float body = mix(0.45, 1.0, streak);
	float top_fade = smoothstep(0.0, 0.18, UV.y);
	float foot = smoothstep(0.55, 1.0, UV.y);
	ALBEDO = mix(dust_color, dark_color, (1.0 - streak) * 0.6 + foot * 0.25);
	ALPHA = clamp(body * top_fade * opacity * mix(0.7, 1.0, foot), 0.0, 1.0);
}
