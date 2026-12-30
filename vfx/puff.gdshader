shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform sampler2D turbulence : repeat_enable,filter_linear_mipmap;
varying vec2 sample_uv;
varying float clearance;
void vertex() {
	float age=clamp(INSTANCE_CUSTOM.x,0.,1.);
	float seed=INSTANCE_CUSTOM.y;
	float radius=length(MODEL_MATRIX[0].xyz);
	// Cover some of the swept path on fast slides, in the actual camera
	// projection. Head-on motion must not stretch the cloud sideways.
	vec2 trail=(VIEW_MATRIX*vec4((INSTANCE_CUSTOM.z-.5)*4.,0.,(INSTANCE_CUSTOM.w-.5)*4.,0.)).xy;
	float span=length(trail);
	if (span>.002) {
		vec2 axis=trail/span;
		VERTEX.xy+=axis*(dot(VERTEX.xy,axis)-.22)*span*(1.-age)/radius;
	}
	// Fade into the contact surface without a depth-copy pass on mobile.
	clearance=INSTANCE_CUSTOM.x+radius*dot(vec2(INV_VIEW_MATRIX[0].y,INV_VIEW_MATRIX[1].y),VERTEX.xy);
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*radius,0.),
		vec4(INV_VIEW_MATRIX[1].xyz*radius,0.),vec4(INV_VIEW_MATRIX[2].xyz*radius,0.),MODEL_MATRIX[3]);
	float turn=6.283185*seed+.92*age;
	mat2 spin=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
	sample_uv=spin*(UV-.5)*.56+vec2(seed*4.7+age*.14,seed*2.3-age*.18);
}
void fragment() {
	vec2 q=UV*2.-1.;
	float noise=texture(turbulence,sample_uv).r;
	float fade=max(0.,1.-dot(q,q));
	float wisp=smoothstep(.06,.81,noise+fade*.13);
	ALBEDO=COLOR.rgb*(.76+.34*noise);
	ALPHA=COLOR.a*fade*fade*mix(.28,1.33,wisp)*smoothstep(.0,.265,clearance);
}
