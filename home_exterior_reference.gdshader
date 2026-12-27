shader_type canvas_item;
render_mode unshaded;

uniform bool raining = false;

float cell_seed(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * vec2(1586.0, 992.0);
	vec4 art = texture(TEXTURE, UV);
	vec3 neighbors = (texture(TEXTURE,UV+vec2(TEXTURE_PIXEL_SIZE.x,0.0)).rgb
	               + texture(TEXTURE,UV-vec2(TEXTURE_PIXEL_SIZE.x,0.0)).rgb
	               + texture(TEXTURE,UV+vec2(0.0,TEXTURE_PIXEL_SIZE.y)).rgb
	               + texture(TEXTURE,UV-vec2(0.0,TEXTURE_PIXEL_SIZE.y)).rgb)*0.25;
	art.rgb = clamp(art.rgb+clamp((art.rgb-neighbors)*0.46,vec3(-0.032),vec3(0.032)),0.0,1.0);
	float gate_edge = min(min(px.x-822.0,943.0-px.x),min(px.y-821.0,865.0-px.y));
	vec3 gap_sand = texture(TEXTURE,(px+vec2(165.0,58.0))/vec2(1586.0,992.0)).rgb;
	float post_shadow = 1.0 - 0.12 * (1.0-smoothstep(0.0,17.0,min(px.x-822.0,943.0-px.x)));
	art.rgb = mix(art.rgb,gap_sand*post_shadow,smoothstep(-1.0,4.0,gate_edge));
	// The ground, buildings and vegetation are the supplied image. The opening
	// below exposes the playable soil and its crop state.
	float bed_edge = min(min(px.x-600.0,1129.0-px.x), min(px.y-532.0,825.0-px.y));
	float cutout = 1.0 - smoothstep(0.0, 4.0, bed_edge);
	float water = smoothstep(0.09,0.24,art.b-art.r) * (1.0-smoothstep(505.0,540.0,px.x));
	float side_border = min(px.x,1586.0-px.x);
	float vertical_border = min(px.y,992.0-px.y);
	// Feather only the exposed sand. Solid silhouettes reach much closer to the edge.
	float sand = smoothstep(0.72,0.89,art.r)*smoothstep(0.48,0.65,art.g)
		*smoothstep(0.19,0.33,art.r-art.b);
	float drift = 16.0*sin(px.x*0.026+px.y*0.017)+10.0*sin(px.y*0.058-px.x*0.012);
	float feather = mix(9.0,125.0+drift,sand);
	float bank = 1.0-smoothstep(473.0,525.0,px.x);
	float bank_join = mix(42.0,18.0,water);
	float edge_fade = smoothstep(0.0,feather,side_border)
		*smoothstep(0.0,mix(feather,bank_join,bank),vertical_border);
	if (raining) {
		vec2 grid = px/32.0;
		grid.x += cell_seed(vec2(floor(grid.y), 6.2));
		vec2 cell = floor(grid);
		float seed = cell_seed(cell);
		vec2 center = vec2(0.32+0.36*seed,0.24+0.52*cell_seed(cell+12.2));
		float age = fract(TIME*(0.85+0.23*seed)+seed*6.0);
		float d = length((fract(grid)-center)*vec2(1.0,1.7));
		float ring = 1.0-smoothstep(0.008,0.042,abs(d-mix(0.03,0.28,age)));
		art.rgb = mix(art.rgb,vec3(0.84,0.95,1.0),ring*sin(age*PI)*water*step(0.23,seed)*0.44);
	}
	COLOR = vec4(art.rgb,art.a * cutout * edge_fade);
}
