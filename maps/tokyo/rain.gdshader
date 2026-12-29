shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D roof_height : filter_nearest, repeat_disable;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	// A 1 m coverage lookup clips drops inside real roofs even while the
	// observer is outside looking through a shop entrance.
	float top = textureLod(roof_height, p.xz / 1024.0 + 0.5, 0.0).r * 32.0;
	if (p.y < top + 0.14) VERTEX = vec3(0.0);
}
void fragment() {
	ALBEDO=vec3(0.61,0.77,1.0);
	ALPHA=0.35;
}
