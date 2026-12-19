import wave, array, os, subprocess, sys
R=44100; CYCLE=2.8; START=.6; RUNS=3
for n,k in enumerate(("butterfly","phoenix","eclipse","inferno"),1):
    mix=[0]*(int(CYCLE*RUNS*R)*2)
    parts=["lock"] if k=="eclipse" else ["chain","lock"]
    for p in parts:
        w=wave.open(f"v7/{k}_{p}.wav"); d=array.array("h",w.readframes(w.getnframes()))
        for r in range(RUNS):
            o=int((r*CYCLE+START)*R)*2
            for i,v in enumerate(d):
                if o+i<len(mix): mix[o+i]+=v
    pk=max(map(abs,mix)); g=min(1,30000/pk); print(k,"peak",round(pk/32768,2))
    with wave.open(f"film/{k}.wav","wb") as f: f.setnchannels(2);f.setsampwidth(2);f.setframerate(R);f.writeframes(array.array("h",(int(v*g) for v in mix)).tobytes())
    os.makedirs(f"film/{k}_all",exist_ok=True)
    for i in range(168*RUNS):
        q=f"film/{k}_all/{i:04d}.png"
        if not os.path.lexists(q): os.symlink(os.path.abspath(f"film/{k}/{i%168:03d}.png"),q)
    out=f"film/{("Butterfly","Phoenix","Eclipse","Inferno")[n-1]}_premium.webm"
    subprocess.run(["gst-launch-1.0","-q","webmmux","name=m","!","filesink",f"location={out}","multifilesrc",f"location=film/{k}_all/%04d.png","index=0",f"stop-index={168*RUNS-1}","caps=image/png,framerate=60/1","!","pngdec","!","videoconvert","!","video/x-raw,format=I420","!","vp8enc","target-bitrate=5000000","deadline=20000","cpu-used=4","threads=4","keyframe-max-dist=60","!","queue","max-size-time=0","max-size-bytes=0","max-size-buffers=0","!","m.","filesrc",f"location=film/{k}.wav","!","wavparse","!","audioconvert","!","vorbisenc","quality=0.7","!","queue","max-size-time=0","max-size-bytes=0","max-size-buffers=0","!","m."],check=True)
    print(out,os.path.getsize(out)//1024,"KB"); sys.stdout.flush()
