#!/usr/bin/env python3
"""Make an address-and-bytes listing of a program, from the same pass that assembles it (tools/minikick.py).

usage: listing.py main.asm [--title "text"] > listing.txt

Each source line is shown once, with the address it was assembled at and the first bytes it made. "+N" after
the bytes means N more that are not shown; "xN" means the line was assembled N times (inside a .for loop), and
the address and bytes are those of the first time. Lines inside a macro have no address of their own: the
bytes appear on each line that calls the macro. Names in a "virtual" block have addresses but make no bytes."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import minikick

SHOW = 5
def listing(main, title=None, out=sys.stdout):
    main = os.path.abspath(main); asm = minikick.Assembler(main).assemble()
    first = {}; count = {}
    for r in asm.recs:
        k = (r[0], r[1])
        count[k] = count.get(k, 0) + 1
        if k not in first: first[k] = (r[4], r[3]) if r[3] is not None else (r[2], None, r[4])
    calls = {}
    for f, l, pc, data in asm.calls: calls.setdefault((f, l), (pc, data))
    glob = asm.globals()
    lo, img = asm.image(); base = os.path.dirname(os.path.abspath(main))
    w = out.write
    w('=' * 118 + '\n'); w((title or os.path.basename(main)) + f'   ${lo:04x}-${lo + len(img) - 1:04x}, {len(img)} bytes\n'); w('=' * 118 + '\n')
    def emit(path, depth=0):
        path = os.path.abspath(path); rel = os.path.relpath(path, os.path.dirname(base))
        if depth: w(f'{"":26}// ---- {rel}\n')
        inmacro = False
        for n, raw in enumerate(open(path).read().rstrip('\n').split('\n'), 1):
            code = minikick.strip_comment(raw).strip(); k = (path, n); col = ''
            if re.match(r'\.macro\b', code): inmacro = True
            if inmacro:
                if code.startswith('}'): inmacro = False
            elif k in calls: col = fmt(calls[k][0], calls[k][1], 1)
            elif k in first:
                v = first[k]
                col = fmt(v[0], v[1], count[k]) if v[1] is not None else f'{v[0]:04x}  ({v[2]})'
            else:
                m = re.match(r'@?([A-Za-z_]\w*):$', code)          # a label on a line of its own
                if m and m[1] in glob: col = f'{glob[m[1]]:04x}'
            w((col.ljust(26) + raw).rstrip() + '\n')
            m = re.match(r'#import\s+"([^"]+)"', code)
            if m:
                emit(os.path.join(os.path.dirname(path), m[1]), depth + 1)
                w(f'{"":26}// ---- {rel} (continued)\n')
    def fmt(pc, data, times):
        t = ' '.join(f'{b:02x}' for b in data[:SHOW])
        if len(data) > SHOW: t += f' +{len(data) - SHOW}'
        if times > 1: t += f' x{times}'
        return f'{pc:04x}  {t}'
    emit(main)

if __name__ == '__main__':
    a = sys.argv[1:]; title = a[a.index('--title') + 1] if '--title' in a else None
    listing(a[0], title)
