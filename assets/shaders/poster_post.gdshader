shader_type canvas_item;
// Poster grade over the 3D view (DayNight drives it; the HUD sits on higher layers): heat haze along the
// horizon, a light posterize, warm vignette and film grain.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float shimmer = 0.0;      // 0..1 heat haze (hot daytime, outdoors)
uniform float horizon_y = 0.5;    // screen-uv height of the horizon
uniform float time_s = 0.0;
uniform float poster_levels = 20.0;
uniform float poster_mix = 0.3;
uniform float vignette = 0.32;
uniform vec3 vignette_color : source_color = vec3(0.16, 0.06, 0.03);
uniform float grain = 0.03;
uniform float sharpen = 0.0;      // Ultra: edges and textures a little crisper

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = shimmer * (1.0 - smoothstep(0.0, 0.045, abs(uv.y - horizon_y)));
	uv.x += band * 0.0016 * sin(uv.y * 320.0 + time_s * 6.0);
	uv.y += band * 0.0008 * sin(uv.x * 170.0 - time_s * 4.3);
	vec3 c = textureLod(screen_tex, uv, 0.0).rgb;
	if (sharpen > 0.0) {
		vec2 px = SCREEN_PIXEL_SIZE;
		vec3 n = textureLod(screen_tex, uv + vec2(px.x, 0.0), 0.0).rgb, s = textureLod(screen_tex, uv - vec2(px.x, 0.0), 0.0).rgb;
		vec3 e = textureLod(screen_tex, uv + vec2(0.0, px.y), 0.0).rgb, w = textureLod(screen_tex, uv - vec2(0.0, px.y), 0.0).rgb;
		vec3 lo = min(c, min(min(n, s), min(e, w))), hi = max(c, max(max(n, s), max(e, w)));
		c = clamp(c + (c - (n + s + e + w) * 0.25) * sharpen * 2.0, lo, hi); // clamped: no halos
	}
	float g = hash(floor(FRAGCOORD.xy) + floor(time_s * 24.0) * vec2(37.0, 17.0)) - 0.5;
	// posterize after a dither from the grain: flat poster steps without hard banding in the sky
	vec3 p = floor(c * poster_levels + 0.5 + g * 0.6) / poster_levels;
	c = mix(c, p, poster_mix);
	vec2 q = (SCREEN_UV - 0.5) * vec2(1.0, 0.82);
	c = mix(c, c * vignette_color * 2.0, vignette * smoothstep(0.3, 0.78, length(q)));
	c += g * grain;
	COLOR = vec4(c, 1.0);
}
