#!/usr/bin/env python3
"""The notification gift as a cut golden crystal: facets in clear gold, white
glints, no brown. Writes gift_badge.svg (with ribbon) and gift_counter.svg
(a pale window for the number). 48 px grid, as GiftBadge expects."""
import sys
EDGE="#C9850F"; OUT=sys.argv[1] if len(sys.argv)>1 else "."
def poly(p,f,o=1): return '<path d="M%sZ" fill="%s"%s/>'%(" L".join("%g %g"%q for q in p),f,"" if o==1 else ' opacity="%g"'%o)
def outline(p,w=1.9): return '<path d="M%sZ" fill="none" stroke="%s" stroke-width="%g" stroke-linejoin="round"/>'%(" L".join("%g %g"%q for q in p),EDGE,w)
def cut(x,y,w,h,b,tones,table):
    """A cut stone seen from the front: four slanted sides and a flat table."""
    a=(x,y);c=(x+w,y);d=(x+w,y+h);e=(x,y+h);A=(x+b,y+b);C=(x+w-b,y+b);D=(x+w-b,y+h-b);E=(x+b,y+h-b)
    s=poly((a,c,C,A),tones[0])+poly((c,d,D,C),tones[2])+poly((d,e,E,D),tones[3])+poly((e,a,A,E),tones[1])+poly((A,C,D,E),table)
    return s,[a,c,d,e]
def bow(cx,y,r,s):
    """One loop of the bow as three facets and a window. s: -1 left, 1 right."""
    p=lambda u,v:(cx+s*u*r,y-v*r)
    K,T,O,B=p(0,0),p(.55,1.02),p(1.32,.70),p(1.02,.06); M=p(.74,.50)
    lit=s<0
    f=poly((K,T,M),"#FFF3B0" if lit else "#FFE27A")+poly((T,O,M),"#FFFFFF" if lit else "#FFF0A0")+poly((O,B,M),"#FFC933" if lit else "#F0A512")+poly((B,K,M),"#F7B41E" if lit else "#DE930C")
    return f+outline((K,T,O,B))
def gift(x,y,w,h,lx,ly,lw,lh,r,count):
    cx=24; s=bow(cx,ly,r,-1)+bow(cx,ly,r,1)
    b=3.1 if count else 3.4
    body,bp=cut(x,y,w,h,b,("#FFE98F","#FFD54A","#EFA313","#DB8E08"),"url(#t)"); s+=body
    if count:
        s+=poly(((x+b,y+b),(x+w*.52,y+b),(x+b,y+h*.72)),"#FFFFFF",.55)
    else:
        rw=6.4; L,R=cx-rw/2,cx+rw/2
        s+=poly(((x+b,y+b),(L,y+b),(x+b,y+h-b)),"#FFFFFF",.5)+poly(((R,y+h-b),(x+w-b,y+h-b),(x+w-b,y+b)),"#E9A01A",.45)
        s+=poly(((L,y),(cx,y),(cx,y+h),(L,y+h)),"#FFFBE2")+poly(((cx,y),(R,y),(R,y+h),(cx,y+h)),"#FFDB66")
        s+='<path d="M%g %gV%gM%g %gV%g" stroke="%s" stroke-width="1.1"/>'%(L,y,y+h,R,y,y+h,EDGE)
    s+=outline(bp)
    mid=lh*.42
    s+=poly(((lx,ly),(lx+lw,ly),(lx+lw-2.4,ly+mid),(lx+2.4,ly+mid)),"#FFFDEB")+poly(((lx,ly),(lx+2.4,ly+mid),(lx,ly+lh)),"#FFE88C")+poly(((lx+lw,ly),(lx+lw,ly+lh),(lx+lw-2.4,ly+mid)),"#EFA313")+poly(((lx,ly+lh),(lx+2.4,ly+mid),(lx+lw-2.4,ly+mid),(lx+lw,ly+lh)),"#FFC83A")
    s+=poly(((cx+3,ly+mid),(lx+lw-2.4,ly+mid),(lx+lw,ly+lh),(cx+6,ly+lh)),"#F2AC1C",.7)
    s+=outline([(lx,ly),(lx+lw,ly),(lx+lw,ly+lh),(lx,ly+lh)])
    k=4.2 if count else 3.8; ky=ly+.4
    s+=poly(((cx,ky-k),(cx,ky),(cx-k,ky)),"#FFFFFF")+poly(((cx,ky-k),(cx+k,ky),(cx,ky)),"#FFEFA8")+poly(((cx-k,ky),(cx,ky),(cx,ky+k)),"#FFD54A")+poly(((cx+k,ky),(cx,ky+k),(cx,ky)),"#EDA011")+outline([(cx,ky-k),(cx+k,ky),(cx,ky+k),(cx-k,ky)],1.5)
    def glint(x,y,q): return '<path d="M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" fill="#FFFFFF"/>'%(x,y-q,x,y,x+q,y,x,y,x,y+q,x,y,x-q,y,x,y,x,y-q)
    s+=glint(lx+lw-3.2,ly-5.6,4.4)+glint(x+4.6,y+h-5,2.6)
    return '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 48 48"><defs><linearGradient id="t" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF8D2"/><stop offset=".5" stop-color="'+("#FFEBA0" if count else "#FFDE70")+'"/><stop offset="1" stop-color="'+("#FFD45C" if count else "#FFC02A")+'"/></linearGradient></defs>'+s+'</svg>'
open(OUT+"/gift_badge.svg","w").write(gift(9,21.5,30,21.5,6,14.5,36,7.4,10.4,False)+"\n")
open(OUT+"/gift_counter.svg","w").write(gift(6.5,20.5,35,24,3.6,13.6,40.8,7.2,11.2,True)+"\n")
