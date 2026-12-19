import sys,glob
from PIL import Image
fs=sorted(glob.glob(sys.argv[1]+'/*.png')); n=5; S=300
im=Image.new('RGB',(n*S,((len(fs)+n-1)//n)*S),(255,244,222))
for i,f in enumerate(fs):
    a=Image.open(f).convert('RGBA').resize((S,S),Image.LANCZOS); im.paste(a,((i%n)*S,(i//n)*S),a)
im.save(sys.argv[2])
