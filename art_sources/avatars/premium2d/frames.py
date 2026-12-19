# Rarity frames: inner radius 1.0, flat on the XY plane.
from kit import *
import json
from person import Person
def crys(m,c,d,L,w,tw=0):
    o=nz(d);X=nz(cross(o,(0,0,1)));Y=(0,0,1);V=[];K=6
    for t,q in((-.15,.5),(.55,1),(1,.02)): V+=[add(add(add(c,o,L*t),X,w*q*math.cos(P2*(j+.5)/K)),Y,w*q*math.sin(P2*(j+.5)/K)) for j in range(K)]
    m.put(V,[(0,0)]*len(V),[[a*K+j,a*K+(j+1)%K,(a+1)*K+(j+1)%K,(a+1)*K+j] for a in(0,1) for j in range(K)],.5)
pt=lambda a,r,z=0:(math.sin(a)*r,math.cos(a)*r,z)
class Fr:
    def __init__(s,n): s.n='frame_'+n;s.parts=[]
    def add(s,n,sh,params,m,flat=False): m.save(s.n+'_'+n,flat);s.parts.append(dict(mesh=s.n+'_'+n,shader=sh,params=params,tex={},shadow=True))
    def band(s,n,prof,params,N=200,wob=None):
        m=Mesh();ring(m,lambda a:[pt(a,r*(wob(a) if wob else 1),z) for r,z in prof],N);s.add(n,'metal',params,m)
    def done(s): json.dump(dict(name=s.n,parts=s.parts,eye=0,top=1,view=dict(frame=1)),open('data/'+s.n+'.json','w'))
tor=lambda R,r,k=14,sq=1:[(R+r*math.cos(P2*i/k),r*sq*math.sin(P2*i/k)) for i in range(k+1)]
bev=lambda a,b,z=.10,e=.03:[(a,0),(a,z-e),(a+e,z),(b-e,z),(b,z-e),(b,0)]
G=dict(tint='#ffb840',rough=.18);W=dict(tint='#dfe6f2',rough=.2)
def common():
    f=Fr('common');f.band('a',bev(1.0,1.085,.09,.03),dict(tint='#b9c4d2',rough=.35));f.band('b',tor(1.0,.018),dict(tint='#f4f7fb',rough=.2));f.done()
def rare():
    f=Fr('rare');f.band('a',bev(1.02,1.12,.08,.025),dict(tint='#1f6fd8',rough=.22,metal=.55,clear=1.0));f.band('b',tor(1.015,.026),W);f.band('c',tor(1.125,.026),W);m=Mesh()
    for k in range(4): a=P2*(k+.5)/4;link(m,pt(a,1.07,.08),.085,.055,.02,pt(a+math.pi/2,1),pt(a,1),(0,0,1))
    f.add('l','metal',W,m);f.done()
def epic():
    f=Fr('epic');f.band('a',bev(1.02,1.15,.09,.03),dict(tint='#5a22b0',rough=.18,metal=.55,clear=1.0));f.band('b',tor(1.015,.03),G);f.band('c',tor(1.155,.03),G);f.band('n',[(r,z+.09) for r,z in tor(1.085,.011)],dict(tint='#f0b0ff',metal=0,glow=2.0,glowc='#d060ff'));m=Mesh();g=Mesh()
    for k in range(4):
        a=P2*k/4;gem(g,pt(a,1.09,.10),.075,.105,.07,6,(0,0,1),pt(a,1));sweep(m,[add(pt(a,1.09,.09),add(tuple(x*.095*math.cos(t) for x in pt(a+math.pi/2,1)),tuple(x*.13*math.sin(t) for x in pt(a,1)))) for t in[P2*i/40 for i in range(41)]],.022,lambda p:(0,0,1),1,8)
        for sg in(-1,1): sweep(m,[pt(a+sg*(.10+.22*h),1.16+.11*math.sin(math.pi*h*.75),.04) for h in[i/12 for i in range(13)]],lambda h:.045*(1-h)+.004,lambda p:(0,0,1),.8,8)
    f.add('g','gem',dict(tint='#d070ff',glow=1.1),g,True);f.add('m','metal',G,m);f.done()
