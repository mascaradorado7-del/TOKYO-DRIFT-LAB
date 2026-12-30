shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float strength = 1.;
void fragment() {
	vec2 p = abs((UV - 0.5)*vec2(3.6,6.4));
	vec2 q = max(vec2(0.), p - vec2(.38,.97));
	float shade = 0.71 * exp(-4.5*dot(q,q));
	vec2 foot = (p-vec2(.735,1.263))*vec2(5.1,3.9);
	shade += 0.8 * exp(-dot(foot,foot));
	ALBEDO = vec3(.02,.025,.032);
	ALPHA = min(shade,.91) * strength * (1. - smoothstep(1.46,2.03,p.y));
}
