# Character kit: sculpted hair locks, brows, lids, clothes, metal and gems. Units: 1 = 10 cm.
import math,random,json,sys
from base import *
P2=2*math.pi
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def nz(a):
    l=math.sqrt(dot(a,a)) or 1; return (a[0]/l,a[1]/l,a[2]/l)
def add(a,b,s=1): return (a[0]+b[0]*s,a[1]+b[1]*s,a[2]+b[2]*s)
def mix(a,b,t): return tuple(a[k]+(b[k]-a[k])*t for k in range(3))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def clamp(x,a=0,b=1): return max(a,min(b,x))
class Mesh:
    def __init__(s): s.v=[];s.u=[];s.c=[];s.f=[]
    def put(s,v,u,f,c=0.5):
        n=len(s.v);s.v+=[tuple(p) for p in v];s.u+=u;s.c+=[c]*len(v);s.f+=[[i+n for i in q] for q in f]
    def normals(s):
        nm=[[0,0,0] for _ in s.v]
        for f in s.f:
            p=[s.v[a] for a in f];a=add(p[2],p[0],-1);b=add(p[-1],p[1],-1)
            if len(p)==3: a=add(p[1],p[0],-1);b=add(p[2],p[0],-1)
            c=cross(a,b)
            for i in f:
                for k in range(3): nm[i][k]+=c[k]
        return [nz(x) for x in nm]
    def save(s,name,flat=False):
        if flat:
            m=Mesh()
            for f in s.f: m.put([s.v[i] for i in f],[s.u[i] for i in f],[list(range(len(f)))],s.c[f[0]])
            s=m
        N=s.normals();I=[]
        for f in s.f:
            for j in range(1,len(f)-1): I+=[f[0],f[j+1],f[j]]
        json.dump({'v':[round(x,4) for p in s.v for x in p],'n':[round(x,4) for p in N for x in p],'u':[round(x,4) for p in s.u for x in p],'c':[round(x,3) for x in s.c],'i':I},open('data/'+name+'.json','w'))
class Field:
    # nearest-surface lookup used to keep hair outside the head, neck and clothes
    def __init__(s,cell=.22): s.g={};s.cell=cell;s.v=[];s.n=[]
    def add(s,v,f):
        m=Mesh();m.v=[tuple(p) for p in v];m.f=[[a for a,_ in q] for q in f];n=m.normals();used={a for q in m.f for a in q}
        for i in used:
            p=m.v[i];s.g.setdefault(tuple(int(math.floor(x/s.cell)) for x in p),[]).append(len(s.v));s.v.append(p);s.n.append(n[i])
    def near(s,p):
        k=[int(math.floor(x/s.cell)) for x in p];b=9;r=None
        for x in(-1,0,1):
            for y in(-1,0,1):
                for z in(-1,0,1):
                    for i in s.g.get((k[0]+x,k[1]+y,k[2]+z),()):
                        q=s.v[i];d=(q[0]-p[0])**2+(q[1]-p[1])**2+(q[2]-p[2])**2
                        if d<b: b=d;r=i
        return r
    def push(s,p,gap):
        i=s.near(p)
        if i is None: return p
        h=dot(add(p,s.v[i],-1),s.n[i]); return add(p,s.n[i],gap-h) if h<gap else p
def sweep(m,path,width,ref,flat=.5,n=10,col=.5,cap=True):
    # flattened tapered lock along a path; ref = outward direction (point centre or vector function)
    L=len(path);V=[];U=[];F=[];s0=None
    for i,c in enumerate(path):
        t=nz(add(path[min(L-1,i+1)],path[max(0,i-1)],-1));o=ref(c);o=add(o,t,-dot(o,t));o=nz(o);s=cross(t,o)
        w=width(i/(L-1)) if callable(width) else width
        for j in range(n):
            q=P2*j/n;a=math.cos(q);b=math.sin(q);V.append(add(add(c,s,a*w),o,b*w*(flat if b>0 else flat*.6)));U.append((j/n,i/(L-1)))
    for i in range(L-1):
        for j in range(n): a=i*n+j;b=i*n+(j+1)%n;F.append([a,a+n,b+n,b])
    if cap: F.append(list(range(n)));F.append(list(range((L-1)*n,L*n))[::-1])
    m.put(V,U,F,col)
def smooth(P,k=3):
    for _ in range(k): P=[P[0]]+[tuple((P[i-1][j]+2*P[i][j]+P[i+1][j])/4 for j in range(3)) for i in range(1,len(P)-1)]+[P[-1]]
    return P
