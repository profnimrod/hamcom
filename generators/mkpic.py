# Draws the HamCom loading picture as a C64 multicolour bitmap (160x200 double-wide pixels,
# three colours plus the shared background in every 4x8 cell) and checks it against those limits.
import numpy as np,sys
from PIL import Image,ImageDraw
PAL=[(0,0,0),(255,255,255),(136,57,50),(103,182,189),(139,63,150),(85,160,73),(64,49,141),(191,206,114),(139,84,41),(87,66,0),(184,105,98),(80,80,80),(120,120,120),(148,224,137),(120,105,196),(159,159,159)]
BK,WH,RD,CY,PU,GN,BL,YL,OR,BR,LR,DG,MG,LG,LB,GY=range(16)
GLINT=16                       # a seventeenth "colour": pixels that the loader colour-cycles (always the colour-RAM colour of their cell)
W,H=160,200
img=Image.new('P',(W,H),BK);dr=ImageDraw.Draw(img)
def rect(x,y,w,h,c):dr.rectangle((x,y,x+w-1,y+h-1),fill=c)
def poly(pts,c):dr.polygon([(x,y) for x,y in pts],fill=c)
def ell(x0,y0,x1,y1,c):dr.ellipse((x0,y0,x1,y1),fill=c)
def line(pts,c,w=1):dr.line(pts,fill=c,width=w)
def px():return np.array(img)
def put(a):
    global img,dr
    img=Image.fromarray(a.astype(np.uint8),'P');dr=ImageDraw.Draw(img)
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
def dither(a,mask,c1,c2,y0,y1):
    """inside mask, blend c1 (at line y0) into c2 (at line y1) with an ordered dither"""
    for y in range(max(0,y0),min(H,y1)):
        t=(y-y0+0.5)/(y1-y0)
        for x in range(W):
            if mask[y,x]:a[y,x]=c2 if t>BAYER[y%4,x%4] else c1
FONT={k:v.replace('/','') for k,v in {
 'A':'.#./#.#/###/#.#/#.#','B':'##./#.#/##./#.#/##.','C':'.##/#../#../#../.##','D':'##./#.#/#.#/#.#/##.','E':'###/#../##./#../###','F':'###/#../##./#../#..',
 'G':'.##/#../#.#/#.#/.##','H':'#.#/#.#/###/#.#/#.#','I':'###/.#./.#./.#./###','J':'..#/..#/..#/#.#/.#.','K':'#.#/#.#/##./#.#/#.#','L':'#../#../#../#../###',
 'M':'#.#/###/#.#/#.#/#.#','N':'##./#.#/#.#/#.#/#.#','O':'.#./#.#/#.#/#.#/.#.','P':'##./#.#/##./#../#..','Q':'.#./#.#/#.#/.#./..#','R':'##./#.#/##./#.#/#.#',
 'S':'.##/#../.#./..#/##.','T':'###/.#./.#./.#./.#.','U':'#.#/#.#/#.#/#.#/###','V':'#.#/#.#/#.#/#.#/.#.','W':'#.#/#.#/#.#/###/#.#','X':'#.#/#.#/.#./#.#/#.#',
 'Y':'#.#/#.#/.#./.#./.#.','Z':'###/..#/.#./#../###','0':'###/#.#/#.#/#.#/###','1':'.#./##./.#./.#./###','2':'##./..#/.#./#../###','3':'##./..#/.#./..#/##.',
 '4':'#.#/#.#/###/..#/..#','5':'###/#../##./..#/##.','6':'.##/#../##./#.#/.#.','7':'###/..#/.#./.#./.#.','8':'.#./#.#/.#./#.#/.#.','9':'.#./#.#/.##/..#/##.',
 ' ':'.../.../.../.../...','.':'.../.../.../.../.#.','!':'.#./.#./.#./.../.#.','-':'.../.../###/.../...',"'":'.#./.#./.../.../...',',':'.../.../.../.#./#..',':':'.../.#./.../.#./...'}.items()}
