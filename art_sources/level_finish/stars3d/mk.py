from PIL import Image
import subprocess
GOLD="5E3406 A86C16 EBB044 FFDB7C FFFBE6".split(); DARK="0C1020 1D2438 333C56 4A5573 7C88A8".split(); LITE="A89878 C6B898 DDD2B8 EBE3CF FFFDF6".split()
S=560
def star(name,deg,dx,depth,bevel,fac,ramp,s=S):
    subprocess.check_call(["./star","o.raw",str(s),str(deg),str(dx),"1",str(depth),str(bevel),str(fac)]+ramp)
    Image.frombytes("RGBA",(s,s),open("o.raw","rb").read()).save(name+".png")
for v,(b,f) in {"a":(.050,.10),"b":(.030,.42)}.items():
    for k,(deg,dx) in {"c":(0,0),"l":(-14,.28),"r":(14,-.28)}.items():
        star(v+"_"+k,deg,dx,.062,b,f,GOLD)
        star(v+"_"+k+"_off_dark",deg,dx,.040,b,f*.7,DARK); star(v+"_"+k+"_off_light",deg,dx,.040,b,f*.7,LITE)
sh=Image.new("RGB",(1500,1000))
for i,v in enumerate("ab"):
    for j,bg in enumerate(("#1C2233","#FFFBEF")):
        p=Image.new("RGB",(750,500),bg)
        for k,x,y,w in (("l",40,130,250),("c",195,20,360),("r",460,130,250)):
            im=Image.open(v+"_"+k+("_off_dark" if j==0 else "_off_light")*(k=="r")+".png").resize((w,w),Image.LANCZOS); p.paste(im,(x,y),im)
        sh.paste(p,(j*750,i*500))
sh.save("sheet.png")
