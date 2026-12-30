#!/usr/bin/env python3
"""minikick - a small, independent assembler for the subset of Kick Assembler 5 syntax that the HamCom sources use.

It exists to answer one question without trusting the conversion tools: do these Kick Assembler sources still
describe exactly the same bytes as the tested game? It also records which source line made which bytes, which is
what the address-and-bytes listing is made from.

It follows Kick Assembler's rules where they matter for the bytes:
  * zero-page addressing is chosen only when the operand's value is already known the first time the line is met
    (a forward reference gets an absolute address);
  * labels made inside a .for body, an .if, a macro or a .pseudopc block live in a scope of their own, and a label
    written @name goes to the outermost scope; !multi labels are looked for in the current scope first, then outwards.

It is not Kick Assembler and does not try to be: anything outside the subset is an error, and the scripting
language is not there at all (only .for loops, .if, macros with plain arguments, and the "i" of a .fill).

usage: minikick.py main.asm [-o out.prg] [--bin] [--cmp reference] [--quiet] [--strict]
  --bin      write a plain binary, without the two-byte load address
  --cmp F    compare the result with file F and show where they differ
  --strict   also refuse a .const or .label that is used before the line that defines it
"""
import re, sys, os

class AsmError(Exception): pass

OPS = {}
def _ops():
    t = """adc imm69 zp65 zpx75 abs6d absx7d absy79 indx61 indy71|and imm29 zp25 zpx35 abs2d absx3d absy39 indx21 indy31
asl imp0a zp06 zpx16 abs0e absx1e|bcc rel90|bcs relb0|beq relf0|bmi rel30|bne reld0|bpl rel10|bvc rel50|bvs rel70|bit zp24 abs2c|brk imp00
clc imp18|cld impd8|cli imp58|clv impb8|cmp immc9 zpc5 zpxd5 abscd absxdd absyd9 indxc1 indyd1|cpx imme0 zpe4 absec|cpy immc0 zpc4 abscc
dec zpc6 zpxd6 absce absxde|dex impca|dey imp88|eor imm49 zp45 zpx55 abs4d absx5d absy59 indx41 indy51|inc zpe6 zpxf6 absee absxfe
inx impe8|iny impc8|jmp abs4c ind6c|jsr abs20|lda imma9 zpa5 zpxb5 absad absxbd absyb9 indxa1 indyb1|ldx imma2 zpa6 zpyb6 absae absybe
ldy imma0 zpa4 zpxb4 absac absxbc|lsr imp4a zp46 zpx56 abs4e absx5e|nop impea|ora imm09 zp05 zpx15 abs0d absx1d absy19 indx01 indy11
pha imp48|php imp08|pla imp68|plp imp28|rol imp2a zp26 zpx36 abs2e absx3e|ror imp6a zp66 zpx76 abs6e absx7e|rti imp40|rts imp60
sbc imme9 zpe5 zpxf5 absed absxfd absyf9 indxe1 indyf1|sec imp38|sed impf8|sei imp78|sta zp85 zpx95 abs8d absx9d absy99 indx81 indy91
stx zp86 zpy96 abs8e|sty zp84 zpx94 abs8c|tax impaa|tay impa8|tsx impba|txa imp8a|txs imp9a|tya imp98"""
    for part in t.replace('\n', '|').split('|'):
        w = part.split(); OPS[w[0]] = {}
        for m in w[1:]:
            k = re.match(r'([a-z]+)([0-9a-f]{2})$', m); OPS[w[0]][k[1]] = int(k[2], 16)
_ops()

TOK = re.compile(r'''\s*(?:(?P<hex>\$[0-9a-fA-F]+)|(?P<bin>%[01]+)|(?P<num>\d+)|(?P<ml>![A-Za-z_]*[+-]+)|(?P<str>@?"(?:[^"\\]|\\.)*")
                     |(?P<id>[A-Za-z_]\w*)|(?P<op><<|>>|==|!=|<=|>=|&&|\|\||[-+*/()<>&|^!,.]))''', re.X)
def tokenize(s):
    out = []; i = 0; s = s.rstrip()
    while i < len(s):
        m = TOK.match(s, i)
        if not m or m.end() == i: raise AsmError('cannot read expression: ' + s[i:])
        out.append((m.lastgroup, m.group(m.lastgroup))); i = m.end()
    return out

