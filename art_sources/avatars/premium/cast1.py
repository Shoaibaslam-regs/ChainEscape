from person import *
import sys
GOLD=dict(tint='#f2b84b',rough=.22);SILVER=dict(tint='#cfd6e4',rough=.22);STEEL=dict(tint='#7d8799',rough=.34,hammer=.10);DARK=dict(tint='#2a2c3a',rough=.38,hammer=.12)
def ronan():
    p=Person('ronan','male',{'african':.8,'caucasian':.2},child=.22,smile=.35,face={'head/head-rectangular':.5,'chin/chin-width-incr':.5,'eyebrows/eyebrows-trans-down':.4},toonp=dict(eye=1.5,body=.80),seed=4)
    A=dict(tint='#3b2430',rough=.36,hammer=.10,engrave=1.0,glow=3.0,glowc='#ff5a1c',dark='#ff6a20')
    p.tights(.06,p.ny-.05,'under',tex={},params=dict(tint='#241a20',usenor=0.0,scale=90.0));p.plate(A,GOLD);p.gorget(dict(tint='#4a2c34',rough=.3,hammer=.08),dict(tint='#e08a3a',rough=.25),h=.10,drop=.30);p.pauldrons(A,dict(tint='#e08a3a',rough=.25),3,1.4,3,'#ff5a1c')
    p.skin('#7a4630',LIPTEX,lip='#7a3f35',blush=.5);p.eyes('#ff7a1c',(.02,0),glow=.8);p.lids(w=.026);p.brows('#1a0c08',angle=.14,w=.062,arch=.03,y=.27)
    T=p.scalp();p.cap(T,.03,tint='#1c0c0a');e=p.ey
    M=[t for t in T if abs(t[0][0][0])<.26 and t[0][0][1]>e+.35]
    p.locks(p.roots(M,150),lambda x:(x[0]*.8,1.6,-.6),lambda x:.50+.18*ss(.4,1.2,x[1]-e),.085,lift=1.6,grav=-.6,vol=.9,stiff=.3,settle=.15,tint='#8f1408',tip='#ff8a1c')
    p.earrings(GOLD,'stud');p.done(dict(turn=-14,rim='#ff8a4a',rim2='#ff5a2a',fill='#ffd0b0'))
def selene():
    p=Person('selene','female',{'asian':.5,'caucasian':.5},child=.30,smile=.5,face={'head/head-oval':.5,'cheek/*-cheek-bones-incr':.4},toonp=dict(eye=1.62),seed=5)
    p.tights(.04,p.ny-.22,'gown',params=dict(tint='#2c2f74',usenor=0.0,scale=40.0));p.highcollar('#2c2f74',gap=1.5,h=.62,flare=.40,trim=SILVER,params=dict(tint='#34388a',usenor=0.0,scale=40.0));p.pauldrons(dict(tint='#c9d2ea',rough=.2,engrave=1.0,dark='#4a56a8'),GOLD,2,1.2,0,'#7ab8ff')
    p.necklace(SILVER,pend='gem',gemc='#6ab0ff',ps=.15,drop=.50)
    p.skin('#e9b49a',LIPTEX,lip='#b8405a',shadow='#7a5ab0',sh=.45);p.eyes('#5a7ae0',(.02,0),glow=.5,iris2='#9ad0ff');p.lids(flick=.09,lashes=6,w=.026);p.brows('#8a8ea8',w=.034,arch=.10,y=.30)
    T=p.scalp();p.cap(T,tint='#9aa4c8')
    fl=lambda x:((1 if x[0]>0 else -1)*(1.1 if x[1]>p.ey+.5 else .1),-.3,-.35)
    p.locks(p.roots(T,230),fl,lambda x:2.2+.8*clamp(x[1]-p.ey),.115,lift=.35,grav=1.5,vol=.20,seg=30,wave=.06,waves=.8,curl=.03,tint='#8d98c4',tip='#e4ecff',gloss=.6)
    m=p.headring(lambda a:(0,.10+.62*max(0,math.cos(a*3.5*1 if 0 else a*8))**3*(.45+.55*max(0,math.cos(a))**2)+.06),.78,'crown','metal',GOLD,grow=.16,tilt=.02,N=360)
    g=Mesh();b=Mesh()
    for k in range(8):
        a=P2*k/8;f=.45+.55*max(0,math.cos(a))**2;o=(math.sin(a),0,math.cos(a));gem(g,p.hr(a,.18+.13*f,.05),.065+.03*f,.11*f+.05,.06,8,o);ball(b,p.hr(a,.18+.62*f,.06+.10*f),.042);gem(g,p.hr(a+P2/16,.06,.045),.04,.04,.04,6,(math.sin(a+P2/16),0,math.cos(a+P2/16)))
    p.part('cg','gem',dict(tint='#5a9cff',glow=.9),mesh=g,flat=True);p.part('cb','metal',SILVER,mesh=b);p.earrings(GOLD,'drop',gemc='#6ab0ff')
    p.done(dict(turn=-12,drop=.10,fov=18.4,rim='#b8c8ff',rim2='#c8a8ff',fill='#c8d4ff'))
def leo():
    p=Person('leo','male',{'caucasian':1},child=.45,smile=.95,face={'head/head-oval':.4})
    p.suit('male_casualsuit02',.05,'#b81a24');p.hoodie('#b81a24')
    p.skin('#ea9c74',LIPTEX);p.eyes('#5a3014',(.022,0));p.lids();p.brows('#2e190e')
    T=p.scalp();p.cap(T,.045,tint='#3a2012')
    e=p.ey
    def fl(x):
        f=clamp((x[2]-p.zc)/.5)          # swept fringe in front, back and down behind
        return mix((-.25,-.2,-1),(-.95,.0,.55-.5*clamp((x[2]-p.zc-.6)/.3)),f)
    p.locks(p.roots([t for t in T if t[0][0][1]>e+.50],170),fl,lambda x:.62+.35*ss(.5,1.0,x[1]-e),.095,lift=.75,grav=.30,vol=.30,stiff=.32,tint='#3a2012',tip='#70401f')
    p.done()
def mia():
    p=Person('mia','female',{'african':.6,'caucasian':.4},child=.42,smile=.9,face={'head/head-round':.4,'mouth/mouth-scale-horiz-decr':.3})
    a,c=p.suit('female_casualsuit01',.03,'#e8a020');p.crew('#c97f10',a,c);p.necklace(GOLD)
    p.skin('#a8653f',LIPTEX,lip='#a8453f');p.eyes('#4a260f',(.022,0));p.lids(flick=.07,lashes=6,w=.024);p.brows('#1a0f0a',w=.036,arch=.10)
    T=p.scalp(dy=-.06);p.cap(T,tint='#22120c')
    fl=lambda x:((1 if x[0]>.12 else -1)*(1.0 if x[1]>p.ey+.5 else .15),-.35,-.25+.2*(x[2]>p.zc+.4))
    p.locks(p.roots(T,210),fl,lambda x:1.5+.9*clamp(x[1]-p.ey),.12,lift=.45,grav=1.2,vol=.26,seg=26,wave=.05,waves=1.0,curl=.03,tint='#22120c',tip='#5a2f1a')
    p.done(dict(turn=-14))
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
