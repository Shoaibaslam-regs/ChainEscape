# Fits a MakeHuman (CC0) person and writes plain meshes for the renderer.
import sys,json,os,math
D='/tmp/claude-1000/s/585838075523/scratchpad/mh_dl/'
def obj(f):
    v=[];vt=[];F=[];g=''
    for l in open(f):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0] in'go': g=p[1] if len(p)>1 else ''
        elif p[0]=='f': F.append((g,[tuple(int(y)-1 for y in x.split('/')[:2]) for x in p[1:]]))
    return v,vt,F
def morph(v,T):
    for f,w in T.items():
        for l in open(D+'t/'+f+'.target'):
            if l[0]=='#': continue
            p=l.split()
            if len(p)==4:
                q=v[int(p[0])]
                for k in(0,1,2): q[k]+=w*float(p[k+1])
def clo(f,b):
    d=os.path.dirname(f);sc=[1,1,1];V=[];dele=set();o=None;m=0
    for l in open(f):
        p=l.split()
        if not p or p[0][0]=='#': continue
        if p[0] in('x_scale','y_scale','z_scale'):
            k='xyz'.index(p[0][0]);sc[k]=abs(b[int(p[1])][k]-b[int(p[2])][k])/float(p[3])
        elif p[0]=='obj_file': o=p[1]
        elif p[0]=='verts': m=1
        elif p[0]=='delete_verts': m=2
        elif m==1 and p[0].lstrip('-').isdigit():
            if len(p)==1: V.append(list(b[int(p[0])]))
            else:
                i=[int(x) for x in p[:3]];w=[float(x) for x in p[3:6]];e=[float(x) for x in p[6:9]] if len(p)>=9 else [0,0,0]
                V.append([sum(w[j]*b[i[j]][k] for j in range(3))+e[k]*sc[k] for k in range(3)])
        elif m==2:
            i=0
            while i<len(p):
                if i+2<len(p) and p[i+1]=='-': dele.update(range(int(p[i]),int(p[i+2])+1)); i+=3
                else: dele.add(int(p[i])); i+=1
        elif m: m=0
    _,vt,F=obj(os.path.join(d,o)); return V,vt,[x[1] for x in F],dele
def subdiv(v,vt,F):  # Catmull-Clark; UVs split linearly
    fp=[];E={};vf=[[] for _ in v]
    for i,f in enumerate(F):
        fp.append([sum(v[a][k] for a,_ in f)/len(f) for k in range(3)])
        for j,(a,_) in enumerate(f):
            b=f[(j+1)%len(f)][0];E.setdefault((min(a,b),max(a,b)),[]).append(i);vf[a].append(i)
    n=len(v);ep={};N=[];ve=[[] for _ in v];bd=[[] for _ in v]
    for (a,b),fs in E.items():
        m=[(v[a][k]+v[b][k])/2 for k in range(3)]
        ve[a].append(m);ve[b].append(m)
        if len(fs)==2: q=[(v[a][k]+v[b][k]+fp[fs[0]][k]+fp[fs[1]][k])/4 for k in range(3)]
        else: q=m;bd[a].append(m);bd[b].append(m)
        ep[(a,b)]=n+len(N);N.append(q)
    P=[]
    for i,p in enumerate(v):
        c=len(vf[i])
        if not c: P.append(p);continue
        if bd[i]: P.append([p[k]*.5+sum(m[k] for m in bd[i])/len(bd[i])*.5 for k in range(3)]);continue
        e=len(ve[i]);P.append([(sum(fp[f][k] for f in vf[i])/c+2*sum(m[k] for m in ve[i])/e+(c-3)*p[k])/c for k in range(3)])
    base=n+len(N);V=P+N+fp;W=list(vt);um={};O=[]
    def mu(a,b):
        k=(min(a,b),max(a,b))
        if k not in um: um[k]=len(W);W.append([(vt[a][0]+vt[b][0])/2,(vt[a][1]+vt[b][1])/2])
        return um[k]
    for i,f in enumerate(F):
        L=len(f);c=len(W);W.append([sum(vt[t][k] for _,t in f)/L for k in(0,1)])
        for j in range(L):
            a,ta=f[j];b,tb=f[(j+1)%L];z,tz=f[j-1]
            O.append([(a,ta),(ep[(min(a,b),max(a,b))],mu(ta,tb)),(base+i,c),(ep[(min(a,z),max(a,z))],mu(ta,tz))])
    return V,W,O
