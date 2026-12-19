from person import *
import sys
from concurrent.futures import ProcessPoolExecutor
# made from CC0 MakeHuman base parts plus our own hair, clothes and armour
GOLD=dict(tint='#ffb23c',rough=.22);SILVER=dict(tint='#cfd6e4',rough=.22);STEEL=dict(tint='#8b95a8',rough=.32,hammer=.08);BRASS=dict(tint='#c98f3c',rough=.3,hammer=.05);ROSE=dict(tint='#e8a088',rough=.24);BLACKM=dict(tint='#23242e',rough=.35,hammer=.05)
H=dict;sd=lambda x,c=0:1 if x[0]>c else -1
def toward(a): return lambda x:add(a,x,-1)
# ---------------- COMMON
def leo():
    p=Person('leo','male',{'caucasian':1},child=.45,smile=.95,face={'head/head-oval':.4},seed=1)
    p.suit('male_casualsuit02',.05,'#b81a24');p.hoodie('#b81a24');p.skin('#ea9c74');p.eyes('#5a3014',(.022,0));p.lids();p.brows('#2e190e',angle=.02)
    T=p.scalp();p.cap(T,.045,tint='#3a2012');e=p.ey
    fl=lambda x:mix((-.25,-.2,-1),(-.95,.0,.55-.5*clamp((x[2]-p.zc-.6)/.3)),clamp((x[2]-p.zc)/.5))
    p.locks(p.roots([t for t in T if t[0][0][1]>e+.50],190),fl,lambda x:.62+.35*ss(.5,1.0,x[1]-e),.095,lift=.75,grav=.30,vol=.30,stiff=.32,tint='#3a2012',tip='#70401f');p.done()
def mia():
    p=Person('mia','female',{'african':.6,'caucasian':.4},child=.42,smile=1.0,face={'head/head-round':.4},seed=2)
    a,c=p.suit('female_casualsuit01',.03,'#e8a020');p.crew('#c97f10',a,c);p.necklace(GOLD,ps=.11)
    p.skin('#a8653f',lip='#a8453f');p.eyes('#4a260f',(.022,0));p.lids(flick=.07,lashes=4,w=.024);p.brows('#1a0f0a',w=.036,arch=.10)
    T=p.scalp(dy=-.06);p.cap(T,tint='#22120c',dy=-.06);fl=lambda x:(sd(x,.12)*(1.0 if x[1]>p.ey+.5 else .12),-.35,-.30+.2*(x[2]>p.zc+.4))
    p.locks(p.roots(T,240),fl,lambda x:1.45+.8*clamp(x[1]-p.ey),.115,lift=.40,grav=1.3,vol=.22,seg=26,wave=.05,waves=1.0,curl=.03,tint='#22120c',tip='#5a2f1a');p.done()
def kenji():
    p=Person('kenji','male',{'asian':1},child=.40,smile=.55,face={'head/head-square':.25,'head/head-fat-decr':.2},seed=3)
    a,c=p.suit('male_casualsuit06',.0,'#f1efe8');p.crew('#dedad0',a,c);p.suit('male_casualsuit05',.09,'#2f7d55',n='jacket')
    p.skin('#e3a878');p.eyes('#24140c',(.022,0));p.lids(w=.023);p.brows('#120c0a',w=.046,arch=.04,angle=.0);p.glasses(dict(tint='#1c1d24',metal=.2,rough=.3),r=.25,ry=.215,th=.023,square=.75)
    T=p.scalp();p.cap(T,.04,tint='#14110f');e=p.ey
    fl=lambda x:mix((0,-.4,-1),(.45*sd(x,-.1),-.12,.8),clamp((x[2]-p.zc+.1)/.5))
    p.locks(p.roots([t for t in T if t[0][0][1]>e+.38],210),fl,lambda x:.50+.42*ss(.4,1.0,x[1]-e),.085,lift=.45,grav=.55,vol=.15,stiff=.36,tint='#14110f',tip='#2c2220',gloss=.45);p.done(H(turn=12))
