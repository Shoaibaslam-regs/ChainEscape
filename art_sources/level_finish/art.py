from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
import subprocess,math,os
S=6   # working px per design px; saved at 3
GOLD='9A4704 F09410 FFC42B FFE56E FFFBDC'.split(); RIM='6E2E03 C0650A F3A01A FFCF48 FFF3BC'.split()
NAVY='0B0A22 1C1A44 34306B 5A549C A7A0E0'.split(); WHITE='B9772A FFC44A FFEFB8 FFFCEF FFFFFF'.split()
GREEN='0A4A22 128A3C 2FBF55 7BE67E E6FFD8'.split(); RED='640824 A50F33 D01F44 F4566E FFC6C6'.split()
def puff(m,R,K,blur,gloss,cols):
    m.save('m.png'); open('m.raw','wb').write(m.tobytes())
    subprocess.check_call(['./puff',str(m.width),str(m.height),'m.raw','o.raw',str(R),str(K),str(blur),str(gloss)]+cols)
    return Image.frombytes('RGBA',m.size,open('o.raw','rb').read())
def rnd(m,r): # round the corners of a mask
    return m.filter(ImageFilter.GaussianBlur(r)).point(lambda v:max(0,min(255,int((v-118)*13))))
def grow(m,r):
    b=m.filter(ImageFilter.GaussianBlur(r*.6)); return b.point(lambda v:max(0,min(255,int((v-12)*9))))
def flat(m,top,bot):
    g=Image.linear_gradient('L').resize(m.size); box=m.getbbox()
    g=Image.new('L',m.size); g.paste(Image.linear_gradient('L').resize((m.width,box[3]-box[1])),(0,box[1]))
    i=Image.composite(Image.new('RGB',m.size,bot),Image.new('RGB',m.size,top),g); i.putalpha(m); return i
def extrude(m,k):
    o=m.copy()
    for j in range(2,k+1,2): o=ImageChops.lighter(o,ImageChops.offset(m,0,j))
    return o
def save(i,n):
    b=i.getbbox(); i=i.crop(b); i=i.resize((i.width//2,i.height//2),Image.LANCZOS); i.save(n+'.png'); print(n,i.size)
def star(side,deg,on,name):
    P=int(side*S); W=int(P*1.3); c=W/2
    def pts(R,rr): return [(c+math.sin(math.radians(deg+36*k))*(R if k%2==0 else R*rr),c-math.cos(math.radians(deg+36*k))*(R if k%2==0 else R*rr)) for k in range(10)]
    def mk(R,rr,r):
        m=Image.new('L',(W,W)); ImageDraw.Draw(m).polygon(pts(R,rr),fill=255); return rnd(m,r)
    outer=mk(P*.56,.60,P*.035); inner=mk(P*.425,.585,P*.028)
    out=Image.new('RGBA',(W,W))
    k=int(P*.055)
    ex=extrude(outer,k); out.alpha_composite(flat(ex,'#8A4306' if on else '#15122F','#4A1E02' if on else '#080716'))
    out.alpha_composite(puff(outer,P*.055,.9,int(P*.006),1,RIM if on else NAVY))
    if on:
        # groove under the raised star
        gr=grow(inner,P*.012); out.alpha_composite(flat(gr,'#8A4204','#B86208'))
        out.alpha_composite(puff(inner,-1,.95,int(P*.014),1,GOLD))
    else:
        out.alpha_composite(flat(inner,'#0B0A20','#1E1B45'))
    save(out,name)
def word(txt,size,name,arc,W=393):
    f=ImageFont.truetype('/home/amir/MySelf/game/chainescape/assets/fonts/Cairo-Variable.ttf',int(size*S))
    try:f.set_variation_by_axes([900,0])
    except Exception:f.set_variation_by_axes([900])
    X=W*S; Y=int(size*2.4*S); m=Image.new('L',(X,Y)); gap=size*S*.035
    ws=[f.getlength(ch) for ch in txt]; tot=sum(ws)+gap*(len(txt)-1); x=X/2-tot/2; R=arc*S
    for ch,w in zip(txt,ws):
        t=Image.new('L',(int(w+size*S),Y)); ImageDraw.Draw(t).text((t.width/2,Y*.62),ch,font=f,fill=255,anchor='ms',stroke_width=int(size*S*.018),stroke_fill=255)
        a=(x+w/2-X/2)/R; t=t.rotate(-math.degrees(a),Image.BICUBIC,center=(t.width/2,Y*.5))
        m.paste(255,(int(X/2+R*math.sin(a)-t.width/2),int(R*(1-math.cos(a)))),t) if 0 else None
        L=Image.new('L',(X,Y)); L.paste(t,(int(X/2+R*math.sin(a)-t.width/2),int(R*(1-math.cos(a))))); m=ImageChops.lighter(m,L)
        x+=w+gap
    m=rnd(m,size*S*.018); o1=grow(m,size*S*.085)
    out=Image.new('RGBA',(X,Y)); k=int(size*S*.13)
    out.alpha_composite(flat(extrude(o1,k),'#3A1672','#1B0845')); out.alpha_composite(puff(o1,size*S*.05,.8,3,.55,'2A0F5E 4A2196 6B38C9 9A6BEF E3D2FF'.split()))
    out.alpha_composite(flat(extrude(m,int(k*.55)),'#C76A0A','#8A3D02'))
    out.alpha_composite(puff(m,size*S*.085,.75,int(size*S*.012),.8,WHITE)); save(out,name)
def ribbon():
    w,h=393*S,130*S; subprocess.check_call(['./puff','rib',str(w),str(h),'o.raw']+RED)
    i=Image.frombytes('RGBA',(w,h),open('o.raw','rb').read()); i=i.resize((w//2,h//2),Image.LANCZOS); i.save('ribbon.png'); print('ribbon',i.size)
def button(w,h,name,cols,side):
    W,H=int((w+8)*S),int((h+20)*S); m=Image.new('L',(W,H)); ImageDraw.Draw(m).rounded_rectangle((4*S,4*S,(4+w)*S,(4+h)*S),radius=int(min(h*.36,30)*S),fill=255)
    out=Image.new('RGBA',(W,H)); out.alpha_composite(flat(extrude(m,8*S),*side)); out.alpha_composite(puff(m,h*S*.16,.75,6,.45,cols)); 
    # glossy upper half
    g=Image.new('L',(W,H)); ImageDraw.Draw(g).rounded_rectangle(((4+7)*S,(4+5)*S,(4+w-7)*S,(4+h*.46)*S),radius=int(min(h*.28,22)*S),fill=52); i=Image.new('RGBA',(W,H),(255,255,255,0)); i.putalpha(g); out.alpha_composite(i); save(out,name)
if __name__=='__main__':
    star(176,0,True,'star_c'); star(122,-15,True,'star_l'); star(122,15,True,'star_r'); star(122,15,False,'star_r_off')
    word('PERFECT!',62,'w_perfect',620); word('GREAT!',66,'w_great',620); ribbon()
    button(296,74,'btn',GREEN,('#0B6A2E','#063D19')); button(56,52,'btn_s','1A1250 3A2C96 5A48C8 8F7EEE E6E0FF'.split(),('#2A1C78','#150C45'))
