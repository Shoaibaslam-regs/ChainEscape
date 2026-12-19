// Cloth banners: every banner is a net of points joined by threads, hanging
// by two chains from the bar. Lengths are in the design's pixels (390 wide).
{
const $=id=>document.getElementById(id),phone=$('phone'),chains=$('chains'),sheet=$('cloth'),pen=chains.getContext('2d');
const gl=sheet.getContext('webgl',{alpha:true,premultipliedAlpha:true,antialias:true});
const VIEW_H=560,BAR_Y=169,CHAIN=11,EYE=700;
const COLS=15,ROWS=31,STEP=1/600,GRAVITY=1500;
// air: how fast the movement dies. poke: the push of a tap. bend: how soft the folds are.
const MODES={soft:{air:2.3,poke:330,bend:2.5e-4,free:.8},smooth:{air:1.35,poke:520,bend:5e-4,free:1},playful:{air:.75,poke:800,bend:9e-4,free:1.5}};
let mode=MODES.smooth;

function makeBanner(picture,cx,w,h,word){
 const n=COLS*ROWS,b={cx,w,h,word,n,p:new Float64Array(n*3),v:new Float64Array(n*3),q:new Float64Array(n*3),awake:0,since:0,rest:null,grab:null,rings:[]};
 const at=(c,r)=>r*COLS+c,dx=w/(COLS-1),dy=h/(ROWS-1);
 for(let r=0;r<ROWS;r++)for(let c=0;c<COLS;c++){const i=at(c,r)*3,u=c/(COLS-1),s=r/(ROWS-1);
  b.p[i]=cx-w/2+c*dx;b.p[i+1]=BAR_Y+CHAIN-2+r*dy;b.p[i+2]=3.5*Math.sin(u*Math.PI*3+s*1.4)*s;}
 // threads: [from, to, length, softness]; the top hem is stiff, like a rod inside
 const t=[];const tie=(a,c,len,soft)=>t.push(a,c,len,soft);
 for(let r=0;r<ROWS;r++)for(let c=0;c<COLS;c++){
  if(c+1<COLS)tie(at(c,r),at(c+1,r),dx,0);
  if(r+1<ROWS)tie(at(c,r),at(c,r+1),dy,0);
  if(c+1<COLS&&r+1<ROWS){const d=Math.hypot(dx,dy);tie(at(c,r),at(c+1,r+1),d,4e-5);tie(at(c+1,r),at(c,r+1),d,4e-5);}
  if(c+2<COLS)tie(at(c,r),at(c+2,r),dx*2,r===0?0:-1);
  if(r+2<ROWS)tie(at(c,r),at(c,r+2),dy*2,-1);}
 tie(at(0,0),at(COLS-1,0),w,0);tie(at(0,0),at(COLS>>1,0),dx*(COLS>>1),0);
 b.ties=new Float64Array(t);
 for(const c of [2,COLS-3])b.rings.push({i:at(c,0),x:b.p[at(c,0)*3],y:BAR_Y});
 // what WebGL draws
 b.data=new Float32Array(n*8);b.buffer=gl.createBuffer();
 const idx=[];for(let r=0;r+1<ROWS;r++)for(let c=0;c+1<COLS;c++){const i=at(c,r);idx.push(i,i+1,i+COLS,i+1,i+COLS+1,i+COLS);}
 b.count=idx.length;b.index=gl.createBuffer();gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,b.index);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint16Array(idx),gl.STATIC_DRAW);
 b.texture=null;const image=new Image();image.onload=()=>{
  b.texture=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,b.texture);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);
  gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);
  for(const [k,x] of [[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE],[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR]])gl.texParameteri(gl.TEXTURE_2D,k,x);
  wake(b);};image.src=picture;
 return b;
}

