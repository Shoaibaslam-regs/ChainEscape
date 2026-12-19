// Inferno Energy in loose pieces for its break (from structures/chain.cpp).
// inferno SKIN piece W H SPP OUT ROLL     SKIN: 4 link, 5 lock case, 6 shackle
// env MASK 0 all, 1 lava, 2 iron   SPLIT 0 none, 1/-1 top/bottom, 2/-2 right/left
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
enum{STEEL=1,PLAT,BLACK,GOLD,SCALE,RIM,ICE,LAVA,IRON,FLOOR};
static int MASK=0,SPLIT=0;struct D{F d;int m;};static inline void U(D&a,F d,int m){if(MASK==1&&m!=LAVA)return;if(MASK==2&&m==LAVA)return;if(d<a.d){a.d=d;a.m=m;}}
static F cone2(V p,V a,V b,F r1,F r2){V q=b-a;F t=cl(dot(p-a,q)/dot(q,q),0,1);return(len(p-a-q*t)-mx(r1,r2,t))*.85f;}
static inline F oct(F x,F y,F r){x=fabsf(x);y=fabsf(y);return std::max(std::max(x,y),(x+y)*.7071f)-r;}
// a six sided crystal along dir, sharp at both ends
struct XT{V c,u,v,w;F hl,r;};
static F xtal(V p,const XT&k){V q=p-k.c;F t=dot(q,k.u),a=dot(q,k.v),b=dot(q,k.w);a=fabsf(a);b=fabsf(b);F h=std::max(a,a*.5f+b*.866f);F tp=fabsf(t)-k.hl;return std::max(h-k.r,(h*.90f+tp*.436f)-k.r*.12f);}
static XT mk(V c,V d,F hl,F r,F spin){XT k;k.c=c;k.u=nz(d);V s=fabsf(k.u.z)<.9f?V(0,0,1):V(1,0,0);V v=nz(cross(k.u,s)),w=cross(k.u,v);k.v=v*cosf(spin)+w*sinf(spin);k.w=w*cosf(spin)-v*sinf(spin);k.hl=hl;k.r=r;return k;}
static std::vector<XT> X;
static void seg(V a,V b,F oa,F ob,F r,F sp){V u=nz(b-a);V p=a-u*oa,q=b+u*ob;X.push_back(mk((p+q)*.5f,u,len(q-p)*.5f,r,sp));}
static void init(){V L(-.645f,0,0),R_(.645f,0,0),a(-.17f,.44f,.03f),b(.24f,.42f,-.03f),c(-.24f,-.42f,.03f),d(.17f,-.44f,-.03f);
 seg(L,a,.17f,.36f,.135f,.2f);seg(a,b,.20f,.40f,.120f,.5f);seg(b,R_,.16f,.17f,.125f,.9f);seg(L,c,.17f,.16f,.125f,.4f);seg(c,d,.40f,.20f,.120f,.1f);seg(d,R_,.36f,.17f,.135f,.7f);}
static F scaleS(V p,F W,F&edge){F u=(p.x+.52f)/1.42f;F uc=cl(u,0,1);F w=W*(1-powf(uc,2.4f))*(.74f+.62f*uc);F y=fabsf(p.y);edge=std::min(w-y,(u)*1.42f+.02f);
 F ke=expf(-y/.045f);F z0=.285f+.155f*uc-.92f*y*y+.020f*ke*ss(0,.25f,uc)+.060f*ss(.60f,1,uc);F rim=ss(.075f,.045f,edge);F th=.030f+.016f*rim;
 F rg=(.0055f*sinf(edge*88)*ss(.40f,.10f,edge)+.034f*expf(-y/.03f)*ss(.02f,.2f,uc)*ss(1,.8f,uc))*(1-rim);F dz=fabsf(p.z-z0-rg)-th;return std::max(std::max(dz*.72f,(y-w)*.62f),std::max(-u,u-1)*1.42f);}
