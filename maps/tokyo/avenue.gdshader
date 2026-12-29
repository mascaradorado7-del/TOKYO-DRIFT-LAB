shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float day;
uniform bool basic=false;
uniform sampler2D roof_height : filter_nearest, repeat_disable;
uniform float wet;
uniform float clock;
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform bool reflect=false;
varying vec2 pos;
float hash(vec2 v){
	vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float noise(vec2 p){
	vec2 i=floor(p),t=fract(p);t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	float exposure=1.0-step(0.02,texture(roof_height,pos/1024.0+0.5).r);
	float moisture=wet*exposure;
	vec2 q=abs(pos);
	vec2 center=round(q/112.)*112.;
	vec2 rd=abs(q-center);
	vec2 halfw=vec2(6.)+3.*(1.-step(vec2(.1),min(center,abs(center-336.))));
	vec2 margin=rd-halfw;
	bool port=q.x==pos.x && q.y==pos.y && min(q.x,q.y)>121. && max(q.x,q.y)<327.;
	float marks=0.;
	float yellow=0.;
	float white=0.;
	bool vert=margin.x<margin.y;
	float x=vert?rd.x:rd.y;
	float z=vert?rd.y:rd.x;
	float w=vert?halfw.x:halfw.y;
	float crossroad=vert?margin.y:margin.x;
	float grain=hash(floor(pos*161.));
	float patches=noise(pos*.42)*.58+noise(pos*1.82)*.31+noise(pos*9.6)*.11;
	float water=smoothstep(.44,.64,patches+moisture*.24)*moisture;
	if(!port && x<w && max(q.x,q.y)<458.){
		if(crossroad>5.2){
			white=max(white,1.-smoothstep(.063,.09,abs(x-w+.59)));
			if(w>8. && mod(z,6.)<3.4){white=max(white,1.-smoothstep(.064,.085,abs(x-4.32)));}
			yellow=1.-smoothstep(.04,.066,abs(x-.121));
		}
		if(crossroad>=.55 && crossroad<4.4 && x<w-.42){
			white=step(.37,fract((x+.1)*1.32));
		}
		if(abs(crossroad-5.33)<.18 && x<w-.5){white=1.;}
		if(abs(crossroad-10.)<1.5){
			float v=crossroad-10.;
			float u=abs(x-(w>8.?2.16:2.88));
			float sign_dir=vert?sign(pos.x-round(pos.x/112.)*112.)*sign(pos.y-round(pos.y/112.)*112.):-sign(pos.x-round(pos.x/112.)*112.)*sign(pos.y-round(pos.y/112.)*112.);
			float f=v*sign_dir;
			if(u<.1 || (f>0. && abs(u-(1.5-f)*.44)<.13)){white=1.;}
		}
	}
	vec3 asphalt=mix(vec3(.069,.083,.118),vec3(.22,.229,.25),float(port));
	asphalt*=.7+patches*.5+grain*.23;
	if(x<w && abs(x-2.3)<1.1){asphalt*=.87;}
	marks=max(yellow,white)*(.82+.18*grain);
	asphalt=mix(asphalt,mix(vec3(.81,.82,.84),vec3(1.,.49,.072),yellow),marks);
	if(basic){
		ALBEDO=asphalt;
		ROUGHNESS=1.;
		METALLIC=0.;
		SPECULAR=0.;
		EMISSION=vec3(0.);
	}else{
		SPECULAR=.5;
		float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		vec3 col=vec3(.0);
		vec2 wobble=vec2(noise(pos*vec2(6.,22.)),noise(pos*vec2(4.,42.)))-.5;
		float strength=.045+moisture*.17+water*.24+fres*.21;
		if(reflect){
			vec2 uv=vec2(1.-SCREEN_UV.x,SCREEN_UV.y);
			vec2 drift=wobble*vec2(.013,.046)*(.35+.65*(1.-water));
			col=texture(mirror,uv+drift).rgb;
			col+=texture(mirror,uv+drift*.64+vec2(0.,.004)).rgb;
			col+=texture(mirror,uv+drift*1.12-vec2(0.,.007)).rgb;
			col*=.333;
		}else{
			float a=vert?pos.x:pos.y;
			float b=vert?pos.y:pos.x;
			float h=hash(vec2(floor((a+wobble.x*.44)*.69),floor(b/25.)));
			col=mix(vec3(.065,.45,.97),vec3(.99,.04,.32),h);
			col*=pow(h,3.)*(.35+.65*noise(pos*.29))*(1.-day);
		}
		float edge=exp(-abs(x-w)*.31);
		vec3 spill=mix(vec3(.011,.058,.17),vec3(.151,.021,.101),noise(pos*.104))*edge*(1.-day);
		ALBEDO=asphalt*(1.-.39*water);
		ROUGHNESS=.84-.33*moisture-.275*water;
		METALLIC=.035;
		EMISSION=(col*strength*(.9-.35*marks)*(.88+grain*.22)+spill)*(.98-.55*day)+asphalt*marks*.105;
	}
}
