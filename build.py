#!/usr/bin/env python3
"""Build HamCom from its Kick Assembler sources.

    python3 build.py --kickass /path/to/KickAss.jar     with Kick Assembler (needs Java)
    python3 build.py --mini                             with tools/minikick.py, the small checking assembler

It makes, in build/:

    HamCom.prg         the game packed behind the loading screen in loader/  - picture, tune, stripes
    hamcom-quick.prg   the game packed behind the plain unpacker in quick/   - RUN and it starts in two seconds
    hamcom-raw.prg     the game exactly as it sits in memory, $0801-$fa15 (too big to load as it stands)
    ldblock.bin        the loading screen's own code and tune (it travels inside HamCom.prg)

and says whether each one is byte for byte the tested release.
"""
import argparse, hashlib, os, re, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'tools'))
import lz

# the tested release (MD5 of each file)
RELEASE = {'hamcom-raw.prg': '9ddf6ef3596ba4f85b066b59bd209e23', 'hamcom-quick.prg': '00637a8d71b1777720fbf0e51c677e98',
           'HamCom.prg': '645b8a050d3594b71f5a073b74f66173', 'ldblock.bin': '54aa2384305370af30b9e11c08f557c2'}
MINI = os.path.join(HERE, 'tools', 'minikick.py')
SPLIT = 0x9100          # the loading screen unpacks the game in two parts: below this address, and from it up
BARLEN = 120            # notches in the loading screen's progress bar

