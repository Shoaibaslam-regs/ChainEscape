from person import *
GOLD=dict(tint='#ffb23c',rough=.22);SILVER=dict(tint='#cfd6e4',rough=.22);STEEL=dict(tint='#8b95a8',rough=.32,hammer=.08);H=dict
sd=lambda x,c=0:1 if x[0]>c else -1
EAR={'ears/*-ear-shape-pointed':1.0,'ears/*-ear-scale-vert-incr':.9}
def under(p,c,top=.02,**k): p.tights(.04,p.ny+top,'under',params=dict(tint=c,usenor=0.0,scale=k.get('scale',70.0)))
def crystals(p,m,c,d,n,h,r,R):
    for i in range(n):
        o=nz(add(d,(R.gauss(0,.34),R.gauss(0,.15),R.gauss(0,.34))));L=h*(.55+.6*R.random());w=r*(.7+.5*R.random());X=nz(cross(o,(0.1,.2,1)));Y=cross(o,X);V=[];K=6
        for t,q in((0,.75),(.68,1.0),(1,0.02)): V+=[add(add(add(c,o,L*t),X,w*q*math.cos(P2*j/K)),Y,w*q*math.sin(P2*j/K)) for j in range(K)]
        m.put(V,[(0,0)]*len(V),[[a*K+j,a*K+(j+1)%K,(a+1)*K+(j+1)%K,(a+1)*K+j] for a in(0,1) for j in range(K)],R.random())
# ---------------- EPIC
def ronan():  # Ember Knight
    p=Person('ronan','male',{'african':.8,'caucasian':.2},child=.20,smile=.45,face={'head/head-rectangular':.5,'chin/chin-width-incr':.5},toonp=H(eye=1.5,body=.80),seed=14)
    A=H(tint='#3b2430',rough=.36,hammer=.10,engrave=1.0,glow=3.0,glowc='#ff5a1c',dark='#ff6a20');Cu=H(tint='#e08a3a',rough=.25)
    under(p,'#241a20');p.plate(H(tint='#4a2c34',rough=.3,hammer=.08),Cu);p.gorget(H(tint='#4a2c34',rough=.3,hammer=.08),Cu,h=.10,drop=.30);p.pauldrons(A,Cu,3,1.4,3,'#ff5a1c')
    p.skin('#7a4630',lip='#8a4f42',blush=.4);p.eyes('#e85a0c',(.02,0),glow=.6,iris2='#ffa020');p.lids(w=.026);p.brows('#1a0c08',angle=.10,w=.060,arch=.04,y=.29);p.marks('side','#ff7a2a',2.2)
    p.cap(0,.03,tint='#1c0c0a');T=p.scalp();e=p.ey
    M=[t for t in T if abs(t[0][0][0])<.27 and t[0][0][1]>e+.35]
    p.locks(p.roots(M,150),lambda x:(x[0]*.8,1.6,-.6),lambda x:.48+.18*ss(.4,1.2,x[1]-e),.085,lift=1.6,grav=-.6,vol=.9,stiff=.3,settle=.15,tint='#8f1408',tip='#ff8a1c',glow=.25)
    p.earrings(GOLD,'stud');p.done(H(drop=.10,fov=18.6,rim='#ff8a4a',rim2='#ff5a2a',fill='#ffd0b0'))
