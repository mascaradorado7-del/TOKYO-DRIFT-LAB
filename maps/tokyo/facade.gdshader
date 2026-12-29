shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float day;
uniform bool basic=false;
uniform float wet;
uniform float clock;
varying vec3 wp;
varying flat vec3 info;
varying flat vec3 tint;
varying vec3 local;
varying vec3 side;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local=VERTEX*size;
	side=abs(NORMAL);
	info=INSTANCE_CUSTOM.xyz;
	tint=COLOR.rgb;
}
void fragment(){
	int kind=int(info.x+.5);
	float variant=info.y;
	float seed=info.z;
	vec2 uv=side.x>.5?vec2(local.z,local.y):side.y>.5?local.xz:local.xy;
	float night=1.-day;
	vec3 base=tint;
	vec3 glow=vec3(0.);
	float rough=.66;
	float metal=.07;
	float dist=length(VERTEX);
	float fresnel=basic?0.:pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float grit=hash(floor(uv*36.));
	if(kind==1 && side.y<.5){
		// Recessed openings are indexed in metres, independent of the LOD.
		vec2 span=vec2(variant>3.5?3.65:2.17+seed*.56,3.25);
		vec2 grid=vec2(uv.x,wp.y)/span;
		vec2 id=floor(grid);
		float r=hash(id+seed*100.);
		vec2 p=fract(grid);
		vec2 border=min(p,1.-p);
		vec2 sill=vec2(.06,.13);
		if(variant<.5){sill=vec2(.022,.04);}
		else if(variant<1.5){sill=vec2(.012,.195);}
		else if(variant>3.5){sill=vec2(.1,.27);}
		float frame=min(border.x-sill.x,border.y-sill.y);
		float opening=smoothstep(-.012,.012,frame);
		if(variant>4.5 && wp.y<7.){opening=0.;}
		float lit=smoothstep(.68+day*.15,.70+day*.15,r);
		vec3 lamp=mix(vec3(.35,.68,1.),vec3(1.,.58,.24),step(.48,hash(id.yx+11.+seed)));
		float blind=step(.5,fract(p.y*13.))*.08;
		float curtain=.64+.36*step(.12+hash(id+123.)*.55,p.x);
		float mullion=.33+.67*step(.018,abs(p.x-.5));
		float viewshine=.10+.1*sin(wp.y*.18+seed*20.)+.12*fresnel;
		vec3 glass=mix(vec3(.024,.06,.12),vec3(.09,.23,.38),day)*(.58+r*.48);
		glass+=viewshine*vec3(.23,.42,.63);
		glass*=mullion;
		base*=.75+.25*smoothstep(.0,.065,abs(frame));
		base=mix(base,glass,opening);
		rough=mix(.74,.29,opening);
		metal=.41*opening;
		glow=lamp*lit*opening*(.97-blind)*mullion*curtain*(.09+night*1.22)*(.31+.69*p.y);
		glow+=vec3(.045,.14,.37)*night*opening*(.32+r*.35);
		glow+=vec3(.02,.027,.07)*night*smoothstep(6.,42.,wp.y);
		if(wp.y<9.){glow+=night*mix(vec3(.08,.014,.1),vec3(.01,.05,.15),seed)*(1.-wp.y/9.);}
	}else if(kind==2){
		vec2 cell=vec2(mod(variant,8.),floor(variant/8.));
		vec3 board=texture(atlas,(cell+clamp(fract(UV*vec2(3.,2.)),.018,.982))/8.).rgb;
		float pulse=.92+.08*sin(clock*2.8+seed*432.);
		if(!basic && seed>.74){board+=.095*exp(-22.*abs(fract(clock*.33+seed)-UV.y));}
		base=basic?board:board*.36;
		glow=board*(.41+night*.94)*pulse;
		rough=.54;
	}else if(kind==3){
		glow=tint*max(1.0,variant)*(.44+night*1.28);
	}else if(kind==4){
		vec2 edge=abs(fract(uv*vec2(1.3,1.05))-.5);
		float seam=smoothstep(.477,.499,max(edge.x,edge.y));
		base*=1.-.38*seam;
		base*=.88+.2*hash(floor(uv*1.3));
		rough=.88-wet*.49;
		glow+=night*wet*vec3(.039,.047,.095)*(.57+grit*.34);
	}else if(kind==5){
		float ridge=fract((variant==1.?uv.y:uv.x)*4.);
		base*=.61+.39*smoothstep(.15,.47,ridge);
		rough=.48;
		metal=.32;
	}else if(kind==6){
		vec2 grid=fract(vec2(uv.x/1.38,wp.y/2.97));
		float edge=step(.035,grid.x)*step(.038,grid.y);
		base=vec3(.029,.053,.093)+.046*fresnel;
		vec3 light=mix(vec3(.13,.67,1.),vec3(1.,.32,.18),step(.51,seed));
		glow=edge*light*(.19+.38*night)*(.34+.5*grid.y)*(.75+.25*sin(uv.x*7.));
		rough=.16;
		metal=.36;
	}else if(kind==7){
		base*=.8+.2*sin(uv.y*51.+sin(uv.x*5.));
	}else if(kind==8){
		glow=tint*.16;
	}else if(kind==10){
		// Polished indoor tiles, independent of exterior rain. Low-cost
		// tints mirror the fixed rack plinths and strips above each aisle.
		vec2 p=abs(local.xz);
		vec2 uv_tile=local.xz*1.04;
		vec2 cell=abs(fract(uv_tile)-.5);
		float join=smoothstep(.487,.499,max(cell.x,cell.y));
		vec2 rack=max(abs(p-vec2(7.,3.))-vec2(3.,.67),vec2(0.));
		float edge=length(rack);
		float glow_line=exp(-5.1*edge);
		float counter=length(max(abs(local.xz-vec2(0.,-5.))-vec2(3.5,.6),vec2(0.)));
		float distance_to_wall=min(12.8-p.x,7.9-p.y);
		vec3 pink=variant<.5?vec3(.94,.044,.35):vec3(.08,.74,.41);
		vec3 blue=variant<.5?vec3(.07,.69,.91):vec3(.86,.53,.13);
		base*=mix(.95,1.10,hash(floor(uv_tile)))*(1.-.58*join);
		base*=.46+.54*smoothstep(0.,.76,min(min(distance_to_wall,edge),counter));
		rough=.39+.073*grit+.09*join;
		metal=.28;
		glow=(local.x>0.?pink:blue)*glow_line*.107;
		glow+=blue*(exp(-6.9*abs(p.x-2.23))*.051+exp(-4.*counter)*.103);
		glow+=pink*.035*exp(-.79*abs(local.z-7.86));
		glow*=.65+.27*fresnel+.19*grit;
	}else if(kind==9){
		float phase=mod(clock+step(2.5,variant)*12.,24.);
		float lens=phase<10.?0.:phase<12.?1.:2.;
		vec3 lamp=lens==0.?vec3(.015,1.,.57):lens==1.?vec3(1.,.58,.03):vec3(1.,.013,.028);
		glow=(abs(lens-mod(variant,3.))<.4)?lamp*3.5:vec3(.012,.012,.014);
		base=basic?clamp(glow,vec3(.008),vec3(1.)):vec3(.01);
	}
	ALBEDO=base*(.94+grit*.09);
	METALLIC=basic?0.:metal;
	SPECULAR=basic?0.:.5;
	ROUGHNESS=basic?1.:rough;
	EMISSION=basic?vec3(0.):glow;
}
