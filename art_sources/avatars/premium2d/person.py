from kit import *
LIPTEX='skins/young_caucasian_female2/young_lightskinned_female_diffuse2.png'
m_='macrodetails/';ex='expression/units/caucasian/'
LIPS=[int(l.split()[0]) for f in('mouth-upperlip-volume-incr','mouth-lowerlip-volume-incr') for l in open(D+'t/mouth/'+f+'.target') if l[0]!='#' and len(l.split())==4 and sum(abs(float(x)) for x in l.split()[1:])>.03]
def lerp_tab(T,x):
    for (a,p),(b,q) in zip(T,T[1:]):
        if x<=b: t=(x-a)/(b-a);t=t*t*(3-2*t);return p+(q-p)*t
    return T[-1][1]
def relax(v,F,E,n):
    B=[f for g,f in F if g=='body'];nb={}
    for f in B:
        for i in range(len(f)): a=f[i][0];b=f[(i+1)%len(f)][0];nb.setdefault(a,set()).add(b);nb.setdefault(b,set()).add(a)
    ey=E[0][1];lips=LIPS;mx=[v[a] for a in lips];mc=[sum(p[k] for p in mx)/len(mx) for k in range(3)];W={}
    for a in nb:
        p=v[a]
        if p[1]<ey-1.5 or p[2]<.9 or p[1]>ey+.8: continue
        de=min(math.sqrt(((p[0]-e[0])/1.25)**2+((p[1]-e[1])*(1.0 if p[1]>e[1] else 1.22))**2) for e in E);w=ss(.175,.27,de);dm=math.sqrt(((p[0]-mc[0])/1.9)**2+(p[1]-mc[1])**2);w*=1;yn=ey*.40+mc[1]*.60;dy=p[1]-clamp(p[1],yn,ey+.05);dn=math.sqrt((p[0]*(1.0 if p[1]<ey-.25 else 1.35))**2+dy**2);w*=(.05+.95*ss(.13,.30,dn))*ss(mc[1]-.34,mc[1]-.12,p[1])
        if w>0: W[a]=w*.6
    for _ in range(n):
        Q={a:[sum(v[b][k] for b in nb[a])/len(nb[a]) for k in range(3)] for a in W}
        for a,w in W.items():
            for k in range(3): v[a][k]+=(Q[a][k]-v[a][k])*w
