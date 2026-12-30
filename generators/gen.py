# Builds every binary table for HamCom: charset, parallax maps, sprites, music, speech
import re,random,wave,struct
random.seed(64)
import os
html=open('browser-demo.html').read()   # font, pictures and tunes come from the browser demo
FONT=[[int(h[i:i+2],16) for i in (0,2,4,6,8)] for h in re.search(r"FONT='([^']+)'",html)[1].split(' ')]
chars=[bytes(8)]*64
for n,f in enumerate(FONT):
    rows=[]
    for y in range(8):
        b=0
        for x in range(5):
            if y<7 and f[x]>>y&1:b|=(0xC0>>x)
        rows.append(b)
    chars[n]=bytes(rows)
# HUD glyphs live in unused slots: # = full block  $ = empty block  % = lightbulb  & = plaster
def g(*r):return bytes(int(x.replace('.','0').replace('#','1'),2) for x in r)
chars[3]=g('.######.','.######.','.######.','.######.','.######.','.######.','.######.','........')
chars[4]=g('.######.','.#....#.','.#....#.','.#....#.','.#....#.','.#....#.','.######.','........')
chars[5]=g('..####..','.######.','.######.','.######.','..####..','..####..','...##...','........')
chars[6]=g('........','.######.','###..###','##.##.##','###..###','.######.','........','........')
class Img:
    def __init__(s,h):s.h=h;s.p=[[0]*1024 for _ in range(h)]
    def box(s,x,y,w,h,c):
        for j in range(max(0,y),min(s.h,y+h)):
            for i in range(x,x+w):s.p[j][i%1024]=c
    def text(s,t,x,y,c):
        for ch in t:
            for i,v in enumerate(FONT[ord(ch)-32]):
                for b in range(7):
                    if v>>b&1:s.box(x+i,y+b,1,1,c)
            x+=6
sky=Img(32)
for cx in range(0,1024,128):
    for x,y,w in((8,8,28),(60,16,20),(96,4,20)):
        sky.box(cx+x+4,y,w-8,4,3);sky.box(cx+x,y+4,w,4,3);sky.box(cx+x+4,y+8,w-4,2,1)
sc=Img(72)
def bricks(x,y,w,h):
    sc.box(x,y,w,h,1)
    for j in range(y,y+h):
        for i in range(x,x+w):
            if j%8==3 and i%8<3 or j%8==7 and 4<=i%8<7:sc.p[j][i%1024]=2
def win(x,y):sc.box(x,y,8,14,3);sc.box(x+1,y+1,3,5,0);sc.box(x+4,y+1,3,5,0);sc.box(x+1,y+7,3,6,0);sc.box(x+4,y+7,3,6,0)
for base in(0,512):
    B=lambda x,*a:(base+x,*a)
    bricks(base,12,240,58);sc.box(base,8,240,4,2);sc.box(base,8,240,1,3)
    for k in range(3):sc.box(base+40+k*80,0,8,8,1);sc.box(base+40+k*80,0,8,2,2)
    for k in range(15):
        if k not in(6,7,8):win(base+4+k*16,17)
        if k!=7:win(base+4+k*16,41)
    sc.box(base+84,16,72,14,3);sc.text('HAMBLE COMP',base+87,19,2)
    sc.box(base+112,40,16,30,3);sc.box(base+113,41,14,29,2);sc.box(base+120,41,1,29,3);sc.box(base+114,43,4,8,0);sc.box(base+122,43,4,8,0)
    # railings, trees and bike sheds
    for x in range(240,512,4):sc.box(base+x,40,1,30,3)
    sc.box(base+240,44,272,2,3);sc.box(base+240,62,272,2,3)
    for x in(256,484):sc.box(base+x+6,36,4,34,2);sc.box(base+x,12,16,20,2);sc.box(base+x+4,6,8,32,2);sc.box(base+x+4,12,3,4,1);sc.box(base+x+9,22,3,4,1)
    for x in(288,384):
        sc.box(base+x,18,80,6,3);sc.box(base+x,24,80,4,2);sc.box(base+x+4,28,72,42,1)
        for k in range(5):sc.box(base+x+4+k*16,28,4,42,2)
        for k in range(4):
            q=base+x+9+k*16;sc.box(q,54,8,2,3);sc.box(q,56,2,8,2);sc.box(q+2,56,4,8,0);sc.box(q+6,56,2,8,2);sc.box(q+2,48,2,8,3)
sc.box(0,69,1024,3,2)
gr=Img(80);gr.box(0,0,1024,3,2);gr.box(0,3,1024,2,3)
for cx in range(0,1024,32):
    for x,y in((3,14),(17,22),(26,38),(9,46),(21,60),(4,70),(14,30)):gr.box(cx+x,y,2,1,1)
for base in(0,512):
    for k in range(6):
        x=base+60+k*12;gr.box(x,44,12,20,3);gr.box(x+1,45,10,18,0);gr.text(str(k+1),x+4,50,3)
    for x in(200,420):gr.box(base+x+4,52,24,12,1);gr.box(base+x,54,32,8,1);gr.box(base+x+8,55,8,1,3)
    for x in(140,300,380,500-32):
        x+=base;gr.box(x,17,12,4,3);gr.box(x+1,21,10,19,2)
        for k in range(3):gr.box(x+2+k*3,22,1,16,3)