class Expr:
    """parsed expression; value(env) gives an int, or None while something in it is not known yet"""
    def __init__(s, text):
        s.text = text; s.t = tokenize(text); s.i = 0; s.tree = s.p_or()
        if s.i != len(s.t): raise AsmError('left over in expression: ' + text)
    def peek(s): return s.t[s.i] if s.i < len(s.t) else (None, None)
    def take(s, v=None):
        k = s.peek()
        if v is not None and k[1] != v: raise AsmError(f'expected {v} in {s.text}')
        s.i += 1; return k
    def binary(s, sub, ops):
        a = sub()
        while s.peek()[0] == 'op' and s.peek()[1] in ops:
            o = s.take()[1]; a = (o, a, sub())
        return a
    def p_or(s): return s.binary(s.p_and, ('||',))
    def p_and(s): return s.binary(s.p_bor, ('&&',))
    def p_bor(s): return s.binary(s.p_bxor, ('|',))
    def p_bxor(s): return s.binary(s.p_band, ('^',))
    def p_band(s): return s.binary(s.p_cmp, ('&',))
    def p_cmp(s): return s.binary(s.p_shift, ('==', '!=', '<', '>', '<=', '>='))
    def p_shift(s): return s.binary(s.p_add, ('<<', '>>'))
    def p_add(s): return s.binary(s.p_mul, ('+', '-'))
    def p_mul(s): return s.binary(s.p_unary, ('*', '/'))
    def p_unary(s):
        k = s.peek()
        if k[0] == 'op' and k[1] in ('-', '<', '>', '!'):
            s.take(); return ('u' + k[1], s.p_unary())
        return s.p_primary()
    def p_primary(s):
        k, v = s.take()
        if k == 'hex': return ('n', int(v[1:], 16))
        if k == 'bin': return ('n', int(v[1:], 2))
        if k == 'num': return ('n', int(v))
        if k == 'ml': return ('ml', v)
        if k == 'str': return ('s', unstring(v))
        if k == 'op' and v == '(':
            e = s.p_or(); s.take(')'); return e
        if k == 'op' and v == '*': return ('pc',)
        if k == 'id':
            if s.peek() == ('op', '.'):
                s.take(); f = s.take()[1]; s.take('(')
                if f == 'size': s.take(')'); return ('size', v)
                if f == 'charAt': e = s.p_or(); s.take(')'); return ('charAt', v, e)
                raise AsmError('unknown function ' + f)
            return ('id', v)
        raise AsmError(f'unexpected {v!r} in {s.text}')
    def names(s, t=None):
        t = s.tree if t is None else t; out = set()
        if t[0] in ('id', 'size', 'charAt'): out.add(t[1])
        for x in t[1:]:
            if isinstance(x, tuple): out |= s.names(x)
        return out
    def value(s, asm, t=None):
        t = s.tree if t is None else t; k = t[0]
        if k == 'n': return t[1]
        if k == 's': return t[1]
        if k == 'pc': return asm.pc
        if k == 'id': return asm.lookup(t[1])
        if k == 'ml': return asm.multi(t[1])
        if k == 'size':
            v = asm.lookup(t[1]); return None if v is None else len(v)
        if k == 'charAt':
            v = asm.lookup(t[1]); i = s.value(asm, t[2])
            if v is None or i is None: return None
            if asm.encoding != 'ascii': raise AsmError('charAt() is only modelled for the "ascii" encoding')
            return ord(v[i])
        if k[0] == 'u' and len(t) == 2:
            a = s.value(asm, t[1])
            if a is None: return None
            return {'u-': -a, 'u<': a & 255, 'u>': (a >> 8) & 255, 'u!': int(not a)}[k]
        a = s.value(asm, t[1]); b = s.value(asm, t[2])
        if a is None or b is None: return None
        if k == '/':
            if a % b: raise AsmError('division with a remainder: Kick Assembler would keep the fraction')
            return a // b
        return {'+': lambda: a + b, '-': lambda: a - b, '*': lambda: a * b, '<<': lambda: a << b, '>>': lambda: a >> b,
                '&': lambda: a & b, '|': lambda: a | b, '^': lambda: a ^ b, '==': lambda: int(a == b), '!=': lambda: int(a != b),
                '<': lambda: int(a < b), '>': lambda: int(a > b), '<=': lambda: int(a <= b), '>=': lambda: int(a >= b),
                '&&': lambda: int(bool(a) and bool(b)), '||': lambda: int(bool(a) or bool(b))}[k]()