def thorne():  # Forest ranger elf
    p=Person('thorne','male',{'caucasian':.7,'asian':.3},child=.18,smile=.6,face={'head/head-invertedtriangular':.6,'cheek/*-cheek-bones-incr':.6,'nose/nose-scale-vert-incr':.3,**EAR},toonp=H(eye=1.58,body=.74),seed=15)
    Br=H(tint='#b88a45',rough=.3,hammer=.06);under(p,'#25382a');p.plate(H(tint='#3f5a34',rough=.5,metal=.25,hammer=.12,engrave=1.0,dark='#c9a455'),Br);p.highcollar('#27452f',gap=1.3,h=.40,flare=.28,trim=Br)
    m=Mesh();R=p.R
    for sg in(-1,1): # leaf shoulder guards
        for k in range(15):
            a=-1.2+2.4*(k%5)/4;row=k//5;b=(sg*(p.sx*.62+.20*row),p.sy+.10-.13*row,p.sz+.42*math.sin(a)*(1-.1*row));d=nz((sg*1.0,-.30-.15*row,.55*math.sin(a)));sweep(m,[add(add(b,d,.62*h),(0,1,0),.16*math.sin(math.pi*h)) for h in[i/12 for i in range(13)]],lambda h:.17*math.sin(math.pi*min(1,h*.80+.17))+.003,lambda q:nz((sg*.5,1,0)),.16,10,R.random())
    p.part('leaf','hairlock',H(tint='#3c7a34',tip='#b8d860',gloss=.5),mesh=m)
    p.necklace(Br,pend='gem',gemc='#7dff8a',ps=.14,drop=.62,wide=.36)
    p.skin('#e2a27c',blush=.7);p.eyes('#2f9a4a',(.022,0),glow=.35,iris2='#a8f070');p.lids(w=.026);p.brows('#3d5a2a',w=.046,angle=.10,arch=.05);p.marks('tear','#8affa0',1.2)
    T=p.scalp();p.cap(T,.03,tint='#2c4a26');k=lambda x:mix((.05*sd(x),-.35,-1),(.9*sd(x,.1),-.05,-.75),clamp((x[2]-p.zc)/.5))
    p.locks(p.roots(T,230),k,lambda x:1.35+.5*clamp(x[1]-p.ey) if x[1]>p.ey+.3 else 1.0,.095,lift=.6,grav=.9,vol=.20,seg=22,tint='#35592c',tip='#9ccf62',gloss=.6)
    m=p.headring(lambda a:(0,.045),.54,'circ','metal',Br,grow=.10,tilt=.05,th=.02);l=Mesh()
    for sg in(-1,1):
        for q in range(5): a=sg*(.16+.22*q);b=p.hr(a,.04,.03);d=nz((math.sin(a)*.6+sg*.5,.8,math.cos(a)*.5));sweep(l,[add(b,d,.24*h) for h in[i/8 for i in range(9)]],lambda h:.055*math.sin(math.pi*min(1,h*.82+.15))+.002,lambda x:nz((math.sin(a),0,math.cos(a))),.2,8)
    p.part('cl','metal',Br,mesh=l);g=Mesh();gem(g,p.hr(0,.03,.04),.06,.09,.05,6);p.part('cg','gem',H(tint='#6dff86',glow=1.0),mesh=g,flat=True)
    p.done(H(turn=13,drop=.14,fov=18,rim='#c8ffb0',rim2='#8affc0'))
def kazan():  # Storm Ronin
    p=Person('kazan','male',{'asian':1},child=.15,smile=.2,face={'head/head-square':.4,'cheek/*-cheek-bones-incr':.6,'head/head-fat-decr':.5,'nose/nose-scale-vert-incr':.2},toonp=H(eye=1.46,body=.80),seed=16)
    N=H(tint='#1f2c52',rough=.34,hammer=.06,engrave=1.0,glow=2.6,glowc='#39b8ff',dark='#48c0ff');under(p,'#151a2c')
    p.plate(H(tint='#27386a',rough=.34,hammer=.06),SILVER);p.gorget(H(tint='#1d2746',rough=.35),SILVER,h=.14,drop=.28)
    p.pauldrons(N,GOLD,4,1.42,0,'#5ad0ff')
    p.skin('#dca57e',blush=.3);p.eyes('#1f8adf',(.022,0),glow=.9,iris2='#8ae8ff');p.lids(w=.028);p.brows('#b8c4dc',w=.052,angle=.16,arch=.02,y=.27);p.beard('#c8d2e6',L=.16,count=70,full=False,width=.04,lo=-.34)
    T=p.scalp();p.cap(T,.03,tint='#8a98b8');k=(0,p.top+.02,p.zc-.25)
    p.locks(p.roots(T,200),lambda x:add(k,x,-1),lambda x:.22+math.dist(x,k),.09,lift=.35,grav=0,vol=.10,seg=16,tint='#8f9dbd',tip='#eef4ff',gloss=.6);R=p.R
    p.locks([((k[0]+R.gauss(0,.06),k[1]+.05,k[2]+R.gauss(0,.06)),nz((R.gauss(0,.8),1,R.gauss(0,.8)))) for _ in range(46)],lambda x:(x[0]*1.2+.25,.5,-.5+x[2]*.2),.75,.10,lift=1.8,grav=.5,vol=.6,settle=.0,tint='#9fb0d0',tip='#ffffff',n='knot',gloss=.6)
    g=Mesh();ring(g,lambda a:[(k[0]+math.sin(a)*r,k[1]+h,k[2]+math.cos(a)*r) for r,h in((.13,0),(.18,.04),(.17,.14),(.12,.18))],36);p.part('tie','metal',GOLD,mesh=g)
    b=[t for t in T if abs(t[0][0][0])>.22 and t[0][0][2]>p.hf-.45 and t[0][0][1]<p.ey+.85];p.locks(p.roots(b,16),lambda x:(sd(x)*1.0,-.7,.15),.95,.075,lift=.7,grav=1.2,vol=.2,tint='#9fb0d0',tip='#ffffff',n='bangs',gloss=.6,clear=.42)
    p.marks('brow','#6ad8ff',2.5);p.done(H(turn=-13,drop=.12,fov=18.4,rim='#8ad0ff',rim2='#5a8aff',fill='#c8dcff'))
