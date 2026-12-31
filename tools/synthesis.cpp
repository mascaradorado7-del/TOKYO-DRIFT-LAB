// Deterministic, offline surface synthesis. Only the compressed maps are shipped.
#include <cmath>
#include <algorithm>
#include <cstdint>
#include <cstdio>
using namespace std;
constexpr double pi=3.141592653589793;
double sat(double x){return clamp(x,0.,1.);}
double lerp1(double x,double y,double u){return x+u*(y-x);}
double smooth(double x){x=sat(x);return x*x*(3.-2.*x);}
double smooth(double a,double b,double x){return smooth((x-a)/(b-a));}
double rand2(int x,int y){
 uint32_t u=x*0x192871u+y*0xb46365u;u=(u^(u>>15))*0xd168aaadU;
 u=(u^(u>>15))*0xaf723597u;return double(u^(u>>15))/4294967296.;
}
double noise(double x,double y,int wrap=0){
 int a=floor(x),b=floor(y);
 double u=smooth(x-a),v=smooth(y-b);
 int c=a+1,d=b+1;
 if(wrap){a=(a%wrap+wrap)%wrap;b=(b%wrap+wrap)%wrap;c=(a+1)%wrap;d=(b+1)%wrap;}
 return lerp1(lerp1(rand2(a,b),rand2(c,b),u),lerp1(rand2(a,d),rand2(c,d),u),v);
}
double fbm(double x,double y,int n,double gain=.51){
 double sum=0.,weight=.52;
 for(int i=0;i<n;i++){
  sum+=weight*noise(x,y);double xx=x*1.74-y*1.08;y=y*1.74+x*1.08+7.;x=xx-13.;weight*=gain;
 }
 return sum;
}
using byte8=unsigned char;
struct Col {
 double r,g,b;
 Col operator+(Col o)const{return {r+o.r,g+o.g,b+o.b};}
 Col operator*(double k)const{return {r*k,g*k,b*k};}
};
Col blend(Col a,Col b,double t){return a*(1.-t)+b*t;}
void writePixel(FILE*f,Col c,double d){
 for(double k:{c.r,c.g,c.b})fputc((int)clamp(k+d+.5,0.,255.),f);
}
double mass(double x,double y){
 double warp=fbm(x*.85,y*.9,4)-.5;
 return fbm(x+warp*.75,y-.6*warp,9,.53);
}
void sky(){
 const int w=3072,h=768;
 FILE *f=fopen("sky.ppm","wb");fprintf(f,"P6\n%d %d\n255\n",w,h);
 for(int j=0;j<h;j++)for(int i=0;i<w;i++){
  double az=((i+.5)/w-.5)*2.*pi,angle=(1.-(j+.5)/h)*.5*pi;
  double a=sin(angle),x=cos(az)*cos(angle),z=sin(az)*cos(angle);
  double dot=x*.8938+z*.438+a*.096,sep=sqrt(max(.00001,2.-2.*dot));
  double glow=exp(-sep*2.15);
  Col haze=blend({218,192,168},{255,176,95},sat(dot*.83));
  Col color=blend({101,144,189},{21,52,93},smooth(.01,.92,a));
  color=blend(haze,color,1.-exp(-6.*a));
  color=color+Col{147.,71.,6.}*(glow*(1.-smooth(.23,.85,a)))+Col{90.,112.,108.}*exp(-sep*8.);
  // Thin streaks and a separate denser layer, projected onto two sky domes.
  double hx=x/(a+.105),hy=z/(a+.105);
  double cir=fbm(hx*.9+12,hy*3.6+15,7,.54);
  double wisps=smooth(.47,.89,cir)*.6*smooth(.0,.19,a);
  color=blend(color,blend({230,229,218},{255,211,159},glow),wisps);
  double cx=hx*.82+19.,cy=hy*1.26+14.;
  double m=mass(cx,cy),cover=smooth(.516,.603,m)*smooth(.012,.138,a)*(1.-.65*exp(-sep*13.));
  if(cover>.0001){
   double shadow=mass(cx+.085,cy+.04);
   double volume=sat(.52+(m-shadow)*3.+(.55-m)*2.5);
   double silver=pow(sat((.659-m)*7.),3.)*glow;
   Col dark=blend({74,87,113},{123,88,88},glow);
   Col light=blend({250,218,189},{255,170,92},sat(glow*1.7));
   Col cloud=blend(dark,light,volume)+Col{128.,87.,46.}*(silver+pow(glow,6.));
   color=blend(color,cloud,cover*.94);
  }
  color=color+Col{142,158,130}*exp(-sep*19.);
  writePixel(f,color,rand2(i,j)-.5);
 }
 fclose(f);
}
void surface(){
 const int n=768;
 FILE*f=fopen("surface.ppm","wb");fprintf(f,"P6\n%d %d\n255\n",n,n);
 for(int i=0;i<n;i++)for(int j=0;j<n;j++){
  double x=double(j)/n,y=double(i)/n;
  double base=noise(x*8,y*8,8),chips=noise(300*x,300*y,300),fine=rand2(i,j);
  double aggregate=123.+(fine-.5)*121.+(chips-.5)*89.+(base-.5)*24.+(noise(36*x,36*y,36)-.5)*29.;
  double fract=abs(noise(x*6+.42*noise(23*x,23*y,23)+chips*.031,y*6+.52*noise(43*x,43*y,43),6)-.46);
  double cracks=1.-smooth(.002,.023,fract);
  aggregate-=cracks*87.*smooth(.22,.63,noise(x*4,y*4,4));
  double soil=105.+(base-.5)*62.+(noise(x*42,y*42,42)-.5)*76.+(chips-.5)*70.+fine*44.;
  double blades=noise(x*289.+.32*noise(x*71,y*71,71),y*98,289);
  soil+=38.*(blades-.5)*smooth(.1,.3,y)*(1.-smooth(.7,.92,y));
  double ripple=127.+(noise(x*22+base,y*22,22)-.5)*87.+(noise(x*91,y*91,91)-.5)*71.+(noise(x*165,y*165,165)-.5)*47.+fine*20;
  writePixel(f,{aggregate,soil,ripple},0);
 }
 fclose(f);
}
int main(){sky();surface();}