// The cloth remembers its straight shape. For a moment after a touch it moves
// freely; then the memory grows; near the end the threads give a little, so a stuck fold opens too.
const FREE=.45,GROW=2.2,MEMORY=170;
function step(b){
 const {p,v,q,n,ties,rest}=b,dt=STEP,rate=1/(dt*dt);
 b.since=b.grab?0:b.since+dt;
 const g=rest?Math.min(Math.max((b.since-FREE)/(GROW*mode.free),0),1):0,late=Math.max((g-.55)/.45,0),pull=MEMORY*g*g+900*late*late,give=2.5e-4*late*late,air=Math.exp(-(mode.air+Math.sqrt(pull)*.5)*dt);
 if(pull)for(let i=0;i<n*3;i++)v[i]+=(rest[i]-p[i])*pull*dt;
 for(let i=0;i<n*3;i+=3){v[i]*=air;v[i+1]=v[i+1]*air+GRAVITY*dt;v[i+2]*=air;
  q[i]=p[i];q[i+1]=p[i+1];q[i+2]=p[i+2];p[i]+=v[i]*dt;p[i+1]+=v[i+1]*dt;p[i+2]+=v[i+2]*dt;}
 for(let k=0;k<ties.length;k+=4){
  const a=ties[k]*3,c=ties[k+1]*3,soft=ties[k+3]<0?mode.bend:ties[k+3];
  const x=p[c]-p[a],y=p[c+1]-p[a+1],z=p[c+2]-p[a+2],d=Math.sqrt(x*x+y*y+z*z)||1e-6,m=(d-ties[k+2])/d/(2+(soft+give)*rate);
  p[a]+=x*m;p[a+1]+=y*m;p[a+2]+=z*m;p[c]-=x*m;p[c+1]-=y*m;p[c+2]-=z*m;}
 // the chains: a ring may not leave its fixed point on the bar
 for(const o of b.rings){const i=o.i*3,x=p[i]-o.x,y=p[i+1]-o.y,z=p[i+2],d=Math.sqrt(x*x+y*y+z*z);if(d>CHAIN){const m=CHAIN/d;p[i]=o.x+x*m;p[i+1]=o.y+y*m;p[i+2]=z*m;}}
 // the finger holds a small soft patch
 if(b.grab)for(const g of b.grab.points){const i=g.i*3,m=g.hold;p[i]+=(b.grab.x+g.x-p[i])*m;p[i+1]+=(b.grab.y+g.y-p[i+1])*m;p[i+2]+=(16-p[i+2])*m*.5;}
 // just after letting go nothing may shoot away: it falls back, it does not snap
 const top=b.rest&&b.since<.35&&!b.poked?430:3000;
 let fast=0;for(let i=0;i<n*3;i++){v[i]=Math.max(-top,Math.min(top,(p[i]-q[i])/dt));const s=Math.abs(v[i]);if(s>fast)fast=s;}
 b.fast=fast;
}

// A poke: the cloth is pushed in where the finger lands, and waves run out from there.
function poke(b,x,y,size=1){
 for(let i=0;i<b.n;i++){const k=i*3,dx=b.p[k]-x,dy=b.p[k+1]-y,near=Math.exp(-(dx*dx+dy*dy)/(2*34*34));
  b.v[k+2]-=mode.poke*1.15*near*size;b.v[k]+=mode.poke*.42*(x<b.cx?1:-1)*near*size;b.v[k+1]-=mode.poke*.12*near*size;}
 b.since=0;b.poked=true;wake(b);
}
function gust(b,side,size=1){for(let i=0;i<b.n;i++){const k=i*3,s=Math.floor(i/COLS)/(ROWS-1),u=(i%COLS)/(COLS-1);b.v[k]+=side*mode.poke*.2*s*size;b.v[k+2]+=mode.poke*.26*s*Math.sin(u*6+s*4)*size;}b.since=0;b.poked=true;wake(b);}

