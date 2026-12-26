// Same renderer as chain_skins/structures/chain.cpp.
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <cstring>
#include <string>
#include <vector>
#include <algorithm>
typedef float F;const F PI=3.14159265f;
struct V{F x,y,z;V(F a=0):x(a),y(a),z(a){}V(F a,F b,F c):x(a),y(b),z(c){}};
static inline V operator+(V a,V b){return V(a.x+b.x,a.y+b.y,a.z+b.z);}static inline V operator-(V a,V b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}static inline V operator*(V a,V b){return V(a.x*b.x,a.y*b.y,a.z*b.z);}static inline V operator*(V a,F b){return V(a.x*b,a.y*b,a.z*b);}static inline V operator*(F b,V a){return a*b;}static inline V operator-(V a){return V(-a.x,-a.y,-a.z);}
static inline F dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}static inline V cross(V a,V b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}static inline F len(V a){return sqrtf(dot(a,a));}static inline V nz(V a){return a*(1/len(a));}
static inline F H(F a,F b){return sqrtf(a*a+b*b);}static inline F cl(F x,F a,F b){return x<a?a:x>b?b:x;}static inline F ss(F a,F b,F x){x=cl((x-a)/(b-a),0,1);return x*x*(3-2*x);}static inline F mx(F a,F b,F t){return a+(b-a)*t;}static inline V mx(V a,V b,F t){return a+(b-a)*t;}
static inline unsigned hs(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);}
static F vn(V p){int X=floorf(p.x),Y=floorf(p.y),Z=floorf(p.z);F a=p.x-X,b=p.y-Y,c=p.z-Z;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);
#define G(i,j,k) (hs(X+i,Y+j,Z+k)&0xffff)/65535.f
 return mx(mx(mx(G(0,0,0),G(1,0,0),a),mx(G(0,1,0),G(1,1,0),a),b),mx(mx(G(0,0,1),G(1,0,1),a),mx(G(0,1,1),G(1,1,1),a),b),c);}
static F fbm(V p,int n){F s=0,a=.5,t=0;for(int i=0;i<n;i++){s+=a*vn(p);t+=a;a*=.5;p=p*2.03f+V(7.1,3.7,1.9);}return s/t;}