def amara():
    p=Person('amara','female',{'african':1},child=.38,smile=1.1,face={'head/head-oval':.4,'mouth/mouth-scale-horiz-incr':.25,'mouth/mouth-lowerlip-volume-incr':.3},seed=4)
    a,c=p.suit('female_casualsuit02',.03,'#12998c');p.crew('#0d7268',a,c)
    p.skin('#6e3d28',lip='#8f3038',blush=.6);p.eyes('#2a140a',(.022,0));p.lids(flick=.07,lashes=4,w=.025);p.brows('#100806',w=.038,arch=.09)
    T=p.scalp();p.cap(T,.05,tint='#150b09')
    p.locks(p.roots([t for t in T if not(t[0][0][2]>p.zc-.08 and t[0][0][1]<p.ey+.45)],620),lambda x:nz(add(x,(0,p.ey+.35,p.zc-.1),-1)),lambda x:.50+.10*ss(0,1,x[1]-p.ey),.055,lift=2.2,grav=-.05,vol=.9,seg=30,stiff=.25,curl=.05,waves=5.0,settle=.06,flat=.8,tint='#170c09',tip='#4a2415',gloss=.35)
    p.headring(lambda a:(0,.15),.58,'band','cloth',dict(tint='#ff8a3c',usenor=0.0,scale=50.0),grow=.20,tilt=.0,th=.05);p.earrings(GOLD,'hoop',.15);p.done(H(drop=.14,fov=18))
def sofia():
    p=Person('sofia','female',{'caucasian':1},child=.48,smile=.8,face={'head/head-round':.5,'nose/nose-point-up':.3},seed=5)
    p.tights(.03,p.ny+.1,'under',params=dict(tint='#f6ead8',usenor=0.0,scale=50.0));p.suit('male_casualsuit01',.08,'#7f9ed0');p.turtle('#f6ead8',h=.22)
    p.skin('#f2b08e',lip='#cf5a55',freckles=1.0,blush=1.2);p.eyes('#2f7a4a',(.022,0),iris2='#69b070');p.lids(flick=.05,lashes=4);p.brows('#8a3f16',w=.036,arch=.08)
    T=p.scalp(dy=-.04);p.cap(T,tint='#8a3512',dy=-.04);fl=lambda x:(sd(x,-.16)*(1.0 if x[1]>p.ey+.45 else .05),-.45,.02)
    p.locks(p.roots(T,250),fl,lambda x:max(.35,(x[1]-(p.chin+.08))*1.0+.30),.11,lift=.35,grav=1.3,vol=.20,seg=22,blunt=True,tint='#8f3a14',tip='#d9702c',gloss=.65)
    p.done(H(turn=13))
def omar():
    p=Person('omar','male',{'caucasian':.55,'african':.2,'asian':.25},child=.10,smile=.75,face={'head/head-rectangular':.4,'nose/nose-scale-vert-incr':.35,'nose/nose-scale-depth-incr':.25,'chin/chin-width-incr':.3},toonp=H(eye=1.52,body=.76),seed=6)
    p.suit('male_casualsuit02',.05,'#e6d6ba');p.turtle('#e6d6ba',h=.30,out=.08)
    p.skin('#c98658',blush=.5);p.eyes('#3a2010',(.022,0));p.lids(w=.024);p.brows('#170d09',w=.060,arch=.05,y=.28)
    p.beard('#1a0f0b','#2e1b13',L=.17,count=260,width=.042,up=.20)
    T=p.scalp();p.cap(T,.04,tint='#1a0f0b');e=p.ey
    p.locks(p.roots([t for t in T if t[0][0][1]>e+.5],260),lambda x:mix((0,-.1,-1),(.5,.5,-.4),clamp((x[2]-p.zc)/.4)),lambda x:.46+.2*ss(.5,1.1,x[1]-e),.07,lift=1.0,grav=.1,vol=.32,curl=.035,waves=2.5,tint='#1a0f0b',tip='#3d2417');p.done()
