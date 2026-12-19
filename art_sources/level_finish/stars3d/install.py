# The level finish's stars (style A, soft bevel): earned in gold, still to earn
# in grey, which the card tints to suit its theme. Build first:
# gcc -O3 -ffast-math -o star star.c -lm      then: python3 install.py <assets/icons>
from PIL import Image
import subprocess,sys
GOLD="5E3406 A86C16 EBB044 FFDB7C FFFBE6".split(); GREY="5C5C62 8E8E94 D0D0D4 EDEDEF FFFFFF".split()
for name,size,deg,dx in (("left",320,-14,.28),("middle",448,0,0),("right",320,14,-.28)):
    for kind,ramp,depth,fac in (("",GOLD,.062,.10),("_empty",GREY,.040,.07)):
        s=size*2 if size<400 else size
        subprocess.check_call(["./star","o.raw",str(s),str(deg),str(dx),"1",str(depth),".05",str(fac)]+ramp)
        im=Image.frombytes("RGBA",(s,s),open("o.raw","rb").read())
        if s!=size: im=im.resize((size,size),Image.LANCZOS)
        im.save("%s/finish_star_%s%s.png"%(sys.argv[1],name,kind),optimize=True)