static D linkS(int S,V p,int idx,bool fine){D d={1e9,0};
 if(S==0){F a=std::max(fabsf(p.x)-.33f,0.f);F c=H(a,p.y)-.34f;F r=.165f;if(p.y>0){F g=expf(-p.x*p.x/.010f);r+=.022f*g*(1+.22f*cosf(p.x*95));}F e=H(c,p.z)-r;if(fine&&e<.05f)e+=.010f*(vn(p*9.f+V(idx*5))-.5f)+.0035f*(vn(p*26.f)-.5f);U(d,e*.96f,STEEL);}
 if(S==1){const F w=.60f,h=.56f,L=H(w,h);F rh=(fabsf(p.x)*h+fabsf(p.y)*w-w*h)/L,z=fabsf(p.z);F lx=p.x+.5f,rx=p.x-.5f;F cut=std::max(.205f-H(lx,p.y),.205f-H(rx,p.y));
  F fr=std::max(std::max(rh,-(rh+.175f)),(z+.95f*fabsf(rh+.0875f)-.175f)*.72f);U(d,std::max(fr,cut),PLAT);
  F st=std::max(rh+.235f,(z-.045f+.95f*(rh+.235f))*.72f);U(d,st,BLACK);
  F bar=std::max(std::max(fabsf(p.y)-.050f,z-.042f),fabsf(p.x)-.33f);U(d,bar,BLACK);
  F tg=std::max(std::min(oct(lx,p.y,.165f),std::max(fabsf(p.y)-.10f,fabsf(p.x+.33f)-.07f)),z-.048f);U(d,tg,PLAT);
  F fk=std::max(std::min(oct(rx,p.y,.165f),std::max(fabsf(p.y)-.10f,fabsf(p.x-.33f)-.07f)),fabsf(z-.092f)-.036f);U(d,fk,PLAT);
  F o=oct(rx,p.y,0);U(d,std::max(o-.062f,z-.15f),GOLD);U(d,std::max(std::max(o-.115f,.128f-z),(z-.128f+.75f*(o-.06f)-.052f)*.8f),GOLD);}
 if(S==2){F e;F s=scaleS(p,.56f,e);U(d,s,e<.052f?RIM:SCALE);s=scaleS(V(p.x,-p.y,-p.z),.56f,e);U(d,s,e<.052f?RIM:SCALE);
  for(int k=-1;k<=1;k+=2){V q(p.x+.5f,-p.z*k,p.y*k);s=scaleS(q,.40f,e);U(d,s+.0f,e<.052f?RIM:SCALE);}
  U(d,len(V(p.x-.5f,p.y,p.z))-.185f,GOLD);U(d,std::max(H(p.y,p.z)-.11f,fabsf(p.x)-.42f),GOLD);F cx=p.x+.40f;U(d,H(H(p.y,p.z)-.175f,cx)-.055f,GOLD);U(d,H(H(p.y,p.z)-.165f,p.x+.60f)-.04f,GOLD);}
 if(S==3){F e=1e9;for(auto&k:X)e=std::min(e,xtal(p,k));if(fine&&e<.04f)e+=.005f*(vn(p*11.f+V(idx*3))-.5f);U(d,e*.95f,ICE);}
 if(S==4){F r=H(p.y,p.z),ax=fabsf(p.x);F co=(len(V(p.x/.34f,p.y/.255f,p.z/.255f))-1)*.24f;if(co<.1f)co-=.035f*(fbm(p*6.5f+V(idx*9),3)-.45f);U(d,co*.8f,LAVA);
  F R=.175f+.215f*cosf(std::min(ax/.40f,1.f)*PI*.5f);F tw=p.x*2.7f;F an=atan2f(p.z,p.y)-tw;F s=2*PI/3;an-=s*floorf(an/s+.5f);F br=.088f-.018f*ss(.1f,.4f,ax);F bx=r*cosf(an)-R,by=r*sinf(an);F bd=std::max(H(bx*.85f,by)-br,ax-.42f);if(fine&&bd<.05f)bd+=.018f*(fbm(p*8.f+V(idx*4),2)-.5f);U(d,bd*.62f,IRON);
  F ta=std::max(fabsf(an)*0.f,0.f);(void)ta;F sp=H(by,p.x)-.070f*cl((.60f-r)/.20f,0,1);if(cosf(an)>0)U(d,std::max(std::max(sp,r-.60f),.34f-r)*.7f,IRON);
  F cr=H(std::max(fabsf(ax-.375f)-.015f,0.f),r-.165f)-.066f;if(fine&&cr<.05f)cr+=.010f*(vn(p*14.f)-.5f);U(d,cr*.95f,IRON);F bl=len(V(p.x-.5f,p.y,p.z))-.150f;if(bl<.05f)bl-=.012f*(fbm(p*11.f+V(idx*2),2)-.5f);U(d,bl*.9f,LAVA);}
 if(S==5){F r=H(p.x,p.y),an=atan2f(p.y,p.x);F co=(len(V(p.x/.66f,p.y/.66f,(p.z-.02f)/.36f))-1)*.34f;if(co<.1f)co-=.040f*(fbm(p*5.5f,3)-.45f);U(d,co*.8f,LAVA);
  F n=fine?.020f*(fbm(p*7.f,3)-.5f):0;U(d,(H(H(r-.74f,0)*.85f,p.z)-.150f+n)*.9f,IRON);U(d,(H(r-.60f,p.z-.14f)-.050f+n*.5f)*.9f,IRON);
  F s=2*PI/6;F tw=an-1.15f*(r-.2f);F a=tw-s*floorf(tw/s+.5f);F by=r*sinf(a);F zc=.40f-.30f*r*r;F w=.075f-.030f*(1-cl((r-.2f)/.5f,0,1));F cl_=H(by*.9f,(p.z-zc)*1.0f)-w;U(d,std::max(std::max(cl_,r-.74f),.20f-r)*.55f,IRON);
  F s9=2*PI/9;F b9=an+.2f;b9-=s9*floorf(b9/s9+.5f);F sx=r*cosf(b9),sy=r*sinf(b9);U(d,std::max(std::max(H(sy,p.z)-.085f*cl((1.10f-sx)/.28f,0,1.2f),.74f-sx),sx-1.09f)*.75f,IRON);
  F pl=std::max(r-.375f,fabsf(p.z-.40f)-.055f);F kh=std::min(H(p.x,p.y-.10f)-.145f,std::max(fabsf(p.x)-.070f-.22f*std::max(.02f-p.y,0.f),fabsf(p.y+.10f)-.175f));U(d,std::max(pl,-kh)*.8f-.012f,IRON);U(d,(H(r-.38f,p.z-.43f)-.038f+n*.4f)*.9f,IRON);
  U(d,std::max(r-.33f,fabsf(p.z-.36f)-.03f),LAVA);}
 if(S==6){V q=p+V(0,.10f,0);F rr=q.y>0?H(q.x,q.y)-.56f:fabsf(q.x)-.56f;F t=q.y>0?atan2f(q.y,fabsf(q.x))*.56f:q.y;F cut=-(q.y+.80f);F r=H(rr,q.z);F a=atan2f(q.z,rr)-t*5.2f;U(d,std::max(r-.085f+.02f*(fbm(p*7.f,2)-.5f),cut)*.8f,LAVA);F s=2*PI/3;a-=s*floorf(a/s+.5f);F bx=r*cosf(a)-.105f,by=r*sinf(a);F n=fine?.014f*(fbm(p*9.f,2)-.5f):0;U(d,std::max(H(bx,by)-.066f+n,cut)*.55f,IRON);
  for(int k=0;k<3;k++){F ph=PI*.5f+(k-1)*.85f;V c=V(cosf(ph)*.56f,sinf(ph)*.56f,0),e=V(cosf(ph)*.84f,sinf(ph)*.84f,0);U(d,cone2(q,c,e,.105f,.006f),IRON);}}
 return d;}