def vesper():  # Violet Sorceress
    p=Person('vesper','female',{'caucasian':.5,'african':.5},child=.20,smile=.55,face={'head/head-diamond':.5,'cheek/*-cheek-bones-incr':.5,'mouth/mouth-lowerlip-volume-incr':.4},toonp=H(eye=1.66),seed=17)
    G=H(tint='#d8a0e8',rough=.22);under(p,'#3a1f5e',-.18,scale=40.0);p.highcollar('#2c1650',gap=1.7,h=.85,flare=.62,trim=GOLD,params=H(tint='#4a2580',usenor=0.0,scale=40.0));p.pauldrons(H(tint='#4b2a86',rough=.3,engrave=1.0,glow=2.4,glowc='#c060ff',dark='#d080ff'),GOLD,2,1.15,2,'#d070ff')
    p.necklace(GOLD,pend='gem',gemc='#c860ff',ps=.16,drop=.50)
    p.skin('#96603f',lip='#8a2a66',shadow='#6a2aa0',sh=.7,blush=.5);p.eyes('#a040ff',(.022,0),glow=.6,iris2='#d070f0');p.lids(flick=.12,lashes=4,w=.030);p.brows('#2a1238',w=.040,arch=.10,angle=.06);p.marks('brow','#e08aff',2.6)
    T=p.scalp(dy=-.02);p.cap(T,tint='#33104e',dy=-.02);fl=lambda x:(sd(x,-.1)*(1.1 if x[1]>p.ey+.5 else .15),-.3,-.25)
    p.locks(p.roots(T,240),fl,lambda x:1.9+.9*clamp(x[1]-p.ey),.12,lift=.6,grav=1.1,vol=.34,seg=30,wave=.10,waves=1.0,curl=.05,tint='#3c1260',tip='#d45cff',gloss=.65,glow=.10)
    m=Mesh();p.headring(lambda a:(0,.06+.20*max(0,math.cos(a))**8),.60,'tiara','metal',GOLD,grow=.17,tilt=.08,th=.025);g=Mesh();gem(g,p.hr(0,.12,.05),.075,.12,.06,6);[gem(g,p.hr(s*a,.05,.04),.035,.045,.03,6,(math.sin(s*a),0,math.cos(a))) for s in(-1,1) for a in(.3,.55,.8)];p.part('tg','gem',H(tint='#d070ff',glow=1.1),mesh=g,flat=True)
    p.earrings(GOLD,'drop',gemc='#d070ff');p.done(H(turn=-12,drop=.12,fov=18.2,rim='#e0a0ff',rim2='#a060ff',fill='#e0c8ff'))
def shiro():  # Shadow Blade
    p=Person('shiro','female',{'asian':1},child=.25,smile=.3,face={'head/head-oval':.6,'head/head-fat-decr':.3},toonp=H(eye=1.72),seed=18)
    D=H(tint='#23242f',rough=.36,hammer=.06,engrave=1.0,glow=2.2,glowc='#ff2a5a',dark='#ff3a66');under(p,'#16161e');p.plate(H(tint='#2b2c3a',rough=.4,hammer=.06),SILVER);p.pauldrons(D,H(tint='#b8304a',rough=.25),3,1.15,1,'#ff3a5f')
    p.skin('#efbfa0',lip='#a82038',shadow='#8a1030',sh=.6);p.eyes('#c01838',(.022,0),glow=.6,iris2='#f04a5c');p.lids(flick=.13,lashes=4,w=.030);p.brows('#0c0b10',w=.038,angle=.10,arch=.06)
    p.mask('#1b1b25');p.scarf('#a01830',r=.15,loops=2,col2='#7a1024')
    T=p.scalp(dy=-.04);p.cap(T,tint='#0d0c14',dy=-.04);fl=lambda x:(sd(x,.1)*(1.0 if x[1]>p.ey+.45 else .0),-.6,.05)
    p.locks(p.roots(T,230),fl,lambda x:max(.35,(x[1]-p.chin)*1.05+.22),.10,lift=.35,grav=1.3,vol=.16,seg=20,tint='#0f0e18',tip='#3a2a4a',gloss=.45)
    b=[t for t in T if abs(t[0][0][0])<.5 and t[0][0][2]>p.hf-.35 and t[0][0][1]<p.ey+.9];p.locks(p.roots(b,30),lambda x:((x[0]-.05)*.9,-1,.3),.46,.085,lift=.5,grav=.8,vol=.12,tint='#0f0e18',tip='#c01c44',n='bangs',gloss=.45,clear=0)
    p.headring(lambda a:(0,.16 if abs(((a+math.pi)%P2)-math.pi)<.55 else .07),.52,'hb','metal',H(tint='#3a3c4c',rough=.3),grow=.14,tilt=.03,th=.03);g=Mesh();m=Mesh();link(m,p.hr(0,.08,.06),.07,.07,.018,(1,0,0),(0,1,0),(0,0,1));gem(g,p.hr(0,.08,.05),.045,.045,.04,8);p.part('hl','metal',GOLD,mesh=m);p.part('hg','gem',H(tint='#ff3050',glow=1.2),mesh=g,flat=True)
    p.done(H(turn=13,drop=.16,fov=17.8,rim='#ff9ab0',rim2='#ff4a6a',fill='#d8d0ff'))