def unstring(v):
    if v.startswith('@'):
        return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m[1], m[1]), v[2:-1])
    return v[1:-1]

def strip_comment(line):
    q = False; i = 0
    while i < len(line):
        c = line[i]
        if q:
            if c == '\\': i += 1
            elif c == '"': q = False
        elif c == '"': q = True
        elif line.startswith('//', i): return line[:i].rstrip()
        i += 1
    return line.rstrip()

def split_args(s):
    out = []; depth = 0; q = False; cur = ''; i = 0
    while i < len(s):
        ch = s[i]
        if q:
            cur += ch
            if ch == '\\': i += 1; cur += s[i]
            elif ch == '"': q = False
        elif ch == '"': q = True; cur += ch
        elif ch == '(': depth += 1; cur += ch
        elif ch == ')': depth -= 1; cur += ch
        elif ch == ',' and depth == 0: out.append(cur.strip()); cur = ''
        else: cur += ch
        i += 1
    if cur.strip() or out: out.append(cur.strip())
    return out

SCREEN = {}
for c in range(0x20, 0x40): SCREEN[chr(c)] = c
for c in range(26): SCREEN[chr(97 + c)] = 1 + c; SCREEN[chr(65 + c)] = 0x41 + c
SCREEN['@'] = 0

class Node:
    def __init__(s, kind, file, line, label, **kw):
        s.kind = kind; s.file = file; s.line = line; s.label = label; s.__dict__.update(kw)

