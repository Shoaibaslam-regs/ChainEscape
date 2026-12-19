from PIL import Image,ImageDraw,ImageFont
import glob,os
L=Image.LANCZOS
fp=glob.glob('/home/amir/MySelf/game/chainescape/**/Cairo*.ttf',recursive=True)[0]
def F(z,w):
    f=ImageFont.truetype(fp,z)
    try: f.set_variation_by_axes([w] if len(f.get_variation_axes())==1 else [w,0])
    except Exception: pass
    return f
src=open('/home/amir/MySelf/game/chainescape/art_sources/chain_skins/rendered/preview/sheet3.py').read()
exec(src[src.index('def arrow'):src.index('def scene')])
I=[('Classic Forged','Thick oval steel, hammered, with a weld seam','Loops pass through each other'),
('Diamond Edge','Beveled diamond plates around a dark cut stone','Fork and tongue, held by a copper pin'),
('Dragon Scale','Curved armour scales with gold rims','Ball joint hidden under the next scale'),
('Glacier Crystal','Six sharp ice shards crossing at the corners','Pointed ends hook together'),
('Inferno Energy','Twisted iron cage around a molten core','Glowing lava beads between iron collars')]
def scene(s,cells,c):
    p=c*.13;w=int(cells*c+c*.8);h=int(c);o=Image.new('RGBA',(w,h));y=h//2;x0=c*.4;x1=x0+cells*c
    ch=Image.open(f'o/{s}_strip.png').convert('RGBA');cw=int(round(p*8));ch=ch.resize((cw,int(cw*.3)),L)
    a=int(x0+c*.10);b=int(x1-c*.28);t=Image.new('RGBA',(b-a,ch.height))
    for x in range(0,b-a,cw): t.paste(ch,(x,0))
    o.alpha_composite(arrow(c*.70,0),(int(x0-c*.35),int(y-c*.35)));o.alpha_composite(arrow(c*.70,90),(int(x1-c*.35),int(y-c*.35)));o.alpha_composite(t,(a,y-ch.height//2))
    return o
def rd(im,r):
    m=Image.new('L',(im.width*2,im.height*2));ImageDraw.Draw(m).rounded_rectangle((0,0,m.width-1,m.height-1),r*2,fill=255);return m.resize(im.size,L)
def put(o,im,x,y,r=28): im=im.convert('RGB');o.paste(im,(x,y),rd(im,r))
def card(s):
    o=Image.new('RGB',(1440,1810),'#FFFDF8');d=ImageDraw.Draw(o);n,a,b=I[s]
    d.text((60,44),n,font=F(60,700),fill='#1E2230');d.text((60,140),a,font=F(34,500),fill='#5A6274')
    put(o,Image.open(f'o/{s}_hero.png').resize((1320,528),L),60,216)
    for x,k,t in((60,'link','One link'),(730,'joint','How they connect')):
        put(o,Image.open(f'o/{s}_{k}.png').resize((650,520),L),x,772);d.text((x+4,1300),t,font=F(32,600),fill='#1E2230')
    d.text((734,1346),b,font=F(28,500),fill='#5A6274');d.text((64,1346),'Shape up close',font=F(28,500),fill='#5A6274')
    c=scene(s,2,230)
    for x,q in((60,'#FFF4DC'),(730,'#1B1730')):
        p=Image.new('RGB',(650,230),q);p.paste(c,(325-c.width//2,0),c);put(o,p,x,1424)
    d.text((64,1672),'On a light board',font=F(32,600),fill='#1E2230');d.text((734,1672),'On a dark board',font=F(32,600),fill='#1E2230')
    d.text((64,1718),'Game size',font=F(28,500),fill='#5A6274');d.text((734,1718),'Game size',font=F(28,500),fill='#5A6274');return o
def allof():
    o=Image.new('RGB',(1440,2960),'#FFFDF8');d=ImageDraw.Draw(o)
    for s in range(5):
        y=40+s*584;h=Image.open(f'o/{s}_hero.png').convert('RGB').resize((1360,544),L);put(o,h,40,y,32)
        d.text((80,y+26),I[s][0],font=F(44,700),fill='#FFFDF8')
    return o
if __name__=='__main__':
    os.makedirs('ph',exist_ok=True);allof().save('ph/0_all_five.png')
    for s in range(5): card(s).save(f'ph/{s+1}_{I[s][0].lower().replace(" ","_")}.png')
