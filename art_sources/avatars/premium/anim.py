from comp import *
import math
L=Image.LANCZOS
fr=Image.open('out/frame_ultimate.png').resize((600,600),L);W=dict((c[0],c) for r,cs in CAST for c in cs)
for s,(n) in enumerate(('titan','celestia')):
    c=W[n];F=[]
    for k in range(48):
        im=tone(Image.open(f'anim/{n}_{k:02d}.png').convert('RGBA'));t=2*math.pi*k/48
        q=framed(im,'ultimate',c[2],c[3],600,fr,s+3)
        g=ImageEnhance.Brightness(fr.convert('RGB')).enhance(1.0+.13*(1+math.sin(t)));g.putalpha(fr.getchannel('A'));q.alpha_composite(g)
        o=Image.new('RGB',(600,600),'#17143A');o.paste(q,(0,0),q);F.append(o)
    pal=F[0].quantize(256,method=Image.Quantize.MEDIANCUT);P=[f.quantize(palette=pal,dither=Image.Dither.FLOYDSTEINBERG) for f in F];P[0].save(f'fin/{n}_moving.gif',save_all=True,append_images=P[1:],duration=60,loop=0,optimize=False)
o=Image.new('RGB',(1200,600));[o.paste(Image.open(f'fin/{n}_moving.gif').convert('RGB'),(i*600,0)) for i,n in enumerate(('titan','celestia'))];o.save('fin/chk.png')