def legendary():
    f=Fr('legendary');f.band('a',bev(1.02,1.16,.10,.03),dict(tint='#8a1226',rough=.2,metal=.5,clear=1.0));f.band('b',tor(1.015,.036),G);f.band('c',tor(1.165,.036),G);m=Mesh();g=Mesh();r=Mesh()
    for sg in(-1,1): # laurel wrapping the sides
        for k in range(11):
            a=sg*(math.pi-.42-.20*k);b=pt(a,1.13,.10)
            for o in(-1,1): d=nz(add(pt(a-sg*math.pi/2,1),pt(a,1),.62*o));sweep(m,[add(b,add(tuple(x*.17*h for x in d),(0,0,.05*math.sin(math.pi*h)))) for h in[i/8 for i in range(9)]],lambda h:.038*math.sin(math.pi*min(1,h*.8+.17))+.002,lambda p:(0,0,1),.35,8)
    c=pt(0,1.14,.10)                                  # crown crest
    for k in(-2,-1,0,1,2): L=.30-.055*abs(k);x=k*.085;sweep(m,[(x+k*.03*h,c[1]-.04+L*h,.12) for h in[i/10 for i in range(11)]],lambda h:.052*(1-h)**.8+.010,lambda p:(0,0,1),.7,10);ball(m,(x+k*.03,c[1]-.04+L,.12),.024)
    sweep(m,[(-.22+.44*i/12,c[1]-.03-.03*math.cos((i/12-.5)*3),.14) for i in range(13)],.036,lambda p:(0,0,1),1,10);gem(g,(0,c[1]+.06,.17),.05,.07,.05,6)
    for k in range(1,8): 
        if k!=4: a=P2*k/8;gem(g,pt(a,1.09,.115),.04,.04,.04,8)
    d=Mesh();padlock(m,d,(0,-1.16,.10),.115);f.add('m','metal',G,m);f.add('d','metal',dict(tint='#1a1014',metal=.2,rough=.5),d);f.add('g','gem',dict(tint='#ff2a40',glow=.9),g,True);f.done()
def ultimate():
    f=Fr('ultimate');f.band('a',bev(1.02,1.13,.09,.03),dict(tint='#2a1f8a',rough=.14,metal=.6,clear=1.0));f.band('b',tor(1.012,.034),G);f.band('n',[(r,z+.095) for r,z in tor(1.075,.014)],dict(tint='#a0f4ff',metal=0,glow=2.4,glowc='#50dcff'));m=Mesh();g=Mesh();g2=Mesh()
    P=[pt(a,1.195,.06) for a in[P2*i/400 for i in range(401)]];chain(m,P,.085,.026,lambda p:(0,0,1))
    for a0,n in((0,7),(P2/4,5),(-P2/4,5),(math.pi-.42,4),(math.pi+.42,4)):
        for k in range(n): q=(k-(n-1)/2);L=(.30 if a0==0 else .20)-.035*abs(q);a=a0+q*.075;crys(g if k%2==0 else g2,pt(a,1.15,.10),pt(a0+q*.17,1),L,.036)
    sweep(m,[pt(a,1.15,.17) for a in[-.30+.60*i/20 for i in range(21)]],.028,lambda p:(0,0,1),1,10);d=Mesh();padlock(m,d,(0,-1.17,.12),.135)
    f.add('m','metal',dict(tint='#ffb840',rough=.16),m);f.add('d','metal',dict(tint='#60e8ff',metal=0,rough=.3,glow=2.5,glowc='#60e0ff'),d);f.add('g','gem',dict(tint='#6ae4ff',glow=1.2),g,True);f.add('h','gem',dict(tint='#ff80e4',glow=1.2),g2,True);f.done()
for x in(common,rare,epic,legendary,ultimate): x()
