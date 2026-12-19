from PIL import Image
import subprocess
GOLD="8A5A14 C48A2C EDB850 F9D480 FFF0C4".split(); DARK="141A2B 222A40 323B55 414B68 59658A".split(); LITE="B5A88C CFC3A8 E2D9C3 ECE5D5 F8F3E8".split()
S=560
def star(name,deg,dx,depth,ramp):
    subprocess.check_call(["./calm","o.raw",str(S),str(deg),str(dx),"1",str(depth),".085",".75"]+ramp)
    Image.frombytes("RGBA",(S,S),open("o.raw","rb").read()).save(name+".png")
for k,(deg,dx) in {"c":(0,0),"l":(-12,.15),"r":(12,-.15)}.items():
    star("c_"+k,deg,dx,.034,GOLD); star("c_"+k+"_off_dark",deg,dx,.022,DARK); star("c_"+k+"_off_light",deg,dx,.022,LITE)
sh=Image.new("RGB",(1500,500))
for j,bg in enumerate(("#1C2233","#FFFBEF")):
    p=Image.new("RGB",(750,500),bg)
    for k,x,y,w in (("l",40,130,250),("c",195,20,360),("r",460,130,250)):
        im=Image.open("c_"+k+("_off_dark" if j==0 else "_off_light")*(k=="r")+".png").resize((w,w),Image.LANCZOS); p.paste(im,(x,y),im)
    sh.paste(p,(j*750,0))
sh.save("calm_sheet.png")