// Path traced leaderboard tier badges. badge TIER W SPP OUT   (0 bronze .. 5 legend)
enum{RIMM=1,FIELD,TRIM,GEM,DARK,SUB,WING,SHARD};
struct D{F d;int m;};static inline void U(D&a,F d,int m){if(d<a.d){a.d=d;a.m=m;}}
struct P2{F x,y;};typedef std::vector<P2> Poly;
static int T;static Poly SH,CR;
static F poly(const Poly&v,F px,F py){F d=1e9;bool s=false;int n=v.size();for(int i=0,j=n-1;i<n;j=i++){F ex=v[j].x-v[i].x,ey=v[j].y-v[i].y,wx=px-v[i].x,wy=py-v[i].y;F t=cl((wx*ex+wy*ey)/(ex*ex+ey*ey),0,1);F bx=wx-ex*t,by=wy-ey*t;d=std::min(d,bx*bx+by*by);bool a=py>=v[i].y,b=py<v[j].y,c=ex*wy>ey*wx;if((a&&b&&c)||(!a&&!b&&!c))s=!s;}return s?-sqrtf(d):sqrtf(d);}
static Poly mir(Poly h){Poly r=h;for(int i=(int)h.size()-1;i>=0;i--)if(h[i].x>1e-4f)r.push_back({-h[i].x,h[i].y});return r;}
// a smooth run between points
static void bez(Poly&p,P2 a,P2 b,P2 c,int n){for(int i=1;i<=n;i++){F t=(F)i/n,u=1-t;p.push_back({u*u*a.x+2*u*t*b.x+t*t*c.x,u*u*a.y+2*u*t*b.y+t*t*c.y});}}
static void init(){Poly h;
 if(T==0){h={{0,.74f},{.30f,.70f},{.62f,.74f}};bez(h,{.62f,.74f},{.70f,.02f},{.40f,-.48f},6);bez(h,{.40f,-.48f},{.22f,-.70f},{0,-.84f},3);}
 else if(T==1){h={{0,.84f},{.20f,.70f},{.46f,.70f},{.70f,.82f},{.64f,.46f}};bez(h,{.64f,.46f},{.72f,-.10f},{.42f,-.50f},6);bez(h,{.42f,-.50f},{.24f,-.72f},{0,-.90f},3);}
 else if(T==2){h={{0,.74f},{.40f,.74f},{.56f,.86f},{.78f,.74f},{.66f,.50f}};bez(h,{.66f,.50f},{.76f,-.06f},{.46f,-.46f},6);h.push_back({.30f,-.62f});h.push_back({.22f,-.80f});h.push_back({0,-.98f});}
 else if(T==3){h={{0,.90f},{.34f,.74f},{.62f,.80f},{.76f,.52f},{.68f,.20f},{.74f,-.14f},{.48f,-.50f},{.28f,-.62f},{.20f,-.82f},{0,-1.02f}};}
 else if(T==4){h={{0,.80f},{.30f,.80f},{.52f,.92f},{.76f,.66f},{.66f,.34f},{.72f,-.10f},{.50f,-.46f},{.32f,-.58f},{.22f,-.84f},{0,-1.06f}};}
 else {h={{0,.78f},{.34f,.78f},{.60f,.96f},{.84f,.70f},{.70f,.40f}};bez(h,{.70f,.40f},{.80f,-.08f},{.50f,-.44f},5);h.push_back({.40f,-.70f});h.push_back({.20f,-.78f});h.push_back({0,-1.12f});}
 SH=mir(h);
 Poly c=T==2?Poly{{0,1.16f},{.12f,.96f},{.27f,1.06f},{.30f,.74f}}:Poly{{0,1.30f},{.12f,1.03f},{.25f,1.17f},{.30f,.99f},{.46f,1.07f},{.40f,.76f}};CR=mir(c);}
static inline F keyh(F x,F y,F s){x=fabsf(x)/s;y/=s;F c=H(x,y-.30f)-.36f;F w=.15f+.16f*cl((.30f-y)/.95f,0,1);F t=std::max((x-w)*.97f,fabsf(y+.18f)-.50f);return std::min(c,t)*s;}
// a feather from a to b: a blade with a ridge, lifted at z
static F feather(V p,P2 a,P2 b,F w,F z,F th){F ex=b.x-a.x,ey=b.y-a.y,L=H(ex,ey);ex/=L;ey/=L;F qx=p.x-a.x,qy=p.y-a.y;F t=(qx*ex+qy*ey)/L,n=qx*-ey+qy*ex;n+=.15f*L*(4*t*(1-t));F tc=cl(t,0,1);F ww=w*1.95f*powf(tc+.06f,.42f)*powf(1-tc,.50f);F e=std::max(fabsf(n)-ww,std::max(-t,t-1)*L);F top=p.z-z-th*(1-.85f*fabsf(n)/std::max(ww,.02f));F gr=.0f;return std::max(std::max(e*.75f,(top+gr)*.62f),z-.05f-p.z);}
static F gemS(V p,F sx,F sy,F z0,F hh,int n,F rot){p.x/=sx;p.y/=sy;F r=0,r2=0;for(int i=0;i<n;i++){F a=2*PI*(i+.5f)/n+rot;r=std::max(r,p.x*cosf(a)+p.y*sinf(a));a+=PI/n;r2=std::max(r2,p.x*cosf(a)+p.y*sinf(a));}
 F z=(p.z-z0)/hh;F d=std::max(std::max(r-1.f,(r+z*.46f-1.16f)*.91f),std::max((r2+z*.80f-1.34f)*.78f,z-1.f));d=std::max(d,-z);return d*std::min(std::min(sx,sy),hh)*.85f;}