# ---------------- RARE
def kai():
    p=Person('kai','male',{'asian':.45,'african':.25,'caucasian':.3},child=.25,smile=1.0,face={'head/head-invertedtriangular':.4,'cheek/*-cheek-bones-incr':.4},toonp=H(eye=1.56),seed=7)
    p.suit('male_casualsuit04',.0,'#f3e2bd');p.suit('male_casualsuit05',.09,'#14707c',n='jacket');p.necklace(dict(tint='#e9dcc0',metal=0.0,rough=.5),size=.05,pend='gem',gemc='#2fd0c0',ps=.11,drop=.46,wide=.10)
    p.skin('#b5703f',blush=.5);p.eyes('#1f6f7a',(.022,0),iris2='#4fb6b0');p.lids();p.brows('#5a3a1c',w=.056,angle=.05);p.marks('stripes','#f4efe2',0)
    T=p.scalp();p.cap(T,.03,tint='#3a2415');e=p.ey
    p.locks(p.roots([t for t in T if t[0][0][1]>e+.52],170),lambda x:mix((.2,-.4,-1),(.9,-.1,-.25),clamp((x[2]-p.zc)/.5)),lambda x:.85+.35*ss(.5,1.1,x[1]-e),.095,lift=.9,grav=.5,vol=.30,wave=.05,waves=1.2,tint='#8a5a26',tip='#f0c878',gloss=.6)
    p.headring(lambda a:(0,.10),.47,'strap','cloth',dict(tint='#3a2a20',usenor=0.0,scale=60.0),grow=.06,tilt=-.02);m=Mesh();g=Mesh()
    for sg in(-1,1):
        a=sg*.36;c=p.hr(a,.08,.05);o=nz((math.sin(a),.22,math.cos(a)));X=nz(cross((0,1,0),o));Y=cross(o,X);q=[add(add(c,X,.215*math.cos(t)),Y,.175*math.sin(t)) for t in[P2*i/60 for i in range(61)]];sweep(m,q,.045,lambda x:o,1.3,10);gem(g,add(c,o,-.02),.215,.175,.07,24,o)
    sweep(m,[p.hr(a,.10,.08) for a in(-.12,0,.12)],.03,lambda x:(0,0,1),1,8);p.part('gog','metal',BRASS,mesh=m);p.part('gogl','metal',dict(tint='#ff9a3c',metal=.6,rough=.08,clear=1.0),mesh=g);p.done(H(fov=17.6))
def dex():
    p=Person('dex','male',{'african':1},child=.22,smile=.8,face={'head/head-diamond':.4,'mouth/mouth-lowerlip-volume-incr':.3,'nose/nose-width1-incr':.2},toonp=H(eye=1.54,body=.76),seed=8)
    p.suit('male_casualsuit04',.0,'#2b3140');p.highcollar('#c8642a',gap=1.1,h=.40,flare=.20,trim=BRASS);p.suit('male_casualsuit05',.09,'#c8642a',n='vest');p.necklace(BRASS,size=.07,ps=.14,drop=.66,wide=.36)
    p.skin('#5a3222',lip='#7a3c34',blush=.4);p.eyes('#4a260c',(.022,0),iris2='#7a4614');p.lids(w=.025);p.brows('#0e0706',w=.056,angle=.04)
    p.beard('#120908',L=.12,count=110,full=False,width=.04);T=p.scalp();p.cap(T,.03,tint='#120a08')
    fl=lambda x:(x[0]*1.2,.1,-1.0) if x[1]>p.ey+.35 else (x[0]*.5,-1,-.3)
    p.locks(p.roots(T,105),fl,lambda x:1.15+.75*clamp(x[1]-p.ey),.062,lift=1.0,grav=1.0,vol=.30,seg=28,flat=.95,blunt=True,wave=.03,waves=1.2,tint='#1c0f0b',tip='#8a4a1e',gloss=.25)
    p.headring(lambda a:(0,.17),.56,'band','cloth',dict(tint='#1f8f86',usenor=0.0,scale=50.0),grow=.17,tilt=0,th=.05);p.earrings(GOLD,'hoop',.07);p.done(H(turn=13,drop=.16,fov=17.8))