class Assembler:
    def __init__(s, main):
        s.main = os.path.abspath(main); s.files = []; s.lines = []; s.load(s.main)
        s.exprs = {}; s.warnings = []; s.macros = {}; s.pos = 0; s.tree = s.parse_block(top=True)
    # ---------------------------------------------------------------- reading
    def load(s, path):
        if path in s.files: return
        s.files.append(path)
        for no, raw in enumerate(open(path).read().split('\n'), 1):
            m = re.match(r'\s*#import\s+"([^"]+)"', raw)
            if m: s.load(os.path.join(os.path.dirname(path), m[1]))
            else: s.lines.append((path, no, raw))
    def ex(s, text):
        text = text.strip()
        if text not in s.exprs: s.exprs[text] = Expr(text)
        return s.exprs[text]
    def parse_block(s, top=False):
        out = []
        while s.pos < len(s.lines):
            file, no, raw = s.lines[s.pos]; code = strip_comment(raw).strip(); s.pos += 1
            if not code: continue
            try:
                if code.startswith('}'):
                    if top: raise AsmError('unmatched }')
                    s.closer = code; return out
                label = None
                m = re.match(r'(![A-Za-z_]\w*|!|@?[A-Za-z_]\w*):\s*', code)
                if m: label = m[1]; code = code[m.end():]
                mk = lambda kind, **kw: Node(kind, file, no, label, **kw)
                if not code: out.append(mk('nop')); continue
                m = re.match(r'\.for\s*\(\s*var\s+(\w+)\s*=\s*(.+?);\s*\1\s*<\s*(.+?);\s*\1\+\+\s*\)\s*\{$', code)
                if m:
                    body = s.parse_block(); s.need_close()
                    out.append(mk('for', var=m[1], lo=s.ex(m[2]), hi=s.ex(m[3]), body=body)); continue
                m = re.match(r'\.if\s*\((.+)\)\s*\{$', code)
                if m:
                    arms = []; cond = s.ex(m[1]); els = None
                    while True:
                        body = s.parse_block(); arms.append((cond, body)); c = s.closer
                        if c == '}': break
                        k = re.match(r'\}\s*else\s*\.if\s*\((.+)\)\s*\{$', c)
                        if k: cond = s.ex(k[1]); continue
                        if re.match(r'\}\s*else\s*\{$', c):
                            els = s.parse_block(); s.need_close(); break
                        raise AsmError('cannot read ' + c)
                    out.append(mk('if', arms=arms, els=els)); continue
                m = re.match(r'\.macro\s+(\w+)\s*\(([^)]*)\)\s*\{$', code)
                if m:
                    body = s.parse_block(); s.need_close()
                    out.append(mk('macro', name=m[1], params=[p.strip() for p in m[2].split(',') if p.strip()], body=body)); continue
                m = re.match(r'\.pseudopc\s+(.+?)\s*\{$', code)
                if m:
                    body = s.parse_block(); s.need_close()
                    out.append(mk('pseudopc', at=s.ex(m[1]), body=body)); continue
                m = re.match(r'\.(const|label)\s+(@?\w+)\s*=\s*(.+)$', code)
                if m: out.append(mk('const', name=m[2], e=s.ex(m[3]))); continue
                m = re.match(r'\*\s*=\s*(.+?)(?:\s+"([^"]*)")?(\s+virtual)?$', code)
                if m: out.append(mk('org', e=s.ex(m[1]), name=m[2] or '', virtual=bool(m[3]))); continue
                m = re.match(r'\.(byte|word)\s+(.+)$', code)
                if m: out.append(mk('data', size=1 if m[1] == 'byte' else 2, es=[s.ex(a) for a in split_args(m[2])])); continue
                m = re.match(r'\.text\s+(@?".*")$', code)
                if m: out.append(mk('text', text=unstring(m[1]))); continue
                m = re.match(r'\.fill\s+(.+)$', code)
                if m:
                    a = split_args(m[1]); out.append(mk('fill', n=s.ex(a[0]), e=s.ex(a[1]))); continue
                m = re.match(r'\.import\s+binary\s+"([^"]+)"$', code)
                if m: out.append(mk('bin', path=os.path.join(os.path.dirname(file), m[1]))); continue
                m = re.match(r'\.align\s+(.+)$', code)
                if m: out.append(mk('align', e=s.ex(m[1]))); continue
                m = re.match(r'\.errorif\s+(.+)$', code)
                if m:
                    a = split_args(m[1]); out.append(mk('errorif', e=s.ex(a[0]), msg=unstring(a[1]))); continue
                m = re.match(r'\.encoding\s+"([^"]+)"$', code)
                if m: out.append(mk('encoding', name=m[1])); continue
                if code.startswith('.'): raise AsmError('directive not in the subset: ' + code)
                m = re.match(r'([A-Za-z_]\w*)\s*\((.*)\)$', code)
                if m and m[1].lower() not in OPS:
                    out.append(mk('call', name=m[1], args=[(a if a.startswith(('"', '@"')) else s.ex(a)) for a in split_args(m[2])])); continue
                m = re.match(r'([A-Za-z]{3})(?:\s+(.+))?$', code)
                if m and m[1].lower() in OPS:
                    out.append(mk('ins', op=m[1].lower(), **s.operand(m[1].lower(), (m[2] or '').strip()))); continue
                raise AsmError('cannot read: ' + code)
            except AsmError as e:
                raise AsmError(f'{os.path.basename(file)}:{no}: {e}')
        if not top: raise AsmError('missing } at end of file')
        return out
    def need_close(s):
        if s.closer != '}': raise AsmError('expected } but found ' + s.closer)
    def operand(s, op, o):
        if not o: return dict(mode='imp', e=None)
        if 'rel' in OPS[op]: return dict(mode='rel', e=s.ex(o))
        if o.startswith('#'): return dict(mode='imm', e=s.ex(o[1:]))
        m = re.match(r'\((.+)\)\s*,\s*[yY]$', o)
        if m and balanced(m[1]): return dict(mode='indy', e=s.ex(m[1]))
        m = re.match(r'\((.+),\s*[xX]\)$', o)
        if m and balanced(m[1]): return dict(mode='indx', e=s.ex(m[1]))
        m = re.match(r'\((.+)\)$', o)
        if m and balanced(m[1]) and op == 'jmp': return dict(mode='ind', e=s.ex(m[1]))
        m = re.match(r'(.+),\s*([xXyY])$', o)
        if m: return dict(mode='a' + m[2].lower(), e=s.ex(m[1]))
        return dict(mode='a', e=s.ex(o))
    # ---------------------------------------------------------------- symbols
    def lookup(s, name):
        for sc in reversed(s.scopes):
            if name in sc['vars']: return sc['vars'][name]
            k = (sc['id'], name)
            if k in s.sym: return s.sym[k]
            if s.passno > 1 and k in s.prev:
                # a symbol from a .const/.label directive used before that line: noted, for the strict check
                if s.kind.get(k) == 'const': s.early.add((s.where(), name))
                return s.prev[k]
        return None
    def define(s, name, value, node, kind='label'):
        sid = s.scopes[-1]['id']
        if name.startswith('@'): name = name[1:]; sid = ()       # Kick Assembler: @ puts the symbol in the root scope
        k = (sid, name)
        if k in s.defined: raise AsmError(f'{os.path.basename(node.file)}:{node.line}: {name} defined twice')
        s.defined.add(k); s.sym[k] = value; s.kind[k] = kind
    def multi(s, ref):
        name = ref.rstrip('+-'); d = ref[len(name):]; fwd = d[0] == '+'; n = len(d)
        table = s.prevmulti if s.passno > 1 else s.mdefs
        seq = s.seq; found = None
        for depth in range(len(s.scopes) - 1, -1, -1):
            lst = [x for x in table.get((s.scopes[depth]['id'], name), [])]
            if fwd: c = [x for x in lst if x[0] > seq]
            else: c = [x for x in lst if x[0] <= seq][::-1]
            if len(c) >= n: found = c[n - 1]; break
        if s.passno > 1:
            flat = sorted(x for (sid, nm), l in table.items() if nm == name for x in l)
            c = [x for x in flat if x[0] > seq] if fwd else [x for x in flat if x[0] <= seq][::-1]
            f2 = c[n - 1] if len(c) >= n else None
            if found is None: raise AsmError(f'{s.where()}: no label for {ref}')
            if f2 != found: s.warnings.append(f'{s.where()}: {ref} means a different place here than in the 64tass original')
        return None if found is None else found[1]
    def where(s): return f'{os.path.basename(s.node.file)}:{s.node.line}'
    # ---------------------------------------------------------------- assembling
    def assemble(s):
        s.prev = {}; s.prevmulti = {}; s.zpchoice = {}; s.kind = {}; s.early = set()
        for s.passno in range(1, 8):
            s.sym = {}; s.defined = set(); s.mdefs = {}; s.scopes = [dict(id=(), vars={})]; s.seq = 0; s.kickfirst = None
            s.mem = bytearray(65536); s.used = bytearray(65536); s.pc = 0; s.rpc = 0; s.virtual = False; s.encoding = 'screencode_mixed'
            s.recs = []; s.calls = []; s.blocks = []; s.errors = []; s.macros = {}; s.pseudo = 0
            s.run(s.tree)
            stable = s.passno > 1 and s.sym == s.prev and s.mdefs == s.prevmulti
            s.prev = s.sym; s.prevmulti = s.mdefs
            if stable: break
        else: raise AsmError('labels never settled')
        if s.errors: raise AsmError('\n'.join(s.errors))
        return s
    def emit(s, node, data):
        if not s.virtual:
            for i, b in enumerate(data):
                a = s.rpc + i
                if a > 0xffff: raise AsmError(f'{s.where()}: past the end of memory')
                if s.used[a]: raise AsmError(f'{s.where()}: address ${a:04x} is written twice')
                s.mem[a] = b & 255; s.used[a] = 1
            s.recs.append((node.file, node.line, s.rpc, bytes(x & 255 for x in data), s.pc))
        elif data: s.recs.append((node.file, node.line, s.pc, None, len(data)))
        s.pc += len(data); s.rpc += len(data)
    def run(s, nodes):
        for node in nodes:
            s.node = node; s.seq += 1
            try: s.step(node)
            except AsmError as e:
                if ':' in str(e).split(' ')[0]: raise
                raise AsmError(f'{s.where()}: {e}')
    def step(s, node):
        k = node.kind
        if node.label and k != 'macro':
            if node.label.startswith('!'):
                s.mdefs.setdefault((s.scopes[-1]['id'], node.label), []).append((s.seq, s.pc))
            else: s.define(node.label, s.pc, node)
        if k == 'nop': return
        if k == 'ins':
            op = node.op; mode = node.mode; v = node.e.value(s) if node.e else None
            if mode == 'imp': s.emit(node, [OPS[op]['imp']]); return
            if mode == 'rel':
                d = 0 if v is None else v - (s.pc + 2)
                if v is not None and not -128 <= d <= 127: raise AsmError(f'branch out of reach ({d})')
                s.emit(node, [OPS[op]['rel'], d & 255]); return
            if mode in ('imm', 'indx', 'indy'):
                if v is not None and not -128 <= v <= 255: raise AsmError(f'value {v} does not fit a byte')
                s.emit(node, [OPS[op][mode], (v or 0) & 255]); return
            if mode == 'ind': s.emit(node, [OPS[op]['ind'], (v or 0) & 255, ((v or 0) >> 8) & 255]); return
            zp, ab = {'a': ('zp', 'abs'), 'ax': ('zpx', 'absx'), 'ay': ('zpy', 'absy')}[mode]
            key = (s.seq, tuple(sc['id'] for sc in s.scopes))
            if s.passno == 1:
                # Kick Assembler's rule: zero page only if the value is known now, on first meeting the line
                s.zpchoice[key] = v is not None and 0 <= v <= 255 and zp in OPS[op]
            usezp = s.zpchoice[key]
            if s.passno > 1 and not usezp and v is not None and 0 <= v <= 255 and zp in OPS[op]:
                s.warnings.append(f'{s.where()}: zero-page value used before it is defined: Kick Assembler takes the long form')
            if usezp: s.emit(node, [OPS[op][zp], (v or 0) & 255])
            else:
                if ab not in OPS[op]: raise AsmError(f'{op} has no such addressing mode')
                s.emit(node, [OPS[op][ab], (v or 0) & 255, ((v or 0) >> 8) & 255])
            return
        if k == 'const':
            s.define(node.name, node.e.value(s), node, 'const'); return
        if k == 'org':
            v = node.e.value(s)
            if v is None: raise AsmError('* = needs a known address')
            s.pc = s.rpc = v; s.virtual = node.virtual; s.blocks.append((v, node.name, node.virtual)); return
        if k == 'data':
            out = []
            for e in node.es:
                v = e.value(s) or 0
                out += [v & 255] if node.size == 1 else [v & 255, (v >> 8) & 255]
            s.emit(node, out); return
        if k == 'text':
            if s.encoding == 'ascii': s.emit(node, [ord(c) for c in node.text])
            elif s.encoding == 'screencode_mixed': s.emit(node, [SCREEN[c] for c in node.text])
            else: raise AsmError('encoding not modelled: ' + s.encoding)
            return
        if k == 'fill':
            n = node.n.value(s)
            if n is None: raise AsmError('the size of a .fill must be known at once')
            if n < 0: raise AsmError(f'.fill of {n} bytes')
            sc = dict(id=s.scopes[-1]['id'], vars={}); s.scopes.append(sc); out = []
            for i in range(n):
                sc['vars']['i'] = i; out.append((node.e.value(s) or 0) & 255)
            s.scopes.pop(); s.emit(node, out); return
        if k == 'bin': s.emit(node, open(node.path, 'rb').read()); return
        if k == 'align':
            n = node.e.value(s); s.emit(node, [0] * ((-s.pc) % n)); return
        if k == 'errorif':
            v = node.e.value(s)
            if s.passno > 1 and v: s.errors.append(f'{s.where()}: {node.msg}')
            return
        if k == 'encoding': s.encoding = node.name; return
        if k == 'macro': s.macros[node.name] = node; return
        if k == 'call':
            if node.name not in s.macros: raise AsmError('no macro called ' + node.name)
            mac = s.macros[node.name]; vals = [(unstring(a) if isinstance(a, str) else a.value(s)) for a in node.args]
            if len(vals) != len(mac.params): raise AsmError('wrong number of arguments for ' + node.name)
            seq = s.seq; s.scopes.append(dict(id=s.scopes[-1]['id'] + (('m', seq),), vars=dict(zip(mac.params, vals))))
            first = len(s.recs); pc0 = s.pc
            s.run(mac.body); s.scopes.pop()
            s.calls.append((node.file, node.line, pc0, b''.join(r[3] for r in s.recs[first:] if r[3] is not None)))   # for the listing
            return
        if k == 'for':
            lo = node.lo.value(s); hi = node.hi.value(s); seq = s.seq
            if lo is None or hi is None: raise AsmError('loop bounds must be known at once')
            for i in range(lo, hi):
                s.scopes.append(dict(id=s.scopes[-1]['id'] + ((seq, i),), vars={node.var: i})); s.run(node.body); s.scopes.pop()
            return
        if k == 'if':
            seq = s.seq
            for n, (cond, body) in enumerate(node.arms):
                v = cond.value(s)
                if v is None: raise AsmError('.if needs a known condition')
                if v:
                    s.scopes.append(dict(id=s.scopes[-1]['id'] + ((seq, 'if', n),), vars={})); s.run(body); s.scopes.pop(); return
            if node.els is not None:
                s.scopes.append(dict(id=s.scopes[-1]['id'] + ((seq, 'else'),), vars={})); s.run(node.els); s.scopes.pop()
            return
        if k == 'pseudopc':
            v = node.at.value(s)
            if v is None: raise AsmError('.pseudopc needs a known address')
            save = s.pc; s.pc = v; start = s.rpc
            # Kick Assembler may treat the block as a scope of its own (the manual does not say): be as strict as that
            s.scopes.append(dict(id=s.scopes[-1]['id'] + ((s.seq, 'pseudopc'),), vars={}))
            s.run(node.body); s.scopes.pop(); s.pc = save + (s.rpc - start); return
        raise AsmError('unknown node ' + k)
    # ---------------------------------------------------------------- results
    def image(s):
        used = [a for a in range(65536) if s.used[a]]
        lo, hi = used[0], used[-1]
        return lo, bytes(s.mem[lo:hi + 1])
    def globals(s): return {name: v for (sid, name), v in s.sym.items() if sid == () and v is not None}

