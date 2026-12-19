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
    json.dump({'v':V,'n':N,'u':U,'i':I},open(f'/tmp/claude-1000/s/585838075523/scratchpad/mh/data/{n}.json','w'));print(n,len(U)//2)
def person(name,targets,hair,brow,cloth,lash='eyelashes02',grow=None):
    v,vt,F=obj(D+'t/base.obj');morph(v,targets)
    fit={'hair':clo(D+f'a/hair/{hair}/{hair}.mhclo',v),'brow':clo(D+f'a/eyebrows/{brow}/{brow}.mhclo',v),'lash':clo(D+f'a/eyelashes/{lash}/{lash}.mhclo',v),'eyes':clo(D+'a/eyes/high-poly/high-poly.mhclo',v)}
    if cloth: fit['cloth']=clo(D+f'a/clothes/{cloth}/{cloth}.mhclo',v)
    dele=fit['cloth'][3] if cloth else set()
    B=[f for g,f in F if g=='body' and min(v[a][1] for a,_ in f)>3.2 and not all(a in dele for a,_ in f)]
    a,b,c=subdiv(v,vt,B);a,b,c=subdiv(a,b,c);out(name+'_body',a,b,c);body=(a,b,c)
    if grow:
        import strands;strands.grow(name,body,fit['hair'],D+f'a/hair/{hair}/{hair}_diffuse.png',grow)
    for k,(a,b,c,_) in fit.items():
        if k=='cloth': c=[f for f in c if min(a[i][1] for i,_ in f)>2.2]
        if k in('cloth','hair','eyes'): a,b,c=subdiv(a,b,c)
        out(name+'_'+k,a,b,c)
    es=[v[a] for a in range(len(v))]; l=[sum(p[k] for p in fit['eyes'][0])/len(fit['eyes'][0]) for k in range(3)];print('eye centre',l,'top',max(p[1] for p in fit['hair'][0]))
    json.dump({'eye':l},open(f'/tmp/claude-1000/s/585838075523/scratchpad/mh/data/{name}_info.json','w'))
if __name__=='__main__':
    m='macrodetails/';u='expression/units/caucasian/'
    c=.3;U='universal-male-%s-averagemuscle-averageweight'
    person('red',{m+'caucasian-male-young':1-c,m+'caucasian-male-child':c,m+U%'young':1-c,m+U%'child':c,u+'mouth-corner-puller':.62,u+'mouth-elevation':.1,u+'eye-left-slit':.1,u+'eye-right-slit':.1,
      'head/head-oval':.4,'eyes/l-eye-scale-incr':.2,'eyes/r-eye-scale-incr':.2,'eyes/l-eye-height2-incr':.2,'eyes/r-eye-height2-incr':.2,'nose/nose-scale-horiz-decr':.3},'short02','eyebrow012','male_casualsuit05','eyelashes01',
      grow=dict(crown=(.2,.8,-.6),sweep=(-.95,.15,.35),sweep_amt=1.5,messy=.75,lift=.75,gravity=.12,thick=.34,len=.62,side=.26,front=.35,guides=1700,count=60000,clump=.82,fly=.03,seg=12))
