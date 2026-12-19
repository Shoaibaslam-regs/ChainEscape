from art import *
import art,random
def ic(name,draw,cols,side,R=None,K=.8,px=26):
    W=int((px+8)*S); m=Image.new('L',(W,W)); draw(ImageDraw.Draw(m),S,W); m=rnd(m,2.2); out=Image.new('RGBA',(W,W))
    out.alpha_composite(flat(extrude(m,int(1.6*S)),*side)); out.alpha_composite(puff(m,R or 3.2*S,K,3,1,cols)); return out
# word variants
star(176,0,True,'star_c'); star(122,-15,True,'star_l'); star(122,15,True,'star_r'); ribbon()
old=art.WHITE
def small(txt,size,name,arc,outline,edge):
    f=ImageFont.truetype('/home/amir/MySelf/game/chainescape/assets/fonts/Cairo-Variable.ttf',int(size*S))
    try:f.set_variation_by_axes([900,0])
    except Exception:f.set_variation_by_axes([900])
    X=393*S;Y=int(size*2.4*S);m=Image.new('L',(X,Y));gap=size*S*.05;ws=[f.getlength(c) for c in txt];x=X/2-(sum(ws)+gap*(len(txt)-1))/2;R=arc*S
    for ch,w in zip(txt,ws):
        t=Image.new('L',(int(w+size*S),Y));ImageDraw.Draw(t).text((t.width/2,Y*.62),ch,font=f,fill=255,anchor='ms');a=(x+w/2-X/2)/R;t=t.rotate(-math.degrees(a),Image.BICUBIC,center=(t.width/2,Y*.5))
        L=Image.new('L',(X,Y));L.paste(t,(int(X/2+R*math.sin(a)-t.width/2),int(R*(1-math.cos(a)))));m=ImageChops.lighter(m,L);x+=w+gap
    o=grow(m,size*S*.07);out=Image.new('RGBA',(X,Y));out.alpha_composite(flat(extrude(o,int(size*S*.07)),outline,edge));out.alpha_composite(flat(m,'#FFFFFF','#FFE9B8'));save(out,name)
small('LEVEL 24',34,'t_level',421,'#7A0B2A','#4A0518')
small('NEXT LEVEL',30,'t_next',99999,'#0E6B31','#07431D')
# icons
STEEL='2E3550 5F6B8E 97A4C6 D0DAF0 FFFFFF'.split()
def clock():
    o=ic('c',lambda d,s,W:(d.ellipse((4*s,6*s,30*s,32*s),fill=255),d.rounded_rectangle((13.5*s,1.5*s,20.5*s,8*s),2*s,fill=255)),GOLD,('#8A4306','#5A2602'))
    W=o.width; m=Image.new('L',(W,W)); ImageDraw.Draw(m).ellipse((8*S,10*S,26*S,28*S),fill=255); o.alpha_composite(flat(m,'#FFFDF4','#F3DFB4'))
    d=ImageDraw.Draw(o); d.line((17*S,13*S,17*S,19*S,21.5*S,21.5*S),fill='#5A2602',width=int(2.2*S),joint='curve'); save(o,'i_clock')
clock()
def chain():
    W=34*S; o=Image.new('RGBA',(W,W))
    def link(cx,cy,part=None):
        m=Image.new('L',(W,W)); d=ImageDraw.Draw(m); d.rounded_rectangle((cx-9*S,cy-5.6*S,cx+9*S,cy+5.6*S),5.6*S,fill=255); d.rounded_rectangle((cx-5*S,cy-1.8*S,cx+5*S,cy+1.8*S),1.8*S,fill=0); return m.rotate(45,Image.BICUBIC,center=(W/2,W/2))
    a=link(W/2-5.5*S,W/2); b=link(W/2+5.5*S,W/2)
    for m in (a,b): o.alpha_composite(flat(extrude(m,int(1.2*S)),'#39415F','#20263D')); o.alpha_composite(puff(m,1.9*S,.95,2,1,STEEL))
    # a passes over b on one side
    k=Image.new('L',(W,W)); ImageDraw.Draw(k).rectangle((0,0,W,W/2-.2*S),fill=255); o2=Image.new('RGBA',(W,W)); p=puff(a,1.9*S,.95,2,1,STEEL); p.putalpha(ImageChops.multiply(p.getchannel('A'),k)); o.alpha_composite(p); save(o,'i_chain')
chain()
def cup():
    def d1(d,s,W):
        d.arc((2*s,6*s,14*s,18*s),60,300,fill=255,width=int(2.8*s)); d.arc((20*s,6*s,32*s,18*s),240,480,fill=255,width=int(2.8*s))
        d.rectangle((8*s,3*s,26*s,11*s),fill=255); d.pieslice((8*s,0*s,26*s,22*s),0,180,fill=255); d.rectangle((15*s,20*s,19*s,27*s),fill=255); d.rounded_rectangle((9.5*s,26*s,24.5*s,31*s),1.6*s,fill=255)
    save(ic('cup',d1,GOLD,('#8A4306','#5A2602'),R=4*S),'i_cup')
