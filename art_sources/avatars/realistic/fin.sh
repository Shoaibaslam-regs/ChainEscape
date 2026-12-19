cd /tmp/claude-1000/s/585838075523/scratchpad/mh; bash shot.sh red $1 $2; python3 -c "
from PIL import Image
L=Image.LANCZOS
a=Image.open('out/red.png').convert('RGBA').resize((1024,1024),L);a.save('out/red_1024.png');a.resize((512,512),L).save('out/01_boy_red_hoodie.png')
v=Image.new('RGB',(1200,1200),'#FFF4DC');b=a.resize((1200,1200),L);v.paste(b,(0,0),b);v.save('v.png')"