# ---------------- LEGENDARY
def crown(p,y,hgt,n,params,gemc,grow=.15,tilt=.02,front=.55,ballp=GOLD,arches=False,velvet=None):
    f=lambda a:1-front+front*max(0,math.cos(a))**2
    p.headring(lambda a:(0,.16+hgt*f(a)*max(0,math.cos(a*n/1.0))**2.2),y,'crown','metal',params,grow=grow,tilt=tilt,N=420);g=Mesh();b=Mesh();t=Mesh()
    for e in(.015,.145): sweep(t,[p.hr(P2*i/160,e,.035) for i in range(161)],.022,lambda x:(0,1,0),1,8)
    for k in range(n):
        a=P2*k/n;o=(math.sin(a),0,math.cos(a));gem(g,p.hr(a,.19+hgt*f(a)*.34,.045),.055+.03*f(a),.09*f(a)+.05,.06,8,o);ball(b,p.hr(a,.20+hgt*f(a),.05+.02*f(a)),.046);c=a+P2/(2*n);gem(g,p.hr(c,.08,.04),.042,.042,.04,6,(math.sin(c),0,math.cos(c)))
    p.part('cg','gem',H(tint=gemc,glow=.9),mesh=g,flat=True);p.part('cb','metal',ballp,mesh=b);p.part('ct','metal',ballp,mesh=t)
    if velvet: m=Mesh();c=p.hr(0,0);ball(m,(0,p.ey+y+.12,(p.hf+p.hb)/2),(p.hw+grow-.03,hgt*.75+.12,(p.hf-p.hb)/2+grow-.03),48,16,.5,None,(0,math.pi*.5));p.part('velvet','cloth',H(tint=velvet,usenor=0.0,scale=60.0),mesh=m)
def aurelian():  # Sun King
    p=Person('aurelian','male',{'caucasian':.6,'african':.4},child=.0,smile=.7,face={'head/head-rectangular':.5,'chin/chin-width-incr':.5,'nose/nose-scale-vert-incr':.5,'nose/nose-scale-depth-incr':.3,'cheek/*-cheek-bones-incr':.5},toonp=H(eye=1.44,body=.80,skull=1.02),seed=19)
    under(p,'#7a1220',scale=40.0);p.plate(H(tint='#ffae36',rough=.26,engrave=1.0,dark='#8a4a10'),GOLD,off=.08);p.fur('#e8dcc8','#ffffff',r=.34,count=620,L=.30,y=-.10,thick=.20);p.pauldrons(H(tint='#ffb23c',rough=.22,engrave=1.0,dark='#8a1a20'),H(tint='#fff0c0',rough=.2),2,1.35,0,'#ff3040',lift=-.10)
    p.necklace(GOLD,size=.10,ps=.19,drop=.80,wide=.60)
    p.skin('#b9764a',blush=.4);p.eyes('#a86008',(.022,0),glow=.3,iris2='#e8a828');p.lids(w=.025);p.brows('#5a3010',w=.066,angle=.06,arch=.05,y=.29)
    p.beard('#6a3a12','#d8963a',L=.30,up=.22,count=300,width=.05,lo=-.40,vol=.14)
    T=p.scalp();p.cap(T,.03,tint='#6a3a12');p.locks(p.roots(T,230),lambda x:mix((.1*sd(x),-.6,-.9),(1.0*sd(x),-.1,-.6),clamp((x[2]-p.zc)/.5)),lambda x:1.3+.5*clamp(x[1]-p.ey),.11,lift=.6,grav=1.0,vol=.28,seg=24,wave=.08,waves=1.1,curl=.03,tint='#7a4416',tip='#f0b450',gloss=.6)
    crown(p,.66,.34,8,H(tint='#ffb840',rough=.18),'#ff2a3a',grow=.17,velvet='#8a1020');p.earrings(GOLD,'stud');p.done(H(turn=-12,drop=.14,fov=19.4,rim='#ffe0a0',rim2='#ffb860'))