def nova():
    p=Person('nova','female',{'caucasian':.6,'asian':.4},child=.28,smile=.65,face={'head/head-diamond':.4,'cheek/*-cheek-bones-incr':.5},toonp=H(eye=1.62),seed=9)
    p.tights(.03,p.ny+.1,'under',params=dict(tint='#e9e3d8',usenor=0.0,scale=50.0));p.suit('male_casualsuit01',.08,'#5a3524');p.turtle('#e9e3d8',h=.20);p.fur('#b98a5a','#f3e0c0',r=.22)
    p.skin('#efb090',lip='#b5354a',shadow='#8a5a6a',sh=.35);p.eyes('#3a6fd0',(.022,0),iris2='#7fb4f4');p.lids(flick=.09,lashes=4,w=.026);p.brows('#3a4668',w=.036,arch=.09,angle=.04)
    T=p.scalp(dy=-.02);p.cap(T,tint='#2e3f72',dy=-.02);fl=lambda x:(sd(x,.22)*(1.0 if x[1]>p.ey+.45 else .02),-.5,.15*(x[2]>p.zc))
    p.locks(p.roots(T,230),fl,lambda x:max(.3,(x[1]-p.mouth[1])*1.05+.30),.115,lift=.4,grav=1.2,vol=.22,seg=20,tint='#34488a',tip='#7fb0ff',gloss=.7)
    m=p.headring(lambda a:(0,.10),.72,'strap','cloth',dict(tint='#4a2c1c',usenor=0.0,scale=60.0),grow=.15,tilt=.02);m=Mesh();g=Mesh()
    for sg in(-1,1):
        a=sg*.36;c=p.hr(a,.06,.06);o=nz((math.sin(a),.45,math.cos(a)));X=nz(cross((0,1,0),o));Y=cross(o,X);q=[add(add(c,X,.20*math.cos(t)),Y,.17*math.sin(t)) for t in[P2*i/60 for i in range(61)]];sweep(m,q,.042,lambda x:o,1.3,10);gem(g,add(c,o,-.02),.20,.17,.07,24,o)
    sweep(m,[p.hr(a,.08,.10) for a in(-.14,0,.14)],.028,lambda x:(0,0,1),1,8);p.part('gog','metal',BRASS,mesh=m);p.part('gogl','metal',dict(tint='#4ac0e8',metal=.6,rough=.08,clear=1.0),mesh=g);p.done(H(fov=17.6,drop=.18))
def zara():
    p=Person('zara','female',{'caucasian':.45,'asian':.3,'african':.25},child=.22,smile=.6,face={'head/head-oval':.6,'nose/nose-scale-vert-incr':.3},toonp=H(eye=1.6),seed=10)
    p.suit('male_casualsuit02',.05,'#6b2438');p.scarf('#d99a2b',col2='#b8741c',r=.17)
    p.skin('#c07c50',lip='#9c3238',shadow='#5a2a2a',sh=.45);p.eyes('#3f6a2a',(.022,0),iris2='#7c9a3c');p.lids(flick=.11,lashes=4,w=.028);p.brows('#180d0a',w=.042,arch=.08,angle=.04)
    T=p.scalp(dy=-.02);p.cap(T,tint='#1c0f0c',dy=-.02);k=(p.hw*.75,p.ey-.45,p.zc-.35)
    p.locks(p.roots(T,200),lambda x:add(add(k,x,-1),(.5,-.1,-.5 if x[1]>p.ey+.3 else 0)),lambda x:min(1.6,.35+1.0*math.dist(x,k)),.10,lift=.3,grav=.1,vol=.10,seg=20,tint='#1c0f0c',tip='#41241a',gloss=.65)
    P=[];b=(p.hw*1.0,p.ey-.50,p.zc-.25)
    for i in range(60): t=i/59;P.append((b[0]+.30*math.sin(t*1.6)-.05*t,b[1]-1.55*t,b[2]+.95*ss(0,.5,t)))
    m=p.braid(P,.15,0,0);p.hl(m,'braid','#24130e','#5a3020',.6);g=Mesh()
    for t in(6,30,52): c=P[t];ring(g,lambda a:[(c[0]+math.sin(a)*r,c[1]+h,c[2]+math.cos(a)*r) for r,h in((.15,-.05),(.175,0),(.15,.05))],30)
    p.part('bands','metal',GOLD,mesh=g);g=Mesh();q=Mesh();P=[p.hr(0,0)] if hasattr(p,'hr') else None
    p.headring(lambda a:(0,.04),.56,'circ','metal',GOLD,grow=.13,tilt=.03,th=.02);gem(q,p.hr(0,-.07,.02),.055,.085,.04,6);p.part('cgem','gem',dict(tint='#2fd08a',glow=.8),mesh=q,flat=True);p.earrings(GOLD,'drop',gemc='#2fd08a');p.done(H(turn=-13))
