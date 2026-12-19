# run.sh SPP scale(1=draft)
for s in ${ONLY:-0 1 2 3 4}; do for k in hero link joint; do [ $k = hero ] && W="$((700*$2)) $((280*$2))" || W="$((350*$2)) $((280*$2))"; ./chain $s $k $W $1 t.raw; python3 png.py t.raw $W o/${s}_$k.png; done; done
python3 - <<'P'
from PIL import Image
o=Image.new('RGB',(1400,1400))
for s in range(5):
    x=0
    for k in('hero','link','joint'):
        a=Image.open(f'o/{s}_{k}.png').convert('RGB');a=a.resize((700 if k=='hero' else 350,280),3);o.paste(a,(x,s*280));x+=a.width
o.save('chk.png')
P
