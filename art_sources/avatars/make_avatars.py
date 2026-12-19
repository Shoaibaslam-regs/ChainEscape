import os
S=os.path.join(os.path.dirname(os.path.abspath(__file__)),'svg','')
INK='#2A1E2B'
def P(d,f,x=''): return f'<path d="{d}" fill="{f}" {x}/>'
def L(d,c,w,x=''): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {x}/>'
def E(x,y,a,b,f,k=''): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{f}" {k}/>'
def G(n,*c): return f'<g id="{n}">'+''.join(c)+'</g>'
def DN(n,*c): return f'<g id="{n}" transform="translate(0 28)">'+''.join(c)+'</g>'
def mir(s): return f'<g transform="translate(512 0) scale(-1 1)">{s}</g>'
HEADS={ # forehead, cheek, jaw
'round':'M170 222C168 96 344 96 342 222C344 292 312 338 256 338C200 338 168 292 170 222Z',
'oval':'M174 218C172 96 340 96 338 218C340 286 306 344 256 344C206 344 172 286 174 218Z',
'square':'M171 216C169 98 343 98 341 216L339 268C334 314 296 342 256 342C216 342 178 314 173 268Z',
'heart':'M168 214C166 96 346 96 344 214C344 278 298 346 256 346C214 346 168 278 168 214Z'}
def eye(x,c,style,flip):
    # x centre; drawn for the left eye, mirrored for the right
    y=240
    if style=='wink': e=L('M%d 243Q%d 229 %d 243'%(x-19,x,x+19),INK,7)
    elif style=='happy': e=L('M%d 247Q%d 224 %d 247'%(x-18,x,x+18),INK,7)
    else:
        h={'calm':15,'open':18,'sharp':13}[style]
        o=x+(-19) ; i=x+18
        up=(y-h*1.15); lo=(y+h*1.05); oy=y-(4 if style=='sharp' else 0); iy=y+3
        w=f'M{o} {oy}C{o+6} {up} {i-8} {up-1} {i} {iy}C{i-6} {lo} {o+8} {lo} {o} {oy}Z'
        cid=f'e{x}{style}'
        e=f'<clipPath id="{cid}"><path d="{w}"/></clipPath>'+P(w,'#FFFFFF')+f'<g clip-path="url(#{cid})">'+E(x+1,y-1,11.5,12.5,c)+E(x+1,y-1,6,7,INK)+E(x-3,y-6,3.4,3.4,'#FFFFFF')+'</g>'
        e+=L(f'M{o} {oy}C{o+6} {up} {i-8} {up-1} {i} {iy}',INK,6)
    return e
def eyes(c,style='calm',right=None,lash=False):
    l=eye(217,c,style,0); 
    if lash: l+=L('M199 238L190 231',INK,4.5)
    r=eye(217,c,right or style,1)
    if lash: r+=L('M199 238L190 231',INK,4.5)
    r=r.replace('id="e','id="r').replace('url(#e','url(#r')
    # keep the highlight on the same side in both eyes
    r=r.replace('cx="214" cy="234"','cx="222" cy="234"')
    return G('Eyes',l,mir(r))
def brows(c,k='soft',w=9):
    d={'soft':'M194 208Q214 195 238 205','flat':'M194 204Q214 198 238 204','sharp':'M192 197Q214 198 239 212','up':'M194 202Q214 186 238 199','thin':'M196 207Q214 197 236 206'}[k]
    return G('Brows',L(d,c,w),mir(L(d,c,w)))
def mouth(k,sk):
    d=sk[2]
    return G('Mouth',{'smile':L('M228 294Q256 316 284 294',d,6.5),'small':L('M238 298Q256 310 274 298',d,6.5),
    'smirk':L('M234 302Q262 308 284 290',d,6.5)+L('M284 290L289 285',d,5),
    'grin':P('M222 286Q256 294 290 286C290 316 274 328 256 328C238 328 222 316 222 286Z','#7A2230')+P('M226 288Q256 295 286 288L284 300Q256 307 228 300Z','#FFFFFF')+P('M238 322C244 311 268 311 274 322C268 330 244 330 238 322Z','#F0727E'),
    'teeth':P('M226 290Q256 298 286 290C283 310 270 317 256 317C242 317 229 310 226 290Z','#FFFFFF')+L('M226 290Q256 298 286 290C283 310 270 317 256 317C242 317 229 310 226 290Z',d,5),
    'lips':P('M232 296C242 288 250 290 256 293C262 290 270 288 280 296C272 310 264 314 256 314C248 314 240 310 232 296Z',sk[3])+L('M234 296Q256 303 278 296',d,3.5)}[k])
