#!/usr/bin/env python3
"""Crystal gold: the gift's own shapes, only its colours change (clear, bright
gold with crisp light, instead of pale gold). recolor.py <in.svg> <out.svg>"""
import re,sys
s=open(sys.argv[1]).read()
# stops by offset: a bright glassy band, then deep clear gold
RIBBON={3:"#FFFFFF #FFF6C8 #FFD84A".split(),4:"#FFFFFF #FFF3B0 #FFD640 #F2A50F".split()}
BOX={5:"#FFFBE0 #FFE88A #FFD23A #FFBC1A #EE9E0C".split(),4:"#FFFDEB #FFEC98 #FFD23A #FFB917".split()}
def ramp(m):
    n=m.group(0).count("<stop"); old=re.findall(r'stop-color="(#\w+)"',m.group(0))
    new=(BOX if old[0]=="#FFFDF0" else RIBBON)[n]; it=iter(new)
    return re.sub(r'stop-color="#\w+"',lambda _:'stop-color="%s"'%next(it),m.group(0))
s=re.sub(r"<linearGradient.*?</linearGradient>",ramp,s).replace("#C8962E","#D18A0C")
open(sys.argv[2],"w").write(s)