def tiles(im):
    out=[]
    for r in range(im.h//8):
        row=bytearray()
        for c in range(256):
            t=bytes(sum(im.p[r*8+y][c*4+x]<<(6-2*x) for x in range(4)) for y in range(8))
            if t==bytes(8):row.append(0);continue
            if t in chars[64:]:row.append(64+chars[64:].index(t))
            else:chars.append(t);row.append(len(chars)-1)
        out.append(bytes(row))
    return b''.join(out)
maps=tiles(sky)+tiles(sc)+tiles(gr)
print('chars',len(chars));assert len(chars)<=256
open('chars.bin','wb').write(b''.join(chars).ljust(2048,b'\0'));open('maps.bin','wb').write(maps)

# ---- sprites. cells 0 clear 1 black 2 own colour 3 skin
sprs=[]
def add(rows):
    b=bytearray()
    for r in rows:
        v=0
        for c in r:v=v<<2|c
        b+=v.to_bytes(3,'big')
    b=bytes(b)+b'\0'
    if b not in sprs:sprs.append(b)
    return slot(b)
def slot(b):
    i=sprs.index(b);return 64+i if i<128 else 16+i-128
def grid(h=42,w=12):return[[0]*w for _ in range(h)]
def bx(G,x,y,w,h,c):
    for j in range(max(0,y),min(len(G),y+h)):
        for i in range(max(0,x),min(len(G[0]),x+w)):G[j][i]=c
def mir(G):return[r[::-1] for r in G]
POSES='stand walk1 walk2 shove wind block talk hurt duck cheer floor'.split()
def body(hero,pose,baz=False):
    G=grid();D=grid() # G = body, D = blond head overlay (hero only)
    d=14 if pose=='duck' else 0
    top=(0 if hero else 6)+d;ty=top+(12 if hero else 10);ly=(26 if hero else 29)+(9 if d and hero else 6 if d else 0)
    a,w=(3,6) if hero else(2,8)
    if baz:top=1+d;ty=top+10;ly=30 if not d else 36;a,w=1,10
    if pose=='shove':a-=1
    lean={'hurt':-1,'walk2':0}.get(pose,0)
    # legs
    s={'walk1':1,'walk2':-1}.get(pose,0)
    if s==1:bx(G,3,ly,3,42-ly-3,1);bx(G,6,ly,3,42-ly-5,1);bx(G,1,39,4,3,1);bx(G,8,35,3,3,1)
    elif s==-1:bx(G,4,ly,2,42-ly,1);bx(G,6,ly,2,42-ly,1);bx(G,4,39,5,3,1)
    else:bx(G,3,ly,2,42-ly,1);bx(G,7,ly,2,42-ly,1);bx(G,3,39,3,3,1);bx(G,7,39,3,3,1);bx(G,5,ly,2,3,1)
    # torso
    bx(G,a,ty,w,ly-ty,2)
    if hero:bx(G,a+w-3,ty,2,3,3);bx(G,a+w-2,ty+3,1,6,1)
    else:bx(G,a+w-3,ty,2,2,1);bx(G,a,ly-2,w,2,1)
    # head
    H=D if hero else G;hx=4+lean-(1 if pose=='shove' else 0);hh=ty-top
    bx(H,hx,top,5,hh,3);bx(H,hx-(1 if hero else 0),top,6 if hero else 5,3,2 if hero else 1);bx(H,hx-(1 if hero else 0),top+3,2,hh-5,2 if hero else 1)
    if hero:bx(H,hx+4,top+3,1,1,2)
    bx(H,hx+3,top+5,1,2,1)
    if pose in('talk','hurt','cheer','floor'):bx(H,hx+3,top+hh-3,2,2,1)
    else:bx(H,hx+3,top+hh-2,2,1,1)
    if not hero:bx(H,hx+2,top+4,3,1,1)
    if baz:bx(H,hx,top,5,3,3);bx(H,hx,top+1,1,4,1);bx(H,hx,top,4,1,1);bx(H,hx-1,top+4,1,2,3);bx(G,a+3,ly-2,2,1,3)
    # arms
    y=ty+2
    if pose=='shove':bx(G,6,y,4,4,2);bx(G,6,y+4,4,1,1);bx(G,10,y-1,2,6,3)
    elif pose=='wind':bx(G,0,y-2,4,4,2);bx(G,0,y-5,2,4,3);bx(G,1,y+2,4,1,1)
    elif pose=='block':bx(G,9,y-8,2,11,2);bx(G,9,y-12,2,4,3);bx(G,7,y,3,3,2);bx(G,8,y+3,3,1,1)
    elif pose=='talk':bx(G,7,y,3,3,2);bx(G,10,y-7,1,8,3);bx(G,10,y,2,3,3)
    elif pose=='cheer':
        for q in(0,10):bx(G,q,ty-7,2,10,2);bx(G,q,ty-10,2,3,3)
    else:
        o=s*2;bx(G,5+o//2,y,2,9 if not d else 5,2);bx(G,4+o//2,y,1,9 if not d else 5,1);bx(G,5+o//2,y+(9 if not d else 5),2,3,3)
    return G,D
def lying(hero):
    G=grid(21,24);D=grid(21,24)
    bx(G,6,10,9,9,2);bx(G,15,11,8,3,1);bx(G,15,15,8,3,1);bx(G,22,9,2,9,1);bx(G,8,15,5,2,3);bx(G,6,18,9,1,1)
    H=D if hero else G
    bx(H,1,10,5,9,3);bx(H,0,9,3,10,2 if hero else 1);bx(H,3,12,1,2,1)
    return G,D
tabs={k:[] for k in('hh','ht','hb','bt','bb','zt','zb')}
for face in(0,1):
    m=(lambda G:mir(G)) if face else(lambda G:G)
    for pz in POSES+['pad']*5:
        if pz=='pad':[tabs[k].append(0) for k in tabs];continue
        if pz=='floor':
            G,D=lying(True);G,D=m(G),m(D);tabs['hh'].append(add([r[12:] if face else r[:12] for r in D]));tabs['ht'].append(add([r[:12] for r in G]));tabs['hb'].append(add([r[12:] for r in G]))
            G,_=lying(False);G=m(G);tabs['bt'].append(add([r[:12] for r in G]));tabs['bb'].append(add([r[12:] for r in G]));tabs['zt'].append(tabs['bt'][-1]);tabs['zb'].append(tabs['bb'][-1]);continue
        G,D=body(True,pz);G,D=m(G),m(D)
        if pz=='duck': # ducking head sits lower: store the overlay from row 14 down
            tabs['hh'].append(add(D[14:35]))
        else:tabs['hh'].append(add(D[:21]))
        tabs['ht'].append(add(G[:21]));tabs['hb'].append(add(G[21:]))
        G,_=body(False,pz);G=m(G);tabs['bt'].append(add(G[:21]));tabs['bb'].append(add(G[21:]))
        G,_=body(False,pz,True);G=m(G);tabs['zt'].append(add(G[:21]));tabs['zb'].append(add(G[21:]))
ex={}
for n,off in(('ball1',0),('ball2',1)):
    G=grid(21);bx(G,4,12,4,8,2);bx(G,3,14,6,4,2);bx(G,4+off,13+off*3,2,2,1);bx(G,6-off,16-off,2,2,1);ex[n]=add(G)
for n,up in(('kid0',0),('kid1',1)):
    G=grid(21);y=5-4*up;bx(G,4,y,5,8,3);bx(G,4,y,5,2,1);bx(G,4,y,1,5,1);bx(G,5,y+4,1,1,1);bx(G,7,y+4,1,1,1);bx(G,5,y+6,3,1+up,1);bx(G,3,y+8,7,21,2);bx(G,6,y+8,1,4,1)
    if up:bx(G,1,2,2,9,2);bx(G,1,0,2,2,3);bx(G,10,2,2,9,2);bx(G,10,0,2,2,3)
    else:bx(G,2,y+9,1,8,2);bx(G,10,y+9,1,8,2)
    ex[n]=add(G)
for n,ph in(('wheel0',0),('wheel1',1)):
    G=grid(21)
    for y in range(21):
        for x in range(12):
            d=((x-5.5)*2)**2+(y-10)**2
            if d<110:G[y][x]=1
            if d<34:G[y][x]=2
            if d<34 and (abs(y-10)<1.5 or abs(x-5.5)<1)==(ph==0):G[y][x]=1
    ex[n]=add(G)
G=grid(21);bx(G,0,9,12,3,2);ex['dash']=add(G)
for n,k in(('splash0',0),('splash1',1)):
    G=grid(21)
    for i,(x,y) in enumerate(((1,12),(3,7),(5,3),(7,2),(9,6),(11,11),(4,13),(8,12),(6,8))):
        bx(G,x,y+(2 if (i+k)%2 else -2)+2*k,1,4 if (i+k)%3 else 2,2)
    bx(G,2-k,18,8+2*k,2,2);bx(G,0,20,12,1,2);ex[n]=add(G)
def sir(p):                                                     # the teacher, 42 lines tall
    G=grid()
    bx(G,3,12,6,20,2);bx(G,3,32,6,8,1);bx(G,5,33,1,7,0) if 0 else None;bx(G,3,39,3,3,1);bx(G,6,39,3,3,1)
    if p=='back':bx(G,4,0,5,9,1);bx(G,5,9,3,3,3);bx(G,3,5,1,2,3);bx(G,9,5,1,2,3)
    else:
        bx(G,4,1,5,11,3);bx(G,4,0,5,2,1);bx(G,3,1,1,5,1);bx(G,9,1,1,5,1)
        bx(G,4,5,5,1,1);bx(G,4,6,2,1,1);bx(G,7,6,2,1,1);bx(G,5,8,3,1,1);bx(G,5,10,3,1,1 if p=='glare' else 3)
        bx(G,5,12,3,2,3);bx(G,6,13,1,9,1)
    if p=='back':bx(G,9,3,2,12,2);bx(G,9,0,2,4,3);bx(G,1,13,2,12,2);bx(G,1,25,2,3,3)
    elif p=='glare':bx(G,1,13,2,8,2);bx(G,0,19,3,3,2);bx(G,3,21,2,2,3);bx(G,9,13,2,8,2);bx(G,9,19,3,3,2);bx(G,7,21,2,2,3)
    else:bx(G,1,13,2,12,2);bx(G,1,25,2,3,3);bx(G,9,13,2,12,2);bx(G,9,25,2,3,3)
    return G
for p in('back','turn','glare'):
    G=sir(p);ex['sir_'+p+'t']=add(G[:21]);ex['sir_'+p+'b']=add(G[21:])
G=grid(21);bx(G,5,0,1,4,2);bx(G,5,4,1,17,1);ex['chalk']=add(G)
G=grid(21);bx(G,5,8,2,3,2);bx(G,4,9,4,1,2);bx(G,5,18,3,1,1);ex['pellet']=add(G)
G=grid(21);bx(G,0,12,12,2,1);bx(G,1,12,10,1,2);bx(G,2,7,5,5,2);bx(G,3,8,3,2,3);bx(G,8,6,3,6,2);bx(G,8,6,3,1,1);ex['tray']=add(G)
G=grid(21);bx(G,3,6,6,6,2);bx(G,2,7,8,4,2);bx(G,0,9,3,1,2);bx(G,1,11,2,1,2);bx(G,4,7,2,1,3);bx(G,4,18,5,1,1);ex['cust']=add(G)
def hires(rows):
    b=b''.join(int(''.join('1' if c=='#' else '0' for c in r.ljust(24)[:24]),2).to_bytes(3,'big') for r in rows)+b'\0'
    if b not in sprs:sprs.append(b)
    return slot(b)
def bub(t,flip=False):
    R=[['#']*24 for _ in range(13)]
    for y in(0,12):R[y][0]=R[y][23]=' '
    x=(24-len(t)*7)//2+1
    for ch in t:
        for i in range(8):
            for y in range(8):
                if chars[ord(ch)-32][y]>>(7-i)&1 and x+i<23:R[y+3][x+i]=' '
        x+=7
    R=[''.join(r) for r in R]+['       ####','       ###','       ##','       #']
    return hires(R+['']*(21-len(R)))
for n,t in(('bub0','OI!'),('bub1','DUH'),('bub2','ER?'),('bub3','HA!'),('bub4','OW!')):ex[n]=bub(t)
L={'H':'##...##','A':'.#####.','M':'##...##'}
BIG={'H':['##..##']*4+['######']*2+['##..##']*5,'A':['.####.','######']+['##..##']*3+['######']*2+['##..##']*4,
 'M':['#....#','##..##','######','######']+['##..##']*7,'C':['.####.','######']+['##..##']+['##....']*5+['##..##','######','.####.'],'O':['.####.','######']+['##..##']*7+['######','.####.']}
for ch,r in BIG.items():
    G=grid(21)
    for y in range(19):
        src=r[min(10,y*11//19)]
        for x in range(11):
            if src[x*6//11]=='#':G[y][x]=2
    for y in range(19,0,-1): # shadow edge under each stroke
        for x in range(12):
            if G[y][x]==0 and G[y-1][x]==2:G[y][x]=1
    ex['big'+ch]=add(G)
print('sprites',len(sprs));assert len(sprs)<=144
open('sprites.bin','wb').write(b''.join(sprs[:128]));open('sprites2.bin','wb').write(b''.join(sprs[128:]))

# ---- music, from the browser demo's own tunes
NN={n:i for i,n in enumerate('c c# d d# e f f# g g# a a# b'.split())}
songs=html[html.index('const SONGS'):html.index('function audio')]
rock=re.search(r"rockD='([^']+)'",html)[1]
def lead(s):
    o=[]
    for t in re.split(r'[\s|]+',s.strip()):
        n,l=t.split('.');o+=[0 if n=='r' else NN[n[:-1]]+12*(int(n[-1])+1),int(l)]
    return o+[255]
def chd(s):
    o=[]
    for c in s.split():m=c.endswith('m');o+=[NN[c.rstrip('m').lower()]|(128 if m else 0)]
    return o+[255]
def sec(name,k):
    blk=re.search(name+r":\[(.*?)\]",songs,re.S)[1];q=re.findall(r"S\('(\w+)',(\d+),'([^']+)',(?:'([^']+)'|(\w+))",blk)[k];return chd(q[2]),lead(q[3] or rock)
# ---- the bus: own character set, two decks, scenery that rolls inside the glass
def mc(im,y,x):return bytes(sum(im[y+j][x+i]<<(6-2*i) for i in range(4)) for j in range(8))
bch=chars[:64]+[bytes(8)]
class Deck(Img):
    def __init__(s):s.h=184;s.p=[[0]*160 for _ in range(184)]
    def box(s,x,y,w,h,c):
        for j in range(max(0,y),min(184,y+h)):
            for i in range(max(0,x),min(160,x+w)):s.p[j][i]=c
WINS=(2,9,16,23,30)
def deck(top):
    d=Deck()
    d.box(0,0,160,30,3);d.box(0,0,160,2,2)                       # cream ceiling
    for x in(12,68,124):d.box(x,3,20,4,2);d.box(x+1,4,18,2,0)     # strip lamps
    for t,x in((('EXIT',4),('NO SHOVING',40)) if not top else(('NO SMOKING',40),('BAZ',128))):
        w=len(t)*4+8;d.box(x,12,w,15,2);d.box(x+1,13,w-2,13,1)
        for k,ch in enumerate(t):
            for c in range(3):
                col=TINY[ch]
                for y in range(5):
                    if col[y]>>(2-c)&1:d.box(x+4+k*4+c,17+y,1,1,3)
    d.box(0,30,160,72,1);d.box(0,30,160,1,2);d.box(0,33,160,1,3)
    for w in WINS+((37,) if 0 else()):
        x=w*4;d.box(x-2,38,24,36,2);d.box(x-1,39,22,34,3);d.box(x,40,20,32,0)
    d.box(0,75,160,1,3)
    for i in range(5):                                              # seats, blue from the raster colour
        x=4+i*28
        if not top and i==4:continue
        if top and i==4:continue
        d.box(x,78,20,24,2);d.box(x+1,80,18,22,0);d.box(x,77,20,2,3)
        for k in range(4):d.box(x+3+k*4,84,2,3,2);d.box(x+3+k*4,92,2,3,2)
    if top:                                                         # Baz's back seat
        d.box(116,70,44,32,2);d.box(117,72,42,30,0);d.box(116,69,44,2,3)
        for k in range(9):d.box(119+k*4,77,2,3,3);d.box(121+k*4,86,2,3,2)
        d.text('BACK',126,91,3)
    else:                                                           # stairs
        d.box(120,36,40,66,2)
        for k in range(8):d.box(120+k*5,94-k*8,40-k*5,2,3);d.box(121+k*5,96-k*8,39-k*5,6,1)
        d.text('UP',122,44,3)
    d.box(0,102,160,5,2)
    for y in range(110,184,6):d.box(0,y,160,1,1)
    for y in range(107,184,12):
        for x in range((y//12%2)*8,160,16):d.box(x,y,2,1,1)
    d.box(0,181,160,3,2)
    for x in(33,89,117):
        d.box(x-1,2,1,145,2);d.box(x,2,2,145,3);d.box(x+2,2,1,145,2);d.box(x-3,145,8,3,2)
        d.box(x-2,58,6,6,2);d.box(x-1,59,4,4,1);d.box(x,60,2,2,3)
    out=bytearray()
    for r in range(23):
        for c in range(40):
            t=mc(d.p,r*8,c*4)
            if 5<=r<=8 and any(w<=c<w+5 for w in WINS) and t==bytes(8) :out.append(192+(c&7)*4+r-5);continue
            if t not in bch[64:]:bch.append(t)
            out.append(min(255,64+bch[64:].index(t)))
    return bytes(out)
TINY={k:[int(x) for x in v] for k,v in dict(A='25755',B='65656',C='34443',D='65556',E='74647',G='34553',H='55755',I='72227',K='55655',M='57755',N='65555',O='25552',P='65644',R='65655',S='34216',T='72222',U='55557',V='55552',W='55775',X='55255',Z='71247',Y='55222').items()};TINY[' ']=[0]*5;TINY['L']=[4,4,4,4,7];TINY['6']=[3,4,7,5,7];TINY['4']=[5,5,7,1,1]
busm=deck(0)+deck(1);print('bus chars',len(bch));assert len(bch)<=192
bch+=[bytes(8)]*(256-len(bch))
open('buschars.bin','wb').write(b''.join(bch));open('busmap.bin','wb').write(busm)
def scenery(top):
    p=[[0]*32 for _ in range(32)]
    def b(x,y,w,h,c):
        for j in range(max(0,y),min(32,y+h)):
            for i in range(x,x+w):p[j][i%32]=c
    if not top:
        b(0,14,14,18,1)
        for k in range(5):b(1+k,13-k,12-2*k,1,2)
        b(0,13,14,1,2);b(10,6,2,5,1);b(2,17,3,5,3);b(8,17,3,5,3);b(3,17,1,5,2);b(9,17,1,5,2);b(6,24,3,8,2);b(2,26,3,4,3)
        b(16,25,14,7,2);b(18,23,9,3,2);b(29,8,1,24,2);b(26,7,4,2,2);b(25,8,2,2,3)
    else:
        b(0,24,32,8,2)
        for k in range(6):b(2+k,23-k,12-2*k,1,2)
        b(10,14,2,7,1);b(10,14,2,1,2);b(4,26,2,3,3);b(9,26,2,3,3);b(22,27,2,3,3)
        b(18,13,9,8,2);b(20,10,5,14,2);b(16,16,13,4,2);b(20,15,2,1,0);b(24,18,2,1,0);b(28,5,1,1,3)
    pages=b''
    for ph in range(4):                                             # four sub-character phases, column order
        for c in range(8):
            for y in range(32):pages+=bytes([sum(p[y][(c*4+i+ph)%32]<<(6-2*i) for i in range(4))])
    return pages
open('scenery.bin','wb').write(scenery(0)+scenery(1))
# lean tables: how far each raster line of the bus shifts, for 17 angles
def leanv(l,y):
    k=(l-8)/2;w=(168-y)/98
    c=(0.5-0.5*k) if 0<k<=1 else (-0.5-0.5*k) if -1<=k<0 else 0
    return 0x10|max(0,min(7,int(3.5+k*w+c+.0001)))
def lean(l):return bytes(leanv(l,y) for y in range(66,166))+bytes(28)
LEAN=[lean(l) for l in range(17)]
open('lean.bin','wb').write(b''.join(LEAN))
# ---- raster split tables. Index i takes effect on raster line 66+i; the interrupt loop's X is 65+i.
DUSK=[4,4,4,4,4,10,4,4,10,4,10,10,4,10,10,10,8,10,10,8,10,8,8,7,8,7,8,7,7,7,7,7]
T={'buscol':[0]+[6]*40+DUSK+[6]*40,
 'rainc':[0]+[6 if y<18 else [6,6,14][y%3] if y<40 else 6 if y<86 else 11 for y in range(103)],
 'boltc':[0]+[[1,15,1][y%3] if y<86 else 15 for y in range(103)],
 'roomc':[0]+[11 if y<58 else 8 for y in range(103)],
 'hallc':[0]+[6 if y<48 else 5 for y in range(103)],
 'walln':[7]+[7 if y<73 else 9 for y in range(103)],
 'wallr':[2]+[(10 if y%5==4 else 2) if y<73 else 2 for y in range(103)]}
GRAD=[6,6,6,6,6,6,14,6,6,6,14,6,6,14,6,14,6,14,14,6,14,14,14,6,14,14,14,14,14,14,14,14]
def changes(t,lo=1):return [65+i for i in range(lo,100) if t[i]!=t[i-1]]
def segs(xs):
    out=[]
    for x in sorted(set(xs)):
        if out and x-out[-1][1]<5:out[-1][1]=x+1
        else:out.append([x,x+1])
    return out
SEG={1:segs([65,66]+changes(T['buscol'])),3:segs([65,66]+changes(T['rainc'])),4:segs([66]+changes(T['roomc'],2)+changes(T['walln'],2)),5:segs([65,66]+changes(T['hallc']))}
SEG[2]=SEG[1];SEG[0]=[]
LLO=[];LHI=[]
for l in range(17):
    c=changes(LEAN[l],2);LLO.append(min(c) if c else 255);LHI.append(max(c)+1 if c else 0)
gc=[i for i in range(1,32) if GRAD[i]!=GRAD[i-1]]
print('segments',SEG,'lean lo',LLO,'hi',LHI,'grad',66+gc[0],66+gc[-1]+1)
# ---- the bus stop: street, rain and the arriving double-decker
class Pic(Img):
    def __init__(s,w,h):s.h=h;s.w=w;s.p=[[0]*w for _ in range(h)]
    def box(s,x,y,w,h,c):
        for j in range(max(0,y),min(s.h,y+h)):
            for i in range(max(0,x),min(s.w,x+w)):s.p[j][i]=c
st=Pic(160,184)
def house(x,w,y,ch):                                                  # everything sits on the character grid
    for k in range(8):st.box(x+k,y-k,w-2*k,1,2)
    st.box(x,y,w,86-y,2);st.box(x+ch,y-16,4,12,2)
    for a in range(x+4,x+w-7,12):
        for n,yy in enumerate(range(y+8,72,16)):
            if (a//12+n)%3!=1:st.box(a+1,yy,6,8,3);st.box(a+4,yy,1,8,2)
house(44,36,40,8);house(80,44,32,28);house(124,36,40,8)
st.box(0,56,44,30,2);st.box(0,56,44,1,0)                             # garden wall and hedge behind the shelter
for x in range(0,44,4):st.box(x,54,2,2,2)
st.box(120,24,2,62,2);st.box(112,24,8,2,2);st.box(112,26,5,3,3)       # street lamp
st.box(0,86,160,2,2)
# shelter
st.box(0,34,40,7,2);st.box(0,35,39,5,1)
st.box(2,41,34,46,0);st.box(1,41,2,61,2);st.box(35,41,2,61,2);st.box(18,41,1,46,2);st.box(1,86,36,2,2)
st.box(4,48,12,16,2);st.box(5,49,10,14,3);[st.box(6,51+k*3,7-(k%2)*2,1,2) for k in range(4)]
st.box(4,82,30,3,1);st.box(7,85,2,14,2);st.box(29,85,2,14,2)
# stop flag
st.box(42,40,2,62,2);st.box(40,28,8,14,2);st.box(41,29,6,12,1);st.box(42,31,4,3,3);st.box(42,36,1,3,3);st.box(45,36,1,3,3)
st.box(0,102,160,5,2)
# wet pavement
for y in range(112,184,16):st.box(0,y,160,1,1)
for k,y in enumerate(range(112,184,16)):
    for x in range((k%2)*12,160,24):st.box(x,y,1,16,1)
for x,y in((24,152),(116,168),(136,128)):st.box(x,y+2,20,4,1);st.box(x+4,y+1,12,6,1);st.box(x+5,y+3,6,1,3)
for a,b,w,h in((60,120,8,2),(92,120,8,2),(60,120,1,8),(99,120,1,8),(60,174,8,2),(92,174,8,2),(60,168,1,8),(99,168,1,8)):st.box(a,b,w,h,3)
st.text('QUEUE',65,145,3)
sch_=chars[:64];stm=bytearray()
for rr in range(23):
    for c in range(40):
        t=mc(st.p,rr*8,c*4)
        if t==bytes(8):stm.append(236+(c&3)*4+(rr&3));continue
        if t not in sch_[64:]:sch_.append(t)
        stm.append(min(255,64+sch_[64:].index(t)))
print('street chars',len(sch_));assert len(sch_)<=148
sch_+=[bytes(8)]*(256-len(sch_))
open('stopmap.bin','wb').write(bytes(stm))
# rain: 16 x 32 pixels, stored twice so any vertical offset can be read straight out
rn=[[0]*16 for _ in range(32)]
for x,y,l in((1,2,6),(4,18,5),(6,9,7),(9,25,6),(11,5,5),(13,15,7),(15,28,5)):
    for k in range(l):rn[(y+k)%32][x]=3
open('rain.bin','wb').write(b''.join(bytes(sum(rn[y%32][c*4+i]<<(6-2*i) for i in range(4)) for y in range(64)) for c in range(4)))
# the double-decker, lit up, 116 double pixels long, front on the left
BW,BH=116,88
b=Pic(BW,BH);b.box(0,0,BW,82,2);b.box(1,1,BW,80,1);b.box(1,1,BW,2,3)
for k in range(8):
    x=4+k*16
    b.box(x,8,14,18,2);b.box(x+1,9,12,16,3);b.box(x+4,16,5,9,2);b.box(x+5,13,3,4,2)
    if k:b.box(x,48,14,16,2);b.box(x+1,49,12,14,3);b.box(x+4,56,5,7,2);b.box(x+5,53,3,4,2)
b.box(1,28,BW,2,3);b.box(1,42,BW,2,3)
b.box(24,31,40,10,2)
for k,ch in enumerate('64 HAMBLE'):
    for y in range(5):
        for c in range(3):
            if TINY[ch][y]>>(2-c)&1:b.box(26+k*4+c,33+y,1,1,3)
b.box(3,48,14,33,2);b.box(4,49,5,31,3);b.box(11,49,5,31,3)
b.box(1,70,BW,1,2);b.box(0,72,3,4,3)
for x in(24,88):
    for y in range(-11,12):
        for xx in range(-6,7):
            d=(xx*2)**2+y*y
            if d<=125 and 0<=77+y<BH:b.p[77+y][x+xx+4]=2 if d>30 else 3
b.box(0,86,BW,2,2)
cols=BW//4+1;keys=[];bmap=bytearray()
def tile(sub,rr,c):return bytes(sum((b.p[rr*8+y][c*4+i-sub] if 0<=c*4+i-sub<BW else (2 if c*4+i-sub<0 else 1))<<(6-2*i) for i in range(4)) for y in range(8))
for rr in range(11):
    for c in range(cols):
        k=tuple(tile(q,rr,c) for q in range(4))
        if k not in keys:keys.append(k)
        bmap.append(min(255,148+keys.index(k)))
print('bus tiles',len(keys),'cols',cols);assert len(keys)<=88
open('ddmap.bin','wb').write(bytes(bmap))
for i,k in enumerate(keys):sch_[148+i]=k[0]                  # the bus at rest lives in the street's own set
open('stopchars.bin','wb').write(b''.join(sch_))
open('ddchars.bin','wb').write(b''.join(k[2] for k in keys).ljust(704,b'\0'))   # and two double pixels on, for the second set
# ---- the classroom
cl=Pic(160,184);W=1
cl.box(0,0,160,104,W)
for x in(3,137):                                                   # windows on a bright morning
    cl.box(x,6,20,36,2);cl.box(x+1,7,18,34,3);cl.box(x+10,7,1,34,2);cl.box(x+1,23,18,1,2);cl.box(x-1,42,22,2,2)
cl.box(30,3,100,55,2);cl.box(32,8,96,48,0);cl.box(30,56,100,2,2);cl.box(32,57,96,1,3) if 0 else None
for c in range(3):cl.box(40+c*12,55,6,1,3) if 0 else None
# map, clock at five to nine
cl.box(4,50,20,18,2);cl.box(5,51,18,16,3);cl.box(11,53,4,4,2);cl.box(12,57,4,5,2);cl.box(10,62,7,3,2)
for y in range(-9,10):
    for x in range(-5,6):
        d=(x*2)**2+y*y
        if d<=90 and 58+y<72:cl.p[57+y][147+x]=2 if d>58 else 3
cl.box(147,51,1,7,2);cl.box(143,55,4,2,2)
# dado rail, platform
cl.box(0,72,160,2,2);
for x in range(0,160,16):cl.box(x,76,1,26,2)
cl.box(28,88,104,14,2);cl.box(29,89,102,3,0);cl.box(29,94,102,8,0)
for x in range(36,132,16):cl.box(x,94,1,8,2)
cl.box(0,102,160,5,2)
for y in range(112,184,8):cl.box(0,y,160,1,1)                      # floorboards
for k,y in enumerate(range(112,184,8)):
    for x in range((k%4)*20,160,80):cl.box(x,y,1,8,1)
for k,ch in enumerate('ABC'):                                      # three answer mats
    x=4+k*52
    cl.box(x,120,48,1,3);cl.box(x,175,48,1,3);cl.box(x,120,1,56,3);cl.box(x+47,120,1,56,3)
    for i,v in enumerate(FONT[ord(ch)-32]):
        for q in range(7):
            if v>>q&1:cl.box(x+17+i*3-1,136+q*4,3,4,3)
cc=chars[:64];ck=[None]*64;cm=bytearray()
def ccol(rr,c):
    if rr>=13:return 9
    if rr<9 and (c<6 or c>=34) :return 11
    return 15
for rr in range(23):
    for c in range(40):
        t=(mc(cl.p,rr*8,c*4),ccol(rr,c))
        if 1<=rr<=6 and 8<=c<32 and t[0]==bytes(8):cm.append(0);continue
        if t not in ck:ck.append(t);cc.append(t[0])
        cm.append(min(255,ck.index(t)))
print('class chars',len(cc));assert len(cc)<=250
open('classchars.bin','wb').write(b''.join(cc[64:]));open('classcols.bin','wb').write(bytes(t[1] for t in ck[64:]));open('classmap.bin','wb').write(bytes(cm))
QS=[('7 X 8 = ?','56','54','63'),('CAPITAL OF FRANCE?','PARIS','LYON','ROME'),('STEAM PIONEER?','WATT','BELL','HOOKE'),('SYMBOL FOR IRON?','FE','IR','IN'),
('THE RED PLANET?','MARS','VENUS','PLUTO'),('BATTLE OF HASTINGS?','1066','1166','1966'),('BITS IN A BYTE?','8','10','64'),('SQUARE ROOT OF 144?','12','14','72'),
('WATER BOILS AT?','100 C','90 C','212 C'),('SIDES ON A HEXAGON?','6','7','8'),('WHICH IS A MAMMAL?','WHALE','SHARK','TROUT'),('OPPOSITE OF NORTH?','SOUTH','EAST','WEST'),
('LEGS ON A SPIDER?','8','6','10'),("HENRY VIII'S WIVES?",'6','8','4'),('FIRST MOON LANDING?','1969','1959','1979'),('13 X 13 = ?','169','133','196')]
enc=lambda t,n:bytes(ord(c)-32 for c in t.ljust(n))
qb=b''
for q,a,b_,c in QS:
    assert len(q)<=22 and max(map(len,(a,b_,c)))<=5;qb+=enc(q.center(22),22)+enc(a,6)+enc(b_,6)+enc(c,6)
open('quiz.bin','wb').write(qb)
# ---- the dinner hall
dh=Pic(160,184)
dh.box(0,0,160,104,1)
for y in range(8,72,16):dh.box(48,y+7,112,1,3)                       # tiled wall
for k,y in enumerate(range(0,72,16)):
    for x in range(48+(k%2)*8,160,16):dh.box(x,y,1,15 if y else 7,3)
dh.box(0,0,48,104,2);dh.box(0,0,47,5,3);dh.box(0,5,48,2,2)              # serving hatch
dh.box(2,60,42,3,3);dh.box(2,64,42,38,1);
for x in range(2,44,6):dh.box(x,64,1,38,2)
for x in(4,30):dh.box(x,48,12,12,1);dh.box(x-1,47,14,2,3);dh.box(x,52,12,1,2)
# the cook
dh.box(18,20,10,8,3);dh.box(17,17,12,5,3);dh.box(19,28,8,9,3);dh.box(20,30,2,2,2);dh.box(24,30,2,2,2);dh.box(21,34,4,1,2);dh.box(16,38,14,22,3);dh.box(22,40,2,20,2);dh.box(13,42,3,12,3);dh.box(30,42,3,12,3)
dh.box(60,6,80,36,2);dh.box(64,8,72,32,0)                              # menu board
dh.box(48,72,112,2,2);dh.box(48,74,112,28,0)                          # green dado
for x in range(56,160,16):dh.box(x,76,1,26,2)
for x in(60,100):                                                     # stacked chairs
    for k in range(3):dh.box(x,80+k*6,16,3,2);dh.box(x+1,81+k*6,14,1,3)
    dh.box(x+1,96,2,6,2);dh.box(x+13,96,2,6,2)
dh.box(0,102,160,5,2)
for r_ in range(10):
    for c in range(20):
        if (r_//2+c)%2:dh.box(c*8,104+r_*8,8,8,1)
dh.box(0,104,160,3,2)
dh.box(0,120,20,2,3);dh.box(18,120,2,56,3);dh.box(0,174,20,2,3)           # collect here
dh.text('IN',4,144,3)
dh.box(138,116,22,64,2);dh.box(139,117,21,58,3)                          # his table
for y in(124,150):dh.box(143,y,14,9,1);dh.box(145,y+2,10,5,3);dh.box(141,y,1,9,2)
dh.text('YOU',141,138,2)
dcs=chars[:64];dk=[None]*64;dm_=bytearray()
menu=[(4,17,'TODAY'),(4,26,'CUSTARD'),(6,17,'FRIDAY'),(6,26,'CUSTARD')]
txt={}
for rr,c0,t in menu:
    for i,ch in enumerate(t):txt[(rr-2,c0+i)]=ord(ch)-32
def dcol(rr,c):
    if rr>=13:return 15 if c<34 and not(c<5) else 9
    return 9
for rr in range(23):
    for c in range(40):
        t=(mc(dh.p,rr*8,c*4),dcol(rr,c))
        if (rr,c) in txt:dm_.append(txt[(rr,c)]);continue
        if rr in(3,4,5) and c in(1,2,3,8,9,10) and t[0]==b'\xaa'*8:dm_.append(248+(c&1)*2+(rr&1));continue
        if t not in dk:dk.append(t);dcs.append(t[0])
        dm_.append(min(255,dk.index(t)))
sp=Pic(12,8);sp.box(1,3,10,3,3);sp.box(3,2,6,5,3);sp.box(0,4,12,1,3);sp.box(4,3,3,1,0)
ex2=len(dcs)
for c in range(3):dcs.append(mc(sp.p,0,c*4));dk.append((0,15))
print('hall chars',len(dcs));assert len(dcs)<=200
open('hallchars.bin','wb').write(b''.join(dcs[64:]));open('hallcols.bin','wb').write(bytes(t[1] for t in dk[64:]));open('hallmap.bin','wb').write(bytes(dm_))
sm=[[2]*8 for _ in range(16)]
for y,x,w in((1,2,3),(2,3,3),(3,4,2),(6,1,2),(7,1,3),(8,2,2),(11,5,2),(12,4,3),(13,4,2)):
    for i in range(w):sm[y][x+i]=3
open('steam.bin','wb').write(b''.join(bytes(sum(sm[y%16][c*4+i]<<(6-2*i) for i in range(4)) for y in range(32)) for c in range(2)))
S=[(20,1,*sec('title',0)),(11,2,*sec('title',1)),(10,0,*sec('title',2)),(9,0,*sec('yard',0)),(8,0,*sec('title',2)),(13,2,*sec('stop',1)),(12,0,*sec('stop',2)),(12,2,*sec('class',0)),(8,3,*sec('dinner',0)),(10,3,*sec('end',0))]
eq=lambda k,v:f'{k} = {v}\n'
def by(n,l):
    return n+'\n'+''.join('  .byte '+','.join(map(str,l[i:i+24]))+'\n' for i in range(0,len(l),24))
out=''.join(eq('spr_'+k,v) for k,v in ex.items())
with open('data.inc','w') as f:
    f.write(out);f.write(eq('splat',ex2))
    for k,v in tabs.items():f.write(by('img_'+k,v))
    for i,s in enumerate(S):f.write(by(f'chd{i}',s[2])+by(f'led{i}',s[3]))
    fr=[min(65535,round(440*2**((n-69)/12)*16777216/985248)) for n in range(108)]
    f.write(by('frql',[x&255 for x in fr])+by('frqh',[x>>8 for x in fr]))
    for k,v in T.items():f.write(by(k,v[:104]))
    f.write(by('grad',GRAD)+eq('grad0',66+gc[0])+eq('grad1',66+gc[-1]+1))
    f.write(by('leanlo',LLO)+by('leanhi',LHI))
    sb=[0,1,2,3,3,4,4,4,4,4,4,3,3,2,1,0,0,-1,-2,-3,-3,-4,-4,-4,-4,-4,-4,-3,-3,-2,-1,0];ss=[0,0,1,1,1,1,2,2,2,2,1,1,1,1,0,0,0,0,-1,-1,-1,-1,-2,-2,-2,-2,-1,-1,-1,-1,0,0]
    f.write(by('jelb',[0x10|max(0,min(7,sb[i%32]+3)) for i in range(132)])+by('jels',[0x10|max(0,min(7,ss[i%32]+3)) for i in range(132)]))
    off=0;idx=[];flat=[]
    for st in range(6):
        idx.append(len(flat));flat+=[len(SEG[st])]+[x for sg in SEG[st] for x in sg]
    f.write(by('segidx',idx)+by('segtab',flat))
# ---- the playground ripple: sixteen ready-made waves (two sizes x the school's eight fine-scroll positions)
_sb=[0,1,2,3,3,4,4,4,4,4,4,3,3,2,1,0,0,-1,-2,-3,-3,-4,-4,-4,-4,-4,-4,-3,-3,-2,-1,0];_ss=[0,0,1,1,1,1,2,2,2,2,1,1,1,1,0,0,0,0,-1,-1,-1,-1,-2,-2,-2,-2,-1,-1,-1,-1,0,0]
open('ripple.bin','wb').write(bytes(0x10|max(0,min(7,(_sb if big else _ss)[i&31]+fine)) for big in(0,1) for fine in range(8) for i in range(65)))
# ---- speech: 4-bit samples
w=wave.open('ham.wav');n=w.getnframes();r=w.getframerate();d=struct.unpack('<%dh'%n,w.readframes(n))
R=5000;st=r/R;s=[sum(d[int(i*st):int((i+1)*st)])/max(1,int((i+1)*st)-int(i*st)) for i in range(int(n/st))]
hi=max(map(abs,s));act=[i for i,v in enumerate(s) if abs(v)>hi*.04];s=s[max(0,act[0]-40):act[-1]+200]
pk=[0]*len(s);e=0
for i,v in enumerate(s):e=max(abs(v),e*.9985);pk[i]=e
q=[max(0,min(15,round(7.5+7.5*v/max(p,hi*.2)))) for v,p in zip(s,pk)]
if len(q)%2:q.append(8)
open('speech.bin','wb').write(bytes(q[i]|q[i+1]<<4 for i in range(0,len(q),2)));print('speech bytes',len(q)//2)