def nose(sk,k=0): return G('Nose',L(['M249 270Q257 279 265 270','M251 252Q246 270 256 273Q262 274 265 270','M244 270Q256 282 268 270'][k],sk[1],6))
# skin: base, shade, line, lip
A=('#F9D3B4','#E9AE8A','#A34B3F','#E0707A'); B=('#F0BD90','#D9966A','#8E3F32','#D4636A'); C=('#D99A68','#B97746','#74301F','#B94D4F')
D=('#A9683F','#864B29','#4F1F14','#A84448'); F=('#7B4628','#5B301A','#34120C','#A33F48'); H=('#FBDcC6','#EDB99D','#A8504A','#E27681')
def cheeks(c,o=.45): return G('Cheeks',E(198,278,15,9,c,f'opacity="{o}"'),E(314,278,15,9,c,f'opacity="{o}"'))
def freckles(c): return G('Freckles',*[E(x,y,2.6,2.6,c) for x,y in((192,270),(204,266),(200,277),(212,274),(320,270),(308,266),(312,277),(300,274))])
def neck(sk): return G('Neck',P('M222 300H290V392C290 426 222 426 222 392Z',sk[0]),P('M222 340C236 374 276 378 290 350V372C276 400 236 396 222 368Z',sk[1]))
def ears(sk): return G('Ears',*[E(x,250,20,25,sk[0])+L(d,sk[1],5) for x,d in((168,'M161 242Q172 246 168 260'),(344,'M351 242Q340 246 344 260'))])
def head(sk,shape,hair=None):
    d=HEADS[shape]; s=P(d,sk[0])
    if hair: s+=f'<clipPath id="hd"><path d="{d}"/></clipPath><g clip-path="url(#hd)"><path d="{hair}" fill="{sk[1]}" opacity=".75" transform="translate(0 10)"/></g>'
    return G('Head',s)
BODY='M30 520C34 440 92 412 186 392H326C420 412 478 440 482 520Z'
def hoodie(c,d,l,string='#FFFFFF',tee=None):
    back=G('Hood back',P('M140 404C136 338 196 326 256 326C316 326 376 338 372 404C350 446 300 462 256 468C212 462 162 446 140 404Z',c),P('M176 396C176 356 214 348 256 348C298 348 336 356 336 396C320 430 290 440 256 444C222 440 192 430 176 396Z',d))
    fr=G('Hoodie',P(BODY,c),P('M92 520C92 486 98 466 108 448C116 470 118 496 116 520Z',d),P('M420 520C420 486 414 466 404 448C396 470 394 496 396 520Z',d))
    lip=G('Hood front',P('M138 388C142 372 158 368 176 380C196 416 226 434 256 440C286 434 316 416 336 380C354 368 370 372 374 388C372 440 306 470 256 482C206 470 140 440 138 388Z',c),L('M150 408C168 448 214 468 256 480C298 468 344 448 362 408',d,6),
      L('M222 452V496',string,8),L('M290 452V496',string,8))
    return fr+back,(P('M214 396C226 430 286 430 298 396L310 412C290 440 270 446 256 448C242 446 222 440 202 412Z',tee) if tee else '')+lip