KINDS=dict(leo='grin',mia='open',kenji='smirk',amara='open',sofia='smile',omar='grin',kai='grin',dex='smirk',nova='smirk',zara='calm',ivy='open',ronan='fierce',thorne='smirk',kazan='calm',vesper='smirk',shiro='none',aurelian='smile',drakon='fierce',selene='calm',nefira='smile',titan='calm',celestia='smile')
class Person:
    def __init__(s,name,sex,race,child=.45,face={},smile=.8,toonp={},seed=1):
        s.name=name;s.parts=[];s.R=random.Random(seed);s.sex=sex
        T={}
        for r,w in race.items():
            T[m_+f'{r}-{sex}-young']=w*(1-child);T[m_+f'{r}-{sex}-child']=w*child
        U='universal-'+sex+'-%s-averagemuscle-averageweight';T[m_+U%'young']=1-child;T[m_+U%'child']=child
        T[ex+'mouth-corner-puller']=.25;s.smile=smile
        dflt={'eyes/*-eye-scale-incr':1.45,'eyes/*-eye-height3-incr':.15,'eyes/*-eye-bag-decr':.9,'nose/nose-scale-horiz-decr':.35,'nose/nose-scale-vert-decr':.30,'nose/nose-hump-decr':.4,'nose/nose-point-up':.25,'mouth/mouth-laugh-lines-out':0}
        for k,w in {**dflt,**face}.items():
            for kk in ([k.replace('*','l'),k.replace('*','r')] if '*' in k else [k.replace('@',x) for x in('left','right')] if '@' in k else [k]): T[kk]=T.get(kk,0)+w
        v,vt,F=obj(D+'t/base.obj');morph(v,{k:w for k,w in T.items() if w})
        tp=dict(eye=1.86,tall=.10,taper=.12,short=.12,body=.70 if sex=='male' else .72,skull=1.04);tp.update(toonp);tp['eye']+=.16 if 'eye' in toonp else 0;s.E=toon(v,F,tp);s.v,s.vt,s.F=v,vt,F;relax(v,F,s.E,tp.get('relax',45))
        s.ey=s.E[0][1];eyes=clo(D+'a/eyes/high-poly/high-poly.mhclo',v);a,b,c=subdiv(eyes[0],eyes[1],eyes[2]);s.mh('eyes',a,b,c)
        B=[f for g,f in F if g=='body' and min(v[a][1] for a,_ in f)>3.0];a,b,c=subdiv(v,vt,B);a,b,c=subdiv(a,b,c);u=sorted({i for f in c for i,_ in f});ix={i:k for k,i in enumerate(u)};a=[a[i] for i in u];c=[[(ix[i],t) for i,t in f] for f in c];s.body=(a,b,c)
        s.top=max(p[1] for p in a);s.zc=sum(p[2] for p in a if p[1]>s.top-.9)/len([1 for p in a if p[1]>s.top-.9]);s.C=(0,s.top-1.0,s.zc)
        hd=[p for p in a if abs(p[1]-s.ey-.45)<.06];s.hw=max(abs(p[0]) for p in hd);s.hf=max(p[2] for p in hd);s.hb=min(p[2] for p in hd)
        mx=[v[a_] for a_ in LIPS];s.mouth=[sum(p[k] for p in mx)/len(mx) for k in range(3)];s.chin=s.mouth[1]-.36;s.measure()
        s.face=Field();s.face.add(a,[f for f in c if v and min(a[i][1] for i,_ in f)>s.ey-1.3]);s.out=Field();s.out.add(a,c)
        print(name,'eye',[round(x,2) for x in s.E[0]],'top',round(s.top,2),'zc',round(s.zc,2),'hw',round(s.hw,2),'front',round(s.hf,2),'back',round(s.hb,2),'chin',round(s.chin,2))
    def measure(s):
        a=s.body[0];best=None;y=s.chin-.12
        while y>s.chin-.75:
            q=[p for p in a if abs(p[1]-y)<.035 and abs(p[0])<.8]
            if q:
                r=max(abs(p[0]) for p in q)
                if best is None or r<best[0]: best=(r,y,(max(p[2] for p in q)+min(p[2] for p in q))/2)
            y-=.04
        s.nr,s.ny,s.nz_=best;q=[p for p in a if abs(p[1]-s.ny+.62)<.05];s.sx=max(abs(p[0]) for p in q);q=[p for p in a if .75*s.sx<abs(p[0])<.95*s.sx and p[1]>s.ny-1.2];s.sy=max(p[1] for p in q);s.sz=sum(p[2] for p in q)/len(q)
        print('neck r',round(s.nr,2),'y',round(s.ny,2),'z',round(s.nz_,2),'shoulder',round(s.sx,2),round(s.sy,2),round(s.sz,2))
    def mh(s,n,v,vt,f): # plain mesh through the base exporter
        m=Mesh();ix={};m.f=[]
        for q in f:
            r=[]
            for a,t in q:
                if (a,t) not in ix: ix[(a,t)]=len(m.v);m.v.append(tuple(v[a]));m.u.append((vt[t][0],1-vt[t][1]));m.c.append(a)
                r.append(ix[(a,t)])
            m.f.append(r)
        g={}
        N0=[[0,0,0] for _ in v]
        for q in f:
            p=[v[a] for a,_ in q];a=add(p[2],p[0],-1);b=add(p[-1],p[1],-1);c=cross(a,b)
            for i,_ in q:
                for k in range(3): N0[i][k]+=c[k]
        N=[nz(N0[a]) for a in m.c];I=[]
        for q in m.f:
            for j in range(1,len(q)-1): I+=[q[0],q[j+1],q[j]]
        json.dump({'v':[round(x,4) for p in m.v for x in p],'n':[round(x,4) for p in N for x in p],'u':[round(x,5) for p in m.u for x in p],'c':[.5]*len(m.v),'i':I},open(f'data/{s.name}_{n}.json','w'))
    def part(s,n,shader,params={},tex={},flat=False,mesh=None,shadow=True):
        if mesh: mesh.save(s.name+'_'+n,flat)
        s.parts.append(dict(mesh=s.name+'_'+n,shader=shader,params=params,tex=tex,shadow=shadow))
    def surf(s,x,y): # smooth front surface point and normal at (x,y)
        if not hasattr(s,'fr'): s.fr=[(p,n) for p,n in zip(s.face.v,s.face.n) if n[2]>.1 and p[2]>s.zc+.2]
        W=0;z=0;n=(0,0,0)
        for p,q in s.fr:
            d=(p[0]-x)**2+(p[1]-y)**2
            if d<.02: w=math.exp(-d/.0022);W+=w;z+=w*p[2];n=add(n,q,w)
        return ((x,y,z/W),nz(n)) if W else ((x,y,s.hf),(0,0,1))
    # ---- skin, eyes, lids, brows
    def skin(s,tint,tex=LIPTEX,lip='#c0615a',blush=1.0,shadow='#000000',sh=0.0,rough=.46,freckles=0):
        s.mh('body',*s.body);k=KINDS.get(s.name);
        if k!='none': s.mouth2(k or 'smile',lip=lip if s.sex=='female' else None)
        pr=dict(tint=tint,lip=lip,blush=blush,shadow=shadow,shade=sh,rough=rough,freckles=freckles,mouth=s.mouth,eye=s.E[0] if s.E[0][0]>0 else s.E[1]);s.part('body','skin',pr,dict(tex=tex))
        if hasattr(s,'mp'): s.part('patch','skin',pr,dict(tex=tex),mesh=s.mp,shadow=False)
    def eyes(s,iris,gaze=(.0,0),glow=0.0,size=1.42,iris2=None):
        p=dict(iris=iris,iris2=iris2 or iris,gaze=list(gaze),glow=glow,size=size);s.part('eyes','eye',p,dict(tex='eyes/materials/brownlight_eye.png'));pass
    def lids(s,col='#1c100c',w=.030,flick=.0,lashes=0):
        m=Mesh();w=w*1.2
        for side in('l','r'):
            ids={a for g,f in s.F if g==f'helper-{side}-eyelashes-1' for a,_ in f};ids2={a for g,f in s.F if g==f'helper-{side}-eyelashes-2' for a,_ in f}
            e=min(s.E,key=lambda q:abs(q[0]-s.v[next(iter(ids))][0]));sg=1 if e[0]>0 else -1
            up=max((ids,ids2),key=lambda q:sum(s.v[a][1] for a in q)/len(q));P=[s.v[a] for a in up]
            B={}
            for p in P: # keep the root line: closest to the eyeball centre in each slice
                k=round((p[0]-e[0])*sg/.035);d=(p[2]-e[2])
                if k not in B or d<B[k][0]: B[k]=(d,p)
            L=smooth([tuple(B[k][1]) for k in sorted(B)][1:-2],2);L=[add(p,(0,0,1),.012) for p in L]
            if flick: a=L[-1];L+=[add(a,(sg*.4,.35,-.25),flick*t) for t in(.5,1)]
            sweep(m,L,lambda t:w*(.12+.95*math.sin(math.pi*min(1,t*.80+.06))**.8)*(1-.75*ss(.86,1,t)) if not flick else w*(.15+.95*math.sin(math.pi*min(1,t*.72+.04)))*(1-.9*ss(.80,1,t)),lambda p:(0,.25,1),.7,8)
            for i in range(lashes):
                t=.66+.34*i/max(1,lashes-1);j=min(len(L)-1,int(t*(len(L)-1)));a=L[j];d=nz((sg*(.2+.9*t),.75,.65));q=[add(add(a,d,h*(.055+.035*t)),(0,1,0),.05*h*h) for h in[k/6 for k in range(7)]];sweep(m,q,lambda h:.011*(1-h)+.001,lambda p:(0,0,1),.7,6)
        s.part('lids','hairlock',dict(tint=col,tip=col,gloss=.15),mesh=m,shadow=False)
    def mouth2(s,kind='smile',w=.21,lip=None,lc='#5a1c1c'):
        mx=s.mouth;cy=mx[1]-.01;o=lambda p:s.surf(p[0],p[1])[1];P=lambda x,y,d=.02:add(*s.surf(x,y),d);N=24;m=Mesh();fl=Mesh();lp=Mesh()
        up=dict(smile=.055,grin=.045,smirk=.04,calm=.018,fierce=.004,open=.05)[kind]
        mid=lambda x:cy+up*((x/w)**2)*1.25+(.045*(x/w) if kind=='smirk' else .018*(x/w) if kind=='fierce' else 0)
        X=[-w+2*w*i/N for i in range(N+1)];env=lambda x:max(0,1-(x/w)**2)
        def fill(M,a,b,d,K=10):
            V=[];U=[]
            for i,x in enumerate(X):
                for j in range(K+1): t=j/K;V.append(P(x,a(x)+(b(x)-a(x))*t,d));U.append((i/N,t))
            M.put(V,U,[[i*(K+1)+j,i*(K+1)+j+1,(i+1)*(K+1)+j+1,(i+1)*(K+1)+j] for i in range(N) for j in range(K)])
        pt=Mesh();fill(pt,lambda x:mid(x)+.055*env(x)**.3,lambda x:mid(x)-.055*env(x)**.3,.011,6);s.mp=pt
        if kind in('grin','open'):
            h=.135 if kind=='grin' else .165;bot=lambda x:mid(x)-h*env(x)**.75
            fill(fl,mid,bot,.022);s.part('mouth','mouth',dict(lip=lip or '#c8686a'),mesh=fl,shadow=False)
            L=[P(x,bot(x),.026) for x in X];sweep(m,L,lambda t:.010,o,.6,8)
            if lip: fill(lp,lambda x:mid(x)+.040*env(x)**.6*(1-.35*math.exp(-(x/.035)**2)),mid,.024,4);fill(lp,bot,lambda x:bot(x)-.042*env(x)**.8,.024,4)
        elif lip:
            fill(lp,lambda x:mid(x)+.050*env(x)**.7*(1-.35*math.exp(-(x/.035)**2)),mid,.020,4);fill(lp,mid,lambda x:mid(x)-.066*env(x)**.9,.020,4)
        else: sweep(m,[P(x,cy-.085-.012*(1-(x/.07)**2),.012) for x in[-.07+.14*i/10 for i in range(11)]],lambda t:.009*math.sin(math.pi*t)+.001,o,.4,6)
        sweep(m,[P(x,mid(x),.030) for x in X],lambda t:.006+.009*math.sin(math.pi*t)**.6,o,.6,8)
        if kind in('smile','grin','open','smirk'):
            for sg in((1,) if kind=='smirk' else (-1,1)): x=sg*w;y=mid(x);sweep(m,[P(x+sg*.016*math.sin(a),y-.03+.06*a/2.4,.026) for a in[2.4*i/8 for i in range(9)]],lambda t:.010*math.sin(math.pi*t)+.001,o,.5,6)
        if lp.v: s.part('lips','flat',dict(tint=lip),mesh=lp,shadow=False)
        s.part('mline','flat',dict(tint=lc),mesh=m,shadow=False)
    def brows(s,col,w=.052,y=.30,arch=.07,angle=0.0,inner=.13,outer=.56,hairs=False,tilt=0.0):
        m=Mesh();ey=s.ey
        for sg in(-1,1):
            P=[]
            for i in range(19):
                t=i/18;x=sg*(inner+(outer-inner)*t);yy=ey+y+arch*math.sin(math.pi*min(1,t*.85+.02))+angle*(t-.4)+tilt*sg;p=(x,yy,1.55)
                c=s.surf(x,yy);P.append(add(c[0],c[1],.006))
            P=smooth(P,3);o=lambda p:s.surf(p[0],p[1])[1]
            sweep(m,P,lambda t:w*(.62+.5*math.sin(math.pi*min(1,t*1.1+.12)))*(1-ss(.55,1,t)*.82),o,.34,12,.5)
            for i in range(15 if hairs else 0): # a few shaped hairs on top
                t=i/15*.86;j=t*18;a=mix(P[int(j)],P[int(j)+1],j%1);b=P[min(18,int(j)+4)];n=o(a);u=nz(add((0,1,0),n,-dot((0,1,0),n)));k=(s.R.random()-.5)*w*.9
                q=[add(add(mix(a,b,h),u,k+h*w*.45*(1-t)),n,.012+.012*math.sin(h*3)) for h in[x/6 for x in range(7)]];sweep(m,q,lambda h:w*.26*math.sin(math.pi*min(1,h*.8+.2)),o,.6,6,s.R.random())
        s.part('brows','hairlock',dict(tint=col,tip=col,gloss=.12),mesh=m,shadow=False)
    # ---- hair
    HL=[(0,.66),(25,.66),(45,.56),(58,.36),(66,.02),(74,-.10),(80,.16),(90,.30),(108,.26),(122,-.10),(136,-.55),(180,-.75)]
    def scalp(s,line=None,dy=0,wide=False):
        v,_,f=s.body;T=[];line=line or s.HL
        for q in f:
            p=[v[a] for a,_ in q];c=tuple(sum(x[k] for x in p)/4 for k in range(3))
            if c[1]<s.ey-1.0: continue
            az=math.degrees(math.atan2(abs(c[0]),c[2]-s.zc))
            s.lf=lambda q,l=line:q[1]-s.ey-lerp_tab(l,math.degrees(math.atan2(abs(q[0]),q[2]-s.zc)))-dy
            if c[1]-s.ey<lerp_tab(line,az)+dy-(.14 if wide else 0): continue
            if abs(c[0])>s.hw*.97 and c[1]<s.ey+.22 and 70<az<125: continue
            a=add(p[2],p[0],-1);b=add(p[3],p[1],-1);n=cross(a,b);T.append((p,nz(n),math.sqrt(dot(n,n)),q))
        return T
    def cap(s,T,off=.03,n='cap',tint='#2a1810',tip=None,lf=None,line=None,dy=0):
        lf=lf or (s.scalp(line,dy,True),s.lf)
        if isinstance(lf,tuple): T,lf=lf
        N={}
        for p,nn,_,q in T:
            for a,_ in q: o=N.setdefault(a,[0,0,0]);[o.__setitem__(k,o[k]+nn[k]) for k in range(3)]
        cnt={}
        for _,_,_,q in T:
            for a,_ in q: cnt[a]=cnt.get(a,0)+1
        m=Mesh();ix={a:i for i,a in enumerate(N)};V=[add(s.body[0][a],nz(x),off) for a,x in N.items()]
        m.put(V,[(p[0]*2,lf(p)) for p in V],[[ix[a] for a,_ in q] for _,_,_,q in T],.35);s.part(n,'hairlock',dict(tint=tint,tip=tip or tint,gloss=.2,cap=1.0),mesh=m)
    def roots(s,T,n):
        W=[];k=0
        for t in T: k+=t[2];W.append(k)
        A=[];R=s.R
        for i in range(n):
            best=-1;bp=None
            for _ in range(14):
                p,nn,_,_=R.choices(T,cum_weights=W)[0];q=mix(mix(p[0],p[1],R.random()),mix(p[3],p[2],R.random()),.5);d=min((math.dist(q,a) for a,_ in A),default=9)
                if d>best: best=d;bp=(q,nn)
            A.append(bp)
        return A
    def locks(s,roots,flow,length,width=.10,lift=.5,grav=.6,vol=.16,seg=18,stiff=.35,wave=0,waves=2.0,curl=0,flat=.45,tint='#3a2114',tip=None,n='hair',gloss=.5,gapk=.35,blunt=False,m=None,save=True,settle=1.0,clear=.50,glow=0):
        m=m or Mesh();R=s.R
        for p,nn in roots:
            L=length(p)*(1+.10*R.gauss(0,1)) if callable(length) else length*(1+.12*R.gauss(0,1))
            if L<.06: continue
            wd=(width(p) if callable(width) else width)*(1+.18*R.gauss(0,1));layer=R.random();gap=.035+vol*(gapk+(1-gapk)*layer);ds=L/seg
            f=flow(p);f=nz(add(f,nn,-dot(f,nn)));d=nz(add(f,nn,lift*(.8+.4*R.random())));x=add(p,nn,-.02);P=[x]
            for i in range(seg):
                t=(i+1)/seg;f=flow(x);j=s.out.near(x);o=s.out.n[j] if j is not None else (0,0,0)
                tg=add(nz(f),(0,-1,0),grav*t*(1.6 if j is None else 1))
                if j is not None:
                    tg=add(tg,o,-dot(tg,o)*.9);h=dot(add(x,s.out.v[j],-1),o);tg=add(tg,o,clamp((gap-h)*3.0,-1.2,1.2)*settle)
                else: tg=add(tg,nz(add(s.C,x,-1)),.25*settle)
                d=nz(mix(d,nz(tg),stiff));x=add(x,d,ds);x=s.out.push(x,.03+.5*gap*min(1,t*3));P.append(x)
            P=smooth(P,2)
            if clear and any(abs(q[0])<clear and q[2]>s.zc+.30 and s.mouth[1]-.30<q[1]<s.ey+.20 for q in P): continue
            if wave or curl:
                ph=R.random()*P2;Q=[]
                for i,x in enumerate(P):
                    t=i/seg;a=nz(add(P[min(seg,i+1)],P[max(0,i-1)],-1));o=nz(add(x,s.C,-1));o=nz(add(o,a,-dot(o,a)));u=cross(a,o);k=min(1,t*2.2)
                    g=P2*waves*t*L+ph;Q.append(add(add(x,u,(wave*math.sin(g)+curl*math.cos(g))*k),o,curl*math.sin(g)*k+abs(wave)*.25*k))
                P=Q
            pw=(lambda t:wd*(.55+.55*ss(0,.3,t))*(1-.93*ss(.45,1,t)**1.2)) if not blunt else (lambda t:wd*(.6+.45*ss(0,.3,t))*(1-.55*ss(.88,1,t)))
            sweep(m,P,pw,lambda q:nz(add(q,s.C if q[1]>s.C[1]-.4 else (0,q[1],s.zc),-1)),flat,10,R.random())
        if save: s.part(n,'hairlock',dict(tint=tint,tip=tip or tint,gloss=gloss,glow=glow),mesh=m)
        return m
    def hl(s,m,n,tint,tip=None,gloss=.5,glow=0): s.part(n,'hairlock',dict(tint=tint,tip=tip or tint,gloss=gloss,glow=glow),mesh=m)
    def beard(s,tint,tip=None,L=.22,width=.05,count=220,full=True,lo=-.36,grav=.9,must=True,n='beard',vol=.10,side=72,up=.6):
        mx=s.mouth;v,_,f=s.body
        def lf(p):
            az=math.degrees(math.atan2(abs(p[0]),p[2]-s.zc));y=p[1]-mx[1];up=lerp_tab([(0,.10),(16,.115),(26,.02),(45,.12),(62,.36),(80,.60)],az);e=math.hypot(p[0]/.265,(y+.005)/.085)-1
            return min(up-y,e*.10,y-lo+.0,(side-az)*.02) if full else min(up-y,e*.10,y-lo,(.30-abs(p[0]))*.6)
        T=[]
        for q in f:
            p=[v[a] for a,_ in q];c=tuple(sum(x[k] for x in p)/4 for k in range(3))
            if c[2]<s.zc-.1 or lf(c)<-.08 or c[1]<mx[1]-.8: continue
            a=add(p[2],p[0],-1);b=add(p[3],p[1],-1);nn=cross(a,b);T.append((p,nz(nn),math.sqrt(dot(nn,nn)),q))
        s.cap(T,.016,n+'cap',tint,lf=(T,lf));G=[t for t in T if lf(t[0][0])>.018 and t[0][0][1]<mx[1]+up and not(abs(t[0][0][0])<.27 and t[0][0][1]>mx[1]-.02)]
        if must:
            m=Mesh();o=lambda p:s.surf(p[0],p[1])[1]
            for sg in(-1,1):
                for k,(dy,r) in enumerate(((.0,.040),(.030,.030))):
                    P=[add(*s.surf(sg*(.006+.235*t),mx[1]+.072+dy*(1-t)+.022*math.sin(math.pi*min(1,t*1.3))-.085*t**2.2),.030+.008*k) for t in[i/20 for i in range(21)]]
                    sweep(m,P,lambda t,r=r:r*(.50+.50*math.sin(math.pi*min(1,t*.75+.15)))*(1-.92*ss(.55,1,t))+.002,o,.55,10)
            s.part('must','cloth',dict(tint=tip or tint,usenor=0.0),mesh=m,shadow=False)
        if count: s.locks(s.roots(G,count),lambda x:(x[0]*.5,-1,.15) if x[1]<mx[1]+.02 else ((1 if x[0]>0 else -1),-.55,0),lambda x:L*(.42+.78*ss(mx[1]+.15,mx[1]-.30,x[1])),lambda x:width*(.55+.45*ss(mx[1]+.06,mx[1]-.05,x[1])),lift=.35,grav=grav,vol=vol,seg=10,tint=tint,tip=tip,n=n,gloss=.3,clear=0)
    def braid(s,P,r,tint,tip,n='braid',turns=5,m=None):
        m=m or Mesh();N=len(P)
        for k in range(3):
            Q=[]
            for i,c in enumerate(P):
                t=i/(N-1);a=nz(add(P[min(N-1,i+1)],P[max(0,i-1)],-1));o=nz(add((0,0,1),a,-a[2]));u=cross(a,o);q=P2*(turns*t+k/3);rr=r*(1-.45*t);Q.append(add(add(c,u,rr*.85*math.sin(q)),o,rr*.45*math.sin(2*q)))
            sweep(m,Q,lambda t:r*(.80-.35*t),lambda p:(0,0,1),.75,10,.3+.2*k)
        return m
    def glasses(s,frame,lens='#bfe4ff',r=.235,ry=None,y=.0,th=.020,sun=None,n='glass',square=1.0):
        m=Mesh();g=Mesh();ry=ry or r;z=max(p[2] for p in s.face.v if abs(p[1]-s.ey)<.1 and abs(p[0])<.5)+.07;X=abs(s.E[0][0])*1.12
        for sg in(-1,1):
            P=[]
            for i in range(65): a=P2*i/64;cx=math.copysign(abs(math.cos(a))**square,math.cos(a));cy=math.copysign(abs(math.sin(a))**square,math.sin(a));P.append((sg*X+cx*r,s.ey+y+cy*ry,z-.10*abs(sg*X+cx*r)**2*1.6))
            sweep(m,P,th,lambda p:(0,0,1),1,8);g.put(P[:-1],[(0,0)]*64,[list(range(64))]);e=(sg*(X+r),s.ey+y+.04,z-.16*(X+r)**2);sweep(m,smooth([e,(sg*(s.hw+.04),s.ey+y+.05,s.zc+.45),(sg*(s.hw+.05),s.ey+y+.06,s.zc-.02)],0),th*.9,lambda p:(1,0,0),1,8)
        sweep(m,[(x,s.ey+y+.05+.03*math.cos(x*8),z) for x in[(-1+2*i/12)*(X-r+.01) for i in range(13)]],th,lambda p:(0,0,1),1,8)
        s.part(n,'metal',frame,mesh=m);s.part(n+'l','lens',dict(tint=sun or lens,dens=.82 if sun else .0),mesh=g,shadow=False)
    def mask(s,col,y=-.30,n='mask',shader='cloth',params=None,off=.045):
        v,_,f=s.body;T=[];N={}
        lf=lambda p:min(s.ey+y+.10*abs(p[0])**1.5*1.6+.07*math.exp(-(p[0]/.13)**2)-p[1],p[1]-s.ny-.05)
        for q in f:
            c=[sum(v[a][k] for a,_ in q)/4 for k in range(3)]
            if lf(c)>-.0 and c[2]>s.zc-.15 and abs(c[0])<s.hw*.96: T.append(q)
        a=puffed(v,T,off);
        for _ in range(0): pass
        nb={}
        for q in T:
            for i in range(4): x=q[i][0];w=q[(i+1)%4][0];nb.setdefault(x,set()).add(w);nb.setdefault(w,set()).add(x)
        for _ in range(26):
            b=list(a)
            for i,o in nb.items():
                if len(o)>=4: b[i]=[sum(a[j][k] for j in o)/len(o)*.6+a[i][k]*.4 for k in range(3)]
            a=b
        a=[list(p) for p in a];s.mh(n,a,s.vt if 0 else s.body[1],T);s.part(n,shader,params or dict(tint=col,usenor=0.0,scale=60.0))
    def horn(s,m,a,h,pts,r,seg=26,ridges=9):
        # pts: offsets from a point on the head ring
        b=s.hr(a,h);P=[]
        K=[add(b,p) for p in pts]
        for i in range(seg+1):
            t=i/seg*(len(K)-1);j=min(len(K)-2,int(t));u=t-j;p0=K[max(0,j-1)];p1=K[j];p2=K[j+1];p3=K[min(len(K)-1,j+2)]
            P.append(tuple(.5*(2*p1[k]+(p2[k]-p0[k])*u+(2*p0[k]-5*p1[k]+4*p2[k]-p3[k])*u*u+(3*p1[k]-p0[k]-3*p2[k]+p3[k])*u**3) for k in range(3)))
        sweep(m,P,lambda t:r*(1-t)**.75*(1+.07*math.sin(t*P2*ridges))+.004,lambda p:(0,.2,1),1,18)
    def halo(s,m,y,z,r,size,w=.05,k=None,y2=1.0,gap=None):
        P=[(math.sin(a)*r,s.ey+y+math.cos(a)*r*y2,s.zc+z) for a in[P2*i/240 for i in range(241)] if not gap or not gap(a)];chain(m,P,size,w,lambda p:(0,0,1))
    def scarf(s,col,n='scarf',r=.16,drop=.20,loops=2,col2=None):
        for k in range(loops):
            m=Mesh();P=[]
            for i in range(97): a=P2*i/96;P.append((math.sin(a)*(s.nr+.17+.05*k),s.ny+.10-.20*k-drop*max(0,math.cos(a-.5*k))**1.4+.03*math.sin(3*a+k),s.nz_+math.cos(a)*(s.nr+.15+.06*k)))
            sweep(m,P,lambda t:r*(1+.10*math.sin(t*31+k)+.06*math.sin(t*67)),lambda p:nz((p[0],.3,p[2]-s.nz_)),.8,20);s.out.add(m.v,[[(i,i) for i in f] for f in m.f]);s.part(n+str(k),'cloth',dict(tint=col if k%2==0 else (col2 or col),usenor=0.0,scale=60.0),mesh=m)
    def marks(s,kind,col,glow=1.0):
        # painted or glowing face marks that follow the skin
        m=Mesh();L=[]
        if kind=='stripes': L=[[(sg*(.26+.16*i/8),s.ey-.30-.055*k-.02*i/8) for i in range(9)] for sg in(-1,1) for k in(0,1)]
        if kind=='tear': L=[[(sg*(.30),s.ey-.25-.16*i/8) for i in range(9)] for sg in(-1,1)]
        if kind=='brow': L=[[(sg*(.0+.10*math.sin(math.pi*i/10)),s.ey+.22+.26*i/10) for i in range(11)] for sg in(-1,1)]+[[(0,s.ey+.28+.12*i/8) for i in range(9)]]
        if kind=='star': L=[[(math.cos(a)*q*.02,s.ey+.38+math.sin(a)*q*.02) for q in range(5)] for a in[P2*k/8 for k in range(8)]]
        if kind=='side': L=[[(sg*(.50-.05*k+.07*math.sin(i/10*3)),s.ey-.18-.34*i/10+.04*k) for i in range(11)] for sg in(-1,1) for k in(0,2)]
        for l in L: sweep(m,[add(*s.surf(x,y),.004) for x,y in l],lambda t:.017*math.sin(math.pi*min(1,max(0,t*.86+.07))),lambda p:s.surf(p[0],p[1])[1],.4,8)
        s.part('marks','hairlock',dict(tint=col,tip=col,gloss=.2,glow=glow),mesh=m,shadow=False)
    # ---- clothes
    def tights(s,off,top,n='suit',low=3.0,shader='cloth',params={},neck=None,sub=2,tex={},save=True,keep=None):
        v=s.v;F=[f for g,f in s.F if g=='helper-tights' and min(v[a][1] for a,_ in f)>low-.6 and (keep is None or keep(tuple(sum(v[a][k] for a,_ in f)/len(f) for k in range(3))))]
        F=[f for f in F if max(v[a][1] for a,_ in f)<top];a,b,c=v,s.vt,F
        for _ in range(sub): a,b,c=subdiv(a,b,c)
        a=puffed(a,c,off);s.out.add(a,c)
        if save: s.mh(n,a,b,c);s.part(n,shader,params,tex)
        return a,b,c
    def suit(s,which,off=.03,tint='#334466',low=2.6,n='cloth',**k):
        a,b,c,_=clo(D+f'a/clothes/{which}/{which}.mhclo',s.v);a=puffed(a,c,off);c=[f for f in c if min(a[i][1] for i,_ in f)>low-.4];a,b,c=subdiv(a,b,c);s.out.add(a,c);s.mh(n,a,b,c)
        s.part(n,'cloth',dict(tint=tint,**k),dict(nor=f'clothes/{which}/{which}_normal.png'));return a,c
    def collar(s,fn,n,shader,params,c=None,N=120,flat=False,col=.5,reg=True,m=None):
        # fn(angle)->[(radius beyond the neck, height)]; a=0 front
        c=c or (0,s.ny-.12,s.nz_);own=m is None;m=m or Mesh()
        ring(m,lambda a:[(c[0]+math.sin(a)*(s.nr+r),c[1]+h,c[2]+math.cos(a)*(s.nr+r*.9)) for r,h in fn(a)],N,col)
        if reg: s.out.add(m.v,[[(i,i) for i in f] for f in m.f])
        if own: s.part(n,shader,params,mesh=m)
        return m
    # ---- wardrobe
    def hoodie(s,col,string='#f4f2ee',inner=None):
        def f(a):
            fr=math.cos(a);b=.5-.5*fr;w=.018*math.sin(a*9)+.012*math.sin(a*17+1);R=[]
            for r,h in[(.02,-.22),(.03,-.02),(.07,.12),(.16,.21),(.29,.23),(.42,.16),(.50,.02),(.53,-.15),(.50,-.34)]: R.append((r*(1+.75*b)+w,h*(.6+.8*b)-.36*max(0,fr)**2+.14*b+w*.5))
            return R
        s.collar(f,'hood','cloth',dict(tint=col,usenor=0.0,scale=60.0));s.strings(string)
    def strings(s,col,L=.62,x=.20,y=-.60):
        m=Mesh()
        for sg in(-1,1):
            P=[]
            for i in range(20):
                t=i/19;px=sg*x*(1+.12*math.sin(t*2));py=s.ny+y-t*L;P.append((px,py,s.front(px,py)+.04))
            P=smooth(P,40);P=[add(p,(0,0,1),.02) for p in P];sweep(m,P,.026,lambda p:(0,0,1),1,10);a=P[-1];sweep(m,[a,(a[0],a[1]-.12,a[2])],.040,lambda p:(0,0,1),1,10)
        s.part('strings','cloth',dict(tint=col,usenor=0.0,scale=60.0),mesh=m)
    def front(s,x,y,rad=.14):
        q=[p[2] for p in s.out.v if abs(p[0]-x)<rad and abs(p[1]-y)<rad and p[2]>0];return max(q) if q else s.nz_+.5
    def crew(s,col,a,c,w=.05,n='crew'): # ribbed neckline that follows the opening of the top
        E={}
        for f in c:
            for i in range(len(f)): k=tuple(sorted((f[i][0],f[(i+1)%len(f)][0])));E[k]=E.get(k,0)+1
        ids={i for k,q in E.items() if q==1 for i in k if abs(a[i][0])<.75*s.sx and a[i][1]>s.ny-1.1};B={}
        for i in ids: p=a[i];k=round(math.atan2(p[0],p[2]-s.nz_)/P2*40)%40;B.setdefault(k,[]).append(p)
        P=[tuple(sum(p[j] for p in B[k])/len(B[k]) for j in range(3)) for k in sorted(B)];L=len(P);P=[mix(P[int(i/4)%L],P[(int(i/4)+1)%L],i%4/4) for i in range(4*L)]
        for _ in range(8): P=[mix(P[i],mix(P[i-1],P[(i+1)%len(P)],.5),.5) for i in range(len(P))]
        m=Mesh();sweep(m,P+P[:2],w,lambda p:nz((p[0],.6,p[2]-s.nz_)),.6,12);s.part(n,'cloth',dict(tint=col,usenor=0.0,scale=50.0),mesh=m)
    def turtle(s,col,n='turtle',h=.34,out=.06):
        s.collar(lambda a:[(out+.10,-.28),(out+.07,-.10),(out+.05,.02),(out+.06,h*.55),(out+.05,h*.85),(out+.02,h),(out-.03,h*.9),(out-.03,h*.5)],n,'cloth',dict(tint=col,usenor=0.0,scale=50.0))
    def highcollar(s,col,n='hcol',shader='cloth',params=None,gap=.5,h=.42,flare=.22,out=.12,trim=None):
        # standing collar, open at the throat
        def f(a):
            q=abs(((a+math.pi)%P2)-math.pi);k=ss(gap*.6,gap*1.5,q);H=h*(.35+.65*k)*(1+.25*(q/math.pi));g=-.34*(1-ss(0,1.3,q))
            return [(out+.16,-.34+g),(out+.06,-.12+g),(out+.05,.05+g*.6),(out+.06+flare*.5,H*.6+g*.3),(out+.05+flare,H),(out+.01+flare,H+.015),(out+flare*.4-.02,H*.5+g*.3),(out-.02,.0+g*.6),(out-.02,-.2+g)]
        s.collar(lambda a:f(gap*.30+a*(P2-gap*.6)/P2),n,shader,params or dict(tint=col,usenor=0.0,scale=60.0))
        if trim:
            m=Mesh();c=(0,s.ny-.12,s.nz_);P=[]
            for i in range(97): a=gap*.30+P2*i/96*(1-gap*.6/P2);r,hh=f(a)[4];P.append((math.sin(a)*(s.nr+r-.02),c[1]+hh+.005,c[2]+math.cos(a)*(s.nr+(r-.02)*.9)))
            P=P+[mix(P[-1],P[0],i/8) for i in range(1,9)]+[P[1]];sweep(m,P,.026,lambda p:(0,1,0),1,8);s.part(n+'trim','metal',trim,mesh=m)
    def fur(s,tint,tip,n='fur',count=520,L=.26,r=.30,y=-.05,thick=.17,w=.045,drop=.22):
        m=Mesh();R=s.R;c=(0,s.ny+y,s.nz_);core=Mesh()
        ctr=lambda a:(math.sin(a)*(s.nr+r),c[1]-drop*max(0,math.cos(a))**1.5+.10*(.5-.5*math.cos(a)),c[2]+math.cos(a)*(s.nr+r*.85))
        ring(core,lambda a:[add(add(ctr(a),(math.sin(a),0,math.cos(a)),thick*math.cos(q)),(0,1,0),thick*math.sin(q)) for q in[P2*k/14 for k in range(15)]],80)
        for i in range(count):
            a=R.random()*P2;q=R.uniform(-.9,3.6);o=add((math.sin(a)*math.cos(q),0,math.cos(a)*math.cos(q)),(0,1,0),math.sin(q));p=add(ctr(a),o,thick*.8);d=nz(add(add(o,(math.sin(a),-.75,math.cos(a)),.8),(R.gauss(0,.25),R.gauss(0,.25),R.gauss(0,.25))));P=[p]
            for k in range(8): d=nz(add(d,(0,-1,0),.10));P.append(add(P[-1],d,L*(.8+.5*R.random())/8))
            sweep(m,P,lambda t:w*(.5+.6*math.sin(math.pi*min(1,t*.8+.1)))*(1-.9*ss(.5,1,t)),lambda p:nz(add(p,c,-1)),.5,6,R.random())
        s.part(n+'core','cloth',dict(tint=tint,usenor=0.0),mesh=core);s.part(n,'hairlock',dict(tint=tint,tip=tip,gloss=.1),mesh=m)
    def pauldrons(s,params,trim,layers=3,size=1.0,spike=0,gemc=None,n='paul',lift=0):
        m=Mesh();t=Mesh();g=Mesh()
        for sg in(-1,1):
            for k in range(layers):
                q=k/max(1,layers-1) if layers>1 else 0;c=(sg*(s.sx*.80+.10*k),s.sy-.16-.17*k+lift,s.sz+.02);r=(.46*size*(1-.04*k),.36*size,.50*size*(1-.03*k));ax=nz((sg*(.55+.25*k),1,0.05));X=nz(cross(ax,(0,0,1)));Z=cross(X,ax)
                ball(m,c,r,36,10,.5,(X,ax,Z),(0,math.pi*.50));P=[add(add(c,X,r[0]*1.01*math.cos(a)),Z,r[2]*1.01*math.sin(a)) for a in[P2*i/60 for i in range(61)]];sweep(t,P,.030*size,lambda p:ax,1,8)
            c=(sg*s.sx*.80,s.sy-.16+lift,s.sz+.02);ax=nz((sg*.55,1,.05))
            for k in range(spike):
                a=(k-(spike-1)/2)*.5;d=nz((sg*(.75+.1*k),.95,-a));b=add(c,nz((sg*.75,.8,-a)),.36*size);sweep(t,[add(add(b,d,.40*size*h),(0,1,0),.12*h*h) for h in[i/10 for i in range(11)]],lambda h:.075*size*(1-h)+.002,lambda p:(0,0,1),1,10)
            if gemc: d=nz((sg*.35,.45,.95));gem(g,add(c,(d[0]*.46*size,d[1]*.36*size,d[2]*.50*size)),.10*size,.13*size,.07,8,d)
        s.part(n,'metal',params,mesh=m);s.part(n+'t','metal',trim,mesh=t)
        if gemc: s.part(n+'g','gem',dict(tint=gemc,glow=.9),mesh=g,flat=True)
    def plate(s,params,trim,off=.10,top=-.18,gemc=None,n='plate',low=2.6):
        s.tights(off,s.ny+top+.1,n,low,'metal',params,sub=2)
    def gorget(s,params,trim,n='gorg',h=.30,flare=.10,drop=.42,out=.10):
        f=lambda a:[(out+.52+.05*math.cos(a),-.40-drop*max(0,math.cos(a))**3),(out+.34,-.26-drop*.45*max(0,math.cos(a))**2),(out+.14,-.12-.08*max(0,math.cos(a))),(out+.05,.02),(out+.04,h*.6),(out+.05+flare,h),(out+.02+flare,h+.01),(out,h*.55),(out-.02,-.05)]
        s.collar(f,n,'metal',params);m=Mesh();c=(0,s.ny-.12,s.nz_)
        for k,w in((0,.034),(5,.026)):
            P=[]
            for i in range(121): a=P2*i/120;r,hh=f(a)[k];P.append((math.sin(a)*(s.nr+r),c[1]+hh,c[2]+math.cos(a)*(s.nr+r*.9)))
            sweep(m,P,w,lambda p:(0,1,0),1,8)
        s.part(n+'t','metal',trim,mesh=m)
    def necklace(s,gold,drop=.62,size=.06,pend='lock',ps=.13,gemc='#39c0ff',wide=.30,n='neck'):
        m=Mesh();d=Mesh();P=[]
        for i in range(61):
            a=-2.2+4.4*i/60;x=math.sin(a)*(s.nr+wide*.6);k=math.cos(a/2.2*math.pi/2);y=s.ny-.02-drop*max(0,k)**1.2
            z=s.front(x,y,.11)+.03 if abs(a)<1.45 else s.nz_+math.cos(a)*(s.nr+wide*.5);P.append((x,y,z))
        P=smooth(P,6);chain(m,P,size,size*.30,lambda p:nz((p[0]*.6,.15,1)));b=P[30];c=(b[0],b[1]-ps*1.55,s.front(b[0],b[1]-ps,.14)+.02)
        if pend=='lock': padlock(m,d,c,ps);s.part(n+'d','metal',dict(tint='#151019',metal=0.2,rough=.5),mesh=d)
        if pend=='gem':
            g=Mesh();gem(g,add(c,(0,0,.05)),ps*.8,ps*1.15,ps*.5);s.part(n+'g','gem',dict(tint=gemc,glow=1.0),mesh=g,flat=True);sweep(m,[add(add(c,(math.sin(a),0,0),ps*.95),(0,math.cos(a),.35),ps*1.25) for a in[P2*i/48 for i in range(49)]],ps*.16,lambda p:(0,0,1),1,10)
        s.part(n,'metal',gold,mesh=m)
    def headring(s,fn,y,n,shader,params,tilt=.10,grow=.06,N=180,flat=False,m=None,th=.035):
        # band round the head: fn(angle)->(bottom,top) heights; follows the skull
        own=m is None;m=m or Mesh();hx=s.hw+grow;zf=s.hf+grow;zb=s.hb-grow;cz=(zf+zb)/2;hz=(zf-zb)/2
        def f(a):
            b,t=fn(a);c=math.cos(a);x=math.sin(a)*hx;z=cz+c*hz;yy=s.ey+y+tilt*c;fl=1+.10*(t);o=(math.sin(a),0,c)
            return [(x,yy+b,z),add((x,yy+(b+t)/2,z),o,th),add((x*1.0,yy+t,z),o,.05*t/.3),add((x,yy+t,z),o,.05*t/.3-th),(x*.97,yy+(b+t)/2,cz+(z-cz)*.97),(x*.97,yy+b,cz+(z-cz)*.97)]
        ring(m,f,N)
        if own: s.part(n,shader,params,mesh=m,flat=flat)
        s.hr=lambda a,h,o=0:(math.sin(a)*(hx+o),s.ey+y+tilt*math.cos(a)+h,cz+math.cos(a)*(hz+o));return m
    def earrings(s,gold,kind='hoop',r=.10,gemc=None,y=-.36):
        m=Mesh();g=Mesh()
        for sg in(-1,1):
            q=[p for p in s.body[0] if p[0]*sg>s.hw*.98 and s.ey-.5<p[1]<s.ey+.1];b=min(q,key=lambda p:p[1]) if q else (sg*s.hw,s.ey+y,s.zc);c=(b[0]+sg*.02,b[1]-r*.8,b[2]+.03)
            if kind=='hoop': sweep(m,[(c[0],c[1]+r*math.cos(a),c[2]+r*math.sin(a)) for a in[P2*i/40 for i in range(41)]],.017,lambda p:(1,0,0),1,8)
            if kind=='drop': ball(m,add(c,(0,r*.6,0)),.032);gem(g,(c[0]+sg*.02,c[1]-.04,c[2]+.03),.05,.10,.04,6,(sg*.5,0,1));sweep(m,[add(c,(sg*.015,-.04+.11*math.cos(a),.02+.065*math.sin(a))) for a in[P2*i/30 for i in range(31)]],.014,lambda p:(1,0,0),1,6)
            if kind=='stud': ball(m,add(c,(sg*.02,r*.9,.02)),.036)
        s.part('ear','metal',gold,mesh=m)
        if g.v: s.part('earg','gem',dict(tint=gemc or '#39c0ff',glow=.8),mesh=g,flat=True)
    def done(s,view={}):
        json.dump(dict(name=s.name,parts=s.parts,eye=s.ey,top=s.top,view=view),open(f'data/{s.name}.json','w'))
