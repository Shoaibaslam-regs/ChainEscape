"""Builds the player card icons (level, points, streak) with the tier badge renderer.
make.py OUT_DIR SIZE SPP -> OUT_DIR/{level,points,streak}.png"""
import os, re, subprocess, sys
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); tb = os.path.join(here, "../tier_badges")
out, size, spp = os.path.abspath(sys.argv[1]), sys.argv[2], sys.argv[3]
s = open(tb + "/badge.cpp").read()
scene = r'''
static void init(){if(T!=2)return;Poly h={{0,-.86f}};bez(h,{0,-.86f},{.66f,-.84f},{.66f,-.20f},27);bez(h,{.66f,-.20f},{.66f,.16f},{.42f,.44f},21);bez(h,{.42f,.44f},{.40f,.20f},{.25f,.12f},15);bez(h,{.25f,.12f},{.34f,.66f},{-.06f,1.02f},27);bez(h,{-.06f,1.02f},{-.04f,.62f},{-.34f,.34f},24);bez(h,{-.34f,.34f},{-.66f,.04f},{-.66f,-.24f},24);bez(h,{-.66f,-.24f},{-.64f,-.84f},{0,-.86f},27);h.pop_back();SH=h;
 Poly k={{0,-.64f}};bez(k,{0,-.64f},{.34f,-.62f},{.33f,-.30f},21);bez(k,{.33f,-.30f},{.28f,-.02f},{.05f,.24f},21);bez(k,{.05f,.24f},{.03f,-.02f},{-.16f,-.13f},18);bez(k,{-.16f,-.13f},{-.33f,-.24f},{-.33f,-.36f},15);bez(k,{-.33f,-.36f},{-.31f,-.62f},{0,-.64f},21);k.pop_back();CR=k;}
static D mapd(V p){D d={1e9,0};F ax=fabsf(p.x),ay=fabsf(p.y);F s=T==0?std::max(ax,ax*.5f+ay*.866f)-.74f:T==1?H(p.x,p.y)-.76f:poly(SH,p.x,p.y);
 const F rw=T==2?.050f:.062f;F rim=std::max(std::max(s,-(s+2*rw)),(p.z+.85f*fabsf(s+rw)-.270f)*.74f);rim=std::max(rim,-.20f-p.z);U(d,rim,RIMM);
 F s2=s+2*rw+.015f;F fz=.110f+.07f*(1-cl((p.x*p.x+p.y*p.y)*2.4f,0,1));F fl=std::max(s2-.02f,(p.z-fz)*.95f);fl=std::max(fl,-.20f-p.z);U(d,fl,FIELD);
 if(T==0){for(int i=0;i<2;i++){F y0=i?-.02f:.36f;F c=std::max(fabsf(p.y-y0+.70f*ax-.02f)*.82f-.078f,ax-.36f);F n=std::max(c,(p.z+.9f*std::max(c+.045f,0.f)-fz-.085f)*.72f);U(d,std::max(n,-p.z),TRIM);}}
 else if(T==1){F r=H(p.x,p.y)-.575f;F b=std::max(fabsf(r)-.030f,(p.z+.9f*fabsf(r)-.200f)*.74f);U(d,std::max(b,-p.z),TRIM);U(d,gemS(p,.53f,.53f,.10f,.30f,8,0),GEM);}
 else{F c=poly(CR,p.x,p.y);F n=std::max(c,(p.z+.62f*std::max(c+.30f,0.f)-fz-.200f)*.78f);U(d,std::max(n,-p.z),TRIM);}
 return d;}
'''
a = s.index("static void init(){"); b = s.index("static V nrm(V p)"); g = re.search(r"static F gemS\(.*?\n.*?\n", s).group(0); s = s[:a] + g + scene + s[b:]
def table(name, vals):
    global s
    s = re.sub(r"static const V %s\[6\]=\{.*?\};" % name, "static const V %s[6]={%s};" % (name, ",".join(vals * 2)), s)
table("rim", ["V(1.0f,.56f,.14f)"] * 3)
table("fld", ["V(.20f,.035f,.50f)", "V(.02f,.07f,.22f)", "V(.95f,.16f,.012f)"])
table("trm", ["V(1.0f,.80f,.38f)", "V(1.0f,.72f,.28f)", "V(1.0f,.68f,.13f)"])
s = re.sub(r"V g=T==3\?[^;]*;", "V g=V(.10f,.72f,1.35f);", s)
s = re.sub(r"static V absb\(int m\)\{.*\}", "static V absb(int m){return V(4.2f,.95f,.10f);}", s)
s = s.replace("*1.42f", "*1.0f").replace("V at(0,.10f,0)", "V at(0,.04f,0)")
os.makedirs(out, exist_ok=True); src = out + "/stat.cpp"; open(src, "w").write(s)
subprocess.check_call(["g++", "-Ofast", "-march=native", "-fopenmp", src, "-o", out + "/stat"])
for i, n in enumerate(["level", "points", "streak"]):
    subprocess.check_call([out + "/stat", str(i), size, spp, out + "/a.raw"])
    subprocess.check_call([sys.executable, tb + "/png.py", size, out + "/a.raw", out + "/a.png"])
    im = Image.open(out + "/a.png"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())
    k = max(im.size); sq = Image.new("RGBA", (k, k)); sq.paste(im, ((k - im.width) // 2, (k - im.height) // 2)); sq.save(out + "/%s.png" % n)