static F link(V p,V c,F ang,bool flat,F s){p=p-c;F ca=cosf(ang),sa=sinf(ang);V q(p.x*ca+p.y*sa,-p.x*sa+p.y*ca,p.z);if(!flat)std::swap(q.y,q.z);F a=std::max(fabsf(q.x)-.085f*s,0.f);F r=H(a,q.y)-.085f*s;return H(r,q.z)-.036f*s;}
static F shard(V p,V c,V d,F hl,F r){V q=p-c;V u=nz(d),v=nz(cross(u,V(0,0,1))),w=cross(u,v);F t=dot(q,u),a=fabsf(dot(q,v)),b=fabsf(dot(q,w));F h=std::max(a,a*.5f+b*.866f);return std::max(std::max(h-r,(h*.86f+(t-hl)*.50f)),-t-hl)*.9f;}
static D mapd(V p){D d={1e9,0};F ax=fabsf(p.x),az=fabsf(p.z);V q(ax,p.y,p.z);F s=poly(SH,p.x,p.y);
 // frame: a ridged rim, a thin inner line, the field inside
 F rw=T<2?.072f:.078f;F rim=std::max(std::max(s,-(s+2*rw)),(p.z+.95f*fabsf(s+rw)-.235f)*.72f);rim=std::max(rim,-.10f-p.z);U(d,rim,RIMM);
 F s2=s+2*rw+.020f;F fz=.075f+.085f*(1-cl(ax/.55f,0,1));F fld=std::max(s2-.02f,(p.z-fz)*.95f);fld=std::max(fld,-.10f-p.z);U(d,fld,FIELD);
 F ln=std::max(fabsf(s2+.052f)-.013f,(p.z-fz-.022f)*.9f);ln=std::max(ln,-p.z);U(d,ln,TRIM);
 if(T<3){F R=T==0?.30f:.33f;F r=H(p.x,p.y-.06f);F z1=.23f;F bo=std::max(r-R,(p.z-z1-.0f)*1.f);bo=std::max(bo,(r-R+p.z-z1+.05f)*.7071f);bo=std::max(bo,-p.z);F dish=std::max(r-(R-.085f),.205f+.10f*(r/R)*(r/R)*-1+.03f-p.z);bo=std::max(bo,-dish);F k=keyh(p.x,p.y-.02f,.235f);U(d,std::max(bo,-std::max(k,.10f-p.z)),TRIM);U(d,std::max(std::max(k-.01f,p.z-.115f),-p.z),DARK);
  F kr=std::max(fabsf(k-.018f)-.018f,p.z-.245f+.4f*fabsf(k-.018f));U(d,std::max(kr,.1f-p.z),RIMM);
  if(T==0){for(int i=0;i<3;i++){const F X[3]={.46f,.40f,0},Y[3]={.56f,-.20f,-.60f};V c(X[i]-(i==0?.06f:0.f),Y[i]-(i==0?.06f:0.f),.12f);U(d,len(q-c)-.045f,TRIM);}}
 }else{F sx=T==3?.335f:T==4?.36f:.37f,sy=T==3?.43f:T==4?.40f:.44f;int n=T==3?6:8;F rot=T==3?0:0;V g(p.x,p.y-.06f,p.z);
  F r=0;for(int i=0;i<n;i++){F a=2*PI*(i+.5f)/n+rot;r=std::max(r,g.x/sx*cosf(a)+g.y/sy*sinf(a));}F rr=(r-1)*std::min(sx,sy);F bz=std::max(fabsf(rr-.030f)-.042f,(p.z+.9f*fabsf(rr-.030f)-.235f)*.74f);U(d,std::max(bz,-p.z),TRIM);
  F ge=gemS(g,sx,sy,.11f,.24f,n,rot);U(d,ge,GEM);
  F k=keyh(p.x,p.y-.05f,T==3?.185f:.19f);F kz=p.z-.385f+.5f*std::max(k+.03f,0.f);F kk=std::max(std::max(k,kz),.352f-p.z);U(d,kk,TRIM);F ki=keyh(p.x,p.y-.05f,T==3?.115f:.12f);U(d,std::max(std::max(ki,p.z-.392f),.36f-p.z),DARK);}
 if(T==1){U(d,link(q,V(.765f,.33f,-.02f),-.55f,true,1.45f),SUB);U(d,link(q,V(.905f,.165f,-.02f),-1.10f,false,1.45f),SUB);U(d,link(q,V(.955f,-.055f,-.02f),-1.48f,true,1.45f),SUB);F r=H(p.x,p.y-.74f);(void)r;U(d,shard(q,V(0,.66f,.12f),V(0,1,0),.10f,.05f),TRIM);U(d,len(q-V(0,-.62f,.12f))-.055f,TRIM);}
 if(T==2||T>=4){F c=poly(CR,p.x,p.y);F zz=T==2?.17f:.19f;F cd=std::max(c,(az+.55f*std::max(c+.16f,0.f)+.10f*ax-zz-.05f)*.78f);U(d,cd,T==2?TRIM:TRIM);
  F by=T==2?.80f:.84f;F bd=std::max(std::max(fabsf(p.y-by)-.048f,ax-(T==2?.335f:.44f)),(az-.255f+1.1f*fabsf(p.y-by))*.66f);U(d,bd,RIMM);
  if(T==2){U(d,len(q-V(0,1.18f,0))-.062f,RIMM);U(d,len(q-V(.28f,1.08f,0))-.048f,RIMM);}else{U(d,len(q-V(.26f,1.19f,0))-.048f,RIMM);U(d,len(q-V(.47f,1.09f,0))-.044f,RIMM);V g(p.x,p.y-1.00f,p.z);U(d,gemS(g,.075f,.10f,.15f,.12f,6,0),GEM);U(d,len(q-V(0,1.33f,0))-.062f,RIMM);}}
 if(T==2){U(d,feather(q,{.58f,.12f},{1.20f,.74f},.098f,.02f,.11f),WING);U(d,feather(q,{.58f,-.06f},{1.17f,.40f},.092f,-.02f,.11f),WING);U(d,feather(q,{.54f,-.22f},{1.04f,.10f},.082f,-.06f,.11f),WING);}
 if(T==3){U(d,shard(q,V(.70f,.50f,-.02f),V(.75f,.80f,0),.40f,.115f),SHARD);U(d,shard(q,V(.80f,.14f,-.04f),V(1,.22f,0),.30f,.100f),SHARD);U(d,shard(q,V(.62f,-.30f,-.04f),V(1,-.45f,0),.32f,.088f),SHARD);U(d,shard(q,V(.34f,.78f,-.04f),V(.38f,1,0),.30f,.100f),SHARD);U(d,shard(q,V(0,.86f,.0f),V(0,1,0),.34f,.120f),SHARD);}
 if(T>=4){int n=T==4?4:6;for(int i=0;i<n;i++){F t=(F)i/(n-1);F a0=mx(T==4?.95f:1.02f,T==4?.10f:.02f,t);F L=mx(T==4?.92f:1.02f,T==4?.50f:.48f,t);F sx=.60f-.10f*t,sy=mx(.36f,-.34f,t);P2 a={sx,sy},b={sx+L*cosf(a0),sy+L*sinf(a0)};U(d,feather(q,a,b,mx(.115f,.082f,t),.05f-.035f*i,.11f),(T==5&&i%2)?SUB:WING);}}
 F kp=-std::min(0.f,0.f);(void)kp;return d;}
