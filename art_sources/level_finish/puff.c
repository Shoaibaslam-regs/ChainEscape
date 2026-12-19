// puff: inflate a mask and light it like a glossy 3D toy.  puff w h in.gray out.rgba R k blur gloss c0 c1 c2 c3 c4
// rib:  curved satin ribbon.  puff rib w h out.rgba c0..c4
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
typedef float F;
static F sat(F x){return x<0?0:x>1?1:x;}
static F ss(F a,F b,F x){x=sat((x-a)/(b-a));return x*x*(3-2*x);}
static F C[5][3];
static void hexs(char**a){for(int i=0;i<5;i++){int v=strtol(a[i],0,16);C[i][0]=(v>>16)/255.;C[i][1]=(v>>8&255)/255.;C[i][2]=(v&255)/255.;}}
static void ramp(F C[5][3],F t,F*o){t=sat(t)*4;int i=t>=4?3:(int)t;F f=t-i;f=f*f*(3-2*f)*.5+f*.5;for(int c=0;c<3;c++)o[c]=C[i][c]*(1-f)+C[i+1][c]*f;}
static void edt1(F*f,int n,F*d,int*v,F*z){int k=0;v[0]=0;z[0]=-1e20;z[1]=1e20;for(int q=1;q<n;q++){F s;while(1){s=((f[q]+(F)q*q)-(f[v[k]]+(F)v[k]*v[k]))/(2*q-2*v[k]);if(s<=z[k]&&k>0)k--;else break;}
 k++;v[k]=q;z[k]=s;z[k+1]=1e20;}k=0;for(int q=0;q<n;q++){while(z[k+1]<q)k++;F e=q-v[k];d[q]=e*e+f[v[k]];}}
static void blur(F*a,int w,int h,int r,F*t){if(r<1)return;for(int p=0;p<3;p++){for(int y=0;y<h;y++){double s=0;for(int x=-r;x<=r;x++)s+=a[y*w+(x<0?0:x>=w?w-1:x)];for(int x=0;x<w;x++){t[y*w+x]=s/(2*r+1);int b=x+r+1,c=x-r;s+=a[y*w+(b>=w?w-1:b)]-a[y*w+(c<0?0:c)];}}
 for(int x=0;x<w;x++){double s=0;for(int y=-r;y<=r;y++)s+=t[(y<0?0:y>=h?h-1:y)*w+x];for(int y=0;y<h;y++){a[y*w+x]=s/(2*r+1);int b=y+r+1,c=y-r;s+=t[(b>=h?h-1:b)*w+x]-t[(c<0?0:c)*w+x];}}}}