struct Lk{V o,a,b,c;int i;};static std::vector<Lk> K;static int SK;static bool FLR=false;static F FY=-.8f;static F BR;
static inline V loc(const Lk&k,V p){V q=p-k.o;return V(dot(q,k.a),dot(q,k.b),dot(q,k.c));}
static D mapd(V p,bool fine,int*id=0){D d={1e9,0};for(auto&k:K){V q=p-k.o;F L2=dot(q,q);F bd=sqrtf(L2)-BR;if(bd>d.d)continue;if(bd>.35f){if(bd<d.d){d.d=bd;d.m=0;}continue;}D e=linkS(SK,loc(k,p),k.i,fine);if(SPLIT){F j=.05f*sinf(p.y*19)+.03f*sinf(p.y*43);F c=abs(SPLIT)==1?p.y+.04f*sinf(p.x*21):p.x+j;e.d=std::max(e.d,SPLIT>0?-c:c);}if(e.d<d.d){d=e;if(id)*id=&k-&K[0];}}return d;}
static V nrm(V p){const F e=.0011f;V s;const V o[4]={V(1,-1,-1),V(-1,-1,1),V(-1,1,-1),V(1,1,1)};for(int i=0;i<4;i++)s=s+o[i]*mapd(p+o[i]*e,true).d;return nz(s);}
struct R{unsigned long long s;F operator()(){s^=s<<13;s^=s>>7;s^=s<<17;return((s>>24)&0xffffff)/16777216.f;}};
static bool march(V o,V d,F&t,F tm,bool in,int&m,int&id){
 F fl=1e9;if(FLR&&!in&&d.y<-1e-4f)fl=(FY-o.y)/d.y;F lim=std::min(tm,fl);F lo=-1.7f,hi=1.7f; // slab around the chain
 if(!in){for(int a=1;a<3;a++){F oo=a==1?o.y:o.z,dd=a==1?d.y:d.z;F c=0,e=1e9;if(fabsf(dd)<1e-6f){if(oo<lo||oo>hi){t=fl;m=FLOOR;return fl<tm;}continue;}F t0=(lo-oo)/dd,t1=(hi-oo)/dd;if(t0>t1)std::swap(t0,t1);c=t0;e=t1;if(c>t)t=c;if(e<lim)lim=e;}}
 for(int i=0;i<(in?90:170)&&t<lim;i++){D h=mapd(o+d*t,false,&id);F q=in?-h.d:h.d;if(q<.0009f&&h.m){m=h.m;return true;}t+=std::max(q*.92f,.0007f);}
 if(in)return false;if(fl<tm){t=fl;m=FLOOR;return true;}return false;}
