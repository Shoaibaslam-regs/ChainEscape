#!/bin/bash
# sheet.sh OUTDIR SIZE SPP : renders the six badges and a light/dark sheet
g++ -Ofast -march=native -fopenmp badge.cpp -o out/badge || exit 1
for t in 0 1 2 3 4 5; do out/badge $t $2 $3 $1/$t.raw; python3 png.py $2 $1/$t.raw $1/$t.png; done
python3 - $1 <<'P'
import sys
from PIL import Image
S=sys.argv[1]+"/"; s=Image.new('RGB',(1500,1000))
for i in range(6):
    im=Image.open(S+f'{i}.png').convert("RGBa").resize((500,500),Image.LANCZOS).convert("RGBA"); d=(i%3+i//3)%2
    bg=Image.new('RGB',(500,500),(20,27,53) if d else (255,246,226)); bg.paste(im,(0,0),im)
    for k,z in enumerate((56,30)): q=im.crop(im.getbbox()); q.thumbnail((z,z),Image.LANCZOS); bg.paste(q,(8+k*64,440),q)
    s.paste(bg,(500*(i%3),500*(i//3)))
s.save(S+'sheet.png')
P
