# "Detention Riot": the loader's tune.  An original heavy rock piece in E minor, 150 beats a minute:
# a sixteenth note is five PAL frames.  Three SID voices: lead guitar, rhythm guitar, bass with the drums.
# Writes tune.inc (tables for the player in loader.asm) and tune.json (what should sound, for checking).
import json
NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B']
def n(s):
    s=s.replace('Bb','A#');return NAMES.index(s[:-1])+12*(int(s[-1])-1)
# ---- instruments: attack/decay, sustain/release, wave table, pulse width (high byte of 12 bits, low nibble first... kept simple: one byte = width/16),
#      pulse sweep per frame, vibrato delay (frames, 0 = none), gate length (frames, 0 = until two frames before the next note)
BASS,KICKB,SNARB,CHUG,PWR,PWRHI,LEAD,SNARE,CHUGHI=range(9)
INS={BASS:dict(ad=0x06,sr=0xe8,wt='bass',pw=0x80,pws=0,vib=0,gl=0),
     KICKB:dict(ad=0x06,sr=0xe8,wt='kick',pw=0x80,pws=0,vib=0,gl=0),
     SNARB:dict(ad=0x06,sr=0xe8,wt='snarb',pw=0x80,pws=0,vib=0,gl=0),
     CHUG:dict(ad=0x03,sr=0x04,wt='chug',pw=0x40,pws=0,vib=0,gl=2),
     PWR:dict(ad=0x08,sr=0xc6,wt='pwr',pw=0x30,pws=32,vib=0,gl=0),
     PWRHI:dict(ad=0x08,sr=0x96,wt='pwr',pw=0x58,pws=44,vib=0,gl=0),
     LEAD:dict(ad=0x19,sr=0xb9,wt='lead',pw=0x60,pws=28,vib=10,gl=0),
     SNARE:dict(ad=0x07,sr=0x05,wt='snare',pw=0x80,pws=0,vib=0,gl=3),
     CHUGHI:dict(ad=0x03,sr=0x04,wt='chug',pw=0x68,pws=0,vib=0,gl=2)}
# ---- wave tables: (waveform, pitch) per frame; pitch = semitones above the note, or ('abs',high byte of frequency); 'loop',index-in-table
WT={'bass':[(0x21,0),('loop',0)],
    'kick':[(0x81,('abs',0x18)),(0x41,('abs',0x0e)),(0x41,('abs',0x0a)),(0x41,('abs',0x07)),(0x21,0),('loop',4)],
    'snarb':[(0x81,('abs',0x58)),(0x41,('abs',0x1c)),(0x81,('abs',0x50)),(0x81,('abs',0x48)),(0x81,('abs',0x40)),(0x81,('abs',0x38)),(0x21,0),('loop',6)],
    'snare':[(0x81,('abs',0x58)),(0x41,('abs',0x1c)),(0x81,('abs',0x50)),(0x81,('abs',0x48)),(0x81,('abs',0x40)),('loop',4)],
    'chug':[(0x81,('abs',0x7f)),(0x41,0),('loop',1)],
    'pwr':[(0x41,0),(0x41,7),(0x41,12),('loop',0)],
    'lead':[(0x41,0),('loop',0)]}
# ---- patterns: lists of ('i',instrument) | ('d',steps) | note name | 'r' rest | 't' tie
def P(*ev):return list(ev)
def gal(root,ci=CHUG,pi=PWR,cn='E2'):        # a gallop: accented chord for an eighth, two muted sixteenths
    return [('i',pi),('d',2),root,('i',ci),('d',1),cn,cn]