static V env(V d){V c=mx(V(.035,.035,.045),V(.20,.23,.30),ss(-.3,1,d.y));
 auto box=[&](V n,V up,F hx,F hy,F soft){n=nz(n);V u=nz(cross(up,n)),v=cross(n,u);F z=dot(d,n);if(z<=0)return 0.f;F a=fabsf(dot(d,u)/z),b=fabsf(dot(d,v)/z);return ss(hx+soft,hx-soft,a)*ss(hy+soft,hy-soft,b);};
 c=c+V(7.6,7.2,6.7)*box(V(-.45,.9,.55),V(1,0,0),.42f,.60f,.06f);c=c+V(2.6,3.1,4.0)*box(V(.95,.25,.45),V(0,1,0),.16f,.9f,.04f);c=c+V(3.4,2.6,1.9)*box(V(-.9,.12,-.35),V(0,1,0),.22f,.8f,.06f);c=c+V(2.4,2.7,3.3)*box(V(.25,.55,-.9),V(1,0,0),.18f,.9f,.06f);c=c+V(.75,.75,.80)*box(V(.12,.10,1),V(0,1,0),.60f,.16f,.10f);return c;}
static V bas(V n,V l){V s=fabsf(n.y)<.9f?V(0,1,0):V(1,0,0);V u=nz(cross(s,n)),v=cross(n,u);return u*l.x+v*l.y+n*l.z;}
static V ggx(V n,F a,R&r){F u=r(),v=r()*2*PI;F ct=sqrtf((1-u)/(1+(a*a-1)*u)),st=sqrtf(std::max(0.f,1-ct*ct));return bas(n,V(st*cosf(v),st*sinf(v),ct));}
static V cosd(V n,R&r){F u=r(),v=r()*2*PI,s=sqrtf(u);return bas(n,V(s*cosf(v),s*sinf(v),sqrtf(1-u)));}
static V heat(F t){return V(6.5f*ss(.05f,.62f,t),2.7f*ss(.28f,.95f,t)*ss(.1f,.9f,t),.75f*ss(.68f,1.05f,t));}
static V path(V o,V d,R&r,bool&hit0,bool strip,V&gn){gn=V(0);V L,T(1);hit0=false;bool in=false;F t=.0f;
 for(int b=0;b<11;b++){int m=0,id=0;F t0=b?.004f:0;t=t0;bool h=march(o,d,t,60,in,m,id);
  if(in){F fs=-logf(std::max(r(),1e-6f))/.22f;F tt=h?t:.2f;if(fs<tt){o=o+d*fs;T=T*V(.80,.94,.985);T=T*V(expf(-3.4f*fs),expf(-.75f*fs),expf(-.05f*fs));d=cosd(d,r);if(r()<.35f){F z=r()*2-1,a=r()*2*PI,s=sqrtf(1-z*z);d=V(s*cosf(a),s*sinf(a),z);}if(b>3){F q=std::max(T.x,std::max(T.y,T.z));if(r()>q)break;T=T*(1/q);}continue;}T=T*V(expf(-3.4f*tt),expf(-.75f*tt),expf(-.05f*tt));if(!h){in=false;o=o+d*tt;continue;}}
  if(!h){if(b==0)return L;L=L+T*env(d);break;}
  if(b==0)hit0=true;V p=o+d*t;
  if(m==FLOOR){F f=ss(16,4,len(V(p.x,0,p.z)));F n=fbm(V(p.x*2.2f,p.z*2.2f,3),4);V al=mx(V(.010,.0105,.014),V(.022,.023,.029),n);F fr=.014f+.30f*powf(1-std::max(-d.y,0.f),5);V N=V(0,1,0);
   if(r()<fr+.10f){V hh=ggx(N,.16f+.12f*n,r);V q=d-hh*(2*dot(d,hh));if(q.y<=0)break;T=T*(fr/(fr+.10f));o=p;d=q;}else{T=T*al*(1/(.9f-fr))*f;o=p;d=cosd(V(0,1,0),r);}continue;}
  V n=nrm(p);if(b==0)gn=n+V(m*3.f);V lp=loc(K[id],p);int ix=K[id].i;
  if(m==ICE){if(!in&&b<3){F e1=.5f*(1-fabsf(dot(d,n)));L=L+T*V(.03f,.16f,.30f)*(.14f+e1);}F eta=1.31f;V N=n;F fz=.015f+.16f*ss(.58f,.78f,fbm(lp*4.f+V(ix*7),3));N=ggx(n,fz*fz+.0005f,r);if(in)N=-N;F c=-dot(d,N);if(c<0){N=in?-n:n;c=std::max(-dot(d,N),.001f);}F e=in?eta:1/eta;F k=1-e*e*(1-c*c);F r0=.018f;F cc=in?(k>0?sqrtf(k):0):c;F fr=k<0?1:r0+(1-r0)*powf(1-cc,5);if(r()<fr){d=nz(d+N*(2*c));o=p+(in?-n:n)*.003f;}else{d=nz(d*e+N*(e*c-sqrtf(k)));o=p+(in?n:-n)*.003f;in=!in;}t=0;}
  else{V f;F a=.2f;V em;if(dot(n,d)>0)n=nz(n-d*(1.01f*dot(n,d)));F nv=std::max(-dot(n,d),0.f);
   if(m==STEEL){F w=fbm(lp*7.f+V(ix*3),4);F g=fbm(V(lp.x*5,lp.y*30,lp.z*30),3);f=mx(V(.30,.32,.36),V(.66,.68,.72),ss(.36,.66,w));a=mx(.34f,.17f,ss(.35,.7,w))+.07f*g;}
   else if(m==PLAT){f=V(.80,.83,.89);a=.085f+.05f*vn(lp*V(4,60,60));}
   else if(m==BLACK){f=V(.075,.085,.115);a=.14f;F fr=powf(1-nv,5);f=mx(f+V(.04),V(1),fr);}
   else if(m==GOLD){f=SK==1?V(1.0,.62,.40):V(1.0,.70,.29);a=.16f;}
   else if(m==RIM){f=V(.98,.66,.25);a=.19f+.14f*fbm(lp*12.f,2);}
   else if(m==SCALE){F w=fbm(lp*6.f+V(ix*2),3);f=mx(V(.006,.11,.085),V(.015,.30,.17),w);f=mx(f,V(.02,.22,.46),powf(1-nv,1.5f)*.9f);f=mx(f,V(.16,.36,.05),ss(.45f,.95f,lp.x)*.45f);a=.20f+.14f*w;if(r()<.05f+.6f*powf(1-nv,5)){f=V(1);a=.06f;}}
   else if(m==IRON){F rr=H(lp.y,lp.z);F w=fbm(lp*9.f+V(ix*6),4);f=mx(V(.055,.045,.045),V(.20,.16,.15),ss(.4,.7,w));a=.26f+.2f*w;F ax=fabsf(lp.x);if(SK==5){rr=.30f;ax=0;}if(SK==6){rr=.30f;ax=0;}F in2=SK==4?ss(.34f,.20f,rr-.10f*w)*ss(.46f,.30f,ax):SK==5?.75f*ss(.40f,.10f,lp.z)*ss(.70f,.5f,H(lp.x,lp.y)):0;in2*=in2;em=heat(in2*.46f)*.42f;f=mx(f,V(.30,.27,.27),ss(.36f,.46f,rr)*.6f);F ck=fabsf(fbm(lp*(SK==4?5.5f:2.6f)+V(ix*11),4)-.5f);em=em+heat(.46f)*ss(.011f,.002f,ck)*.8f*ss(.42f,.30f,rr);}
   else{F w=fbm(lp*8.f+V(ix*13),4);F ck=fabsf(fbm(lp*5.f+V(ix*5,3,1),4)-.5f);F h1=ss(.15f,.0f,ck)*.62f+.34f*ss(.42f,.70f,w);em=heat(cl(h1+.10f,0,.95f))*.80f;f=V(.06);a=.5f;}
   L=L+T*em;V hh=ggx(n,a*a,r);V q=d-hh*(2*dot(d,hh));if(dot(q,n)<=0)break;F fc=powf(1-std::max(dot(q,hh),0.f),5);T=T*mx(f,V(1),fc*.8f);o=p+n*.002f;d=q;}
  if(b>2){F q=std::min(std::max(T.x,std::max(T.y,T.z)),1.f);if(r()>q)break;T=T*(1/std::max(q,.01f));}}
 F mxv=std::max(L.x,std::max(L.y,L.z));F cap=hit0?14.f:6.f;if(mxv>cap)L=L*(cap/mxv);return L;}