static V nrm(V p){const F e=.0009f;V s;const V o[4]={V(1,-1,-1),V(-1,-1,1),V(-1,1,-1),V(1,1,1)};for(int i=0;i<4;i++)s=s+o[i]*mapd(p+o[i]*e).d;return nz(s);}
static bool march(V o,V d,F&t,bool in,int&m){const F lo=-.5f,hi=.62f;F lim=12;if(!in){F a=1e9;if(fabsf(d.z)>1e-5f){F t0=(lo-o.z)/d.z,t1=(hi-o.z)/d.z;if(t0>t1)std::swap(t0,t1);if(t0>t)t=t0;lim=std::min(lim,t1);}(void)a;}
 for(int i=0;i<(in?110:190)&&t<lim;i++){V p=o+d*t;if(!in&&(fabsf(p.x)>1.7f||fabsf(p.y)>1.7f)&&t>0&&(p.x*d.x+p.y*d.y)>0)return false;D h=mapd(p);F q=in?-h.d:h.d;if(q<.0008f&&h.m){m=h.m;return true;}t+=std::max(q*.80f,.0007f);}return false;}
struct R{unsigned long long s;F operator()(){s^=s<<13;s^=s>>7;s^=s<<17;return((s>>24)&0xffffff)/16777216.f;}};
static V env(V d){V c=mx(V(.035,.035,.045),V(.20,.23,.30),ss(-.3,1,d.y));
 auto box=[&](V n,V up,F hx,F hy,F soft){n=nz(n);V u=nz(cross(up,n)),v=cross(n,u);F z=dot(d,n);if(z<=0)return 0.f;F a=fabsf(dot(d,u)/z),b=fabsf(dot(d,v)/z);return ss(hx+soft,hx-soft,a)*ss(hy+soft,hy-soft,b);};
 c=c+V(7.6,7.2,6.7)*box(V(-.45,.9,.55),V(1,0,0),.42f,.60f,.06f);c=c+V(2.6,3.1,4.0)*box(V(.95,.25,.45),V(0,1,0),.16f,.9f,.04f);c=c+V(3.4,2.6,1.9)*box(V(-.9,.12,-.35),V(0,1,0),.22f,.8f,.06f);c=c+V(2.4,2.7,3.3)*box(V(.25,.55,-.9),V(1,0,0),.18f,.9f,.06f);F fz=ss(.35f,1,d.z);c=c+V(1.55,1.45,1.35)*fz*ss(-.55f,.75f,d.y+.25f*d.x);c=c+V(1.5,1.45,1.4)*box(V(-.10,.34,1),V(0,1,0),.75f,.13f,.12f);return c;}
