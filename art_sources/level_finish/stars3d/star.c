// A gold star with a bit of depth: rounded tips, a bevelled edge, gently
// raised facets and a real side. star out.rgba S deg dx dy depth bevel facet c0..c4
// S: picture side in px; the star's radius is S*0.40. Light: upper left.
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#define A 4
typedef double F; static F R,rr,X[10],Y[10],C[5][3];
static F cl(F x,F a,F b){return x<a?a:x>b?b:x;} static F ss(F a,F b,F x){x=cl((x-a)/(b-a),0,1);return x*x*(3-2*x);}
static F sdf(F px,F py,F*gx,F*gy){F best=1e18,bx=0,by=0;int in=0;for(int i=0,j=9;i<10;j=i++){F ex=X[j]-X[i],ey=Y[j]-Y[i],wx=px-X[i],wy=py-Y[i],t=cl((wx*ex+wy*ey)/(ex*ex+ey*ey),0,1),qx=wx-ex*t,qy=wy-ey*t,q=qx*qx+qy*qy;
 if(q<best){best=q;bx=qx;by=qy;} if((Y[i]>py)!=(Y[j]>py)&&px<(X[j]-X[i])*(py-Y[i])/(Y[j]-Y[i])+X[i])in=!in;}
 F d=sqrt(best)+1e-9,s=in?-1:1;*gx=bx/d*s;*gy=by/d*s;return d*s;}
static void ramp(F t,F*o){t=cl(t,0,1)*4;int i=t>=4?3:(int)t;F f=t-i;for(int c=0;c<3;c++)o[c]=C[i][c]*(1-f)+C[i+1][c]*f;}
int main(int n,char**a){int S=atoi(a[2]);F deg=atof(a[3]),dx=atof(a[4]),dy=atof(a[5]),D=atof(a[6])*S,B=atof(a[7])*S,fac=atof(a[8]);
 for(int i=0;i<5;i++){int v=strtol(a[9+i],0,16);C[i][0]=v>>16;C[i][1]=v>>8&255;C[i][2]=v&255;}
 R=S*.40;rr=S*.030;F cx=S*.5,cy=S*.5-D*.2,r=R-rr*1.7;for(int k=0;k<10;k++){F q=(deg+36*k)*M_PI/180,m=k%2?r*.545:r;X[k]=cx+sin(q)*m;Y[k]=cy-cos(q)*m;}
 unsigned char*o=calloc(S*S,4);
 for(int y=0;y<S;y++)for(int x=0;x<S;x++){F ac[4]={0};for(int s=0;s<A*A;s++){F px=x+(s%A+.5)/A,py=y+(s/A+.5)/A,gx,gy,d=rr-sdf(px,py,&gx,&gy),c[3];
  if(d>0){ // the face; two soft samples round the ridges
   F h=d<B?1.15*cos(d/B*M_PI*.5*.82):0; F k=ss(B*.75,B*1.1,d); h=h*(1-k)+fac*k;
   F nx=gx*h,ny=gy*h,nz=1,l=sqrt(nx*nx+ny*ny+1);nx/=l;ny/=l;nz/=l;
   F dif=cl(nx*-.42+ny*-.66+nz*.62,0,1),hx=-.23,hy=-.37,hz=.9,sp=pow(cl(nx*hx+ny*hy+nz*hz,0,1),26);
   F u=(py-cy)/R; F I=.06+.74*dif+.20*sp*(1-k)+.10*k*(-u)+.07*k;
   // a soft sheen across the raised face, and a bright line where it starts
   F sh=(px-cx)*.45+(py-cy)*.9+R*.34; I+=k*.13*exp(-pow(sh/(R*.20),2)); I+=.16*exp(-pow((d-B*1.02)/(S*.005),2))*cl(.35-(gx*.42+gy*.66),0,1);
   F e=ss(0,S*.006,d); ramp(I,c); for(int i=0;i<3;i++)c[i]=c[i]*(.80+.20*e);
  } else { // the side
   int hit=0;F t;if(-d>D*1.1)continue;F L=sqrt(dx*dx+dy*dy);for(t=0;t<=D;){F q=rr-sdf(px-dx*t,py-dy*t,&gx,&gy);if(q>0){hit=1;break;}t+=fmax(.6,-q/L);} if(!hit)continue;
   F I=.26-.15*t/D+.12*cl(-gx,-1,1)*.8+.10*ss(D*.80,D,t); ramp(cl(I,.0,.42),c);}
  for(int i=0;i<3;i++)ac[i]+=c[i];ac[3]+=1;}
  unsigned char*p=o+(y*S+x)*4;if(ac[3]>0){for(int i=0;i<3;i++)p[i]=cl(ac[i]/ac[3],0,255);p[3]=ac[3]/(A*A)*255;}}
 FILE*f=fopen(a[1],"wb");fwrite(o,S*S,4,f);return 0;}