def assemble(folder, src, out, binary=False):
    """assemble folder/src to folder/out (a .prg with its two-byte load address, or a plain binary) and return the bytes"""
    path = os.path.join(HERE, folder, out)
    if os.path.exists(path): os.remove(path)
    if ARGS.mini: cmd = [sys.executable, MINI, src, '-o', out, '--strict'] + (['--bin'] if binary else [])
    else: cmd = ['java', '-jar', os.path.abspath(ARGS.kickass), src, '-o', out] + (['-binfile'] if binary else [])
    r = subprocess.run(cmd, cwd=os.path.join(HERE, folder), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    open(os.path.join(BUILD, src + '.log'), 'w').write(r.stdout)
    if r.returncode or not os.path.exists(path):
        print(r.stdout[-4000:]); sys.exit(f'{folder}/{src} did not assemble (the full output is in build/{src}.log)')
    for line in r.stdout.split('\n'):
        if re.search(r'[Ww]arning:', line): print('   ', line.strip())
    return open(path, 'rb').read()

def set_numbers(rel, values):
    """write new values into the .const/.label lines of a source file, leaving its comments alone"""
    path = os.path.join(HERE, rel); lines = open(path).read().split('\n'); left = dict(values)
    for i, line in enumerate(lines):
        m = re.match(r'(\s*\.(?:const|label)\s+(\w+)\s*=\s*)(\S+)\s*(//.*)?$', line)
        if m and m[2] in left:
            code = m[1] + left.pop(m[2]); lines[i] = (code.ljust(48) + m[4]) if m[4] else code
    if left: sys.exit(f'{rel} has no line for {", ".join(left)}')
    open(path, 'w').write('\n'.join(lines))

def keep(name, data, source=None):
    """save a result in build/ and say whether it is the tested release; if not, say where it differs"""
    open(os.path.join(BUILD, name), 'wb').write(data)
    md5 = hashlib.md5(data).hexdigest(); same = md5 == RELEASE[name]
    verdict = 'identical to the tested release' if same else 'NOT the tested release (' + md5 + ')'
    print(f'  build/{name}: {len(data)} bytes, {-(-len(data) // 254)} disk blocks - {verdict}')
    if not same and source and not ARGS.mini:
        # assemble the same source with the checking assembler and show the first places where the two disagree
        folder, src, binary = source; ref = os.path.join(BUILD, 'reference.tmp')
        subprocess.run([sys.executable, MINI, src, '-o', ref, '--quiet'] + (['--bin'] if binary else []), cwd=os.path.join(HERE, folder))
        r = open(ref, 'rb').read(); os.remove(ref)
        base = 0xc000 if binary else (r[0] | r[1] << 8) - 2
        diffs = [i for i in range(min(len(r), len(data))) if r[i] != data[i]]
        print(f'    {len(diffs)} bytes differ' + (f', and the lengths are {len(data)} and {len(r)}' if len(r) != len(data) else '') + '. The first few:')
        for i in diffs[:10]: print(f'      ${base + i:04x}: Kick Assembler made {data[i]:02x}, the release has {r[i]:02x}')
        print('    (listing/hamcom-listing.txt shows which line each address belongs to)')
    return same

def main():
    ok = True; cache = os.path.join(BUILD, 'packer-cache')
    print('the game')
    raw = assemble('game', 'hamcom.asm', 'hamcom.prg'); os.remove(os.path.join(HERE, 'game', 'hamcom.prg'))
    ok &= keep('hamcom-raw.prg', raw, ('game', 'hamcom.asm', False))
    org = raw[0] | raw[1] << 8; img = raw[2:]; end = org + len(img)
    k = raw.index(0x9e, 2); start = int(raw[k + 1:raw.index(0, k)].decode())      # the SYS number in the game's BASIC line

    print('the plain start-up (packing takes a moment the first time)')
    packed, trace = lz.pack(img, cache); assert lz.unpack(packed) == img
    top = 0x10000 - len(packed)
    for a, b in trace: assert org + b <= top + a, 'the unpacker would catch up with the packed data'
    open(os.path.join(HERE, 'quick', 'packed.bin'), 'wb').write(packed)
    set_numbers('quick/quickconst.asm', dict(ORG=f'${org:04x}', START=f'${start:04x}', PACKLEN=str(len(packed)), PACKTOP=f'${top:04x}'))
    quick = assemble('quick', 'quick.asm', 'quick.prg'); os.remove(os.path.join(HERE, 'quick', 'quick.prg'))
    ok &= keep('hamcom-quick.prg', quick, ('quick', 'quick.asm', False))

    print('the loading screen')
    A = img[:SPLIT - org]; B = img[SPLIT - org:]
    pa, ta = lz.pack(A, cache); pb, tb = lz.pack(B, cache); assert lz.unpack(pa) == A and lz.unpack(pb) == B
    pklen = len(pa) + len(pb); pka = 0xc000 - pklen; parked = 0xc000 - len(pb); pkb = 0xfffa - len(pb)
    assert lz.room(ta, org) <= pka, 'part A would catch up with its own packed data'
    assert SPLIT <= parked, 'part A would overwrite part B'
    assert lz.room(tb, SPLIT) <= pkb, 'part B would catch up with its own packed data'
    assert end <= pkb + len(pb)
    ticks = int(re.search(r'\.const\s+TICKS\s*=\s*(\d+)', open(os.path.join(HERE, 'loader', 'tune.asm')).read())[1])
    rate = -(-len(A) * 256 // (ticks - 120))        # bytes for each tick of the tune, times 256: the bar is full as the last chord lands
    set_numbers('loader/ldconst.asm', dict(ORG=f'${org:04x}', SPLIT=f'${SPLIT:04x}', START=f'${start:04x}', PKA=f'${pka:04x}', PKB=f'${pkb:04x}',
                PKLEN=str(pklen), PKBLEN=str(len(pb)), SCAN0=f'${parked:04x}', RATE=str(rate), BARLEN=str(BARLEN), BARSTEP=str(len(A) // BARLEN)))
    block = assemble('loader', 'ldblock.asm', 'ldblock.bin', binary=True)
    ok &= keep('ldblock.bin', block, ('loader', 'ldblock.asm', True))
    assert len(block) == 0xfe8, 'ldblock.asm must fill $c000-$cfe7 exactly'
    L = lambda f: open(os.path.join(HERE, 'loader', f), 'rb').read()
    for name, data in (('lz1.bin', block), ('lz2.bin', L('pic_bitmap.bin')), ('lzc.bin', L('pic_colour.bin'))):
        p, _ = lz.pack(data, cache); assert lz.unpack(p) == data; open(os.path.join(HERE, 'loader', name), 'wb').write(p)
    open(os.path.join(HERE, 'loader', 'game.lz'), 'wb').write(pa + pb)
    full = assemble('loader', 'loader.asm', 'loader.prg'); os.remove(os.path.join(HERE, 'loader', 'loader.prg'))
    fend = 0x0801 + len(full) - 2
    assert fend <= 0xbc00, 'the file runs into the place where the picture\'s colours are unpacked'
    assert fend - pklen <= pka, 'the packed game must move upwards, not downwards'
    ok &= keep('HamCom.prg', full, ('loader', 'loader.asm', False))
    print('everything is the tested release' if ok else 'something differs from the tested release: see above')
    return 0 if ok else 1

if __name__ == '__main__':
    ap = argparse.ArgumentParser(description='Build HamCom from its Kick Assembler sources.')
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument('--kickass', metavar='JAR', help='path to KickAss.jar (Kick Assembler 5; needs Java)')
    g.add_argument('--mini', action='store_true', help='use tools/minikick.py instead of Kick Assembler')
    ARGS = ap.parse_args()
    BUILD = os.path.join(HERE, 'build'); os.makedirs(BUILD, exist_ok=True)
    sys.exit(main())