static V bas(V n,V l){V s=fabsf(n.y)<.9f?V(0,1,0):V(1,0,0);V u=nz(cross(s,n)),v=cross(n,u);return u*l.x+v*l.y+n*l.z;}
static V ggx(V n,F a,R&r){F u=r(),v=r()*2*PI;F ct=sqrtf((1-u)/(1+(a*a-1)*u)),st=sqrtf(std::max(0.f,1-ct*ct));return bas(n,V(st*cosf(v),st*sinf(v),ct));}
static V cosd(V n,R&r){F u=r(),v=r()*2*PI,s=sqrtf(u);return bas(n,V(s*cosf(v),s*sinf(v),sqrtf(1-u)));}
struct Mt{V f;F a;};
static Mt mat(int m,V p,V n,F nv){F w=fbm(p*9.f+V(T*3),3);F br=fbm(V(p.x*5,p.y*60,p.z*5),2);
 //                bronze                silver               gold                amethyst            diamond              legend
 static const V rim[6]={V(.80f,.42f,.20f),V(.86f,.88f,.93f),V(1.0f,.68f,.22f),V(1.0f,.70f,.30f),V(.90f,.93f,.98f),V(1.0f,.66f,.22f)};
 static const V fld[6]={V(.30f,.125f,.050f),V(.26f,.31f,.40f),V(.62f,.30f,.050f),V(.16f,.035f,.36f),V(.05f,.21f,.42f),V(.16f,.010f,.022f)};
 static const V trm[6]={V(.96f,.54f,.27f),V(.95f,.96f,.99f),V(1.0f,.76f,.30f),V(1.0f,.74f,.34f),V(1.0f,.80f,.42f),V(1.0f,.74f,.29f)};
 static const V sub[6]={V(.6f),V(.62f,.66f,.74f),V(1.0f,.7f,.3f),V(.6f),V(.7f),V(.42f,.030f,.045f)};
 static const V wng[6]={V(.6f),V(.8f),V(1.0f,.72f,.27f),V(.6f),V(.86f,.92f,1.0f),V(1.0f,.68f,.24f)};
 Mt r;if(m==RIMM)r={rim[T],.15f+.07f*w};else if(m==FIELD){r={fld[T]*(.50f+.30f*w),.22f+.08f*br};V c=r.f;r.f=mx(c,V(1),.02f+.5f*powf(1-nv,5));}else if(m==TRIM)r={trm[T],.12f+.05f*w};else if(m==SUB)r={sub[T],.18f};else if(m==WING)r={wng[T],.16f+.10f*br};else r={V(.012f,.010f,.014f),.35f};return r;}