pat={}
def riff(pi,ci,cn,up):
    t=lambda s:NAMES[n(s)%12]+str(n(s)//12+1+up)
    R1=gal(t('E2'),ci,pi,cn)+gal(t('E2'),ci,pi,cn)+gal(t('G2'),ci,pi,cn)+gal(t('F#2'),ci,pi,cn)
    R2=gal(t('E2'),ci,pi,cn)+gal(t('E2'),ci,pi,cn)+[('i',pi),('d',4),('fx',),t('A#2'),('d',2),t('A2'),t('G2')]
    R2b=gal(t('E2'),ci,pi,cn)+gal(t('E2'),ci,pi,cn)+[('i',pi),('d',2),t('C3'),t('D3'),('d',4),t('E3')]
    return R1,R2,R2b
pat['R1'],pat['R2'],pat['R2b']=riff(PWR,CHUG,'E2',0)
pat['H1'],pat['H2'],pat['H2b']=riff(PWRHI,CHUGHI,'E3',1)
for p in('H2',):pat[p]=[e for e in pat[p] if e!=('fx',)]
def beat(k,root,fill=None):                  # one beat of bass and drums: drum+bass for an eighth, two more sixteenths of bass
    return [('i',k),('d',2),root,('i',BASS),('d',1),root,root]
pat['D1']=beat(KICKB,'E1')+beat(SNARB,'E1')+beat(KICKB,'G1')+beat(SNARB,'F#1')
pat['D2']=beat(KICKB,'E1')+beat(SNARB,'E1')+[('i',KICKB),('d',2),'A#1',('i',SNARB),'A#1',('i',SNARB),'A1',('i',KICKB),'G1']
pat['D2b']=beat(KICKB,'E1')+beat(SNARB,'E1')+[('i',KICKB),('d',2),'C2',('i',SNARB),'D2',('i',KICKB),'E2',('i',SNARE),('d',1),'E2','E2']
pat['REST']=[('d',16),'r']
pat['FILL']=[('d',8),'r',('i',SNARE),('d',2),'E2','E2',('d',1),'E2','E2','E2','E2']
# lead guitar
pat['L1']=[('i',LEAD),('d',6),'B4','E5',('d',4),'G5']
pat['L2']=[('i',LEAD),('d',4),'F#5','E5','E5',('d',2),'D5','B4']
pat['L3']=[('i',LEAD),('d',4),'B4','E5','G5','A5']
pat['L4']=[('i',LEAD),('d',8),'B5',('d',2),'C6','D6',('d',4),'E6']
# chorus: C, D, E minor
pat['C1']=[('i',PWR),('d',2)]+['C3']*8
pat['C2']=[('i',PWR),('d',2)]+['D3']*8
pat['C3']=gal('E2')*4
pat['C4']=gal('E2')*2+[('i',PWR),('d',4),'B2','D3']
def eights(root):return [('i',KICKB),('d',2),root,('i',BASS),root,('i',SNARB),root,('i',BASS),root]*2
pat['K1']=eights('C2');pat['K2']=eights('D2')
pat['K3']=beat(KICKB,'E1')+beat(SNARB,'E1')+beat(KICKB,'E1')+beat(SNARB,'E1')
pat['K4']=beat(KICKB,'E1')+beat(SNARB,'E1')+[('i',KICKB),('d',2),'B1',('i',SNARE),('d',1),'B1','B1',('i',KICKB),('d',2),'D2',('i',SNARE),('d',1),'D2','D2']
pat['M1']=[('i',LEAD),('d',4),'E5','G5',('d',8),'C6']
pat['M2']=[('i',LEAD),('d',4),'F#5','A5',('d',8),'D6']
pat['M3']=[('i',LEAD),('d',8),'E6',('d',2),'D6','B5','G5','E5']
pat['M4']=[('i',LEAD),('d',4),'B5','G5',('d',1),'E5','F#5','G5','A5','B5','C6','D6','E6']
# the last chord
pat['E1']=[('i',LEAD),('d',24),'E5']
pat['E2']=[('i',PWR),('d',24),('fx',),'E2']
pat['E3']=[('i',KICKB),('d',24),'E1']
ORDER=[['REST','REST','H1','H2','H1','H2b','L1','L2','L3','L4','M1','M2','M3','M4','L1','L2','L3','L4','E1'],      # voice 1: lead
       ['R1','R2','R1','R2','R1','R2b','R1','R2','R1','R2b','C1','C2','C3','C4','R1','R2','R1','R2b','E2'],        # voice 2: rhythm
       ['REST','FILL','D1','D2','D1','D2b','D1','D2','D1','D2b','K1','K2','K3','K4','D1','D2','D1','D2b','E3']]    # voice 3: bass and drums
STEP=5;TAIL=50          # frames to a sixteenth note; frames the last chord is left to die away
def length(p):
    d=1;t=0
    for e in pat[p]:
        if e[0]=='d' and isinstance(e,tuple):d=e[1]
        elif isinstance(e,str):t+=d
    return t
for p in pat.values():assert 't' not in p and all(e[1]<=64 for e in p if isinstance(e,tuple) and e[0]=='d')
for o in ORDER:assert [length(p) for p in o]==[length(p) for p in ORDER[0]],[(p,length(p)) for p in o]
STEPS=sum(length(p) for p in ORDER[0]);TICKS=STEPS*STEP
# ---- compile
names=sorted({p for o in ORDER for p in o});pidx={p:i for i,p in enumerate(names)}
def comp(p):
    b=[]
    for e in pat[p]:
        if isinstance(e,tuple):
            if e[0]=='i':b.append(0xc0|e[1])
            elif e[0]=='d':b.append(0x80|(e[1]-1))
            elif e[0]=='fx':b.append(0xfe)
        elif e=='r':b.append(0x60)
        else:b.append(n(e))
    return b+[0xff]
wtw=[];wtn=[];wstart={}
for k,t in WT.items():
    wstart[k]=len(wtw)
    for w,pv in t:
        if w=='loop':wtw.append(0xff);wtn.append(wstart[k]+pv)
        else:wtw.append(w);wtn.append(0x80|pv[1] if isinstance(pv,tuple) else pv)
freq=[round(32.7032*2**(i/12)*16777216/985248) for i in range(73)]
def by(name,l):return name+'\n'+''.join('        .byte '+','.join('$%02x'%v for v in l[i:i+16])+'\n' for i in range(0,len(l),16))
with open('tune.inc','w') as f:
    f.write('; made by mktune.py\nTICKS = %d\nSTEP = %d\nTAIL = %d\nNPAT = %d\n'%(TICKS,STEP,TAIL,len(names)))
    f.write(by('frql',[v&255 for v in freq])+by('frqh',[v>>8 for v in freq]))
    for k in('ad','sr','pw','pws','vib','gl'):f.write(by('i'+k,[INS[i][k] for i in range(len(INS))]))
    f.write(by('iwt',[wstart[INS[i]['wt']] for i in range(len(INS))]))
    f.write(by('wtw',wtw)+by('wtn',wtn))
    for v in range(3):f.write(by('ord%d'%v,[pidx[p] for p in ORDER[v]]+[0xff]))
    f.write('patl    .byte '+','.join('<pat_%s'%p for p in names)+'\npath    .byte '+','.join('>pat_%s'%p for p in names)+'\n')
    for p in names:f.write(by('pat_'+p,comp(p)))
    f.write('KICKI = %d\nSNARI = %d\nSNAREI = %d\n'%(KICKB,SNARB,SNARE))
# ---- what should sound: for every step, each voice's note (or None) and instrument
exp=[]
for v in range(3):
    seq=[];ins=0;d=1;cur=None
    for p in ORDER[v]:
        for e in pat[p]:
            if isinstance(e,tuple):
                if e[0]=='i':ins=e[1]
                elif e[0]=='d':d=e[1]
            elif e=='r':seq+=[None]*d;cur=None
            else:cur=(n(e),ins,len(seq));seq+=[cur]*d
    exp.append(seq)
json.dump(dict(steps=STEPS,ticks=TICKS,step=STEP,tail=TAIL,exp=exp,freq=freq,insdef={i:INS[i] for i in INS},wt={k:[list(x) if not isinstance(x[1],tuple) else [x[0],list(x[1])] for x in t] for k,t in WT.items()},ins={i:INS[i]['wt'] for i in INS}),open('tune.json','w'))
size=sum(len(comp(p)) for p in names)+sum(len(o)+1 for o in ORDER)+2*len(names)+len(wtw)*2+len(INS)*7+146
print('steps',STEPS,'ticks',TICKS,'= %.1f s'%(TICKS/50.125),'patterns',len(names),'data bytes',size)