def jacket(c,d,tee,rib,sleeve=None):
    b=G('Jacket',P(BODY,c),(P('M30 520C34 452 70 424 124 408C106 446 102 486 104 520Z',sleeve)+P('M482 520C478 452 442 424 388 408C406 446 410 486 408 520Z',sleeve)) if sleeve else P('M92 520C92 486 98 466 108 448C116 470 118 496 116 520Z',d)+P('M420 520C420 486 414 466 404 448C396 470 394 496 396 520Z',d),
      P('M196 392H316L296 520H216Z',tee))
    f=G('Collar',P('M190 380C176 384 168 392 166 404C186 440 206 470 214 520H232C230 470 214 420 204 388Z',rib),P('M322 380C336 384 344 392 346 404C326 440 306 470 298 520H280C282 470 298 420 308 388Z',rib))
    return b,G('Tee neck',L('M214 400Q256 440 298 400',d if tee!='#FFFFFF' else '#D9DEE8',7))+f
def dress(sk,c,d,l):
    b=G('Dress',P('M66 520C70 446 118 414 190 394H322C394 414 442 446 446 520Z',sk[0]),P('M150 520C148 470 158 440 176 424C196 462 316 462 336 424C354 440 364 470 362 520Z',c),
     P('M54 512C40 452 84 410 136 408C176 408 190 440 178 480C168 512 120 520 54 512Z',c),P('M458 512C472 452 428 410 376 408C336 408 322 440 334 480C344 512 392 520 458 512Z',c),
     L('M92 440C82 462 82 484 86 502',d,6),L('M130 426C118 452 118 480 124 506',d,6),L('M420 440C430 462 430 484 426 502',d,6),L('M382 426C394 452 394 480 388 506',d,6),L('M178 428C198 464 314 464 334 428',l,7))
    return b,''
def glasses(c,w=7,r=31,fill='none',fo=1): return G('Glasses',*[f'<circle cx="{x}" cy="242" r="{r}" fill="{fill}" fill-opacity="{fo}" stroke="{c}" stroke-width="{w}"/>' for x in(216,296)],L(f'M{216+r} 238Q256 230 {296-r} 238',c,w),L(f'M{216-r} 236L170 232',c,w),L(f'M{296+r} 236L342 232',c,w))
def hoop(c): return G('Earrings',*[f'<circle cx="{x}" cy="292" r="15" fill="none" stroke="{c}" stroke-width="6"/>' for x in(166,346)])
def save(n,*layers,tilt=0,s=1.13):
    b=''.join(layers)
    open(S+n+'.svg','w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512" fill="none"><g id="{n}" transform="translate(256 250) scale({s}) translate(-256 -276)">{b}</g></svg>')
def T(a,*c): return f'<g id="Head group" transform="translate(0 28) rotate({a} 256 340)">'+''.join(c)+'</g>'