static V absb(int m){if(T==3)return m==SHARD?V(2.3f,5.6f,.45f):V(1.9f,5.2f,.28f);if(T==4)return V(1.35f,.34f,.06f);return V(.30f,7.5f,6.4f);}
static V path(V o,V d,R&r,bool&hit0,V&gn){V L,Tp(1);hit0=false;bool in=false;int im=0;F t=0;gn=V(0);
 for(int b=0;b<12;b++){int m=0;t=b?.003f:0;bool h=march(o,d,t,in,m);if(in){F tt=h?t:.05f;V a=absb(im);Tp=Tp*V(expf(-a.x*tt),expf(-a.y*tt),expf(-a.z*tt));if(!h){in=false;o=o+d*tt;continue;}}
  if(!h){if(b==0)return L;L=L+Tp*env(d);break;}if(b==0)hit0=true;V p=o+d*t;V n=nrm(p);if(b==0)gn=n+V(m*3.f);
  if(in&&m!=im&&m!=GEM&&m!=SHARD){in=false;}
  if(m==GEM||m==SHARD){if(b==0){V g=T==3?V(.34f,.06f,.78f):T==4?V(.16f,.62f,.95f):V(.95f,.035f,.05f);F fc=.5f+.5f*dot(n,nz(V(-.75f,.62f,.1f)));int hh_=hs(int(floorf(n.x*5+9)),int(floorf(n.y*5+9)),3)&255;fc=fc*.75f+.25f*hh_/255.f;L=L+Tp*(g*(.05f+.55f*fc*fc)+V(1)*(T==4?.55f:.22f)*powf(fc,5));}
   F io=T==4?1.9f:1.62f;F eta=io;V N=in?-n:n;F c=-dot(d,N);if(c<0){N=-N;c=-c;}F e=in?eta:1/eta;F k=1-e*e*(1-c*c);F r0=(io-1)/(io+1);r0*=r0;F cc=in?(k>0?sqrtf(k):0):c;F fr=k<0?1:r0+(1-r0)*powf(1-cc,5);if(r()<fr){d=nz(d+N*(2*c));o=p+N*.003f;}else{d=nz(d*e+N*(e*c-sqrtf(k)));o=p-N*.003f;in=!in;im=m;}continue;}
  if(dot(n,d)>0)n=nz(n-d*(1.01f*dot(n,d)));F nv=std::max(-dot(n,d),0.f);Mt M=mat(m,p,n,nv);V hh=ggx(n,M.a*M.a,r);V q=d-hh*(2*dot(d,hh));if(dot(q,n)<=0)break;F fc=powf(1-std::max(dot(q,hh),0.f),5);Tp=Tp*mx(M.f,V(1),m==DARK?0:fc*.7f);o=p+n*.002f;d=q;
  if(b>2){F q2=std::min(std::max(Tp.x,std::max(Tp.y,Tp.z)),1.f);if(r()>q2)break;Tp=Tp*(1/std::max(q2,.01f));}}
 F mv=std::max(L.x,std::max(L.y,L.z));F cap=hit0?10.f:6.f;if(mv>cap)L=L*(cap/mv);return L;}
