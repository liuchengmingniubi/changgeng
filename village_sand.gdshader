shader_type canvas_item;
render_mode unshaded;

// A fixed village-space canvas. Each texel in the small lookup texture holds
// three independent random values. Linear sampling also joins the tile edges.
uniform vec2 extent;
uniform vec2 origin;

void fragment() {
	vec2 p = origin + UV * extent;
	vec2 wind = vec2(p.x - 0.33*p.y,p.y + 0.33*p.x);
	vec3 dune = texture(TEXTURE, wind / vec2(41700.0,19400.0)).rgb - 0.5;
	vec3 swirl = texture(TEXTURE, (wind + dune.xy * 79.0) / vec2(9370.0,4550.0)).rgb - 0.5;
	vec2 stroke = wind + vec2(swirl.x*5.0,swirl.y*4.0 + dune.y*23.0);
	vec3 grain = texture(TEXTURE, stroke / vec2(1830.0,481.0)).rgb - 0.5;
	vec3 chips = texture(TEXTURE, (p + grain.xy * 2.0) / vec2(435.0,292.0)).rgb - 0.5;
	vec3 grit = texture(TEXTURE, p / 128.0).rgb - 0.5;
	// Broken lee slopes, fine facets and occasional flecks of mica.
	float ridge = swirl.x * 0.081 + swirl.z * 0.048 + grain.x * 0.057;
	float shade = dune.x * 0.056 + ridge + chips.y*0.036 + grit.x*0.022;
	shade += floor((grain.z+chips.x*0.35)*5.0)*0.006;
	shade += smoothstep(0.36,0.49,grit.b)*0.072 - smoothstep(0.36,0.48,grit.g)*0.070;
	vec2 drift = vec2(stroke.x, stroke.y+swirl.z*6.0+grain.r);
	float ripple = texture(TEXTURE,drift / vec2(3840.0,997.0)).r;
	shade += (smoothstep(0.35,0.78,ripple)-0.5)*0.050;
	float apricot = smoothstep(-0.42,0.43,dune.z + swirl.b*0.38);
	vec3 sand = mix(vec3(0.984,0.768,0.463),vec3(0.949,0.681,0.359),apricot);
	COLOR = vec4(sand + shade*vec3(0.80,1.04,1.16),1.0);
}
