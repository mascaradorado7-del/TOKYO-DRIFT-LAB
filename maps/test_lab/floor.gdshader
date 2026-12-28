shader_type spatial;
render_mode cull_back;
varying vec2 metres;
void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
float edge(float x, float halfwidth, float aa){
	return 1.0-smoothstep(halfwidth-aa*0.5,halfwidth+aa*0.5,abs(x));
}
float stripe(float x,float step_size,float w,float aa){
	return edge(mod(x+step_size*0.5,step_size)-step_size*0.5,w,aa);
}
float grid(vec2 p, float s, float width, vec2 aa){
	return max(stripe(p.x,s,width,aa.x),stripe(p.y,s,width,aa.y));
}
void fragment() {
	vec2 p=metres;
	vec2 aa=max(fwidth(p),vec2(0.001));
	float d=length(VERTEX);
	float fade=1.-smoothstep(14.,50.,d);
	float mid=1.-smoothstep(48.,136.,d);
	vec3 white=vec3(0.866,0.878,0.895);
	vec3 line=vec3(0.375,0.42,0.47);
	vec3 ink=vec3(0.145,0.19,0.215);
	vec3 vermilion=vec3(1.,0.235,0.067);
	vec3 c=mix(white,line,grid(p,1.,0.006,aa)*0.36*fade);
	c=mix(c,line,grid(p,5.,0.014,aa)*0.59*mid);
	c=mix(c,line,grid(p,20.,0.026,aa)*0.81*mid);
	float crosshair=grid(p,5.,0.015,aa)*stripe(p.x,5.,0.16,aa.x)*stripe(p.y,5.,0.16,aa.y);
	c=mix(c,ink,crosshair*fade);
	float border=256.-max(abs(p.x),abs(p.y));
	c=mix(c,ink,edge(border-1.,0.48,max(aa.x,aa.y)));
	c=mix(c,vermilion,edge(border-1.9,0.12,max(aa.x,aa.y)));
	if (abs(p.x)<9. && abs(p.y)<230.){
		float lane=abs(p.x);
		c=mix(c,ink,edge(lane-5.5,0.07,aa.x));
		c=mix(c,vermilion,edge(lane-5.8,0.038,aa.x));
		c=mix(c,line,edge(lane-2.6,0.045,aa.x)*stripe(p.y,5.,1.2,aa.y)*mid);
		c=mix(c,ink,stripe(p.y,10.,0.048,aa.y)*edge(lane-5.05,0.45,aa.x));
		c=mix(c,vermilion,stripe(p.y,50.,0.105,aa.y)*edge(lane-4.55,0.95,aa.x));
		c=mix(c,ink,edge(p.y-195.,0.075,aa.y)*edge(lane,5.5,aa.x));
		c=mix(c,vermilion,edge(p.y+5.,0.19,aa.y)*edge(lane,5.5,aa.x));
	}
	if (p.x>55. || (p.x< -72. && p.y< -31.)) {
		vec2 q=(p.x>0.)?p-vec2(136.,94.):p-vec2(-151.,-109.);
		float r=length(q);
		float rad=(p.x>0.)?46.:54.;
		float ar=max(0.001,fwidth(r));
		c=mix(c,ink,edge(abs(r-rad)-5.,0.12,ar));
		c=mix(c,vermilion,edge(r-rad,0.088,ar)*step(0.,sin(atan(q.y,q.x)*48.)));
		c=mix(c,line,edge(r-rad*0.5,0.10,ar));
	}
	ALBEDO=c;
	ROUGHNESS=0.88;
}