static F lobe(F*r,F x,F y,F z,F p){F l=sqrtf(x*x+y*y+z*z);F d=(r[0]*x+r[1]*y+r[2]*z)/l;return d>0?powf(d,p):0;}
int main(int c,char**a){
 if(!strcmp(a[1],"rib")){int w=atoi(a[2]),h=atoi(a[3]);hexs(a+5);
  F G[5][3]={{.42,.2,.02},{.78,.45,.08},{.97,.73,.24},{1,.9,.55},{1,1,.9}};
  unsigned char*o=calloc(w*h,4);F U=w/393.f;
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){F px=x/U,py=y/U,cx=196.5;F best[4]={0,0,0,0};int hit=0;
   // centre band
   F hw=148,u=(px-cx)/hw,BH=64,yt=10+26*u*u;
   for(int layer=0;layer<3&&!hit;layer++){
    F I=0,g=0,sh=1;
    if(layer==0){if(fabsf(u)>1)continue;F v=(py-yt)/BH;if(v<0||v>1.07)continue;
      if(v>1){I=.08;}else{F nx=u*.8+.10*sinf(u*9+1.2);F ny=(.5-v)*.5+.05*sinf(u*9);F nz=sqrtf(fmaxf(.05,1-nx*nx-ny*ny));
      F dif=nx*-.28+ny*.62+nz*.73;F sheen=expf(-powf((nx+.16)/.17,2))*.30*(1-.5*fabsf(v-.35));I=.10+.50*sat(dif)+sheen-.28*ss(.55,1,v)*.6;I-=.35*ss(.88,1,fabsf(u));
      F e=fminf(v,1-v)*BH;g=ss(4.2,4.9,e)*(1-ss(8.2,8.9,e));if(g>0){F q=(e-6.5)/2.2;if(v>.5)q=-q;I=I*(1-g)+g*(.40+.42*sat(dif)-.30*q*1+sheen*1.2);}if(e<1.2)I+=.10*(v<.5?1:-1);}
      hit=1;}
    else if(layer==1){ // folds
      F s=fabsf(px-cx);if(s>hw||s<hw-38)continue;F q=(s-(hw-38))/38;F ybb=10+26*(s/hw)*(s/hw)+BH;F yb=ybb+ (1-q)*17;if(py<ybb-2||py>yb)continue;I=.03+.05*q;hit=1;}
    else{ // tails
      F s=fabsf(px-cx);if(s<hw-38||s>190)continue;F q=(s-(hw-38))/(190-hw+38);F t=10+26*powf((hw-38)/hw,2)+17+q*q*16+6*sinf(q*3.1);F v=(py-t)/BH;if(v<0||v>1)continue;
      F notch=190-15*(1-fabsf(v-.5)*2);if(s>notch)continue;F nx=(px<cx?-1:1)*(.5-.9*q)+.15*sinf(q*8);F ny=(.5-v)*.4;F nz=sqrtf(fmaxf(.05,1-nx*nx-ny*ny));F dif=nx*-.28+ny*.62+nz*.73;
      I=.06+.42*sat(dif)+.16*expf(-powf((q-.62)/.16,2))-.30*(1-ss(0,.42,q))-.08*v;F e=fminf(v,1-v)*BH;g=ss(4.2,4.9,e)*(1-ss(8.2,8.9,e));if(g>0){F Q=(e-6.5)/2.2;if(v>.5)Q=-Q;I=I*(1-g)+g*(I+.22-.2*Q);}hit=1;}
    F A[3],B[3];ramp(C,I,A);ramp(G,I,B);for(int k=0;k<3;k++)best[k]=A[k]*(1-g)+B[k]*g;best[3]=1;}
   unsigned char*p=o+(y*w+x)*4;for(int k=0;k<4;k++)p[k]=sat(best[k])*255+.5;}
  FILE*f=fopen(a[4],"wb");fwrite(o,4,w*h,f);fclose(f);return 0;}
 int w=atoi(a[1]),h=atoi(a[2]);int n=w*h;F R=atof(a[5]),K=atof(a[6]);int br=atoi(a[7]);F gl=atof(a[8]);hexs(a+9);
 unsigned char*m=malloc(n);FILE*f=fopen(a[3],"rb");if(fread(m,1,n,f)!=n)return 2;fclose(f);
 F*d=malloc(n*4),*t=malloc(n*4);int N=w>h?w:h;F*l=malloc(N*4),*e=malloc(N*4),*z=malloc((N+1)*4);int*v=malloc(N*4);
 for(int i=0;i<n;i++)d[i]=m[i]>127?1e12:0;
 for(int x=0;x<w;x++){for(int y=0;y<h;y++)l[y]=d[y*w+x];edt1(l,h,e,v,z);for(int y=0;y<h;y++)d[y*w+x]=e[y];}
 for(int y=0;y<h;y++){edt1(d+y*w,w,e,v,z);memcpy(d+y*w,e,w*4);}
 F mx=0;for(int i=0;i<n;i++){d[i]=sqrtf(d[i]);if(d[i]>mx)mx=d[i];}if(R<=0)R=mx*-R;if(R==0)R=mx;
 for(int i=0;i<n;i++){F q=1-sat(d[i]/R);d[i]=K*R*sqrtf(fmaxf(0,1-q*q));}
 blur(d,w,h,br,t);
 unsigned char*o=calloc(n,4);
 int y0=h,y1=0;for(int y=0;y<h;y++)for(int x=0;x<w;x++)if(m[y*w+x]>127){if(y<y0)y0=y;if(y>y1)y1=y;}
 for(int y=1;y<h-1;y++)for(int x=1;x<w-1;x++){int i=y*w+x;if(!m[i])continue;F gx=(d[i+1]-d[i-1])*.5,gy=(d[i+w]-d[i-w])*.5;F L=1/sqrtf(gx*gx+gy*gy+1);F nn[3]={-gx*L,gy*L,L};
  F r[3]={2*nn[2]*nn[0],2*nn[2]*nn[1],2*nn[2]*nn[2]-1};F vv=(F)(y-y0)/(y1-y0+1);
  F dif=sat(nn[0]*-.35+nn[1]*.68+nn[2]*.64);
  F I=.10+.50*dif+.12*(1-vv);
  F E=.95*lobe(r,-.45,.85,.45,14)+.30*lobe(r,.9,.15,.35,10)+.22*lobe(r,-.2,-.9,.3,6)-.22*lobe(r,.1,-.35,.8,5);
  I+=gl*E*.55;F A[3];ramp(C,I,A);F sp=gl*powf(lobe(r,-.45,.85,.45,60),1)*.75;
  unsigned char*p=o+i*4;for(int k=0;k<3;k++)p[k]=sat(A[k]+sp*(1-A[k]))*255+.5;p[3]=m[i];}
 f=fopen(a[4],"wb");fwrite(o,4,n,f);fclose(f);return 0;}
