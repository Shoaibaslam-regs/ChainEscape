from PIL import Image,ImageFilter,ImageChops,ImageEnhance
L=Image.LANCZOS
def edge(ch,k,lo,hi):
    d=ImageChops.subtract(ch.filter(ImageFilter.MaxFilter(k)),ch.filter(ImageFilter.MinFilter(k)));return d.point(lambda x:0 if x<lo else 255 if x>hi else int((x-lo)*255/(hi-lo)))
def ink(n,W=1536):
    c=Image.open(f'out/{n}.png').convert('RGBA');z=c.width;i=Image.open(f'out/{n}_id.png').convert('RGBA');r,g,b,_=i.split();al=c.getchannel('A')
    u=lambda k:max(3,int(k*z/1536)//2*2+1)
    hair=edge(g,u(3),16,60).point(lambda x:int(x*.55));part=edge(r,u(5),5,14);sil=edge(al.point(lambda x:255 if x>128 else 0),u(6),40,90)
    m=ImageChops.lighter(ImageChops.lighter(hair,part.point(lambda x:int(x*.85))),sil).filter(ImageFilter.GaussianBlur(z/1536*.9))
    rgb=c.convert('RGB');hard=al.point(lambda x:255 if x>200 else 0)
    for _ in range(3): rgb=Image.composite(rgb,rgb.filter(ImageFilter.MaxFilter(7)),hard);hard=hard.filter(ImageFilter.MaxFilter(7))
    blur=rgb.filter(ImageFilter.MinFilter(u(5))).filter(ImageFilter.GaussianBlur(z/1536*3));line=ImageChops.multiply(blur,Image.new('RGB',c.size,(92,62,92)));dark=Image.new('RGB',c.size,(52,26,48));line=Image.blend(line,dark,.30)
    o=Image.composite(line,rgb,m);a=ImageChops.lighter(al,sil.filter(ImageFilter.GaussianBlur(1)));o.putalpha(a);return o.resize((W//1,W//1),L) if z!=W else o