assert all(len(v)==15 for v in FONT.values())
def text(s,x,y,c,tall=2):
    for ch in s:
        g=FONT[ch]
        for j in range(5):
            for i in range(3):
                if g[j*3+i]=='#':rect(x+i,y+j*tall,1,tall,c)
        x+=4
def twidth(s):return len(s)*4-1
# ------------------------------------------------------------------ the scene
def sky():
    a=px();m=np.ones((H,W),bool)
    a[:]=BK
    dither(a,m,BK,BL,56,64);dither(a,m,BL,PU,64,72);dither(a,m,PU,RD,72,80);dither(a,m,RD,OR,80,88);dither(a,m,OR,YL,88,96)
    a[96:140]=YL
    put(a)
    for x,y in((5,60),(38,62),(44,58),(101,60),(125,63),(149,59),(11,68),(141,70),(112,66),(36,71)):rect(x,y,1,1,WH)
def bolt(x,y,flip=False,k=1.0):
    pts=[(6,0),(0,16),(4,16),(1,36),(11,12),(7,12),(11,0)]
    poly([(x+(11-a if flip else a)*k,y+b*k) for a,b in pts],GLINT)
def school():
    # a black shape against the sunset: low wing on the left, clock tower, a taller block on the right
    poly([(0,140),(0,96),(14,96),(14,90),(18,90),(18,96),(46,96),(46,70),(62,58),(78,70),(78,96),(96,96),(96,78),(112,78),(112,72),(117,72),(117,78),(160,78),(160,140)],BK)
    ell(58,61,66,69,YL);rect(62,63,1,3,BK);rect(62,65,2,1,BK)                 # the clock
    for fy in(110,124):
        for wx in range(4,156,10):
            lit=(wx*7+fy)%5!=0
            rect(wx,fy,5,8,YL if lit else BL);rect(wx+2,fy,1,8,BK);rect(wx,fy+3,5,1,BK)
    rect(2,97,45,7,WH);text('HAMBLE COMP',3,98,BK,1)
def ground():
    a=px();m=np.zeros((H,W),bool);m[140:168]=True
    dither(a,m,DG,MG,138,168);a[168:184]=MG;put(a)
    for i,x in enumerate(range(-40,200,24)):                       # painted lines running to the horizon
        line([(80+(x-80)*0.35,141),(80+(x-80)*0.72,166)],DG,1)
    rect(0,140,W,1,BK);rect(0,184,W,16,BK)
def stamp(rows,x,y,pal,flip=False):
    """a little pixel map; x,y = its top-left (or top-right when flipped)"""
    for j,r in enumerate(rows):
        for i,ch in enumerate(r):
            if ch in pal:rect(x-i if flip else x+i,y+j,1,1,pal[ch])
HERO_HEAD=['..hhhhhh.',
           '.hhhhhhhh',
           'hhhhhhhhh',
           'hhhhhhhhhh',
           'hhhhhhhss',
           'hhhhsssss',
           'hhhssssss',
           'hhsssskks',
           'hhssssksss',
           'hhssssssss',
           '.hsssssss.',
           '.hsssssss.',
           '..sssskk..',
           '..ssssss..',
           '...ssss...']
BULLY_HEAD=['..hhhhh..',
            '.hhhhhhh.',
            'hhhhhhhhh',
            'hhsssssss',
            'hskkkkkss',
            'hssswkkss',
            '.sssssssss',
            '.ssssssss.',
            '.sskkkkkk.',
            '.sskwwwwk.',
            '.sskkkkks.',
            '..sssssss.',
            '..sssssss.',
            '...sssss..']
