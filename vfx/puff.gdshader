shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*s,0.0),
		vec4(INV_VIEW_MATRIX[1].xyz*s,0.0),vec4(INV_VIEW_MATRIX[2].xyz*s,0.0),MODEL_MATRIX[3]);
}
void fragment() {
	vec2 q = UV*2.0-1.0;
	float fade = max(0.0,1.0-dot(q,q));
	float ripple = 0.82+0.18*sin(7.0*q.x+sin(10.0*q.y))*sin(11.0*q.y-4.0*q.x);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a*fade*fade*ripple;
}