def out(n,v,vt,F):
    nm=[[0,0,0] for _ in v]
    for f in F:
        p=[v[a] for a,_ in f];a=[p[2][k]-p[0][k] for k in range(3)];b=[(p[3] if len(p)>3 else p[0])[k]-p[1][k] for k in range(3)]
        if len(p)==3: a=[p[1][k]-p[0][k] for k in range(3)];b=[p[2][k]-p[0][k] for k in range(3)]
        c=[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
        for i,_ in f:
            for k in range(3): nm[i][k]+=c[k]
    ix={};V=[];N=[];U=[];I=[]
    for f in F:
        q=[]
        for a,t in f:
            if (a,t) not in ix:
                ix[(a,t)]=len(U)//2;V+=[round(x,5) for x in v[a]];L=math.sqrt(sum(x*x for x in nm[a])) or 1;N+=[round(x/L,4) for x in nm[a]];U+=[round(vt[t][0],5),round(1-vt[t][1],5)]
            q.append(ix[(a,t)])
        for j in range(1,len(q)-1): I+=[q[0],q[j+1],q[j]]
    json.dump({'v':V,'n':N,'u':U,'i':I},open(f'/tmp/claude-1000/s/585838075523/scratchpad/p2d/data/{n}.json','w'));print(n,len(U)//2)
def ss(a,b,x):
    if a>b: return 1-ss(b,a,x)
    t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def toon(v,F,o):
    J={}
    for g,f in F:
        if g in('joint-l-eye','joint-r-eye'): J.setdefault(g,set()).update(a for a,_ in f)
    E=[[sum(v[i][k] for i in s)/len(s) for k in range(3)] for s in J.values()]; ey=E[0][1]; chin=ey-.98
    for p in v:
        for e in E:   # bigger eyes
            d=math.sqrt((p[0]-e[0])**2+((p[1]-e[1])*1.1)**2+((p[2]-e[2])*.8)**2); w=1-ss(.17,.62,d); k=1+(o['eye']-1)*w
            w*=1-(1-ss(.09,.30,abs(p[0])))*ss(ey+.12,ey-.34,p[1])
            if w>0:
                g=o['eye']-1;p[0]=e[0]+(p[0]-e[0])*(1+g*w)+(.045 if e[0]>0 else -.045)*w;p[1]=e[1]+(p[1]-e[1])*(1+(g+o['tall'])*w);p[2]=e[2]+(p[2]-e[2])*(1+g*w*w)
        y=p[1]
        t=ss(ey-.15,chin,y) if 0 else 1-ss(chin,ey-.15,y)
        if y>chin-.35: p[0]*=1-o['taper']*t
        if y<ey-.2 : # shorter lower face, body follows
            p[1]+=o['short']*(ss(0,.75,ey-.2-y))
        b=1-ss(chin-.75,chin-.12,y)   # smaller body under a big head
        p[0]*=1-(1-o['body'])*b; p[2]=p[2]*(1-(1-o['body'])*b)+.12*b
        if y>ey: p[1]=ey+(p[1]-ey)*o['skull']
    T=max((p for p in v if abs(p[0])<.05 and ey-.62<p[1]<ey-.2),key=lambda p:p[2]);t=list(T);a,r,h=o.get('nose',(.07,1.12,0))   # soft button nose
    for p in v:
        d=math.sqrt((p[0]/1.1)**2+(p[1]-t[1])**2+((p[2]-t[2])*.8)**2)
        if d<.40: w=math.exp(-(d/.14)**2);p[0]*=1+(r-1)*w;p[2]+=a*w;p[1]+=h*w
    return E
def tube(path,rad,n=14,flat=None):
    V=[];U=[];F=[]
    for i,c in enumerate(path):
        a=path[max(0,i-1)];b=path[min(len(path)-1,i+1)];t=[b[k]-a[k] for k in range(3)];l=math.sqrt(sum(x*x for x in t)) or 1;t=[x/l for x in t]
        up=[0,1,0] if abs(t[1])<.9 else [0,0,1];s=[t[1]*up[2]-t[2]*up[1],t[2]*up[0]-t[0]*up[2],t[0]*up[1]-t[1]*up[0]];l=math.sqrt(sum(x*x for x in s));s=[x/l for x in s];u=[s[1]*t[2]-s[2]*t[1],s[2]*t[0]-s[0]*t[2],s[0]*t[1]-s[1]*t[0]]
        r=rad(i/(len(path)-1)) if callable(rad) else rad
        for j in range(n): q=2*math.pi*j/n;V.append([c[k]+r*(math.cos(q)*s[k]+math.sin(q)*u[k]) for k in range(3)]);U.append([j/n,i/8])
    for i in range(len(path)-1):
        for j in range(n): a=i*n+j;b=i*n+(j+1)%n;F.append([(a,a),(b,b),(b+n,b+n),(a+n,a+n)])
    return V,U,F
def hood(c,o):
    # A soft hood lying on the shoulders: rings from the inner edge, up, over and out.
    V=[];U=[];F=[];N=96;prof=o['prof'];M=len(prof)
    for i in range(N):
        a=2*math.pi*i/N;fr=math.cos(a);sd=math.sin(a);back=.5-.5*fr   # a=0 front
        for j,(r,h) in enumerate(prof):
            rr=r*(1+.10*back);x=sd*(o['rx']+rr*(.9+.1*back));z=fr*(o['rz']+rr*(.85+.75*back*(1 if r>0 else .2)))
            y=h*(.55+.85*back)-o['drop']*max(0,fr)**2*(1+.35*j/M)+o['rise']*back
            w=.018*math.sin(a*9+j*.9)+.012*math.sin(a*17-j*1.7)
            V.append([c[0]+x*(1+w*.6),c[1]+y+w*.6,c[2]+z*(1+w*.5)]);U.append([i/N*6,j/M*1.2])
    for i in range(N):
        for j in range(M-1): a=i*M+j;b=((i+1)%N)*M+j;F.append([(a,a),(a+1,a+1),(b+1,b+1),(b,b)])
    return V,U,F
def puffed(v,F,k):
    n=[[0,0,0] for _ in v]
    for f in F:
        p=[v[a] for a,_ in f];a=[p[2][j]-p[0][j] for j in range(3)];b=[p[-1][j]-p[1][j] for j in range(3)];c=[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
        for i,_ in f:
            for j in range(3): n[i][j]+=c[j]
    o=[]
    for p,m in zip(v,n):
        l=math.sqrt(sum(x*x for x in m)) or 1;o.append([p[j]+m[j]/l*k for j in range(3)])
    return o
def person(name,targets,hair,brow,cloth,lash='eyelashes02',grow=None,style=None,puff=0,hd=None):
    v,vt,F=obj(D+'t/base.obj');morph(v,targets)
    if style: E=toon(v,F,style)
    fit={'hair':clo(D+f'a/hair/{hair}/{hair}.mhclo',v),'brow':clo(D+f'a/eyebrows/{brow}/{brow}.mhclo',v),'lash':clo(D+f'a/eyelashes/{lash}/{lash}.mhclo',v),'eyes':clo(D+'a/eyes/high-poly/high-poly.mhclo',v)}
    if cloth: fit['cloth']=clo(D+f'a/clothes/{cloth}/{cloth}.mhclo',v)
    dele=fit['cloth'][3] if cloth else set()
    B=[f for g,f in F if g=='body' and min(v[a][1] for a,_ in f)>3.2 and not all(a in dele for a,_ in f)]
    a,b,c=subdiv(v,vt,B);a,b,c=subdiv(a,b,c);out(name+'_body',a,b,c);body=(a,b,c)
    if grow:
        import strands;strands.grow(name,body,fit['hair'],D+f'a/hair/{hair}/{hair}_diffuse.png',grow)
    if style:
        a,b,c,x=fit['lash'];ey=E[0][1];fit['lash']=(a,b,[f for f in c if sum(a[i][1] for i,_ in f)/len(f)>ey+.015],x)
    if hd:
        ys=[p for p in fit['cloth'][0]];a,b,c=hood(hd['c'],hd);a,b,c=subdiv(a,b,c);out(name+'_hood',a,b,c)
        SV=[];SU=[];SF=[]
        for sx in(-1,1):
            x=hd['sx']*sx;y,z=hd['sy'],0;CV=puffed(fit['cloth'][0],fit['cloth'][2],puff);zf=lambda x,y:max([p[2] for p in CV if abs(p[0]-x)<.16 and abs(p[1]-y)<.16] or [1])+.03;P=[[x*(1+.10*math.sin(t*2.2)),y-t*hd['sl'],0] for t in [i/24 for i in range(25)]];Z=[zf(q[0],q[1]) for q in P]
            for _ in range(4): Z=[sum(Z[max(0,i-4):i+5])/len(Z[max(0,i-4):i+5]) for i in range(25)]
            for q,z in zip(P,Z): q[2]=z+.01
            for pp,r in((P,.034),([[P[-1][0],P[-1][1]+.02,P[-1][2]],[P[-1][0],P[-1][1]-.17,P[-1][2]+.01]],.05)):
                a,b,c=tube(pp,r);n=len(SV);SV+=a;SU+=b;SF+=[[(i+n,i+n) for i,_ in f] for f in c]
        out(name+'_string',SV,SU,SF)
    for k,(a,b,c,_) in fit.items():
        if k=='cloth' and puff: a=puffed(a,c,puff)
        if k=='cloth': c=[f for f in c if min(a[i][1] for i,_ in f)>2.2]
        if k in('cloth','hair','eyes'): a,b,c=subdiv(a,b,c)
        out(name+'_'+k,a,b,c)
    es=[v[a] for a in range(len(v))]; l=[sum(p[k] for p in fit['eyes'][0])/len(fit['eyes'][0]) for k in range(3)];print('eye centre',l,'top',max(p[1] for p in fit['hair'][0]))
    json.dump({'eye':l},open(f'/tmp/claude-1000/s/585838075523/scratchpad/p2d/data/{name}_info.json','w'))
if __name__=='__main__':
    m='macrodetails/';u='expression/units/caucasian/'
    c=.55;U='universal-male-%s-averagemuscle-averageweight'
    person('red',{m+'caucasian-male-young':1-c,m+'caucasian-male-child':c,m+U%'young':1-c,m+U%'child':c,u+'mouth-corner-puller':.95,u+'eye-left-slit':.06,u+'eye-right-slit':.06,
      'head/head-oval':.5,**{f'eyes/{q}-eye-{n}':w for q in 'lr' for n,w in (('scale-incr',1.5),('height3-incr',.15),('bag-decr',.8))},'head/head-fat-incr':.12,'cheek/l-cheek-volume-incr':.1,'cheek/r-cheek-volume-incr':.1,'nose/nose-scale-horiz-decr':.55,'nose/nose-scale-vert-decr':.45,'nose/nose-scale-depth-decr':.25,'mouth/mouth-scale-horiz-decr':.35},
      'short02','eyebrow008','male_casualsuit02','eyelashes01',style=dict(eye=1.22,tall=.05,taper=.12,short=.10,body=.67,skull=1.03),puff=.05,hd=dict(c=(0,4.86,.36),rx=.50,rz=.50,drop=.42,rise=.16,prof=[(-.03,-.20),(-.01,0),(.04,.14),(.13,.23),(.25,.25),(.37,.18),(.45,.04),(.48,-.13),(.46,-.30)],sx=.24,sy=4.30,sl=.75),
      grow=dict(crown=(.2,.55,-.85),sweep=(-.8,.9,.35),sweep_amt=1.7,messy=1.0,lift=1.15,gravity=-.05,thick=.62,len=.88,side=.27,front=.28,guides=260,count=70000,clump=.95,fly=.008,seg=14))
