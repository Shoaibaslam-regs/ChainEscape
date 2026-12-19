from PIL import Image,ImageDraw,ImageFont,ImageEnhance,ImageChops
import sys,json
L=Image.LANCZOS
CAST=[('common',[('leo','Leo','#FFE3D6','#F3A58F'),('mia','Mia','#E4F0FF','#9CC3F0'),('kenji','Kenji','#FFF0CF','#F2C46B'),('amara','Amara','#FFE1EA','#F29CB7'),('sofia','Sofia','#DDF5E6','#86D0A5'),('omar','Omar','#DCEBFA','#8FB4DA')]),
('rare',[('kai','Kai','#FFE2B8','#F09A4E'),('dex','Dex','#D4F3F0','#4FB3AE'),('nova','Nova','#FFD9C7','#E8876A'),('zara','Zara','#D6EBD8','#5FA277'),('ivy','Ivy','#D3E9FF','#5F9BE0')]),
('epic',[('ronan','Ronan','#5A2A3A','#1C0D18'),('thorne','Thorne','#2E5E4C','#0D231F'),('kazan','Kazan','#33508F','#101A3A'),('vesper','Vesper','#6A3FA0','#1E0F3E'),('shiro','Shiro','#5E2A4A','#170C1E')]),
('legendary',[('aurelian','Aurelian','#A32838','#3A0A18'),('drakon','Drakon','#1F7A66','#06251F'),('selene','Selene','#3F4AA8','#101440'),('nefira','Nefira','#C26A2E','#4A1A12')]),
('ultimate',[('titan','Titan','#5A3A9A','#120A30'),('celestia','Celestia','#3A4FC0','#0B0A34')])]
ZOOM=dict(common=1.24,rare=1.24,epic=1.22,legendary=1.16,ultimate=1.16)
def grad(d,a,b,stars=0,seed=1):
    import random
    a=Image.new('RGB',(d,d),a);b=Image.new('RGB',(d,d),b);m=Image.radial_gradient('L').resize((int(d*1.35),)*2).crop((int(d*.175),int(d*.08),int(d*.175)+d,int(d*.08)+d));o=Image.composite(b,a,m)
    if stars:
        R=random.Random(seed);q=Image.new('RGBA',(d*2,d*2));g=ImageDraw.Draw(q)
        for _ in range(stars): x,y,r=R.random()*d*2,R.random()*d*2,R.uniform(1.5,5)*d/700;g.ellipse((x-r,y-r,x+r,y+r),fill=(255,255,255,R.randint(60,210)))
        q=q.resize((d,d),L);o.paste(q,(0,0),q)
    return o
def mask(d): m=Image.new('L',(d*2,d*2));ImageDraw.Draw(m).ellipse((0,0,d*2-1,d*2-1),fill=255);return m.resize((d,d),L)
def disc(im,rar,a,b,d,seed=1):
    z=ZOOM[rar];k=int(d*z);im=im.resize((k,k),L);x=(k-d)//2;y=int((k-d)*dict(common=.40,rare=.42,epic=.30,legendary=.22,ultimate=.35)[rar]);im=im.crop((x,y,x+d,y+d));o=grad(d,a,b,dict(legendary=26,ultimate=90).get(rar,0),seed).convert('RGBA');o.alpha_composite(im);o.putalpha(mask(d));return o
def framed(im,rar,a,b,size,fr,seed=1,col=True):
    d=int(size*2*1.03/3);o=Image.new('RGBA',(size,size));q=disc(im,rar,a,b,d,seed);o.alpha_composite(q,((size-d)//2,)*2);o.alpha_composite(fr.resize((size,size),L));return o
def tone(im):
    al=im.getchannel('A');c=ImageEnhance.Color(im.convert('RGB')).enhance(1.08);c=ImageEnhance.Contrast(c).enhance(1.05);c.putalpha(al);return c
if __name__=='__main__':
    T={};W=5*400+60;f=ImageFont.truetype('/home/amir/MySelf/game/chainescape/assets/fonts/Cairo-Variable.ttf',40);f.set_variation_by_axes([700,0]);rows=[]
    for rar,cs in CAST:
        fr=Image.open(f'out/frame_{rar}_ink.png');fr.resize((1024,1024),L).save(f'fin/frame_{rar}.png')
        for i,(n,nm,a,b) in enumerate(cs):
            im=tone(Image.open(f'out/{n}_ink.png'));im.resize((1024,1024),L).save(f'fin/{n}.png');q=framed(im,rar,a,b,1024,fr,i+3);q.save(f'fin/{n}_framed.png');T[n]=q
    sh=Image.new('RGB',(6*370+60,5*430+80),'#FFF4DC');d=ImageDraw.Draw(sh)
    for r,(rar,cs) in enumerate(CAST):
        x0=(sh.width-len(cs)*370)//2
        for i,c in enumerate(cs): t=T[c[0]].resize((400,400),L);sh.paste(t,(x0+i*370-15,30+r*430),t);d.text((x0+i*370+185,30+r*430+395),c[1],font=f,fill='#1E2230',anchor='mm')
    sh.save('fin/collection.png')