def hero(xf,yf):
    R=lambda x,y,w,h,c:rect(xf+x,yf-y,w,h,c)
    Pg=lambda pts,c:poly([(xf+x,yf-y) for x,y in pts],c)
    ell(xf-9,yf-2,xf+10,yf+3,BK)
    # trousers and shoes
    R(-5,46,11,42,GY);R(0,44,1,40,BK)
    R(-6,4,6,5,BK);R(1,4,7,5,BK);R(2,3,5,1,DG)
    # satchel on his back
    R(-10,66,4,15,BR);R(-10,66,4,1,BK);R(-10,59,4,1,BK);line([(xf-4,yf-90),(xf-7,yf-66)],BR,1)
    # blazer
    Pg([(-6,91),(6,91),(6,46),(-5,46)],LB)
    Pg([(-6,91),(-5,91),(-4,47),(-6,54)],BL);R(-5,47,11,1,BL)
    Pg([(1,91),(6,91),(4,76)],WH);R(3,90,2,3,RD);R(4,87,1,12,RD)
    R(4,68,1,2,YL);R(4,60,1,2,YL)
    # the near arm, fist clenched
    Pg([(-3,89),(1,89),(2,57),(-2,57)],LB);R(-4,88,1,32,BL);R(2,74,1,18,BL);R(-2,56,5,1,BL)
    R(-2,55,5,5,LR);R(-2,50,5,1,BK);R(0,53,1,3,BK)
    # head
    R(-1,94,4,4,LR)
    stamp(HERO_HEAD,xf-4,yf-109,{'h':YL,'s':LR,'k':BK})
def bully(xf,yf,hair,top,legs,pose=0,cap=None,hgt=86):
    f=-1                                                # they all face left, towards him
    R=lambda x,y,w,h,c:rect(xf-x-w+1,yf-y,w,h,c)
    Pg=lambda pts,c:poly([(xf-x,yf-y) for x,y in pts],c)
    k=hgt-86
    ell(xf-10,yf-2,xf+10,yf+3,BK)
    R(-6,42+k,6,38+k,legs);R(1,42+k,6,38+k,legs);R(0,40+k,1,36+k,BK)
    R(-7,4,7,5,BR);R(1,4,8,5,BR);R(-7,1,7,1,BK);R(1,1,8,1,BK)
    Pg([(-8,78+k),(7,78+k),(7,42+k),(-7,42+k)],top);R(-7,44+k,15,2,BK)
    if pose==0:                                         # fist up
        Pg([(0,76+k),(4,76+k),(11,66+k),(9,60+k),(1,66+k)],top);Pg([(8,66+k),(12,66+k),(12,84+k),(8,84+k)],top);R(8,90+k,5,6,LR);R(7,84+k,1,20,BK)
    elif pose==1:                                       # pointing and jeering
        Pg([(0,76+k),(4,76+k),(15,71+k),(15,66+k),(2,66+k)],top);R(15,72+k,5,3,LR);R(2,65+k,14,1,BK)
    else:                                               # arms folded
        R(-6,66+k,13,6,top);R(-6,60+k,13,1,BK);R(-6,67+k,13,1,BK);R(5,65+k,3,4,LR)
    R(-1,80+k,4,3,LR)
    stamp(BULLY_HEAD,xf+4,yf-92-k,{'h':hair,'s':LR,'k':BK,'w':WH},flip=True)
    if cap is not None:R(-5,93+k,10,3,cap);R(4,91+k,5,1,cap)
def bus(x,y):
    rect(x,y,46,36,RD);rect(x,y+17,46,1,BK)
    for i in range(6):rect(x+2+i*7,y+4,5,9,YL);rect(x+2+i*7,y+21,5,8,YL)
    rect(x+37,y+21,6,15,YL);rect(x+40,y+21,1,15,BK);rect(x+44,y+22,2,6,YL)
    for wx in(x+8,x+34):ell(wx-5,y+31,wx+5,y+41,BK);ell(wx-2,y+34,wx+2,y+38,MG)