def drakon():  # Dragon Lord
    p=Person('drakon','male',{'asian':.5,'caucasian':.5},child=.05,smile=.35,face={'head/head-diamond':.6,'head/head-fat-decr':.6,'cheek/*-cheek-bones-incr':.8,'nose/nose-scale-vert-incr':.4,**EAR},toonp=H(eye=1.46,body=.80),seed=20)
    S=H(tint='#0f5a4a',rough=.28,engrave=1.0,glow=1.6,glowc='#20ffb0',dark='#30f0a8');under(p,'#0e2a26');p.plate(H(tint='#125a4c',rough=.3,hammer=.10),GOLD)
    m=Mesh();R=p.R # dragon scales over chest and shoulders
    for k in range(9):
        for i in range(34):
            a=-1.75+3.5*(i+.5*(k%2))/33;r=.30+.135*k;x=math.sin(a)*(p.nr+r*1.15);y=p.ny-.10-.105*k-.18*max(0,math.cos(a))
            z=p.front(x,y,.10)
            if z<p.nz_-.1 or abs(x)>p.sx*.93: continue
            q=p.out.near((x,y,z));nn=p.out.n[q] if q is not None else (0,0,1);b=(x,y,z+.0);d=nz((math.sin(a)*.35,-1,.18));sweep(m,[add(add(b,d,.24*h),nn,.05+.05*h) for h in[j/6 for j in range(7)]],lambda h:.088*math.sin(math.pi*min(1,h*.62+.36))+.004,lambda q,nn=nn:nn,.30,8,R.random())
    p.part('scales','metal',H(tint='#17806a',rough=.22,clear=.8),mesh=m);p.pauldrons(S,GOLD,3,1.40,4,'#30ffb0');p.gorget(H(tint='#0f4a40',rough=.3),GOLD,h=.16,drop=.10,flare=.16)
    p.skin('#d89a74',blush=.3,shadow='#104a3a',sh=.3);p.eyes('#12c07a',(.022,0),glow=.6,iris2='#8ae850');p.lids(w=.028);p.brows('#0d1a18',w=.056,angle=.18,arch=.02,y=.27);p.marks('side','#40ffb8',2.2)
    T=p.scalp();p.cap(T,.03,tint='#0d1a1a');p.locks(p.roots(T,240),lambda x:(x[0]*.7,.1 if x[2]>p.zc else -.5,-1.0),lambda x:1.5+.5*clamp(x[1]-p.ey),.10,lift=.7,grav=.8,vol=.26,seg=24,wave=.04,waves=.8,tint='#0f2222',tip='#26c79a',gloss=.75)
    p.headring(lambda a:(0,.10+.16*max(0,math.cos(a))**10),.52,'crown','metal',GOLD,grow=.13,tilt=.06,th=.03);g=Mesh();gem(g,p.hr(0,.13,.05),.075,.11,.06,6);h=Mesh()
    for sg in(-1,1):
        p.horn(h,sg*.82,.10,[(0,0,0),(sg*.26,.22,-.05),(sg*.40,.58,-.25),(sg*.26,.98,-.35),(sg*.34,1.18,-.22)],.145);p.horn(h,sg*1.25,.02,[(0,0,0),(sg*.26,.06,-.1),(sg*.48,.26,-.3),(sg*.55,.50,-.4)],.085)
        c=p.hr(sg*.82,.12,0);ring(g if 0 else h,lambda a:[c,c],4) if 0 else None
    p.part('horn','metal',H(tint='#e8c98a',metal=.35,rough=.32,hammer=.05),mesh=h);p.part('cg','gem',H(tint='#30ffa8',glow=1.2),mesh=g,flat=True)
    p.done(H(turn=-13,drop=.04,fov=20.2,rim='#90ffd8',rim2='#50e0b0',fill='#c8ffe8'))
def selene():  # Moon Queen
    p=Person('selene','female',{'asian':.5,'caucasian':.5},child=.30,smile=.6,face={'head/head-oval':.5,'cheek/*-cheek-bones-incr':.4},toonp=H(eye=1.68),seed=21)
    under(p,'#2c2f74',-.16,scale=40.0);p.highcollar('#34388a',gap=1.6,h=.75,flare=.50,trim=SILVER,params=H(tint='#34388a',usenor=0.0,scale=40.0));p.pauldrons(H(tint='#c9d2ea',rough=.2,engrave=1.0,dark='#4a56a8'),GOLD,2,1.2,0,'#7ab8ff');p.necklace(SILVER,pend='gem',gemc='#6ab0ff',ps=.17,drop=.52)
    p.skin('#e9b49a',lip='#b8405a',shadow='#7a5ab0',sh=.45);p.eyes('#4a6ae0',(.02,0),glow=.6,iris2='#9ad0ff');p.lids(flick=.10,lashes=4,w=.027);p.brows('#8a8eb0',w=.036,arch=.10);p.marks('star','#ffffff',2.5)
    T=p.scalp(dy=-.03);p.cap(T,tint='#9aa4c8',dy=-.03);fl=lambda x:(sd(x)*(1.1 if x[1]>p.ey+.5 else .1),-.3,-.35)
    p.locks(p.roots(T,240),fl,lambda x:2.1+.8*clamp(x[1]-p.ey),.115,lift=.35,grav=1.4,vol=.20,seg=30,wave=.07,waves=.9,curl=.04,tint='#8d98c4',tip='#f0f4ff',gloss=.6)
    crown(p,.64,.56,8,H(tint='#dfe6f6',rough=.16),'#5a9cff',grow=.16,front=.62);m=Mesh() # crescent moon
    c=p.hr(0,1.02,.06);K=40;V=[]
    for i in range(K+1): a=-2.35+4.7*i/K;V.append((c[0]+.20*math.sin(a),c[1]-.20*math.cos(a)*1,c[2]))
    sweep(m,V,lambda t:.066*math.sin(math.pi*t)**.8+.002,lambda q:(0,0,1),.8,12);p.part('moon','metal',H(tint='#fff0c0',rough=.15,glow=.35,glowc='#fff0c0'),mesh=m)
    p.earrings(SILVER,'drop',gemc='#6ab0ff');p.done(H(turn=-12,drop=.06,fov=19.8,rim='#b8c8ff',rim2='#c8a8ff',fill='#c8d4ff'))
