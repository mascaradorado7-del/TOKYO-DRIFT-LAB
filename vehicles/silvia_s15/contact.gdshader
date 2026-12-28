shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float strength = 1.;
void fragment() {
	vec2 p = abs((UV - 0.5)*vec2(3.6,6.4));
	vec2 q = max(vec2(0.), p - vec2(.5,1.7));
	float shade = 0.82 * exp(-5.0*dot(q,q));
	vec2 foot = (p-vec2(.735,1.263))*vec2(4.0,2.5);
	shade += 0.8 * exp(-dot(foot,foot));
	ALBEDO = vec3(.02,.025,.032);
	ALPHA = min(shade,.965) * strength;
}
