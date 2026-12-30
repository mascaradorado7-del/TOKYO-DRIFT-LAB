shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Soft shoulders and three shallow grooves. Suppress the fine structure
// below six screen pixels per tyre so it does not shimmer in the distance.
void fragment() {
	float x=abs(UV.x-.5);
	float pixel=fwidth(UV.x);
	float grooves=smoothstep(.016,.047,abs(fract(UV.x*4.+.5)-.5)*.25);
	float fine=1.-smoothstep(.08,.17,pixel);
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.94;
	ALPHA=COLOR.a*(1.-smoothstep(.385,.5,x))*mix(1.,.74+.26*grooves,fine);
}
