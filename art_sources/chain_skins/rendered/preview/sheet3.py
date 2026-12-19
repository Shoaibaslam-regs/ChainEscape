from PIL import Image,ImageDraw,ImageFont
import glob
S='/tmp/claude-1000/s/585838075523/scratchpad/'; L=Image.LANCZOS
fp=[f for f in glob.glob('/home/amir/MySelf/game/chainescape/**/Cairo*.ttf',recursive=True)][0]
def F(z,w):
    f=ImageFont.truetype(fp,z)
    try: f.set_variation_by_axes([w] if len(f.get_variation_axes())==1 else [w,0])
    except Exception: pass
    return f
def arrow(h,rot):
    k=4;s=int(h*k/140.);W=140*s;a=Image.new('RGBA',(W,W));g=Image.new('RGBA',(W,W));d=ImageDraw.Draw(g)
    A=(255,232,166);B=(240,186,78);C=(200,134,38)
    for y in range(W):
        t=y/W;c=[int(A[i]+(B[i]-A[i])*t*2) if t<.5 else int(B[i]+(C[i]-B[i])*(t*2-1)) for i in range(3)];d.line([(0,y),(W,y)],fill=tuple(c)+(255,))
    P=[(0,-66),(54,-2),(24,-2),(24,62),(-24,62),(-24,-2),(-54,-2)];q=[((70+x)*s,(70+y)*s) for x,y in P]
    m=Image.new('L',(W,W));ImageDraw.Draw(m).polygon(q,fill=255);a.paste(g,(0,0),m);d=ImageDraw.Draw(a);d.line(q+q[:2],fill=(122,79,20,255),width=5*s,joint='curve')
    d.line([((57)*s,74*s),(57*s,120*s)],fill=(255,249,226,220),width=4*s)
    return a.rotate(-rot,Image.BICUBIC).resize((int(h),int(h)),L)
def scene(n,cells,c):  # c = pixels per board cell
    p=c*.13;w=int(cells*c+c*.8);h=int(c*1.0);o=Image.new('RGBA',(w,h));y=h//2
    x0=c*.4;x1=x0+cells*c
    ch=Image.open(S+'r3/%s_chain.png'%n).convert('RGBA');cw=int(round(p*8));ch=ch.resize((cw,int(cw*.3)),L)
    a=int(x0+c*.30);b=int(x1-c*.28);s=Image.new('RGBA',(b-a,ch.height))
    for x in range(0,b-a,cw): s.paste(ch,(x,0))
    o.alpha_composite(arrow(c*.70,0),(int(x0-c*.35),int(y-c*.35)));r=arrow(c*.70,90);o.alpha_composite(r,(int(x1-c*.35),int(y-c*.35)))
    o.alpha_composite(s,(a,y-ch.height//2))
    k=4;R=int(c*.085);kr=Image.new('RGBA',(R*2*k,R*2*k));d=ImageDraw.Draw(kr);d.ellipse((0,0,R*2*k-1,R*2*k-1),fill=(20,24,33,255));d.ellipse((R*k*.22,)*2+(R*k*1.78,)*2,fill=(62,207,190,255));d.ellipse((R*k*.6,)*2+(R*k*1.4,)*2,fill=(20,24,33,255))
    o.alpha_composite(kr.resize((R*2,R*2),L),(b-R,y-R))
    lz=int(c*.50);lk=Image.open(S+'r3/%s_lock.png'%n).convert('RGBA').resize((lz,lz),L);o.alpha_composite(lk,(int(x0+c*.26-lz/2),int(y-lz*.52)))
    return o
I=[('galaxy','Galaxy','NEW','Glass planets with stars inside and golden rings',(239,230,253),(106,63,192)),
('dragon','Dragon','NEW','Red scales, golden horns, embers glowing underneath',(239,230,253),(106,63,192)),
('rope','Rope','COMMON','Twisted cord with hammered gold bands',(236,230,218),(90,98,116)),
('crystal','Crystal','RARE','Cut ice crystals joined by silver beads',(221,241,251),(30,111,158)),
('royal_gold','Royal Gold','LEGENDARY','Ruby medallions on double gold bars',(255,233,174),(138,90,22))]
H=800;o=Image.new('RGB',(1440,H*5+30),'#F3EEE2');d=ImageDraw.Draw(o)
def rr(b,r,f): d.rounded_rectangle(b,r,fill=f)
for i,(n,t,tag,note,bg,fg) in enumerate(I):
    y=30+i*H;rr((30,y,1410,y+H-30),44,'#FFFDF8')
    lk=Image.open(S+'r3/%s_lock.png'%n).convert('RGBA').resize((250,250),L);o.paste(lk,(60,y+14),lk)
    d.text((340,y+50),t,font=F(64,700),fill='#1E2230');d.text((340,y+146),note,font=F(34,500),fill='#5A6274')
    f=F(28,600);w=d.textlength(tag,font=f);rr((1366-w-44,y+66,1366,y+118),26,bg);d.text((1344-w,y+92),tag,font=f,fill=fg,anchor='lm')
    rr((60,y+270,1380,y+540),32,'#FFF4DC');c=scene(n,2.4,350);c=c.crop((0,40,c.width,310));o.paste(c,(720-c.width//2,y+270),c)
    c=scene(n,2,200)
    for x,q in((60,'#FFF4DC'),(730,'#1B1730')): rr((x,y+560,x+650,y+745),28,q);o.paste(c,(x+325-c.width//2,y+552),c)
o.save(S+'chain_skins_3d.png')
