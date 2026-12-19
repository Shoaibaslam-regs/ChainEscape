cd /tmp/claude-1000/s/585838075523/scratchpad/p2d; rm -f out/*_p[0-9][0-9].png; WHO=$1 SIZE=${2:-900} PASSES=${3:-2} timeout 560 /home/amir/MySelf/chainescape/Godot_v4.7.2-stable_linux.x86_64 --path . --disable-vsync -s shot.gd > log.txt 2>&1; grep -iE "error" log.txt | head -12
python3 - $1 <<'PY'
from PIL import Image
import glob,sys
N=sys.argv[1].split(',');T=[]
for n in N:
    a=None
    for i,f in enumerate(sorted(glob.glob(f'out/{n}_p[0-9][0-9].png'))): b=Image.open(f).convert('RGBA');a=b if a is None else Image.blend(a,b,1/(i+1))
    a.save(f'out/{n}.png');sys.path.insert(0,'.');from ink import ink;a=ink(n,a.width);a.save(f'out/{n}_ink.png');T.append(a)
c=min(3,len(T));z=1000 if len(T)==1 else 640
o=Image.new('RGB',(z*c,z*((len(T)+c-1)//c)),'#FFF4DC')
for i,a in enumerate(T): a=a.resize((z,z),Image.LANCZOS);o.paste(a,(i%c*z,i//c*z),a)
o.save('out/view.png')
PY