# 1 red hoodie: messy brown hair, easy smile
h='M168 244C156 226 150 206 152 188L136 180C144 168 150 160 156 152L146 136C160 134 170 130 180 120L178 98C196 104 210 102 226 92L240 74C250 86 264 90 282 86L306 78C306 92 312 102 324 110L350 112C344 124 346 136 354 150L374 160C362 170 360 182 360 194C358 214 352 230 344 244C344 222 340 206 330 190C322 198 312 202 300 204C302 194 300 186 296 178C282 194 262 204 238 206C244 196 246 188 244 178C226 190 206 198 188 200C176 212 170 226 168 244Z'
b,f=hoodie('#E2383F','#AE222E','#F2686B',tee='#FFFFFF')
save('01_boy_red_hoodie',b,neck(B),f,T(-3,ears(B),head(B,'round',h),cheeks('#E88A6A'),eyes('#7A4A22'),brows('#4A2C1C'),nose(B),mouth('smile',B),G('Hair',P(h,'#5B3825'),L('M214 120C206 136 204 148 206 162','#7C5136',7),L('M252 106C244 122 242 138 246 156','#7C5136',7),L('M302 114C296 128 298 146 306 162','#7C5136',7))))
# 2 blue cap backwards, big grin, thumbs up
cap='M160 208C152 128 200 88 256 88C312 88 360 128 352 208C322 186 190 186 160 208Z'
b,f=jacket('#2F66D8','#1F47A3','#FFFFFF','#1F47A3','#F4F6FB')
hand=G('Thumbs up',P('M92 520L100 440H176L180 520Z','#F4F6FB'),P('M96 440H180V458H96Z','#1F47A3'),P('M128 384C122 366 126 344 130 328C134 314 154 316 156 332C158 348 156 362 160 372Z',F[0]),P('M100 386C100 374 108 368 120 368H168C184 368 190 382 182 392C190 400 188 412 180 416C184 426 178 438 164 438H122C106 438 100 428 100 416Z',F[0]),L('M150 392H182',F[1],5),L('M150 415H179',F[1],5),L('M134 372C142 376 148 382 148 392',F[1],5))
save('02_boy_blue_cap_thumbsup',b,neck(F),f,T(4,ears(F),G('Sides',P('M162 200H182C176 214 174 226 174 240H164C158 226 158 212 162 200Z','#4A3438'),P('M350 200H330C336 214 338 226 338 240H348C354 226 354 212 350 200Z','#4A3438')),head(F,'oval',cap),eyes('#3A1E10','happy'),brows('#4A3438','up',10),nose(F,2),mouth('grin',F),G('Cap',P(cap,'#2F66D8'),P('M200 190C202 150 310 150 312 190C290 184 222 184 200 190Z','#4A3438'),L('M200 191C202 150 310 150 312 191','#1F47A3',8),L('M204 186Q256 176 308 186','#F4F6FB',9),L('M256 90V148','#1F47A3',5),E(256,89,9,6,'#1F47A3'))),hand)
# 3 ginger, round glasses, freckles
h='M168 226C152 190 158 132 206 110C256 86 332 98 350 150C358 178 354 204 344 228C342 206 336 192 326 180C290 184 244 176 218 152C212 176 190 196 168 226Z'
b,f=hoodie('#2E9E63','#1E7247','#5FC48C')
save('03_boy_glasses_green',b,neck(H),f,T(0,ears(H),head(H,'oval',h),cheeks('#F0957E'),freckles('#DB9670'),eyes('#3F8A5A','open'),brows('#B4531F','up',8),nose(H,1),mouth('teeth',H),G('Hair',P(h,'#D96C2C'),L('M222 150C226 134 238 122 254 116','#F2955A',7),L('M250 162C262 144 284 134 306 136','#F2955A',7)),glasses('#2B3350',7,32,'#FFFFFF',.12)))
# 4 black hoodie: swept undercut, smirk
h='M176 206C164 160 186 112 236 100C300 84 362 106 366 146C368 168 356 180 342 188C330 170 306 168 282 176C246 188 208 180 190 164C186 178 182 192 176 206Z'
sd=G('Sides',P('M172 170L188 168C182 190 178 214 176 244H168C162 220 162 190 172 170Z','#4A4556'),P('M340 170L324 168C330 190 334 214 336 244H344C350 220 350 190 340 170Z','#4A4556'))
b,f=hoodie('#3B3F4E','#262935','#5A6074','#C9CED9')
save('04_boy_black_hoodie',b,neck(A),f,T(-5,ears(A),head(A,'square',h),sd,eyes('#4A5B78','sharp'),brows('#353140','sharp',10),nose(A,1),mouth('smirk',A),G('Hair',P(h,'#353140'),L('M214 126C246 108 290 106 326 122','#6B6579',8),L('M236 146C264 134 296 134 320 142','#6B6579',7))))
# 5 long wavy black hair, pink bow
bk=DN('Hair back',P('M150 230C130 120 200 82 256 82C312 82 382 120 362 230C364 262 388 282 384 318C380 344 396 362 388 392C374 428 330 432 312 414H200C182 432 138 428 124 392C116 362 132 344 128 318C124 282 148 262 150 230Z','#452D36'))
h='M166 246C156 160 196 112 256 112C316 112 356 160 346 246C340 206 318 170 262 148C236 176 188 190 166 246Z'
b,f=hoodie('#F2709C','#C94A78','#FFA3C1')
save('05_girl_pink_bow',bk,b,neck(D),f,T(-4,head(D,'heart',h),cheeks('#D9675A',.4),eyes('#4B2413','calm',lash=True),brows('#452D36','thin',7),nose(D,2),mouth('lips',D),G('Hair',P(h,'#452D36'),L('M190 172C200 150 218 136 238 132','#865E6E',7)),G('Headband',L('M166 178C184 116 218 98 256 98C294 98 328 116 346 178','#F2709C',15),P('M306 112C284 78 296 62 318 72C332 78 336 94 334 106C350 90 372 88 378 104C384 126 358 138 330 130Z','#FF8FB4'),P('M306 112C284 78 296 62 318 72L326 112Z','#F2709C'),E(325,114,12,12,'#C94A78'))))
# 6 bun, fringe, glasses, peace sign
bk=G('Bun',E(256,74,48,42,'#383242'),L('M226 66C236 48 262 42 282 52','#6E667C',7),L('M222 108Q256 122 290 108','#A678E8',12))
h='M160 262C148 160 194 108 256 108C318 108 364 160 352 262C344 262 338 250 336 224C334 210 330 200 326 192C308 200 204 200 186 192C182 200 178 210 176 224C174 250 168 262 160 262Z'
b,f=hoodie('#A98AF0','#7C5CCB','#CDBBFF')
peace=G('Peace sign',P('M96 520L108 440H172L180 520Z','#A98AF0'),P('M104 436H176V454H104Z','#7C5CCB'),L('M124 392L104 318',A[0],25),L('M152 390L166 314',A[0],25),P('M108 392C108 374 172 370 176 392C180 420 168 440 140 440C114 440 106 420 108 392Z',A[0]),L('M112 412C122 398 146 398 152 412C146 422 130 424 120 420',A[1],5),L('M158 396Q168 402 168 414',A[1],5))
save('06_girl_bun_peace',T(4,bk),b,neck(A),f,T(4,ears(A),head(A,'round',h),cheeks('#F0909A',.5),eyes('#3A2A26','calm','wink',lash=False),nose(A),mouth('smile',A),G('Hair',P(h,'#383242'),L('M196 152C206 138 220 130 236 128','#6E667C',7)),glasses('#C2823C',5.5,32)),peace,s=1.04)
# 7 curls, flower, hoops, yellow dress
cur=[(256,98,58),(196,112,50),(316,112,50),(152,158,48),(360,158,48),(134,216,46),(378,216,46),(144,274,42),(368,274,42),(168,318,34),(344,318,34)]
bk=DN('Curls',E(256,200,112,112,'#472A25'),*[E(x,y,r,r,'#472A25') for x,y,r in cur],*[L(f'M{x-r*.5:.0f} {y-r*.35:.0f}Q{x-r*.1:.0f} {y-r*.8:.0f} {x+r*.4:.0f} {y-r*.5:.0f}','#87574C',6) for x,y,r in cur[:7]])
h='M166 232C160 150 204 118 256 118C308 118 352 150 346 232C342 206 334 192 322 184C312 190 300 184 296 174C286 184 270 182 262 170C252 182 236 184 228 174C220 186 204 190 194 182C180 192 170 208 166 232Z'
fl=G('Flower',*[f'<ellipse cx="172" cy="126" rx="15" ry="23" fill="#FFFFFF" transform="rotate({a} 172 148)"/>' for a in range(0,360,72)],E(172,148,11,11,'#FFC23D'))
b,f=dress(F,'#FFB92E','#DB8E12','#FFE08A')
dots=G('Pattern',*[E(x,y,6,6,'#FFF3CC') for x,y in((216,484),(256,496),(296,484),(106,466),(150,456),(406,466),(362,456),(100,496),(412,496))])
save('07_girl_flower_yellow',bk,b,dots,neck(F),T(3,ears(F),head(F,'heart',h),hoop('#FFC23D'),cheeks('#B4504A',.4),eyes('#2E160C','open',lash=True),brows('#472A25','soft',8),nose(F,2),mouth('teeth',F),G('Hairline',P(h,'#472A25')),fl),s=1.05)
# 8 crown: long straight auburn, centre part
bk=DN('Hair back',P('M148 240C138 124 200 88 256 88C312 88 374 124 364 240L384 440C350 462 320 452 308 430H204C192 452 162 462 128 440Z','#93391F'))
h='M164 290C146 166 192 110 256 110C320 110 366 166 348 290C344 236 320 176 256 138C192 176 168 236 164 290Z'
b,f=dress(H,'#8A5CE0','#6439B4','#E9C35A')
nk=G('Necklace',L('M206 404Q256 462 306 404','#E9B949',6),P('M256 428L270 444L256 464L242 444Z','#E2477A'),P('M256 428L270 444H242Z','#FF86AC'))
cr=G('Crown',P('M196 116L188 62L222 88L256 44L290 88L324 62L316 116C290 104 222 104 196 116Z','#F7C544'),P('M196 116L194 102C222 92 290 92 318 102L316 116C290 104 222 104 196 116Z','#D8942A'),E(256,42,8,8,'#FF86AC'),E(188,60,7,7,'#7FD3FF'),E(324,60,7,7,'#7FD3FF'),P('M256 68L265 80L256 92L247 80Z','#E2477A'))
save('08_girl_princess_crown',bk,b,neck(H),nk,T(0,head(H,'oval',h),cheeks('#F2919A'),eyes('#3C7FB8','calm',lash=True),brows('#93391F','thin',7),nose(H),mouth('lips',H),G('Hair',P(h,'#B84E2A'),L('M184 214C192 180 208 160 228 146','#DC7A4C',7),L('M328 214C320 180 304 160 284 146','#DC7A4C',7)),cr),s=1.06)
# 9 backpack: curly top with faded sides
top=[(196,150,32),(228,126,34),(264,116,36),(300,128,34),(324,154,30),(212,168,26),(246,158,30),(282,158,30),(310,174,22)]
h='M176 186C166 150 190 116 226 106C262 88 322 100 342 136C352 158 346 176 338 188C320 196 300 194 284 186C262 194 236 194 222 188C206 196 190 194 176 186Z'
b,f=jacket('#3C7A4E','#285A38','#F3E9D2','#285A38')
st=G('Backpack straps',*[P('M132 404L166 394C172 432 170 478 164 520H124C134 480 136 440 132 404Z','#C9793A')+L('M130 470H168','#8F4F1E',8),mir(P('M132 404L166 394C172 432 170 478 164 520H124C134 480 136 440 132 404Z','#C9793A')+L('M130 470H168','#8F4F1E',8))])
save('09_boy_backpack_green',b,st,neck(D),f,T(3,ears(D),head(D,'square',h),G('Fade',P('M172 178H190C182 196 178 214 176 236H170C164 214 166 194 172 178Z','#5E3722'),P('M340 178H322C330 196 334 214 336 236H342C348 214 346 194 340 178Z','#5E3722')),eyes('#5A3216','open'),brows('#402C26','flat',10),nose(D,2),mouth('smile',D),G('Curls',*[E(x,y,r,r,'#402C26') for x,y,r in top],*[L(f'M{x-r*.45:.0f} {y-r*.2:.0f}Q{x-r*.05:.0f} {y-r*.8:.0f} {x+r*.45:.0f} {y-r*.3:.0f}','#7D5A4A',5.5) for x,y,r in top[:7]])))
# 10 sunglasses: tall quiff
h='M172 214C160 176 168 150 184 138C176 104 218 70 268 76C324 70 368 98 356 138C354 160 346 188 340 214C338 190 332 176 322 168C286 176 226 178 192 166C182 178 176 194 172 214Z'
b,f=jacket('#4A3B36','#33272A','#FFFFFF','#2A2024')
sg=G('Sunglasses',P('M178 222H248C252 258 238 276 214 276C188 276 176 256 178 222Z','#16181F'),P('M334 222H264C260 258 274 276 298 276C324 276 336 256 334 222Z','#16181F'),L('M170 224H342','#16181F',11),P('M190 232H212L196 258C190 250 188 242 190 232Z','#4E6A9E'),P('M276 232H298L282 258C276 250 274 242 276 232Z','#4E6A9E'))
save('10_boy_sunglasses',b,neck(C),f,T(-4,ears(C),head(C,'square',h),brows('#34303E','flat',10).replace('<g id="Brows">','<g id="Brows" transform="translate(0 -4)">'),nose(C,1),mouth('smirk',C),G('Hair',P(h,'#34303E'),L('M204 140C214 112 244 98 276 102','#696275',8),L('M238 148C252 126 284 118 312 126','#696275',8)),sg))
# 11 pink cap, blonde braids, wink
def braid(x,m=1):
    ys=[318,350,382,412]
    return ''.join(E(x-m*i*5,y,25-i*2.2,21-i,'#F0BE55')+L(f'M{x-m*i*5-13} {y-5}Q{x-m*i*5} {y+9} {x-m*i*5+13} {y-5}','#CF9530',5) for i,y in enumerate(ys))+P(f'M{x-m*20-11} 424H{x-m*20+11}L{x-m*20+15} 456Q{x-m*20} 464 {x-m*20-15} 456Z','#F0BE55')+L(f'M{x-m*20-11} 427H{x-m*20+11}','#F2709C',10)
