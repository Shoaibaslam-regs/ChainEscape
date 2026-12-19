from PIL import Image,ImageDraw,ImageFilter,ImageChops
import glob,math,subprocess,sys,colorsys
L=Image.LANCZOS;A='/home/amir/MySelf/game/chainescape/assets/avatars/';W=1536;Z=3
# eyes: approx centre(s); iris dark/light; hair tint; skin tint
C={'01':([(255,236),(351,252)],'#5a2a10','#c8803a',None,None),'02':([(234,250)],'#3f3a14','#a8963c',None,(1.0,.96,.92)),'03':([(217,246),(312,257)],'#1f4a2c','#6fae5e',(1.16,.96,.80),(1.03,1.05,1.07)),
'04':([(243,240),(336,252)],'#3a2416','#946038',(.80,.86,1.0),None),'05':([(257,262),(352,236)],'#5a2c14','#bb7436',None,None),'06':([(253,270)],'#4a3a12','#b4913c',(1.12,.98,.84),(1.03,1.05,1.07)),
'07':([(258,218),(352,230)],'#43200e','#a05c2a',None,(.95,.90,.86)),'08':([(232,236),(321,250)],'#1f4668','#6aa8cf',(1.22,1.0,.78),(1.03,1.06,1.09)),'09':([(270,230),(357,247)],'#4a4a1c','#a39a48',None,(.97,.93,.90)),
'10':([],'','',(.80,.86,1.0),None),'11':([(181,252)],'#1d5560','#62b3b4',(1.28,1.06,.76),(1.03,1.05,1.07)),'12':([(220,251),(130,266)],'#4c2a14','#b07a3c',None,(.94,.89,.85))}
h=lambda s:tuple(int(s[i:i+2],16) for i in(1,3,5))
def comps(M,val):
    w,H=M.size;p=M.load();seen=bytearray(w*H);out=[]
    for y in range(H):
        for x in range(w):
            if p[x,y]!=val or seen[y*w+x]: continue
            q=[(x,y)];seen[y*w+x]=1
            for a,b in q:
                for X,Y in((a+1,b),(a-1,b),(a,b+1),(a,b-1)):
                    if 0<=X<w and 0<=Y<H and not seen[Y*w+X] and p[X,Y]==val: seen[Y*w+X]=1;q.append((X,Y))
            out.append(q)
    return out
FIX={'04':[(182,486,236,512)],'09':[(188,497,242,512)]}
CUT={'06':[[(158,320),(177,322),(179,346),(158,346)]]}
PAINT={'07':[([(438,366),(452,371),(464,376),(475,396),(474,411),(467,407),(452,395),(444,380)],(45,28,27))],'06':[([(188,318),(201,319),(226,350),(225,378),(202,372),(188,352)],(58,32,24)),([(186,376),(199,372),(214,392),(217,407),(198,404),(184,390)],(150,106,206)),([(177,286),(193,288),(191,324),(196,352),(208,385),(196,374),(184,352),(177,326)],(98,58,38)),([(185,290),(189,291),(187,325),(191,350),(186,338),(183,322)],(128,80,52))]}
def silhouette(a,k):
    M=a.point(lambda x:255 if x>70 else 0);d=ImageDraw.Draw(M);[d.polygon(q,fill=0) for q in CUT.get(k,[])];p=M.load();c=comps(M,255);big=max(c,key=len)
    for q in c:
        if q is not big:
            for x,y in q: p[x,y]=0
    fill=Image.new('L',a.size);fp=fill.load()
    for q in comps(M,0):
        if any(x in(0,511) or y in(0,511) for x,y in q): continue
        t=Image.new('L',a.size);tp=t.load()
        for x,y in q: tp[x,y]=255
        if t.filter(ImageFilter.MinFilter(19)).getbbox() is None:
            for x,y in q: p[x,y]=255;fp[x,y]=255
    M=M.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3));return M,fill
