shader_type canvas_item;
// LoadingScreen's bar: a glass tube filling with beer, a foam head at the front. `progress` is set straight on the
// RenderingServer, so it moves even while the town is being built on the main thread.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 size = vec2(640.0, 26.0);

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = UV * size;
	float d = box(p - size * 0.5, size * 0.5 - 1.0, 5.0);
	float inner = box(p - size * 0.5, size * 0.5 - 4.0, 3.0);
	vec3 col = vec3(0.17, 0.10, 0.07);          // rim
	if (inner < 0.0) {
		col = vec3(0.10, 0.065, 0.05);          // empty glass
		float edge = 4.0 + (size.x - 8.0) * progress;
		float foam = 12.0 + 2.5 * sin(p.y * 0.8) + 1.5 * sin(p.y * 2.1 + 1.0);
		if (p.x < edge) {
			col = mix(vec3(0.95, 0.66, 0.20), vec3(0.78, 0.42, 0.10), UV.y);
			vec2 cell = floor(p / 13.0);            // bubbles
			vec2 c = (cell + 0.25 + 0.5 * vec2(hash(cell), hash(cell + 7.0))) * 13.0;
			col = mix(col, vec3(1.0, 0.86, 0.5), 0.6 * step(length(p - c), 1.0 + 1.3 * hash(cell + 3.0)));
			col = mix(col, vec3(1.0, 0.96, 0.86), smoothstep(edge - foam - 1.0, edge - foam + 1.0, p.x));
		}
		col += 0.10 * (1.0 - smoothstep(5.0, 9.0, p.y)); // shine along the top
	}
	COLOR = vec4(col, COLOR.a * (1.0 - smoothstep(-1.0, 0.5, d))); // COLOR.a: fades with the screen
}
