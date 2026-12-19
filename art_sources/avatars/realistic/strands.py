# Grows real hair strands from the scalp. Units: 1 = 10 cm.
import random,math,array,json
from PIL import Image
import build
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def nz(a):
    l=math.sqrt(dot(a,a)) or 1; return (a[0]/l,a[1]/l,a[2]/l)
def add(a,b,s=1): return (a[0]+b[0]*s,a[1]+b[1]*s,a[2]+b[2]*s)
def mix(a,b,t): return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t)
def grow(name,body,hairfit,tex,o,seed=3):
    R=random.Random(seed); bv,_,bf=body; hv,ht,hf,_=hairfit
    im=Image.open(tex).convert('RGBA').getchannel('A').resize((512,512)); al={}
    for f in hf:
        for a,t in f: al[a]=im.getpixel((min(511,max(0,int(ht[t][0]*511))),min(511,max(0,int((1-ht[t][1])*511)))))/255
    G={}; c=.15
    for i,p in enumerate(hv): G.setdefault(tuple(int(x//c) for x in p),[]).append(i)
    top=max(p[1] for p in hv); tris=[]; W=[]; ids=[]
    nrm={}
    for f in bf:
        p=[bv[a] for a,_ in f]
        if min(q[1] for q in p)<top-2.0: continue
        a=add(p[2],p[0],-1);b=add(p[3],p[1],-1);n=(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
        ar=math.sqrt(dot(n,n)); n=nz(n); m=tuple(sum(q[k] for q in p)/4 for k in range(3)); best=0
        g=[int(x//c) for x in m]
        for x in range(-4,5):
            for y in range(-4,5):
                for z in range(-4,5):
                    for i in G.get((g[0]+x,g[1]+y,g[2]+z),()):
                        d=add(hv[i],m,-1);h=dot(d,n)
                        if -.12<h<.6 and dot(d,d)-h*h<.013: best=max(best,al.get(i,0))
        if best>.35: tris.append((p,n)); W.append(ar*min(1,best)**1.5); ids.append([a for a,_ in f])
        for a,_ in f: nrm.setdefault(a,n)
    vf={}
    for i,f in enumerate(ids):
        for a in f: vf.setdefault(a,[]).append(i)
    st=[max(range(len(tris)),key=lambda i:tris[i][0][0][1])];seen=set(st)
    while st:
        for a in ids[st.pop()]:
            for j in vf[a]:
                if j not in seen:
                    c0=tris[j][0][0]
                    if (abs(c0[0])>.70 and c0[1]<top-1.22 and c0[2]>.35) or (c0[2]>1.0 and c0[1]<top-.85): continue
                    seen.add(j);st.append(j)
    tris=[tris[i] for i in sorted(seen)];W=[W[i] for i in sorted(seen)]
    ys=[q[k] for p,_ in tris for q in p for k in(1,)]; pts=[q for p,_ in tris for q in p]
    C=tuple((max(q[k] for q in pts)+min(q[k] for q in pts))/2 for k in range(3)); C=(0,top-1.15,C[2]); print(name,'scalp faces',len(tris),'centre',C,'top',top)
    crown=nz(o['crown'])
    def root():
        p,n=R.choices(tris,cum_weights=CW)[0];u,v=R.random(),R.random();return mix(mix(p[0],p[1],u),mix(p[3],p[2],u),v),n
    CW=[];s=0
    for w in W: s+=w; CW.append(s)
    def noise(p,k):
        return tuple(math.sin(p[0]*a+p[1]*b*1.3+p[2]*d*.8+e)+.6*math.sin(p[0]*b*2.1-p[2]*a*1.7+p[1]*d+e*2) for a,b,d,e in k)
    K=[(3.1,2.3,2.9,.5),(2.7,3.3,2.1,1.9),(2.2,2.8,3.4,4.1)]
    def strand(p,n,L,wild):
        N=o.get('seg',9);ds=L/N;P=[add(p,n,-.02)];r=nz(add(p,C,-1));f=add(r,crown,-dot(r,crown)) if 0 else add(r,crown,-1)
        f=add(f,n,-dot(f,n));fl=math.sqrt(dot(f,f));f=nz(f) if fl>.05 else (0,0,1)
        sw=o['sweep'];f=add(f,sw,o['sweep_amt']*max(0,min(1,(p[2]-C[2])*1.2+.6))*max(0,min(1,(p[1]-C[1])*1.3)));f=nz(add(f,n,-dot(f,n)))
        q=noise(p,K);f=nz(add(f,q,o['messy']*.35));d=nz(add(f,n,o['lift']*(1+.3*R.gauss(0,1))));x=P[0];rd=tuple(R.gauss(0,1) for _ in range(3));base=math.sqrt(dot(add(p,C,-1),add(p,C,-1)))
        for i in range(N):
            t=(i+1)/N;x=add(x,d,ds);rr=add(x,C,-1);rl=math.sqrt(dot(rr,rr));rn=(rr[0]/rl,rr[1]/rl,rr[2]/rl)
            T=add(add(f,rn,-dot(f,rn)),(0,-1,0),o['gravity']*t);T=add(T,rd,wild*.10);T=add(T,rn,-.35*max(0,rl-base-o['thick']*(.25+.75*wild))*4)
            d=nz(mix(d,nz(T),.42))
            f=nz(add(f,rn,-dot(f,rn)))
            P.append(x)
        return P
    Gd=[]; gg={}; gc=.22
    for i in range(o['guides']):
        p,n=root();L=o['len']*(1+.22*R.gauss(0,1))*flen(p,C,o);Gd.append((p,strand(p,n,max(.15,L),R.random())));gg.setdefault(tuple(int(x//gc) for x in p),[]).append(i)
    V=array.array('f');cnt=0
    for i in range(o['count']):
        p,n=root();L=max(.1,o['len']*(1+.13*R.gauss(0,1))*flen(p,C,o));P=strand(p,n,L,R.random())
        k=tuple(int(x//gc) for x in p);bd=9;bg=None
        for x in(-1,0,1):
            for y in(-1,0,1):
                for z in(-1,0,1):
                    for j in gg.get((k[0]+x,k[1]+y,k[2]+z),()):
                        e=add(Gd[j][0],p,-1);e=dot(e,e)
                        if e<bd: bd=e;bg=Gd[j]
        rnd=R.random(); fly=R.random()<o.get('fly',.04)
        if bg and not fly:
            c0=o['clump']*(.6+.4*R.random());N=len(P)
            for t in range(N): w=c0*(t/(N-1))**.8;P[t]=mix(P[t],add(bg[1][t],add(p,bg[0],-1),.35*(1-.5*t/(N-1))),w)
        N=len(P)
        for t in range(N):
            a=P[max(0,t-1)];b=P[min(N-1,t+1)];d=nz(add(b,a,-1));V.extend((*P[t],*d,t/(N-1),rnd))
        cnt+=1
    open(f'data/{name}_strands.bin','wb').write(V.tobytes());json.dump({'n':cnt,'seg':N,'c':C},open(f'data/{name}_strands.json','w'));print('strands',cnt)
def flen(p,C,o):
    # shorter over the ears and neck, longer on top
    t=max(0,min(1,(p[1]-C[1]+.1)/.75)); return (o['side']+(1-o['side'])*t*t*(3-2*t))*(1-o.get('front',0)*max(0,min(1,(p[2]-C[2]-.45)/.5)))
