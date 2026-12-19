from art import *
import art,random
def ic(name,draw,cols,side,R=None,K=.8,px=26):
    W=int((px+8)*S); m=Image.new('L',(W,W)); draw(ImageDraw.Draw(m),S,W); m=rnd(m,2.2); out=Image.new('RGBA',(W,W))
    out.alpha_composite(flat(extrude(m,int(1.6*S)),*side)); out.alpha_composite(puff(m,R or 3.2*S,K,3,1,cols)); return out
def r(d,s,W):
    c=17*s;R=10*s;a=math.radians(222);d.arc((c-12.2*s,c-12.2*s,c+12.2*s,c+12.2*s),-55,222,fill=255,width=int(4.4*s))
    p=(c+R*math.cos(a),c+R*math.sin(a));t=(-math.sin(a),math.cos(a));n=(math.cos(a),math.sin(a))
    d.polygon([(p[0]+t[0]*9.5*s,p[1]+t[1]*9.5*s),(p[0]+n[0]*7.5*s,p[1]+n[1]*7.5*s),(p[0]-n[0]*7.5*s,p[1]-n[1]*7.5*s)],fill=255)
save(ic('r',r,'9C8FE0 D6CFFF FFFFFF FFFFFF FFFFFF'.split(),('#2A1C78','#1B1058'),R=1.6*S),'i_replay')