def nefira():  # Desert Empress
    p=Person('nefira','female',{'african':.75,'caucasian':.25},child=.15,smile=.5,face={'head/head-oval':.6,'cheek/*-cheek-bones-incr':.6,'mouth/mouth-lowerlip-volume-incr':.5,'mouth/mouth-upperlip-volume-incr':.3,'nose/nose-scale-vert-incr':.2},toonp=H(eye=1.64),seed=22)
    Tq=H(tint='#0f8a9a',rough=.25,clear=.8,metal=.4);under(p,'#f4ead2',-.35,scale=40.0)
    for k in range(6): # broad jewelled collar
        r0=.10+.135*k;p.collar(lambda a,r0=r0,k=k:[(r0+.0,-.04-.11*k-.16*max(0,math.cos(a))*(k/5)+.03),(r0+.03,-.05-.11*k-.16*max(0,math.cos(a))*(k/5)+.05),(r0+.14,-.14-.11*k-.16*max(0,math.cos(a))*(k/5)+.04),(r0+.16,-.17-.11*k-.16*max(0,math.cos(a))*(k/5))],'col%d'%k,'metal',[GOLD,Tq,GOLD,H(tint='#b8322a',rough=.25,clear=.8,metal=.4),GOLD,Tq][k],reg=True)
    g=Mesh();b=Mesh()
    for i in range(26): a=-1.5+3*i/25;r=.92;gem(g,(math.sin(a)*(p.nr+r),p.ny-.12-.80-.16*max(0,math.cos(a)),p.nz_+math.cos(a)*(p.nr+r*.9)+.02),.045,.075,.04,6,(math.sin(a),.2,math.cos(a)))
    p.part('cgem','gem',H(tint='#20c8d8',glow=.7),mesh=g,flat=True)
    p.skin('#7d4a2e',lip='#a03a34',shadow='#0a6a80',sh=.95,blush=.4);p.eyes('#a8660c',(.02,0),glow=.35,iris2='#eaa830');p.lids(flick=.17,lashes=3,w=.034);p.brows('#0e0807',w=.046,arch=.07,angle=.05)
    T=p.scalp(dy=-.06);p.cap(T,tint='#0d0a0c',dy=-.06);fl=lambda x:(sd(x)*(1.0 if x[1]>p.ey+.45 else .0),-.7,.0)
    p.locks(p.roots(T,250),fl,lambda x:max(.5,(x[1]-p.ny)*1.0+.42),.075,lift=.3,grav=1.5,vol=.17,seg=24,blunt=True,flat=.9,tint='#0f0b10',tip='#2a1c28',gloss=.45)
    b=[t for t in T if abs(t[0][0][0])<.52 and t[0][0][2]>p.hf-.35 and t[0][0][1]<p.ey+.9];p.locks(p.roots(b,44),lambda x:(x[0]*.15,-1,.3),.44,.07,lift=.4,grav=.8,vol=.08,tint='#0f0b10',tip='#2a1c28',n='bangs',gloss=.45,clear=0)
    p.headring(lambda a:(0,.12+.10*max(0,math.cos(a))**6),.62,'diad','metal',GOLD,grow=.17,tilt=.03,th=.035);m=Mesh();c=p.hr(0,.10,.05) # rising cobra and sun disc
    sweep(m,[add(c,q) for q in smooth([(0,-.05,0),(0,.10,.06),(0,.22,.05),(0,.32,.00),(0,.40,.02),(0,.44,.10),(0,.42,.17)],1)],lambda t:.05+.055*math.exp(-((t-.38)/.16)**2)-.02*t,lambda q:(0,.2,1),.6,14);d=Mesh();ball(d,add(c,(0,.62,-.02)),(.17,.17,.05),40,14);p.part('cobra','metal',GOLD,mesh=m);p.part('sun','gem',H(tint='#ff5a28',glow=.9),mesh=d);q=Mesh();sweep(q,[add(c,(.185*math.sin(a),.62+.185*math.cos(a),-.02)) for a in[P2*i/60 for i in range(61)]],.026,lambda q:(0,0,1),1,10)
    for sg in(-1,1):
        for k in range(7): a0=sg*(.22+.0*k);b0=p.hr(sg*.75,.14,.02);d0=nz((sg*(.35+.16*k),1.0-.10*k,-.15));sweep(q,[add(b0,d0,(.72-.05*k)*h) for h in[i/10 for i in range(11)]],lambda h:.070*math.sin(math.pi*min(1,h*.66+.18)),lambda x:(0,0,1),.22,8,.15+.3*(k%3))
    p.part('wing','metal',GOLD,mesh=q);g=Mesh();[gem(g,p.hr(s*a,.06,.045),.04,.045,.04,6,(math.sin(s*a),0,math.cos(a))) for s in(-1,1) for a in(.25,.48,.72,.96)];p.part('dg','gem',H(tint='#20c8d8',glow=.8),mesh=g,flat=True);p.earrings(GOLD,'hoop',.13)
    p.done(H(turn=12,drop=.06,fov=19.6,rim='#ffe0a0',rim2='#ffc070'))