def ring(m,fn,N=96,col=.5,closed=True):
    # fn(angle) -> list of profile points; a=0 is the front
    R=[fn(P2*i/N) for i in range(N)];M=len(R[0]);V=[p for r in R for p in r];U=[(i/N,j/(M-1)) for i in range(N) for j in range(M)]
    F=[[i*M+j,i*M+j+1,((i+1)%N)*M+j+1,((i+1)%N)*M+j] for i in range(N if closed else N-1) for j in range(M-1)]
    m.put(V,U,F,col)
def ball(m,c,r,N=28,M=16,col=.5,basis=None,th=(0,math.pi)):
    X,Y,Z=basis or ((1,0,0),(0,1,0),(0,0,1));r=r if isinstance(r,tuple) else (r,)*3;V=[];U=[];F=[]
    for j in range(M+1):
        a=th[0]+(th[1]-th[0])*j/M
        for i in range(N):
            b=P2*i/N;p=add(add(add(c,X,r[0]*math.sin(a)*math.cos(b)),Y,r[1]*math.cos(a)),Z,r[2]*math.sin(a)*math.sin(b));V.append(p);U.append((i/N,j/M))
    for j in range(M):
        for i in range(N): F.append([j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i])
    m.put(V,U,F,col)
def gem(m,c,r,h,d=None,n=8,face=(0,0,1),up=(0,1,0)):
    f=nz(face);s=nz(cross(up,f));u=cross(f,s);d=d or r*.6;V=[];A=[]
    for k,(rr,z) in enumerate(((1,0),(.62,.75))):
        for i in range(n): q=P2*(i+.5*k)/n;V.append(add(add(add(c,s,math.cos(q)*r*rr),u,math.sin(q)*h*rr),f,z*d))
    F=[[n+i for i in range(n)]]
    for i in range(n): F+=[[i,(i+1)%n,n+i],[(i+1)%n,n+(i+1)%n,n+i]]
    m.put(V,[(0,0)]*len(V),F)
def link(m,c,a,b,r,X,Y,Z,n=40):
    # one oval chain link in the plane X,Y
    path=[add(add(c,X,a*math.cos(P2*i/n)),Y,b*math.sin(P2*i/n)) for i in range(n+1)];V=[];F=[];K=12
    for i in range(n):
        t=nz(add(path[i+1],path[i-1 if i else n-1],-1));s=cross(t,Z)
        for j in range(K): q=P2*j/K;V.append(add(add(path[i],s,r*math.cos(q)),Z,r*math.sin(q)))
    for i in range(n):
        for j in range(K): F.append([i*K+j,i*K+(j+1)%K,((i+1)%n)*K+(j+1)%K,((i+1)%n)*K+j])
    m.put(V,[(0,0)]*len(V),F)
def chain(m,path,size=.085,r=.024,ref=lambda p:nz((p[0],0,p[2]-.3))):
    # links laid along a path, turned alternately like a real chain
    D=[0]
    for i in range(1,len(path)): D.append(D[-1]+math.dist(path[i],path[i-1]))
    n=int(D[-1]/(size*1.45));n+=n%2 if dot(path[0],path[0]) and math.dist(path[0],path[-1])<.01 else 0;j=0;print('links',n)
    for k in range(n+1):
        d=D[-1]*k/n
        while j<len(D)-2 and D[j+1]<d: j+=1
        c=mix(path[j],path[j+1],(d-D[j])/max(1e-6,D[j+1]-D[j]));t=nz(add(path[j+1],path[j],-1));o=ref(c);o=nz(add(o,t,-dot(o,t)));s=cross(t,o)
        if k%2: o,s=s,o
        link(m,c,size,size*.66,r,t,s,cross(t,s))
def padlock(g,d,c,s):
    # the Chain Escape pendant: gold body g, dark keyhole d
    V=[];n=48
    for z,k in((0,.9),(.10,1),(.26,1),(.34,.9)):
        for i in range(n):
            q=P2*i/n;x=math.copysign(abs(math.cos(q))**.55,math.cos(q));y=math.copysign(abs(math.sin(q))**.55,math.sin(q));V.append((c[0]+x*s*k,c[1]+y*s*.85*k,c[2]+z*s*1.5))
    F=[[j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i] for j in range(3) for i in range(n)]+[[3*n+i for i in range(n)]]
    g.put(V,[(0,0)]*len(V),F)
    P=[(c[0]+math.cos(a)*s*.6,c[1]+s*.8+math.sin(a)*s*.75+(0),c[2]+s*.25) for a in [math.pi*i/20 for i in range(21)]]
    sweep(g,P,s*.16,lambda p:(0,0,1),1,10)
    ball(d,(c[0],c[1]+s*.12,c[2]+s*.50),(s*.23,s*.23,s*.06));ball(d,(c[0],c[1]-s*.2,c[2]+s*.50),(s*.11,s*.32,s*.06))