def ivy():
    p=Person('ivy','female',{'caucasian':.8,'african':.2},child=.40,smile=1.0,face={'head/head-round':.3,'cheek/*-cheek-volume-incr':.3},toonp=H(eye=1.70),seed=11)
    p.suit('male_casualsuit03',.0,'#e9e2cf');p.suit('male_casualsuit05',.09,'#4f7a35',n='jacket');p.scarf('#c23c2c',r=.11,loops=1,drop=.30);
    p.skin('#f0aa86',lip='#c44a4a',freckles=.8);p.eyes('#6a3a12',(.022,0),iris2='#a86a22');p.lids(flick=.06,lashes=4);p.brows('#7a2a10',w=.038,arch=.09)
    T=p.scalp();p.cap(T,tint='#a83a14');k=(.12,p.top-.02,p.zc-.35)
    p.locks(p.roots(T,200),lambda x:add(k,x,-1),lambda x:.25+math.dist(x,k),.095,lift=.35,grav=0,vol=.10,seg=18,tint='#a83a14',tip='#e06a24',gloss=.6)
    R=p.R;pr=[((k[0]+R.gauss(0,.07),k[1]+R.gauss(0,.07),k[2]-.02),nz((.5+R.gauss(0,.35),.9,-.2))) for _ in range(70)]
    p.locks(pr,lambda x:(1.0 if x[0]<p.hw+.35 else .05,.15 if x[0]<p.hw+.1 else -1,.12),2.0,.11,lift=1.6,grav=1.0,vol=.4,seg=26,wave=.07,waves=.9,settle=.1,tint='#b8441a',tip='#ffa24a',n='tail',gloss=.6)
    b=[t for t in T if abs(t[0][0][0])<.5 and t[0][0][2]>p.hf-.35 and t[0][0][1]<p.ey+.85];p.locks(p.roots(b,26),lambda x:(sd(x,-.12)*1.0,-.55,.2),.60,.085,lift=.6,grav=.9,vol=.12,tint='#b8441a',tip='#f08a3a',n='bangs')
    m=Mesh();ring(m,lambda a:[(k[0]+.03+math.sin(a)*r,k[1]+.08+h,k[2]+math.cos(a)*r) for r,h in((.12,-.06),(.17,-.03),(.17,.03),(.12,.06))],36);p.part('tie','cloth',dict(tint='#2f8f5a',usenor=0.0),mesh=m);p.earrings(GOLD,'stud');p.done(H(turn=13,drop=.16,fov=17.8))
def run(n):
    import io,contextlib,traceback
    b=io.StringIO()
    with contextlib.redirect_stdout(b):
        try: globals()[n]()
        except Exception: traceback.print_exc(file=b)
    s=b.getvalue();return n+': '+('ok' if 'Trace' not in s else s[-900:])
try: from cast2 import *
except ImportError: pass
if __name__=='__main__':
    with ProcessPoolExecutor(6) as e:
        for r in e.map(run,sys.argv[1:]): print(r)
