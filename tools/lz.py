# HamCom's packer. The format: a byte N in 1..127 = N plain bytes follow; 128+L-3 = copy L bytes (3..130) from
# OFFSET (two bytes, low first) back in what has been written; 0 = end. The unpackers are quick/quick.asm and
# loader/loader.asm. It finds the longest earlier match at each place, then picks the cheapest way through.
import hashlib,os,pickle
from collections import defaultdict
MAXL=130
def pack(d,cache=None):
    """returns (packed bytes, trace) where trace lists (packed bytes read, plain bytes written) after each copy.
    cache: a file in which results are remembered, so that packing the same data again is instant"""
    key=hashlib.md5(bytes(d)).hexdigest();C={}
    if cache and os.path.exists(cache):
        try:C=pickle.load(open(cache,'rb'))
        except Exception:C={}
    if key in C:return C[key]
    d=bytes(d);n=len(d)
    best=[(0,0)]*n;Hh=defaultdict(list)
    for i in range(n-3):
        k=d[i:i+3];bl=0;bo=0
        for j in reversed(Hh[k][-256:]):
            l=3
            while l<MAXL and i+l<n and d[j+l]==d[i+l]:l+=1
            if l>bl:bl,bo=l,i-j
            if bl==MAXL:break
        best[i]=(bl,bo);Hh[k].append(i)
    INF=1<<30;cost=[INF]*(n+1);cost[n]=0;ch=[None]*n
    for i in range(n-1,-1,-1):
        cost[i]=cost[i+1]+1.1;ch[i]=(0,1)
        bl,bo=best[i]
        for l in {bl,*(x for x in(3,4,5,6,8,12,16,24,32,64) if x<=bl)}:
            if l>=3 and cost[i+l]+3<cost[i]:cost[i]=cost[i+l]+3;ch[i]=(bo,l)
    out=bytearray();i=0;lit=bytearray();trace=[]
    def flush():
        nonlocal lit
        while lit:
            c=lit[:127];lit=lit[127:];out.append(len(c));out.extend(c)
    while i<n:
        o,l=ch[i]
        if o==0:lit.append(d[i]);i+=1
        else:flush();out+=bytes([128+l-3,o&255,o>>8]);i+=l;trace.append((len(out),i))
    flush();out.append(0)
    C[key]=(bytes(out),trace)
    if cache:pickle.dump(C,open(cache,'wb'))
    return C[key]
def unpack(p):
    o=bytearray();i=0
    while True:
        t=p[i];i+=1
        if t==0:return bytes(o)
        if t<128:o+=p[i:i+t];i+=t
        else:
            l=t-128+3;off=p[i]|p[i+1]<<8;i+=2
            for _ in range(l):o.append(o[-off])
def room(trace,org):
    """lowest address the packed data may start at for unpacking in place from org upwards"""
    return max([org+b-a for a,b in trace] or [org])
