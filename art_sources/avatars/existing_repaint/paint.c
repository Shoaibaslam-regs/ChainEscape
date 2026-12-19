// paint W in.raw out.raw radius : flow-following brush filter (anisotropic Kuwahara) + flow ink lines in alpha
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
int W;float *I,*O,*T,*L;
#define C(a,lo,hi) ((a)<(lo)?(lo):(a)>(hi)?(hi):(a))
static void blur(float*a,int ch,float s){int r=ceil(s*2.5);float k[200],t=0;for(int i=-r;i<=r;i++)t+=k[i+r]=exp(-i*i/(2*s*s));float*b=malloc(sizeof(float)*W*W*ch);
 for(int p=0;p<2;p++){
#pragma omp parallel for
 for(int y=0;y<W;y++)for(int x=0;x<W;x++)for(int c=0;c<ch;c++){float v=0;for(int i=-r;i<=r;i++){int X=p?x:C(x+i,0,W-1),Y=p?C(y+i,0,W-1):y;v+=k[i+r]*a[(Y*W+X)*ch+c];}b[(y*W+x)*ch+c]=v/t;}
 memcpy(a,b,sizeof(float)*W*W*ch);}free(b);}
static float smp(float*a,float x,float y){x=C(x,0,W-1.001f);y=C(y,0,W-1.001f);int X=x,Y=y;float f=x-X,g=y-Y;int i=Y*W+X;return (a[i]*(1-f)+a[i+1]*f)*(1-g)+(a[i+W]*(1-f)+a[i+W+1]*f)*g;}
static void tensor(float s){
#pragma omp parallel for
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){float a=0,b=0,c=0;int x0=C(x-1,0,W-1),x1=C(x+1,0,W-1),y0=C(y-1,0,W-1),y1=C(y+1,0,W-1);for(int k=0;k<3;k++){
 #define P(X,Y) I[((Y)*W+(X))*3+k]
 float gx=P(x1,y0)+2*P(x1,y)+P(x1,y1)-P(x0,y0)-2*P(x0,y)-P(x0,y1),gy=P(x0,y1)+2*P(x,y1)+P(x1,y1)-P(x0,y0)-2*P(x,y0)-P(x1,y0);a+=gx*gx;b+=gy*gy;c+=gx*gy;}float*t=T+(y*W+x)*3;t[0]=a;t[1]=b;t[2]=c;}
 blur(T,3,s);}
static void flow(int i,float*tx,float*ty,float*A){float a=T[i*3],b=T[i*3+1],c=T[i*3+2],d=sqrt((a-b)*(a-b)+4*c*c),l1=(a+b+d)/2,l2=(a+b-d)/2;float th=.5f*atan2(2*c,a-b)+M_PI/2;*tx=cos(th);*ty=sin(th);*A=l1+l2>1e-6?(l1-l2)/(l1+l2):0;}
int main(int n,char**v){W=atoi(v[1]);float R=atof(v[4]);int N=W*W;unsigned char*q=malloc(N*4);FILE*f=fopen(v[2],"rb");if(fread(q,3,N,f)!=N)return 1;fclose(f);
 I=malloc(N*12);O=malloc(N*12);T=malloc(N*12);L=malloc(N*4);for(int i=0;i<N*3;i++)I[i]=q[i]/255.f;
 // ink first, from the original drawing
 tensor(4);for(int i=0;i<N;i++)L[i]=.35f*I[i*3]+.5f*I[i*3+1]+.15f*I[i*3+2];
 float*D=malloc(N*4),*E=malloc(N*4);float s1=1.7,s2=s1*1.6;
#pragma omp parallel for
 for(int i=0;i<N;i++){float tx,ty,A;flow(i,&tx,&ty,&A);float x=i%W,y=i/W,a=0,b=0,wa=0,wb=0;for(int k=-8;k<=8;k++){float s=smp(L,x-ty*k,y+tx*k),g=exp(-k*k/(2*s1*s1)),h=exp(-k*k/(2*s2*s2));a+=g*s;wa+=g;b+=h*s;wb+=h;}D[i]=a/wa-.985f*b/wb;}
#pragma omp parallel for
 for(int i=0;i<N;i++){float t=0,w=0;for(int dir=-1;dir<=1;dir+=2){float x=i%W,y=i/W,px=0,py=0;for(int k=0;k<14;k++){int j=(int)C(y+.5f,0,W-1)*W+(int)C(x+.5f,0,W-1);float tx,ty,A;flow(j,&tx,&ty,&A);if(k==0){tx*=dir;ty*=dir;}else if(tx*px+ty*py<0){tx=-tx;ty=-ty;}float g=exp(-k*k/60.f);t+=g*smp(D,x,y);w+=g;px=tx;py=ty;x+=tx;y+=ty;}}E[i]=t/w;}
 for(int pass=0;pass<2;pass++){tensor(pass?3:5);
#pragma omp parallel for schedule(dynamic,8)
 for(int y=0;y<W;y++)for(int x=0;x<W;x++){int i=y*W+x;float tx,ty,A;flow(i,&tx,&ty,&A);float a=R*(1+A),b=R/(1+A);int m=ceil(a);float M[8][3]={{0}},S[8]={0},w[8]={0};
  for(int dy=-m;dy<=m;dy++)for(int dx=-m;dx<=m;dx++){float u=(dx*tx+dy*ty)/a,z=(-dx*ty+dy*tx)/b,r=u*u+z*z;if(r>1)continue;int j=C(y+dy,0,W-1)*W+C(x+dx,0,W-1);float g=exp(-2*r),an=atan2(z,u)*4/M_PI+8;int k0=(int)floor(an)%8;float fr=an-floor(an);for(int h=0;h<2;h++){int k=(k0+h)%8;float gg=g*(h?fr:1-fr);if(r<.02)gg=g/8;float s=0;for(int c=0;c<3;c++){float p=I[j*3+c];M[k][c]+=gg*p;s+=p*p;}S[k]+=gg*s;w[k]+=gg;}}
  float o[3]={0},ow=0;for(int k=0;k<8;k++){if(w[k]<1e-5)continue;float s=S[k]/w[k];for(int c=0;c<3;c++){M[k][c]/=w[k];s-=M[k][c]*M[k][c];}s=s<0?0:s;float al=1/(1+pow(255*sqrt(s)*.55,8*.9));for(int c=0;c<3;c++)o[c]+=al*M[k][c];ow+=al;}
  for(int c=0;c<3;c++)O[i*3+c]=ow>1e-20?o[c]/ow:I[i*3+c];}
 memcpy(I,O,N*12);}
 for(int i=0;i<N;i++){for(int c=0;c<3;c++)q[i*4+c]=C(I[i*3+c]*255+.5f,0,255);float e=E[i];float k=e<.0005f?1-(1+tanh((e-.0005f)*95)):0;q[i*4+3]=C(k*255,0,255);}
 f=fopen(v[3],"wb");fwrite(q,4,N,f);fclose(f);return 0;}