const shader=(type,text)=>{const s=gl.createShader(type);gl.shaderSource(s,text);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s));return s;};
const program=gl.createProgram();
gl.attachShader(program,shader(gl.VERTEX_SHADER,`attribute vec3 pos;attribute vec2 uv;attribute vec3 nor;uniform vec3 view;varying vec2 t;varying vec3 n;
void main(){float k=view.z/(view.z-pos.z);vec2 c=view.xy*vec2(.5,.42);vec2 s=c+(pos.xy-c)*k;gl_Position=vec4(s.x/view.x*2.-1.,1.-s.y/view.y*2.,-pos.z/400.,1.);t=uv;n=nor;}`));
gl.attachShader(program,shader(gl.FRAGMENT_SHADER,`precision mediump float;uniform sampler2D art;varying vec2 t;varying vec3 n;
void main(){vec4 c=texture2D(art,t);if(c.a<.04)discard;vec3 m=normalize(n);if(m.z<0.)m=-m;
 vec3 sun=normalize(vec3(-.55,-.38,.74));float lit=dot(m,sun)/.74;float shade=clamp(mix(1.,lit,.85),.42,1.22);
 float satin=pow(max(dot(m,normalize(vec3(-.42,-.2,.88))),0.),22.);float flat0=pow(.88,22.);
 vec3 k=c.rgb*shade+c.a*vec3(1.,.96,.86)*max(satin-flat0*1.6,0.)*.2;gl_FragColor=vec4(min(k,vec3(c.a)),c.a);}`));
gl.linkProgram(program);gl.useProgram(program);
const A=n=>gl.getAttribLocation(program,n),U=n=>gl.getUniformLocation(program,n),aPos=A('pos'),aUv=A('uv'),aNor=A('nor'),uView=U('view');
for(const a of [aPos,aUv,aNor])gl.enableVertexAttribArray(a);
gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);

const banners=[makeBanner(PICTURES.b2,76,108,238,'second'),makeBanner(PICTURES.b3,314,108,224,'third'),makeBanner(PICTURES.b1,195,120,258,'first')];
let order=[...banners],running=false,last=0,spare=0,scale=1;

function upload(b){
 const {p,data}=b;
 for(let r=0;r<ROWS;r++)for(let c=0;c<COLS;c++){
  const i=r*COLS+c,k=i*3,l=(c?i-1:i)*3,e=(c+1<COLS?i+1:i)*3,o=(r?i-COLS:i)*3,u=(r+1<ROWS?i+COLS:i)*3,d=i*8;
  const ax=p[e]-p[l],ay=p[e+1]-p[l+1],az=p[e+2]-p[l+2],bx=p[u]-p[o],by=p[u+1]-p[o+1],bz=p[u+2]-p[o+2];
  data[d]=p[k];data[d+1]=p[k+1];data[d+2]=p[k+2];data[d+3]=c/(COLS-1);data[d+4]=r/(ROWS-1);
  data[d+5]=ay*bz-az*by;data[d+6]=az*bx-ax*bz;data[d+7]=ax*by-ay*bx;
  const m=Math.hypot(data[d+5],data[d+6],data[d+7])||1;data[d+5]/=m;data[d+6]/=m;data[d+7]/=m;}
 gl.bindBuffer(gl.ARRAY_BUFFER,b.buffer);gl.bufferData(gl.ARRAY_BUFFER,data,gl.DYNAMIC_DRAW);
}
function link(x1,y1,x2,y2,color){const len=Math.hypot(x2-x1,y2-y1);pen.save();pen.translate((x1+x2)/2,(y1+y2)/2);pen.rotate(Math.atan2(y2-y1,x2-x1)-Math.PI/2);pen.strokeStyle=color;pen.lineWidth=2;pen.beginPath();pen.roundRect(-2.6,-len/2-1.5,5.2,len+3,2.6);pen.stroke();pen.restore();}
function draw(){
 pen.setTransform(scale,0,0,scale,0,0);pen.clearRect(0,0,390,VIEW_H);
 gl.viewport(0,0,sheet.width,sheet.height);gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.uniform3f(uView,390,VIEW_H,EYE);
 for(const b of order){if(!b.texture)continue;
  for(const o of b.rings){const i=o.i*3,x=b.p[i],y=b.p[i+1]+5,mx=(o.x+x)/2,my=(o.y+y)/2;link(o.x,o.y,mx,my,'#E8B04A');link(mx,my,x,y,'#C98A1E');}
  upload(b);gl.clear(gl.DEPTH_BUFFER_BIT);gl.bindTexture(gl.TEXTURE_2D,b.texture);gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,b.index);
  gl.vertexAttribPointer(aPos,3,gl.FLOAT,false,32,0);gl.vertexAttribPointer(aUv,2,gl.FLOAT,false,32,12);gl.vertexAttribPointer(aNor,3,gl.FLOAT,false,32,20);
  gl.drawElements(gl.TRIANGLES,b.count,gl.UNSIGNED_SHORT,0);}
}
// Banners that have come to rest are not worked out any more; with all at rest nothing runs.
function advance(){for(const b of banners)if(b.awake>0||b.grab){step(b);if(b.fast>2.5||(b.rest&&b.since<FREE+GROW*mode.free))b.awake=.4;else b.awake-=STEP;}}
function frame(now){
 spare+=Math.min((now-last)/1000,.034);last=now;while(spare>=STEP){advance();spare-=STEP;}
 draw();if(banners.some(b=>b.awake>0||b.grab))requestAnimationFrame(frame);else running=false;
}
function wake(b){b.awake=Math.max(b.awake,.4);if(!running){running=true;last=performance.now();spare=0;requestAnimationFrame(frame);}}