cup()
def home():
    o=ic('h',lambda d,s,W:(d.polygon([(17*s,3*s),(32*s,17*s),(2*s,17*s)],fill=255),d.rectangle((7*s,16*s,27*s,30*s),fill=255),d.rectangle((14*s,21*s,20*s,31*s),fill=0)),'9C8FE0 D6CFFF FFFFFF FFFFFF FFFFFF'.split(),('#2A1C78','#1B1058'),R=1.6*S); save(o,'i_home')
    def r(d,s,W): d.arc((5*s,5*s,29*s,29*s),-60,235,fill=255,width=int(4.2*s)); d.polygon([(3*s,3*s),(15.5*s,6*s),(5.5*s,15*s)],fill=255)
    save(ic('r',r,'9C8FE0 D6CFFF FFFFFF FFFFFF FFFFFF'.split(),('#2A1C78','#1B1058'),R=1.6*S),'i_replay')
home()
# plate, bar
def plate(w,h,name,top,bot,rim,r):
    W,H=int((w+6)*S),int((h+10)*S);m=Image.new('L',(W,H));ImageDraw.Draw(m).rounded_rectangle((3*S,3*S,(3+w)*S,(3+h)*S),r*S,fill=255);o=Image.new('RGBA',(W,H));o.alpha_composite(flat(extrude(m,4*S),'#140A3E','#0D062B'));o.alpha_composite(puff(m,3*S,.9,2,.8,rim));n=Image.new('L',(W,H));ImageDraw.Draw(n).rounded_rectangle((6*S,6*S,w*S,h*S),(r-3)*S,fill=255);o.alpha_composite(flat(n,top,bot));save(o,name)
VI='1E1060 4330A8 6A52DA 9F8BF5 EDE7FF'.split()
plate(318,62,'plate','#1B1050','#2A1A72',VI,22); plate(262,30,'trough','#120A38','#1F1258',VI,15)
W,H=int(264*S),int(26*S);m=Image.new('L',(W,H));ImageDraw.Draw(m).rounded_rectangle((S,S,S+int(254*.65)*S,S+22*S),11*S,fill=255);save(puff(m,8*S,.8,3,.8,'6A0A28 C21A42 F23F62 FF8A9C FFE3E6'.split()),'fill')
# background with soft halo and bokeh, confetti
random.seed(7);B=Image.new('RGB',(393,852))
P=B.load();c=lambda a,b,t:tuple(a[i]+(b[i]-a[i])*t for i in range(3))
for y in range(852):
    for x in range(393):
        d=min(1,math.hypot((x-196)/330,(y-290)/470));q=d*d*(3-2*d);col=c((122,74,232),(52,28,132),min(1,q*1.6)) if q<.625 else c((52,28,132),(17,9,56),(q-.625)/.375)
        n=random.random()-.5;P[x,y]=tuple(int(max(0,min(255,v+n*1.6))) for v in col)
B=B.resize((1179,2556),Image.BICUBIC).convert('RGBA')
for k in range(26):
    r=random.randint(14,70);x,y=random.randint(0,1179),random.randint(0,2556);L=Image.new('L',(r*4,r*4));ImageDraw.Draw(L).ellipse((r,r,3*r,3*r),fill=random.randint(10,26));L=L.filter(ImageFilter.GaussianBlur(r*.16));i=Image.new('RGBA',L.size,random.choice(['#FFFFFF','#FFC9F5','#B9A4FF']));i.putalpha(L);B.alpha_composite(i,(max(0,x-2*r),max(0,y-2*r)))
B.convert('RGB').save('bg.png')
T=Image.new('RGBA',(393*S,560*S));pal=['6A3A02 E08A0C FFC22E FFE680 FFFFFF','5C0A2A C41C50 F5467A FF97B2 FFFFFF','04504A 0E9C8E 35D3BF 9BF3E6 FFFFFF','0C3A7C 1E78DC 4DA9FF A9D8FF FFFFFF','0E5524 22A04A 57D979 B4F5C0 FFFFFF']
spots=[(30,60,1),(74,38,.8),(120,66,.7),(335,52,1),(296,30,.8),(250,60,.7),(22,190,1.1),(52,236,.8),(366,172,1.1),(345,232,.8),(14,320,.9),(380,318,.9),(26,430,.8),(368,438,.9),(100,180,.6),(296,176,.6),(196,26,.8),(60,130,.8),(338,118,.8),(12,108,.7),(384,96,.7)]
for j,(x,y,z) in enumerate(spots):
    q=int(26*S);m=Image.new('L',(q,q));w,h=(5*z*S,(9 if j%3 else 5.5)*z*S);d=ImageDraw.Draw(m)
    if j%4==1:d.ellipse((q/2-w,q/2-w,q/2+w,q/2+w),fill=255)
    else:d.rounded_rectangle((q/2-w,q/2-h,q/2+w,q/2+h),1.5*S,fill=255)
    m=m.rotate(random.randint(0,170),Image.BICUBIC);i=puff(m,2.6*S,.9,2,1,pal[j%5].split());
    if z<=.7:i=i.filter(ImageFilter.GaussianBlur(S*.5))
    T.alpha_composite(i,(max(0,int(x*S-q/2)),max(0,int(y*S-q/2))))
T.resize((1179,1680),Image.LANCZOS).save('confetti.png')
g=Image.new('L',(60*S,60*S));gp=g.load();c0=30*S
for y in range(60*S):
    for x in range(60*S):
        a,b=abs(x-c0)/c0,abs(y-c0)/c0;v=max(0,1-(a**.5+b**.5))**1.4*1.9+max(0,1-math.hypot(a,b)*3.2)**2*.7;gp[x,y]=int(min(1,v)*255)
i=Image.new('RGBA',g.size,'#FFFFFF');i.putalpha(g);i.resize((180,180),Image.LANCZOS).save('glint.png')