static F film(F x){x*=.92f;return cl((x*(2.51f*x+.03f))/(x*(2.43f*x+.59f)+.14f),0,1);}

int main(int n,char**v){T=atoi(v[1]);int W=atoi(v[2]),HH=W,spp=atoi(v[3]);init();F pit=.10f;V fw=nz(V(0,-sinf(pit),-cosf(pit)));V ri(1,0,0),up=cross(ri,fw);V at(0,.10f,0);
 std::vector<V> img(W*HH);std::vector<F> al(W*HH),vr(W*HH);std::vector<V> gd(W*HH);
#pragma omp parallel for schedule(dynamic,2)
 for(int y=0;y<HH;y++)for(int x=0;x<W;x++){R r;r.s=(unsigned long long)(y*W+x+1)*0x9E3779B97F4A7C15ull+77;for(int i=0;i<4;i++)r();V c,G;F A=0,l2=0,l1=0;for(int s=0;s<spp;s++){if(s==12&&A==0)break;F px=(x+r()-W*.5f)/W*2*1.42f,py=-(y+r()-HH*.5f)/W*2*1.42f;V o=at+ri*px+up*py-fw*6,d=fw;bool h;V gn;V l=path(o,d,r,h,gn);G=G+gn*(1.f/spp);if(h){l=V(l.x/(1+l.x*.05f),l.y/(1+l.y*.05f),l.z/(1+l.z*.05f));c=c+l;A+=1;F y_=(l.x+l.y+l.z)/3;l1+=y_;l2+=y_*y_;}}gd[y*W+x]=G;if(A>1){l1/=A;vr[y*W+x]=std::max(l2/A-l1*l1,0.f)/A;}img[y*W+x]=A>0?c*(1/A):V(0);al[y*W+x]=A/spp;}
 for(int it=0;it<4;it++){int st=1<<it;std::vector<V> o2=img;std::vector<F> v2=vr;const F kw[3]={.375f,.25f,.0625f};
#pragma omp parallel for
  for(int y=0;y<HH;y++)for(int x=0;x<W;x++){int i=y*W+x;if(al[i]<=0)continue;F yi=(img[i].x+img[i].y+img[i].z)/3,lv=0,lw=0;for(int a=-1;a<2;a++)for(int b=-1;b<2;b++){int X1=x+a,Y1=y+b;if(X1<0||Y1<0||X1>=W||Y1>=HH)continue;lv+=vr[Y1*W+X1];lw+=1;}lv/=lw;V c;F ws=0,vs=0;for(int b=-2;b<3;b++)for(int a=-2;a<3;a++){int X1=x+a*st,Y1=y+b*st;if(X1<0||Y1<0||X1>=W||Y1>=HH)continue;int j=Y1*W+X1;if(al[j]<=0)continue;V g=gd[i]-gd[j];F yj=(img[j].x+img[j].y+img[j].z)/3;F w=kw[abs(a)]*kw[abs(b)]*expf(-dot(g,g)*60-(yi-yj)*(yi-yj)/(3.0f*lv+1e-7f));if(a||b)w*=al[j];c=c+img[j]*w;vs+=w*w*vr[j];ws+=w;}if(ws>0){o2[i]=c*(1/ws);v2[i]=vs/(ws*ws);}}img=o2;vr=v2;}
 std::vector<unsigned short> q(W*HH*4);for(int i=0;i<W*HH;i++){V c=img[i];F e[3]={c.x,c.y,c.z};for(int k=0;k<3;k++)q[i*4+k]=(unsigned short)(powf(film(e[k]),1/2.2f)*65535);q[i*4+3]=(unsigned short)(al[i]*65535);}
 FILE*f=fopen(v[4],"wb");fwrite(q.data(),8,W*HH,f);fclose(f);return 0;}
