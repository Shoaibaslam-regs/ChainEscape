import sys
from PIL import Image,ImageDraw
from sheet import F,I
fr=[]
for i in range(24):
    o=Image.new('RGB',(1080,1500),'#1B1730');d=ImageDraw.Draw(o)
    for s in range(5):
        a=Image.open(f'f/{s}_{i:02d}.png').resize((1080,284),3);o.paste(a,(0,s*296+26),a);d.text((32,s*296+10),I[s][0],font=F(26,600),fill='#FFF0D2')
    fr.append(o)
raw=open('clip.rgb','wb')
for k in range(4):
    for f in fr: raw.write(f.tobytes())
raw.close()
g=[f.resize((720,1000),3).quantize(255,dither=Image.FLOYDSTEINBERG) for f in fr]
g[0].save('ph/6_how_they_move.gif',save_all=True,append_images=g[1:],duration=80,loop=0)
