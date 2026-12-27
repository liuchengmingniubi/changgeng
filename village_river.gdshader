shader_type canvas_item;
render_mode unshaded;

uniform bool painted_surface = false;
uniform bool raining = false;
uniform bool illustrated_banks = false;

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float crest(float distance_to_ring, float width) {
	return 1.0 - smoothstep(0.0, width, abs(distance_to_ring));
}

float ripples(vec2 water_position, bool rain) {
	vec2 grid = water_position / (rain ? 21.0 : 42.0);
	if (rain) {
		grid.x += hash_cell(vec2(floor(grid.y), 9.7));
	}
	vec2 cell = floor(grid);
	float seed = hash_cell(cell);
	vec2 jitter = rain ? vec2(0.36, 0.60) : vec2(0.26);
	vec2 center = vec2(0.5) + jitter * (vec2(seed, hash_cell(cell + 12.3)) - 0.5);
	vec2 offset = (fract(grid) - center) * vec2(1.0, 1.75);
	float d = length(offset);
	if (rain) {
		float age = fract(TIME * (0.72 + seed * 0.28) + seed * 7.3);
		float radius = mix(0.035, 0.22 + 0.06 * seed, age);
		float rings = crest(d - radius, 0.040);
		rings += 0.36 * smoothstep(0.12, 0.29, age) * crest(d - radius + 0.08, 0.035);
		float splash = (1.0 - smoothstep(0.01, 0.068, d)) * (1.0 - smoothstep(0.02, 0.13, age));
		return (rings * sin(age * PI) * 0.75 + splash) * step(0.27, seed);
	}
	float arcs = crest(d - 0.20, 0.027) + 0.48 * crest(d - 0.28, 0.022);
	float crescent = smoothstep(-0.19, 0.14, offset.y + offset.x * (seed - 0.6));
	return arcs * crescent * smoothstep(0.77, 0.93, seed) * 0.43;
}

vec4 simple_river(vec3 painted, vec2 uv) {
	float edge = min(uv.x, 1.0 - uv.x);
	float side = step(0.5, uv.x);

	vec3 water = painted_surface ? painted : vec3(0.06, 0.42, 0.54);

	float shallow = 1.0 - smoothstep(0.006, 0.21, edge);
	water = mix(water, vec3(0.57, 0.72, 0.61), shallow * 0.46);
	float bank_wave = 0.018 + 0.007 * sin(uv.y * 21.0 + side * 3.8);
	float broken = smoothstep(0.16, 0.84, sin(uv.y * 18.0 + side * 7.3) * sin(uv.y * 41.0 - side));
	float bank_glint = crest(edge - bank_wave, 0.008) * broken;
	water = mix(water, vec3(0.81, 0.92, 0.86), bank_glint * 0.48);

	if (raining) {
		water = mix(water, vec3(0.12, 0.23, 0.30), 0.25);
	}
	float ripple = ripples(uv * vec2(164.0, 156.0), raining) * smoothstep(0.017, 0.08, edge);
	water = mix(water, vec3(0.83, 0.95, 0.99), clamp(ripple * 0.55, 0.0, 1.0));
	return vec4(water, smoothstep(0.0, 0.032, edge));
}

vec4 detailed_river(vec4 art, vec2 uv) {
	float edge = min(uv.x, 1.0 - uv.x);
	float bank_fade = smoothstep(0.113, 0.177, edge);
	// Restrict ripples to blue water, including between the shallow rocks.
	float water_mask = smoothstep(0.08, 0.23, art.b - art.r) * smoothstep(0.17, 0.25, edge);
	float ripple = ripples(uv * vec2(249.0, 156.0), raining) * water_mask;
	if (raining) {
		art.rgb = mix(art.rgb, vec3(0.12, 0.23, 0.30), water_mask * 0.23);
	}
	art.rgb = mix(art.rgb, vec3(0.83, 0.95, 0.99), clamp(ripple * 0.55, 0.0, 1.0));
	return vec4(art.rgb, art.a * bank_fade);
}

void fragment() {
	// These UVs are fixed to the river, with no time-based texture movement.
	float along = illustrated_banks ? UV.y * 0.405 + 0.20 : UV.y * 0.43 + 0.18;
	float mirrored = 1.0 - abs(fract(along * 0.5) * 2.0 - 1.0);
	float across = illustrated_banks ? UV.x : 0.18 + 0.64 * UV.x + 0.06 * sin(UV.y * 0.85);
	vec4 painted = texture(TEXTURE, vec2(across, mirrored));
	COLOR = illustrated_banks ? detailed_river(painted, UV) : simple_river(painted.rgb, UV);
}
