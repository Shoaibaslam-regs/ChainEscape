"""Builds the place padlocks (1, 2, 3) with the tier badge renderer.
make.py OUT_DIR SIZE SPP -> OUT_DIR/*.png ; kinds 0-2 ranking, 3-5 my tier."""
import os, re, subprocess, sys
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__)); tb = os.path.join(here, "../tier_badges")
out, size, spp = os.path.abspath(sys.argv[1]), sys.argv[2], sys.argv[3]
s = open(tb + "/badge.cpp").read()
scene = r'''
static std::vector<float> TX;static const int TN=384;
// the words come as three black and white pictures covering -0.6..0.6; turned into distances
static void init(){std::vector<unsigned char> m(TN*TN);FILE*f=fopen("TEXTPATH","rb");fseek(f,(long)(T%3)*TN*TN,SEEK_SET);if(fread(m.data(),1,TN*TN,f)!=(size_t)TN*TN)exit(3);fclose(f);TX.assign(TN*TN,0);const int K=36;
#pragma omp parallel for
 for(int y=0;y<TN;y++)for(int x=0;x<TN;x++){bool in=m[y*TN+x]>127;F b=K;for(int j=std::max(0,y-K);j<std::min(TN,y+K+1);j++)for(int i=std::max(0,x-K);i<std::min(TN,x+K+1);i++)if((m[j*TN+i]>127)!=in)b=std::min(b,H(i-x,j-y));F e=m[y*TN+x]/255.f-.5f;TX[y*TN+x]=(b<1.5f?-e:(in?-(b-.5f):b-.5f))*1.2f/TN;}
 for(int k=0;k<5;k++){std::vector<float> q=TX;for(int y=1;y<TN-1;y++)for(int x=1;x<TN-1;x++){F a=0;for(int j=-1;j<2;j++)for(int i=-1;i<2;i++)a+=q[(y+j)*TN+x+i];TX[y*TN+x]=a/9;}}}
static F digit(F x,F y){F u=cl((x/1.2f+.5f)*TN-.5f,0,TN-1.01f),v=cl((.5f-y/1.2f)*TN-.5f,0,TN-1.01f);int i=u,j=v;F a=u-i,b=v-j;auto g=[&](int p,int q){return TX[q*TN+p];};return mx(mx(g(i,j),g(i+1,j),a),mx(g(i,j+1),g(i+1,j+1),a),b);}
static D mapd(V p){D d={1e9,0};F ax=fabsf(p.x),az=fabsf(p.z);const F cy=-.20f;
 // body: round, like a medal
 F s=H(p.x*.97f,p.y-cy)-.56f;
 const F rw=.048f;F rim=std::max(std::max(s,-(s+2*rw)),(p.z+.80f*fabsf(s+rw)-.270f)*.74f);rim=std::max(rim,-.20f-p.z);U(d,rim,RIMM);
 F s2=s+2*rw+.015f;F fz=.120f+.05f*(1-cl((p.x*p.x+(p.y-cy)*(p.y-cy))*3,0,1));F fl=std::max(s2-.02f,(p.z-fz)*.95f);fl=std::max(fl,-.20f-p.z);U(d,fl,FIELD);
 F g=digit(p.x,p.y-cy);F n=std::max(g,(p.z+.8f*std::max(g+.022f,0.f)-fz-.065f)*.78f);n=std::max(n,-p.z);U(d,n,TRIM);
 // shackle and its two collars
 F y0=.44f;F r=p.y>y0?H(p.x,p.y-y0):ax;F sh=H(r-.275f,p.z)-.080f;sh=std::max(sh,.20f-p.y);U(d,sh,WING);
 F co=std::max(H(ax-.275f,p.z)-.125f,fabsf(p.y-.315f)-.050f);U(d,co-.008f,RIMM);
 return d;}
'''
def words():
    """1st, 2nd, 3rd: a big number with a small raised ending."""
    from PIL import ImageDraw, ImageFont
    n, k, data = 384, 4, b""
    px = n * k / 1.2
    def font(size):
        f = ImageFont.truetype(os.path.join(here, "../../assets/fonts/Cairo-Variable.ttf"), int(size * px))
        f.set_variation_by_axes([0, 900] if f.get_variation_axes()[0]["maximum"] < 100 else [900, 0])
        return f
    for a, b, k1, k2 in (("1", "st", .78, .44), ("2", "nd", .72, .385), ("3", "rd", .74, .42)):
        big, small = font(k1), font(k2)
        im = Image.new("L", (n * k, n * k)); d = ImageDraw.Draw(im)
        A, B = d.textbbox((0, 0), a, font=big), d.textbbox((0, 0), b, font=small)
        gap = .012 * px; w = A[2] - A[0] + gap + B[2] - B[0]; x = (n * k - w) / 2; y = (n * k - (A[3] - A[1])) / 2
        d.text((x - A[0], y - A[1]), a, font=big, fill=255)
        d.text((x + A[2] - A[0] + gap - B[0], y - B[1]), b, font=small, fill=255)
        print(a + b, "width", round(w / px, 2), "height", round((A[3] - A[1]) / px, 2))
        data += im.resize((n, n), Image.BOX).tobytes()
    return data
os.makedirs(out, exist_ok=True); open(out + "/text.bin", "wb").write(words())
scene = scene.replace("TEXTPATH", out + "/text.bin")
a = s.index("static void init(){"); b = s.index("static V nrm(V p)")
s = s[:a] + scene + s[b:]
G, Si, Br = "V(.92f,.56f,.15f)", "V(.86f,.88f,.93f)", "V(.84f,.44f,.21f)"
def table(name, vals):
    global s
    s = re.sub(r"static const V %s\[6\]=\{.*?\};" % name, "static const V %s[6]={%s};" % (name, ",".join(vals)), s)
table("rim", [G, G, G, G, Si, Br]); table("wng", [G, G, G, G, Si, Br])
table("trm", ["V(1.0f,.88f,.60f)"] * 4 + ["V(.97f,.98f,1.0f)", "V(1.0f,.80f,.62f)"])
table("fld", ["V(.62f,.012f,.030f)", "V(.20f,.035f,.46f)", "V(.010f,.36f,.44f)", "V(.50f,.19f,.015f)", "V(.15f,.19f,.28f)", "V(.26f,.085f,.028f)"])
s = s.replace("*1.42f", "*1.0f")
os.makedirs(out, exist_ok=True); src = out + "/lock.cpp"; open(src, "w").write(s)
subprocess.check_call(["g++", "-Ofast", "-march=native", "-fopenmp", src, "-o", out + "/lock"])
for i, n in enumerate(["ranking_1", "ranking_2", "ranking_3", "tier_1", "tier_2", "tier_3"]):
    subprocess.check_call([out + "/lock", str(i), size, spp, out + "/a.raw"])
    subprocess.check_call([sys.executable, tb + "/png.py", size, out + "/a.raw", out + "/a.png"])
    im = Image.open(out + "/a.png"); im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()); im.save(out + "/%s.png" % n)