LOGO_Y=8
def letter(ch,x):
    y=LOGO_Y;P=lambda pts:[(x+a,y+b) for a,b in pts]
    m=Image.new('1',(W,H),0);d=ImageDraw.Draw(m)
    if ch=='H':
        d.polygon(P([(0,0),(8,0),(8,17),(15,17),(15,0),(23,0),(23,47),(15,47),(15,30),(8,30),(8,47),(0,47)]),fill=1)
    elif ch=='A':
        d.polygon(P([(7,0),(16,0),(23,47),(15,47),(13.6,37),(9.4,37),(8,47),(0,47)]),fill=1);d.polygon(P([(10.3,27),(12.7,27),(11.5,14)]),fill=0)
    elif ch=='M':
        d.polygon(P([(0,0),(7,0),(11.5,20),(16,0),(23,0),(23,47),(16,47),(16,24),(13,40),(10,40),(7,24),(7,47),(0,47)]),fill=1)
    elif ch=='C':
        d.polygon(P([(5,0),(23,0),(23,13),(9,13),(8,15),(8,32),(9,34),(23,34),(23,47),(5,47),(0,40),(0,7)]),fill=1)
    elif ch=='O':
        d.polygon(P([(5,0),(18,0),(23,7),(23,40),(18,47),(5,47),(0,40),(0,7)]),fill=1);d.polygon(P([(8.5,13),(14.5,13),(15,15),(15,32),(14.5,34),(8.5,34),(8,32),(8,15)]),fill=0)
    return np.array(m,bool)
def logo():
    a=px();full=np.zeros((H,W),bool)
    for i,ch in enumerate('HAMCOM'):full|=letter(ch,3+i*26)
    y=LOGO_Y
    bands=((0,8,BL,LB),(8,16,LB,CY),(16,22,CY,WH),(22,24,WH,WH),(24,32,BR,OR),(32,40,OR,YL),(40,48,YL,WH))
    for y0,y1,c1,c2 in bands:
        m=np.zeros((H,W),bool);m[y+y0:y+y1]=full[y+y0:y+y1];dither(a,m,c1,c2,y+y0-1,y+y1+1) if c1!=c2 else a.__setitem__(m,c1)
    # bevel: the lit top and left edges are "glint" pixels, which the loader makes shimmer
    up=np.zeros_like(full);up[1:]=full[:-1];lf=np.zeros_like(full);lf[:,1:]=full[:,:-1]
    edge=full&(~up|~lf)
    edge2=np.zeros_like(full);edge2[1:]=edge[:-1]
    a[edge|(edge2&full&~lf&False)]=GLINT
    put(a)
def sparkle(x,y,r=3):
    rect(x-r,y,2*r+1,1,GLINT);rect(x,y-2*r,1,4*r+1,GLINT);rect(x-1,y-1,3,3,GLINT)
