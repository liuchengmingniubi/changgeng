shader_type canvas_item;
render_mode unshaded;

float cell_random(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rain_streaks(vec2 point, vec2 spacing, float speed, float thickness, float length_px) {
	vec2 tilted = vec2(point.x + point.y * 0.23, point.y - TIME * speed);
	vec2 cell = floor(tilted / spacing);
	vec2 local = fract(tilted / spacing) * spacing;
	float seed = cell_random(cell);
	float x = mix(3.0, spacing.x - 3.0, seed);
	float y = mix(length_px, spacing.y - length_px, cell_random(cell + 14.2));
	float distance_x = abs(local.x - x);
	float distance_y = (local.y - y) / length_px;
	float width = 1.0 - smoothstep(0.15, thickness, distance_x);
	float trail = smoothstep(-1.0, 0.25, distance_y) * (1.0 - smoothstep(0.37, 1.0, distance_y));
	return width * trail * smoothstep(0.08, 0.68, seed);
}

void fragment() {
	vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float fine = rain_streaks(pixel, vec2(26.0, 61.0), 520.0, 0.9, 10.0);
	float near_rain = rain_streaks(pixel + vec2(64.0, 18.0), vec2(61.0, 87.0), 830.0, 1.25, 16.0);
	float rain = clamp(fine * 0.29 + near_rain * 0.42, 0.0, 0.54);
	float haze = mix(0.25, 0.15, SCREEN_UV.y);
	vec3 cloud_color = vec3(0.29, 0.39, 0.50);
	vec3 streak_color = vec3(0.75, 0.86, 0.95);
	float alpha = haze * (1.0 - rain) + rain;
	COLOR = vec4((cloud_color * haze * (1.0 - rain) + streak_color * rain) / alpha, alpha);
}
