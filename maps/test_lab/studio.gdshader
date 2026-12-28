shader_type sky;
void sky(){
	vec3 v = EYEDIR;
	vec3 sky = mix(vec3(0.92,0.94,0.96),vec3(0.36,0.49,0.67),pow(max(v.y,0.0),0.48));
	if (AT_CUBEMAP_PASS) {
		sky = mix(vec3(0.36),sky,smoothstep(-0.1,0.13,v.y));
		sky *= 1. - 0.86*smoothstep(-0.16,-0.12,v.y)*(1.-smoothstep(0.11,0.19,v.y));
		vec2 uv=v.xz/max(v.y,0.001);
		sky += vec3(2.3,2.4,2.6)*(1.-smoothstep(0.14,0.18,abs(abs(uv.x)-1.38)))*(1.-smoothstep(4.2,4.4,abs(uv.y)));
		sky += vec3(2.5)*(1.-smoothstep(0.08,0.13,abs(abs(uv.y)-0.89)))*(1.-smoothstep(2.1,2.3,abs(uv.x)));
	}
	COLOR=sky;
}
