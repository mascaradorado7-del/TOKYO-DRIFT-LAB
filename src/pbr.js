// Materials use linear RGB until the final conversion to the display-referred
// palette used by the atmosphere. Packed surface maps store data, not colors.
const brdfGL=`
 float fifth(float v){float t=v*v;return t*t*v;}
 vec3 schlick(vec3 f0,float cosine){return f0+(1.-f0)*fifth(1.-cosine);}
 // GGX distribution and height-correlated Smith visibility (includes 1/(4NL NV)).
 float ggx(float nv,float nl,float nh,float roughness){
  float a2=sq(sq(roughness));
  float denom=sq(nh)*(a2-1.)+1.;
  float distribution=.31830989*a2/max(.0000001,denom*denom);
  float horizon=nl*sqrt(nv*nv*(1.-a2)+a2)+nv*sqrt(nl*nl*(1.-a2)+a2);
  return distribution*.5/max(.0001,horizon);
 }
 vec3 displayRGB(vec3 radiance){
  vec3 c=max(radiance,vec3(0.));
  vec3 bright=max(vec3(0.),c-.72);
  c=min(vec3(.72),c)+bright/(1.+bright*3.5714);
  return mix(c*12.92,1.055*pow(c,vec3(.4166667))-.055,step(.0031308,c));
 }
`