const place=e=>{const r=phone.getBoundingClientRect();return [(e.clientX-r.left)*390/r.width,(e.clientY-r.top)*390/r.width];};
for(const b of [banners[2],banners[0],banners[1]]){
 const g=document.createElement('button');g.className='grab';g.setAttribute('aria-label',`Poke the ${b.word} place banner`);
 g.style.cssText=`left:${(b.cx-b.w/2)/3.9}%;top:${(BAR_Y+CHAIN)/8.44}%;width:${b.w/3.9}%;height:${b.h/8.44}%`;
 let from=null;
 g.addEventListener('pointerdown',e=>{if(e.button)return;try{g.setPointerCapture(e.pointerId);}catch{}const [x,y]=place(e);from={x,y,moved:0};});
 g.addEventListener('pointermove',e=>{if(!from)return;const [x,y]=place(e);from.moved=Math.max(from.moved,Math.hypot(x-from.x,y-from.y));if(from.moved<4)return;
  if(!b.grab){b.poked=false;b.grab={points:[]};for(let i=0;i<b.n;i++){const dx=b.p[i*3]-from.x,dy=b.p[i*3+1]-from.y,d=Math.hypot(dx,dy);if(d<24)b.grab.points.push({i,x:dx,y:dy,hold:.09*(1-d/24)+.006});}order=[...banners.filter(o=>o!==b),b];}
  const dx=x-from.x,dy=y-from.y,d=Math.hypot(dx,dy)||1,reach=95*Math.tanh(d/95);b.grab.x=from.x+dx/d*reach;const ry=dy/d*reach;b.grab.y=from.y+(ry>0?12*Math.tanh(ry/30):ry);wake(b);});
 const drop=e=>{if(!from)return;const tap=from.moved<4&&e.type==='pointerup',{x,y}=from;from=null;b.grab=null;if(tap)poke(b,x,y);else wake(b);};
 for(const end of ['pointerup','pointercancel','lostpointercapture'])g.addEventListener(end,drop);
 g.addEventListener('keydown',e=>{if((e.key==='Enter'||e.key===' ')&&!e.repeat){e.preventDefault();poke(b,b.cx-20,BAR_Y+b.h*.6);}});
 phone.append(g);
}
for(const name of Object.keys(MODES))$(name).addEventListener('click',()=>{mode=MODES[name];for(const n of Object.keys(MODES))$(n).setAttribute('aria-pressed',n===name);gust(banners[2],1);});
const fit=new ResizeObserver(()=>{const w=phone.clientWidth,d=Math.min(devicePixelRatio||1,3);for(const c of [chains,sheet]){c.width=Math.round(w*d);c.height=Math.round(w*d*VIEW_H/390);}scale=chains.width/390;draw();});
fit.observe(phone);
for(let i=0;i<600;i++)for(const b of banners)step(b);      // let the cloth hang before the first picture
for(const b of banners)b.rest=b.p.slice();
if(!matchMedia('(prefers-reduced-motion: reduce)').matches)setTimeout(()=>banners.forEach((b,i)=>gust(b,i===1?-1:1,.7)),500);
globalThis.cloth={banners,poke,gust,step,advance,draw,set:m=>mode=MODES[m]};
}