bk=DN('Hair back',P('M154 250C146 140 200 110 256 110C312 110 366 140 358 250C360 286 350 306 336 318H176C162 306 152 286 154 250Z','#CF9530'))
h='M166 262C156 206 168 180 186 172C226 188 288 188 326 172C344 180 356 206 346 262C340 226 332 206 318 196C292 206 262 204 244 194C228 208 200 212 188 208C176 222 170 240 166 262Z'
b,f=jacket('#F2709C','#C94A78','#FFFFFF','#C94A78','#FFF4F7')
cp=G('Cap',P('M162 180C156 112 204 76 256 76C308 76 356 112 350 180C318 162 194 162 162 180Z','#F2709C'),L('M256 78V160','#C94A78',5),L('M206 92C196 114 192 138 192 164','#C94A78',5),L('M306 92C316 114 320 138 320 164','#C94A78',5),P('M150 186C170 148 342 148 362 186C372 206 350 208 330 200C290 186 222 186 182 200C162 208 140 206 150 186Z','#C94A78'),P('M256 140C240 126 236 112 246 107C252 104 256 110 256 113C256 110 260 104 266 107C276 112 272 126 256 140Z','#FFFFFF'),E(256,76,9,6,'#C94A78'))
save('11_girl_pink_cap_wink',bk,b,neck(A),f,T(5,ears(A),head(A,'heart',h),cheeks('#F0909A',.55),freckles('#E2A27E'),eyes('#3F9A8C','open','wink',lash=True),brows('#B9822A','soft',7),nose(A),mouth('grin',A),G('Hair',P(h,'#F0BE55')),cp),DN('Braids',braid(156),braid(356,-1)))
# 12 high ponytail, side fringe, purple
bk=G('Ponytail',P('M268 96C300 40 384 52 402 120C420 190 388 232 410 290C420 322 404 350 376 356C384 320 350 300 344 250C338 200 344 150 300 128Z','#4A2A20'),L('M330 92C368 110 374 160 368 210C364 250 378 280 388 306','#74483A',8))
h='M164 262C150 168 196 112 256 112C316 112 360 160 348 250C342 214 330 184 306 160C282 190 220 200 190 204C178 220 170 240 164 262Z'
b,f=hoodie('#7B4FD0','#55309E','#A988EC')
save('12_girl_ponytail_purple',T(-4,bk),b,neck(C),f,T(-4,P('M164 262C150 168 196 100 256 100C322 100 366 160 352 262Z','#4A2A20'),ears(C),head(C,'oval',h),hoop('#D9C8FF'),cheeks('#CF6B58',.4),eyes('#5E7A2E','calm',lash=True),brows('#4A2A20','soft',8),nose(C,1),mouth('smile',C),G('Hair',P(h,'#4A2A20'),L('M186 178C198 150 220 134 246 130','#74483A',7),L('M228 176C252 170 274 160 288 146','#74483A',6)),G('Scrunchie',*[E(x,y,17,15,'#A988EC') for x,y in((262,104),(280,112),(296,126))],L('M256 108Q276 108 296 134','#55309E',4))))