def spread(rgb,known):
    r=rgb.load();k=known.load();w,H=rgb.size;todo=[(x,y) for y in range(H) for x in range(w) if not k[x,y]]
    for _ in range(40):
        new=[];rest=[]
        for x,y in todo:
            n=[r[X,Y] for X in(x-1,x,x+1) for Y in(y-1,y,y+1) if 0<=X<w and 0<=Y<H and k[X,Y]]
            (new if len(n)>1 else rest).append((x,y,tuple(sum(c[i] for c in n)//len(n) for i in range(3))) if len(n)>1 else (x,y))
        for x,y,c in new: r[x,y]=c
        for x,y,c in new: k[x,y]=255
        todo=rest
    for x,y in todo: r[x,y]=(60,40,38)
def fit(rgb,c):
    g=rgb.convert('L').load();cx,cy=c;r=20
    for _ in range(6):
        P=[]
        for a in range(-25,206,5):
            t=math.radians(a);d=6
            while d<32 and g[int(cx+math.cos(t)*d),int(cy+math.sin(t)*d)]<135: d+=.5
            if 11<d<30: P.append((cx+math.cos(t)*d,cy+math.sin(t)*d))
        if len(P)<8: break
        ds=sorted(math.dist(p,(cx,cy)) for p in P);m=ds[len(ds)//2];P=[p for p in P if abs(math.dist(p,(cx,cy))-m)<3.5]
        for _ in range(40):
            r=sum(math.dist(p,(cx,cy)) for p in P)/len(P);ex=sum((p[0]-cx)*(1-r/math.dist(p,(cx,cy))) for p in P)/len(P);ey=sum((p[1]-cy)*(1-r/math.dist(p,(cx,cy))) for p in P)/len(P);cx+=ex;cy+=ey
    return cx,cy,r
def tint(rgb,hair,skin):
    o=rgb.copy();p=o.load()
    for y in range(o.height):
        for x in range(o.width):
            r,g,b=p[x,y];l=.35*r+.5*g+.15*b
            if hair and l<118 and r>=g-4 and r>=b-14 and (r-b)<72 and y<o.height*.99: w=min(1,(118-l)/30);p[x,y]=tuple(min(255,int(c*(1+(t-1)*w)+ (6*w if t>1 else 0))) for c,t in zip((r,g,b),hair))
            elif skin and r>140 and 25<r-b<172 and 6<r-g<140 and g>b-14 and l>85: p[x,y]=tuple(min(255,int(c*(1+(t-1)*min(1,(l-85)/25)))) for c,t in zip((r,g,b),skin))
    return o
def make(f):
    k=f.split('/')[-1][:2];im=Image.open(f).convert('RGBA');dd=ImageDraw.Draw(im);[dd.polygon(q,fill=c+(255,)) for q,c in PAINT.get(k,[])];M,fill=silhouette(im.getchannel('A'),k);rgb=im.convert('RGB')
    known=ImageChops.subtract(M,fill.filter(ImageFilter.MaxFilter(5))).filter(ImageFilter.MinFilter(5));
    g=rgb.convert('L').filter(ImageFilter.GaussianBlur(2)).load();deep=ImageChops.subtract(M,fill.filter(ImageFilter.MaxFilter(9))).filter(ImageFilter.MinFilter(13)).load();hp=ImageChops.subtract(fill.filter(ImageFilter.MaxFilter(11)),Image.new('L',fill.size)).load();px=rgb.load()
    b=known.load()
    for x in range(512):
        for y in range(512):
            if b[x,y] and not deep[x,y]:
                c=px[x,y]
                if hp[x,y] and g[x,y]<125 or (g[x,y]<105 and c[0]-c[2]>18 and c[0]-c[2]<90 and c[0]-c[1]>14): b[x,y]=0
    for x0,y0,x1,y1 in FIX.get(k,[]):
        for x in range(x0,x1):
            for y in range(y0,min(512,y1)): b[x,y]=0
    for x in range(512):
        for y in range(506,512): b[x,y]=0
    spread(rgb,known)
    eyes=[fit(rgb,c) for c in C[k][0]];print(k,[tuple(round(v,1) for v in e) for e in eyes])
    big=rgb.filter(ImageFilter.MedianFilter(3)).resize((W,W),Image.BICUBIC);open('i.raw','wb').write(big.tobytes());subprocess.run(['./paint',str(W),'i.raw','o.raw','8.5'],check=True)
    q=Image.frombytes('RGBA',(W,W),open('o.raw','rb').read());ink=q.getchannel('A');p=q.convert('RGB')
    if C[k][3] or C[k][4]: p=tint(p,C[k][3],C[k][4])
    # drawn colour: line takes a deep version of what it sits on
    sil=M.resize((W,W),Image.BICUBIC).filter(ImageFilter.GaussianBlur(5)).point(lambda x:max(0,min(255,(x-112)*8)))
    dark=ImageChops.multiply(p.filter(ImageFilter.GaussianBlur(3)),Image.new('RGB',(W,W),(120,78,86)))
    p=Image.composite(dark,p,ink.point(lambda x:int(x*.80)))
    # weighted outer contour, heavier at lower right like a pen
    inn=ImageChops.offset(sil,-3,-4);inn=ImageChops.darker(inn.filter(ImageFilter.MinFilter(7)),sil.filter(ImageFilter.MinFilter(5))).filter(ImageFilter.GaussianBlur(1.2));rim=ImageChops.subtract(sil,inn);d=ImageDraw.Draw(rim);d.rectangle((0,W-20,W,W),fill=0)
    p=Image.composite(ImageChops.multiply(dark,Image.new('RGB',(W,W),(150,130,140))),p,rim.point(lambda x:int(x*.85)))
    for e in eyes: p=eye(p,big,e,h(C[k][1]),tuple(int(v*.84) for v in h(C[k][2])))
    p=p.convert('RGBA');p.putalpha(sil);p=p.resize((1024,1024),L);p.save(f'out/{f.split("/")[-1]}');return p
def eye(p,src,e,c1,c2):
    S=2;cx,cy,r=(v*Z*S for v in e);R=r*1.02;w=int(R*2.6);x0,y0=int(cx-w/2),int(cy-w/2);t=Image.new('RGB',(w,w),c1);d=ImageDraw.Draw(t);o=w/2;mix=lambda a,b,f:tuple(int(a[i]+(b[i]-a[i])*f) for i in range(3));El=lambda x,y,a,b,c:d.ellipse((x-a,y-b,x+a,y+b),fill=c)
    El(o,o,R*.90,R*.90,mix(c1,c2,.55));El(o+R*.04,o+R*.30,R*.66,R*.54,c2)
    for a in range(14):
        th=math.radians(a*360/14+7*((a*5)%3));l=.80+.05*((a*7)%3);d.line([(o+math.cos(th)*R*.5,o+math.sin(th)*R*.5),(o+math.cos(th)*R*l,o+math.sin(th)*R*l)],fill=mix(c1,c2,.25),width=int(R*.035))
    El(o,o-R*.02,R*.52,R*.55,(24,14,16));
    sh=Image.new('L',(w,w));ImageDraw.Draw(sh).ellipse((o-R*1.3,o-R*2.35,o+R*1.3,o-R*.30),fill=150);t=Image.composite(ImageChops.multiply(t,Image.new('RGB',(w,w),(110,80,95))),t,sh.filter(ImageFilter.GaussianBlur(R*.03)));d=ImageDraw.Draw(t)
    d.polygon([(o-R*.58,o-R*.40),(o-R*.40,o-R*.62),(o-R*.12,o-R*.56),(o-R*.10,o-R*.30),(o-R*.30,o-R*.14),(o-R*.52,o-R*.20)],fill=(255,253,248));t=t.filter(ImageFilter.GaussianBlur(R*.02));ImageDraw.Draw(t).ellipse((o+R*.26,o+R*.30,o+R*.46,o+R*.48),fill=(255,250,240))
    m=Image.new('L',(w,w));ImageDraw.Draw(m).ellipse((o-R,o-R,o+R,o+R),fill=255)
    box=(x0//S,y0//S,x0//S+w//S,y0//S+w//S);sz=(w//S,w//S);t=t.resize(sz,L);m=m.resize(sz,L)
    # upper lid stays in front: keep the original dark lash line
    s=src.crop(box).convert('L');keep=Image.new('L',sz);kp=keep.load();r2=r/S
    for y in range(sz[1]):
        for x in range(sz[0]):
            v=(y-sz[1]/2)/r2+.30*((x-sz[0]/2)/r2)**2*0;kp[x,y]=max(0,min(255,int((-.80-v)*900)))
    m=ImageChops.subtract(m,keep);p.paste(t,box[:2],m);return p
if __name__=='__main__':
    F=[f for f in sorted(glob.glob(A+'*.png')) if len(sys.argv)<2 or f.split('/')[-1][:2] in sys.argv[1:]]
    for f in F: make(f)
    for s0 in range(0,len(F),6):
     o=Image.new('RGB',(1950,1300),'#FFF4DC')
     for i,f in enumerate(F[s0:s0+6]): a=Image.open('out/'+f.split('/')[-1]).resize((640,640),L);o.paste(a,(i%3*650,i//3*650),a)
     o.save(f'view{s0//6}.png')