# ---------------- ULTIMATE
def titan():  # Chainbreaker
    p=Person('titan','male',{'african':.45,'caucasian':.35,'asian':.2},child=.0,smile=.3,face={'head/head-square':.6,'chin/chin-width-incr':.6,'cheek/*-cheek-bones-incr':.7,'nose/nose-scale-vert-incr':.35},toonp=H(eye=1.46,body=.84),seed=30)
    A=H(tint='#1a1630',rough=.26,engrave=1.0,glow=3.2,glowc='#ffae2a',dark='#ffc050');under(p,'#120f20');p.plate(H(tint='#2a2150',rough=.26,hammer=.06,clear=.6),GOLD);p.gorget(H(tint='#1f1940',rough=.25,clear=.6),GOLD,h=.18,drop=.36,flare=.18);p.pauldrons(A,GOLD,3,1.55,0,'#ffb830')
    c=Mesh();R=p.R
    for sg in(-1,1):
        for k in range(3): crystals(p,c,(sg*(p.sx*.72+.24*k),p.sy+.18-.05*k,p.sz-.10+.12*k),(sg*(.45+.2*k),1,-.1),6,.62-.10*k,.085,R)
    p.part('cry','gem',H(tint='#ff9a1c',glow=1.5),mesh=c,flat=True);p.necklace(GOLD,size=.13,ps=.24,drop=.78,wide=.52)
    p.skin('#8a5638',blush=.2);p.eyes('#e07000',(.02,0),glow=.8,iris2='#ffc030');p.lids(w=.028);p.brows('#f0e4d0',w=.062,angle=.16,arch=.03,y=.27);p.marks('side','#ffc040',3.0);p.marks('side','#ffc040',3.0)
    p.beard('#b8a488','#fff6e6',L=.26,up=.22,count=280,width=.048,lo=-.40,vol=.14)
    T=p.scalp();p.cap(T,.03,tint='#b09a7c');p.locks(p.roots(T,260),lambda x:(x[0]*1.0,.75 if x[1]>p.ey+.4 else -.2,-.75),lambda x:.95+.45*clamp(x[1]-p.ey),.115,lift=1.3,grav=.05,vol=.75,settle=.3,seg=20,wave=.07,waves=1.0,tint='#c8a878',tip='#fffaf0',gloss=.6,glow=.18)
    p.headring(lambda a:(0,.11+.30*max(0,math.cos(a*1.0))**14+.16*max(0,math.cos(a*6))**3*(1 if abs(((a+math.pi)%P2)-math.pi)<1.4 else 0)),.50,'crown','metal',GOLD,grow=.14,tilt=.06,th=.035,N=360);g=Mesh();gem(g,p.hr(0,.16,.05),.085,.15,.07,6);p.part('cg','gem',H(tint='#ffb020',glow=1.6),mesh=g,flat=True)
    h=Mesh() # the broken chain that floats behind the champion
    p.halo(h,.10,-.95,1.72,.20,.062,gap=lambda a:abs(((a-.62+math.pi)%P2)-math.pi)<.20);p.part('halo','metal',H(tint='#ffc24a',rough=.2,glow=.55,glowc='#ff9a20'),mesh=h)
    s=Mesh()
    for k in range(10): a=.62+R.gauss(0,.16);r=1.75+R.gauss(0,.14);crystals(p,s,(math.sin(a)*r,p.ey+.10+math.cos(a)*r,p.zc-.9),(math.sin(a),math.cos(a),0),1,.20,.04,R)
    p.part('shard','gem',H(tint='#ffd060',glow=2.2),mesh=s,flat=True);p.done(H(turn=-10,drop=.02,fov=21.0,rim='#ffd080',rim2='#ff9a40',rime=6.0,rim2e=6.0,fill='#c8c0ff'))