def build():
    sky()
    bolt(20,57);bolt(82,57,flip=True,k=1.05)
    school();ground()
    bus(1,106)
    bully(126,172,BR,GN,BL,pose=1);bully(153,175,BK,OR,BR,pose=2)
    bully(141,181,BR,PU,BL,pose=0,hgt=88)
    bully(108,182,BK,RD,DG,pose=0,cap=RD,hgt=92)
    hero(62,183)
    logo()
    sparkle(10,10,2);sparkle(153,53,2)
    s='A SCHOOL WEEK AT HAMBLE COMPREHENSIVE';text(s,(W-twidth(s))//2,186,WH,1)
    text('LOADING',5,194,YL,1)
    rect(36,193,122,6,DG);rect(37,194,120,4,BK)              # the bar the loader fills in
# ------------------------------------------------------------------ to C64 data
FORCE={(cx,24):(DG,GN,LG) for cx in range(9,40)}
FORCE.update({(cx,23):(WH,BK,BK) for cx in range(40)})     # the line of writing: every cell white on black, so the loader can change the words
HINT='PRESS FIRE OR ANY KEY TO SKIP'
def convert(a,bg=BK):
    bm=bytearray(8000);scr=bytearray(1000);col=bytearray(1000);clash=0;out=a.copy();bad=[]
    for cy in range(25):
        for cx in range(40):
            c=a[cy*8:cy*8+8,cx*4:cx*4+4];vals,cnt=np.unique(c,return_counts=True)
            use=[int(v) for v,_ in sorted(zip(vals,cnt),key=lambda t:-t[1]) if v!=bg and v!=GLINT]
            g=GLINT in vals;room=2 if g else 3
            if len(use)>room:
                clash+=1;keep=use[:room];bad.append((cx,cy,use))
                def near(v):
                    best=min([bg]+keep,key=lambda k:sum((p-q)**2 for p,q in zip(PAL[v],PAL[k])));return best
                mp={v:near(v) for v in use[room:]}
                for v,k in mp.items():c[c==v]=k;out[cy*8:cy*8+8,cx*4:cx*4+4][out[cy*8:cy*8+8,cx*4:cx*4+4]==v]=k
                use=keep
            use=use+[bg]*(3-len(use)) if not g else use+[bg]*(2-len(use))+[GLINT]
            if (cx,cy) in FORCE:
                assert set(u for u in use if u!=bg)<=set(FORCE[cx,cy]),use
                use=list(FORCE[cx,cy])
            code={bg:0,use[0]:1,use[1]:2}
            code[use[2]]=3
            if use[0]==bg:code[bg]=0
            i=cy*40+cx;scr[i]=(use[0]&15)<<4|(use[1]&15);col[i]=1 if g else use[2]&15
            for y in range(8):
                b=0
                for x in range(4):b=b<<2|(0 if c[y,x]==bg else code[int(c[y,x])])
                bm[i*8+y]=b
    return bytes(bm),bytes(scr),bytes(col),clash,out,bad
def preview(a,name,bg=BK,glint=WH):
    p=[PAL[bg] if v==BK and False else PAL[glint] if v==GLINT else PAL[v] for v in range(17)]
    rgb=np.zeros((H,W,3),np.uint8)
    for v in range(17):rgb[a==v]=p[v]
    Image.fromarray(rgb).resize((W*6,H*3),0).save(name)
if __name__=='__main__':
    build();a=px()
    bm,scr,col,clash,out,bad=convert(a)
    open('pic_bitmap.bin','wb').write(bm);open('pic_screen.bin','wb').write(scr);open('pic_colour.bin','wb').write(col)
    # which cells shimmer: one bit a cell for the top twelve rows, column 0 in bit 0 of each row's first byte
    GROWS=12;mask=bytearray(GROWS*5);n=0;low=[]
    for cy in range(25):
        for cx in range(40):
            if (out[cy*8:cy*8+8,cx*4:cx*4+4]==GLINT).any():
                if cy<GROWS:mask[cy*5+cx//8]|=1<<(cx&7);n+=1
                else:low.append((cx,cy))
    open('glint.inc','w').write('; made by mkpic.py: the cells whose colour the loader cycles\nGROWS = %d\ngmask\n'%GROWS+''.join('        .byte '+','.join('$%02x'%v for v in mask[r*5:r*5+5])+'\n' for r in range(GROWS)))
    print('shimmering cells:',n,'  below row',GROWS,'(left white):',low)
    preview(out,'pic.png');print('cells over the colour limit (repaired):',clash)
    # the same line of the picture with the other words on it (the loader swaps the two)
    rect(0,184,W,8,BK);text(HINT,(W-twidth(HINT))//2,186,WH,1)
    bm2,scr2,col2,_,out2,_=convert(px())
    assert scr2[23*40:24*40]==scr[23*40:24*40] and col2[23*40:24*40]==col[23*40:24*40]
    open('pic_hint.bin','wb').write(bm2[23*320:24*320]);preview(out2,'pic_hint.png')
    im=Image.open('pic.png').convert('RGB');d=ImageDraw.Draw(im)
    for cx,cy,use in bad:d.rectangle((cx*24,cy*24,cx*24+23,cy*24+23),outline=(255,0,255))
    im.save('pic_clash.png');print(' '.join('%d,%d:%s'%(cx,cy,''.join('%x'%u for u in use)) for cx,cy,use in bad))