static F film(F x){x*=.92f;return cl((x*(2.51f*x+.03f))/(x*(2.43f*x+.59f)+.14f),0,1);}
static void add(V a,V b,int i,F roll){Lk k;k.o=(a+b)*.5f;k.a=nz(b-a);V z=nz(V(0,0,1)-k.a*k.a.z);V y=cross(z,k.a);k.b=y*cosf(roll)+z*sinf(roll);k.c=cross(k.a,k.b);k.i=i;K.push_back(k);}
int main(int n,char**v){SK=atoi(v[1]);std::string sh=v[2];int W=atoi(v[3]),HH=atoi(v[4]),spp=atoi(v[5]);F tm=n>7?atof(v[7]):0;init();BR=SK==0?.86f:SK==1?.66f:SK==2?1.18f:SK==3?1.08f:.70f;
 auto roll=[&](int i){return SK==0?((i&1)?-.62f:.95f):SK==3?((i&1)?-1.22f:.35f):SK==4?i*.55f:0.f;};
 F gap=1;int a=-6,b=6;F yaw=.24f,pit=.36f,dist=19,fov=.205f;V at;bool ortho=false;
 if(sh=="hero"){FLR=true;FY=SK==0?-.52f:SK==1?-.60f:SK==2?-.56f:SK==3?-.68f:-.62f;}
 if(sh=="link"){a=b=0;FLR=true;FY=-.72f;yaw=.55f;pit=.42f;fov=.066f;at=V(SK==2?.12f:0,-.03f,0);}
 if(sh=="joint"){a=-2;b=2;FLR=true;FY=-.72f;yaw=.42f;pit=.42f;fov=.047f;if(SK==1||SK==4)gap=1.0f;if(SK==2)gap=1.42f;at=V(SK==2?-.1f:0,0,0);}
 if(sh=="strip"){a=-6;b=6;yaw=0;pit=.20f;ortho=true;}
 if(sh=="move"){yaw=.16f;pit=.20f;fov=.19f;a=-5;b=5;}
 if(sh=="move"){std::vector<V> J;V p(0);F amp=.62f;std::vector<F> A;for(int i=-5;i<=6;i++)A.push_back(amp*cosf(i*.72f-tm*2*PI)*(.55f));J.push_back(V(0));for(int i=0;i<11;i++){F g=A[i];p=p+V(cosf(g),sinf(g),0);J.push_back(p);}V c;for(auto&j:J)c=c+j*(1.f/J.size());for(int i=0;i<11;i++)add(J[i]-c,J[i+1]-c,i-5,roll(i-5));}
 else for(int i=a;i<=b;i++){F s=sh=="joint"?.5f:0;V c((i+s)*gap,0,0);V h(.5f,0,0);add(c-h,c+h,i,sh=="link"&&SK==0?.12f:sh=="link"&&SK==3?.15f:roll(i));}
 if(sh=="piece"){K.clear();yaw=0;pit=SK==4?.20f:.10f;ortho=true;BR=SK==4?.70f:1.5f;add(V(-.5f,0,0),V(.5f,0,0),SK==4?(int)lrintf(tm):0,SK==4?tm*.55f:0);}
 if(getenv("MASK"))MASK=atoi(getenv("MASK"));if(getenv("SPLIT"))SPLIT=atoi(getenv("SPLIT"));
 V fw=nz(V(sinf(yaw)*cosf(pit),-sinf(pit),-cosf(yaw)*cosf(pit)));V ri=nz(cross(fw,V(0,1,0))),up=cross(ri,fw);V eye=at-fw*dist;
 std::vector<V> img(W*HH);std::vector<F> al(W*HH),vr(W*HH);std::vector<V> gd(W*HH);
#pragma omp parallel for schedule(dynamic,2)
 for(int y=0;y<HH;y++)for(int x=0;x<W;x++){R r;r.s=(unsigned long long)(y*W+x+1)*0x9E3779B97F4A7C15ull+77;for(int i=0;i<4;i++)r();V c,G;F A=0,l2=0,l1=0;for(int s=0;s<spp;s++){F px=(x+r()-W*.5f)/W*2,py=-(y+r()-HH*.5f)/W*2;V o,d;if(ortho){o=ri*(px*1.3f)+up*(py*1.3f)-fw*6;d=fw;}else{o=eye;d=nz(fw+ri*(px*fov)+up*(py*fov));}bool h;V gn;V l=path(o,d,r,h,ortho,gn);G=G+gn*(1.f/spp);if(h){l=V(l.x/(1+l.x*.04f),l.y/(1+l.y*.04f),l.z/(1+l.z*.04f));c=c+l;A+=1;F y_=(l.x+l.y+l.z)/3;l1+=y_;l2+=y_*y_;}}gd[y*W+x]=G;if(A>1){l1/=A;vr[y*W+x]=std::max(l2/A-l1*l1,0.f)/A;}img[y*W+x]=A>0?c*(1/(A)):V(0);al[y*W+x]=A/spp;}
 for(int it=0;it<4;it++){int st=1<<it;std::vector<V> o2=img;std::vector<F> v2=vr;const F kw[3]={.375f,.25f,.0625f};
#pragma omp parallel for
  for(int y=0;y<HH;y++)for(int x=0;x<W;x++){int i=y*W+x;if(al[i]<=0)continue;F yi=(img[i].x+img[i].y+img[i].z)/3,lv=0,lw=0;for(int a=-1;a<2;a++)for(int b=-1;b<2;b++){int X1=x+a,Y1=y+b;if(X1<0||Y1<0||X1>=W||Y1>=HH)continue;lv+=vr[Y1*W+X1];lw+=1;}lv/=lw;V c;F ws=0,vs=0;for(int b=-2;b<3;b++)for(int a=-2;a<3;a++){int X1=x+a*st,Y1=y+b*st;if(X1<0||Y1<0||X1>=W||Y1>=HH)continue;int j=Y1*W+X1;if(al[j]<=0)continue;V g=gd[i]-gd[j];F yj=(img[j].x+img[j].y+img[j].z)/3;F w=kw[abs(a)]*kw[abs(b)]*expf(-dot(g,g)*60-(yi-yj)*(yi-yj)/(3.0f*lv+1e-7f));if(a||b)w*=al[j];c=c+img[j]*w;vs+=w*w*vr[j];ws+=w;}if(ws>0){o2[i]=c*(1/ws);v2[i]=vs/(ws*ws);}}img=o2;vr=v2;}
 std::vector<unsigned short> q(W*HH*4);for(int i=0;i<W*HH;i++){V c=img[i];F e[3]={c.x,c.y,c.z};for(int k=0;k<3;k++)q[i*4+k]=(unsigned short)(powf(film(e[k]),1/2.2f)*65535);q[i*4+3]=(unsigned short)(al[i]*65535);}
 FILE*f=fopen(v[6],"wb");fwrite(q.data(),8,W*HH,f);fclose(f);return 0;}