def balanced(t):
    d = 0
    for c in t:
        d += c == '('; d -= c == ')'
        if d < 0: return False
    return d == 0

def main():
    a = sys.argv[1:]; src = a[0]; out = a[a.index('-o') + 1] if '-o' in a else None; ref = a[a.index('--cmp') + 1] if '--cmp' in a else None
    try: asm = Assembler(src).assemble()
    except AsmError as e:
        print('ERROR', e); sys.exit(1)
    lo, img = asm.image()
    data = img if '--bin' in a else bytes([lo & 255, lo >> 8]) + img
    if out: open(out, 'wb').write(data)
    if '--quiet' not in a:
        print(f'{os.path.basename(src)}: ${lo:04x}-${lo + len(img) - 1:04x}, {len(img)} bytes, {asm.passno} passes, {len(asm.warnings)} warnings')
        for w in asm.warnings[:30]: print('  warning:', w)
    if '--strict' in a and asm.early:
        # .const/.label symbols met before the line that defines them. Kick Assembler may accept these, but
        # nothing guarantees it for .const, so the sources are kept free of them.
        print(f'  {len(asm.early)} uses of a .const/.label before its definition:')
        for w, n in sorted(asm.early)[:40]: print(f'    {w}: {n}')
        sys.exit(3)
    if ref:
        r = open(ref, 'rb').read()
        if r == data: print(f'  identical to {ref} ({len(data)} bytes)')
        else:
            print(f'  DIFFERENT from {ref}: lengths {len(data)} / {len(r)}')
            hdr = 0 if '--bin' in a else 2; shown = 0; byaddr = {}
            for rec in asm.recs:
                if rec[3] is not None:
                    for i in range(len(rec[3])): byaddr[rec[2] + i] = rec
            last = None
            for i in range(hdr, min(len(data), len(r))):
                if data[i] != r[i]:
                    rec = byaddr.get(lo + i - hdr)
                    if rec is not last:
                        print(f'    ${lo + i - hdr:04x}: ours {data[i]:02x} reference {r[i]:02x}   {os.path.basename(rec[0]) if rec else "(gap)"}:{rec[1] if rec else ""}')
                        shown += 1; last = rec
                    if shown >= 12: break
            sys.exit(2)
if __name__ == '__main__': main()