def celestia():  # Star Weaver
    p=Person('celestia','female',{'caucasian':.4,'asian':.35,'african':.25},child=.25,smile=.7,face={'head/head-oval':.6,'cheek/*-cheek-bones-incr':.5,'mouth/mouth-lowerlip-volume-incr':.35,**EAR},toonp=H(eye=1.78),seed=31)
    under(p,'#141a4a',-.18,scale=40.0);p.plate(H(tint='#5a6ae0',rough=.2,engrave=1.0,glow=2.4,glowc='#70e0ff',dark='#90f0ff'),GOLD,off=.07,top=-.45);p.highcollar('#1c1f5c',gap=1.75,h=.95,flare=.75,trim=GOLD,params=H(tint='#2a2f8a',usenor=0.0,scale=40.0));p.pauldrons(H(tint='#8a98ff',rough=.16,engrave=1.0,glow=2.6,glowc='#8af0ff',dark='#b0f8ff',clear=1.0),GOLD,3,1.25,0,'#70f0ff')
    c=Mesh();R=p.R
    for sg in(-1,1):
        for k in range(3): crystals(p,c,(sg*(p.sx*.72+.20*k),p.sy+.12-.04*k,p.sz-.10+.10*k),(sg*(.6+.2*k),1,-.1),5,.50-.08*k,.07,R)
    p.part('cry','gem',H(tint='#58d8ff',glow=1.4),mesh=c,flat=True);p.necklace(GOLD,pend='gem',gemc='#70f0ff',ps=.19,drop=.52,size=.07)
    p.skin('#e6b096',lip='#c23a78',shadow='#4a5ae0',sh=.7,blush=1.1);p.eyes('#2a4ae8',(.022,0),glow=.7,iris2='#e060e0');p.lids(flick=.14,lashes=4,w=.030);p.brows('#4a3a9a',w=.038,arch=.10,angle=.04);p.marks('star','#ffffff',3.5);p.marks('tear','#a0f4ff',3.0)
    T=p.scalp(dy=-.03);p.cap(T,tint='#1c1a6a',dy=-.03);fl=lambda x:(sd(x,-.05)*(1.1 if x[1]>p.ey+.5 else .25),-.2,-.25)
    rt=p.roots(T,270);A1=rt[::3];B1=rt[1::3];C1=rt[2::3]
    for q,(a,b,n) in zip((A1,B1,C1),(('#1c1a78','#3ad0ff','hA'),('#3a1c8a','#ff6ad8','hB'),('#2a2aa0','#b08aff','hC'))): p.locks(q,fl,lambda x:2.3+.9*clamp(x[1]-p.ey),.125,lift=.7,grav=1.05,vol=.40,seg=32,wave=.12,waves=.9,curl=.05,tint=a,tip=b,n=n,gloss=.7,glow=.28)
    s=Mesh() # stars caught in the hair
    for _ in range(70):
        q=p.C;d=nz((R.gauss(0,1),R.gauss(.3,.8),R.gauss(.3,.7)));ball(s,add((0,p.ey+.2,p.zc),d,R.uniform(1.05,1.22)),R.uniform(.008,.022),8,6) if not(abs(d[0])<.62 and d[2]>.35 and d[1]<.62) else None
    p.part('stars','metal',H(tint='#ffffff',glow=4.0,glowc='#e8f8ff'),mesh=s,shadow=False)
    p.headring(lambda a:(0,.07+.22*max(0,math.cos(a))**9),.58,'crown','metal',GOLD,grow=.17,tilt=.07,th=.025);g=Mesh();gem(g,p.hr(0,.13,.05),.08,.13,.07,6);k=Mesh()
    for i in range(9): a=(-4+i)*.24;L=.85-.11*abs(i-4);crystals(p,k,p.hr(a,.06,.02),(math.sin(a)*.8,1,.05),1,L,.075-.005*abs(i-4),random.Random(5+i))
    p.part('cg','gem',H(tint='#ff80e0',glow=1.5),mesh=g,flat=True);p.part('ck','gem',H(tint='#7ae8ff',glow=1.3),mesh=k,flat=True)
    h=Mesh();p.halo(h,.16,-.95,1.75,.17,.046);p.part('halo','metal',H(tint='#ffd88a',rough=.18,glow=.5,glowc='#ffc060'),mesh=h);h=Mesh();P=[(math.sin(a)*1.45,p.ey+.16+math.cos(a)*1.45,p.zc-.95) for a in[P2*i/120 for i in range(121)]];sweep(h,P,.018,lambda q:(0,0,1),1,8);p.part('ringg','metal',H(tint='#a0f0ff',glow=2.5,glowc='#70e8ff'),mesh=h)
    p.earrings(GOLD,'drop',gemc='#70f0ff');p.done(H(turn=-11,drop=.02,fov=21.0,rim='#a0e8ff',rim2='#ff90e8',rime=6.0,rim2e=6.0,fill='#d0c8ff'))
