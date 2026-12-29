#!/usr/bin/env python3
"""Byte-driven emulation of Tidy.WashiPaper.tile(fibre:) — 0x100343f5c..0x100344278.

Decodes each instruction with capstone and executes it (only the kinds present
are implemented). CGContext calls become recorded events so the exact speck and
fibre geometry (draw order, RNG stream, control points) can be read off.

Output: /tmp/washi_events.json  (+ a short console summary)
"""
import math, struct, json, sys, re
import os
import capstone

REPO = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
D = open(REPO + '/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist', 'rb').read()
BASE = 0x100000000
MASK = (1 << 64) - 1
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.detail = True

# GOT-resolved names for the bl targets we care about (from FF_FIXUPS)
import json as _json
_fix = _json.load(open(REPO + '/analysis/FF_FIXUPS.json'))
_got = {int(k): v for k, v in _fix['got'].items()}


def stub_target(addr):
    o = addr - BASE
    w0, w1, w2 = struct.unpack_from('<III', D, o)
    if (w2 & 0xFFFFFC1F) != 0xD61F0000 or (w1 & 0xFFC00000) != 0xF9400000 or (w0 & 0x9F000000) != 0x90000000:
        return None
    if (w0 & 0x1F) != 16 or ((w1 >> 5) & 0x1F) != 16:
        return None
    imm = ((w0 >> 5) & 0x7FFFF) << 2 | ((w0 >> 29) & 3)
    if imm & (1 << 20):
        imm -= 1 << 21
    return (addr & ~0xFFF) + (imm << 12) + (((w1 >> 10) & 0xFFF) << 3)


def sym(addr):
    s = stub_target(addr)
    return _got.get(s, None) if s else None


def num(op):
    """capstone operand -> architectural register number (x8 -> 8, d5 -> 5, v4 -> 4, q4 -> 4)."""
    n = md.reg_name(op.reg)
    return int(re.sub(r'^[a-z]+', '', n))


def u2d(v):
    return struct.unpack('<d', struct.pack('<Q', v & MASK))[0]


def d2u(v):
    return struct.unpack('<Q', struct.pack('<d', v))[0]


class CPU:
    def __init__(self):
        self.X = [0] * 32
        self.V = [[0.0, 0.0] for _ in range(32)]   # V[n] lanes -> D[2n], D[2n+1]
        self.mem = {}                              # sp-relative 8-byte slots
        self.Z = self.N = False
        self.pc = 0
        self.events = []
        self.X[20] = 0x1000                      # context token
        self.X[23] = 0x2000                      # fibre colour token
        self.X[21] = 0x7E4328BC0F7DFB8A            # RNG seed
        self.colour = None

    # d-register access through the V alias
    def getd(self, n): return self.V[n][0]          # Dn == Vn.D[0]
    def setd(self, n, v): self.V[n][0] = v

    def run(self, start, end):
        self.pc = start
        count = 0
        while self.pc != end:
            count += 1
            if count > 200000:
                raise RuntimeError('runaway')
            code = D[self.pc - BASE:self.pc - BASE + 4]
            ins = next(md.disasm(code, self.pc))
            self.step(ins)
        return self.events

    def fpv(self, k, texts):
        """FP operand k: scalar dN -> Dn; vector element vN.d[i] -> V[N][i]."""
        t = texts[k].strip()
        mm = re.match(r'v(\d+)\.d\[(\d)\]', t)
        if mm:
            return self.V[int(mm.group(1))][int(mm.group(2))]
        return self.getd(int(re.match(r'[a-z]+(\d+)', t).group(1)))

    def step(self, i):
        m, o = i.mnemonic, i.operands
        pc = self.pc
        nxt = pc + 4
        reg = lambda k: md.reg_name(o[k].reg)
        imm = lambda k: o[k].imm
        texts = i.op_str.split(', ')
        if m == 'madd':
            self.X[num(o[0])] = (self.X[num(o[1])] * self.X[num(o[2])] + self.X[num(o[3])]) & MASK
        elif m == 'mov' and o[1].type == capstone.arm64.ARM64_OP_REG:
            src = md.reg_name(o[1].reg)
            if src.startswith('x') or src.startswith('w'):
                self.X[num(o[0])] = self.X[num(o[1])] & (MASK if src.startswith('x') else 0xFFFFFFFF)
            else:  # vector element move: mov vD.d[i], vN.d[j]
                import re as _re
                mm = _re.match(r'v(\d+)\.d\[(\d)\], v(\d+)\.d\[(\d)\]', i.op_str)
                if mm:
                    dn, di, sn, sj = (int(g) for g in mm.groups())
                    self.V[dn][di] = self.V[sn][sj]
                elif '.16b' in i.op_str or (src.startswith('v') and md.reg_name(o[0].reg).startswith('v')):
                    self.V[num(o[0])] = list(self.V[num(o[1])])   # whole-register move
                elif src.startswith('q'):
                    self.V[num(o[0])] = list(self.V[num(o[1])])
                else:
                    self.setd(num(o[0]), self.getd(num(o[1])))
        elif m == 'lsr':
            self.X[num(o[0])] = (self.X[num(o[1])] >> imm(2)) & MASK if o[2].type == capstone.arm64.ARM64_OP_IMM else (self.X[num(o[1])] >> self.X[num(o[2])]) & MASK
        elif m == 'ucvtf':
            x = self.X[num(o[1])]
            if len(o) == 3 and o[2].type == capstone.arm64.ARM64_OP_IMM:
                self.setd(num(o[0]), float(x) / float(1 << imm(2)))
            else:
                self.setd(num(o[0]), float(x))
        elif m == 'fmul' and o[0].type == capstone.arm64.ARM64_OP_REG:
            a = md.reg_name(o[0].reg)
            if a.startswith('v'):
                dst, s1, s2 = num(o[0]), num(o[1]), num(o[2])
                for lane in range(2):
                    self.V[dst][lane] = self.V[s1][lane] * self.V[s2][lane]
            else:
                self.setd(num(o[0]), self.fpv(1, texts) * self.fpv(2, texts))
        elif m == 'fadd' and o[0].type == capstone.arm64.ARM64_OP_REG:
            a = md.reg_name(o[0].reg)
            if a.startswith('v'):
                dst, s1, s2 = num(o[0]), num(o[1]), num(o[2])
                for lane in range(2):
                    self.V[dst][lane] = self.V[s1][lane] + self.V[s2][lane]
            else:
                self.setd(num(o[0]), self.fpv(1, texts) + self.fpv(2, texts))
        elif m == 'fsub':
            self.setd(num(o[0]), self.fpv(1, texts) - self.fpv(2, texts))
        elif m == 'fmov' and o[1].type in (capstone.arm64.ARM64_OP_IMM, capstone.arm64.ARM64_OP_FP):
            val = float(getattr(o[1], 'fp', None) if o[1].type == capstone.arm64.ARM64_OP_FP else imm(1))
            if md.reg_name(o[0].reg).startswith('v'): self.V[num(o[0])] = [val, val]   # fmov vD.2d sets both lanes
            else: self.setd(num(o[0]), val)
        elif m == 'fmov' and o[1].type == capstone.arm64.ARM64_OP_REG and md.reg_name(o[1].reg).startswith('x'):
            self.setd(num(o[0]), u2d(self.X[num(o[1])]))
        elif m == 'fmov' and o[1].type == capstone.arm64.ARM64_OP_REG and md.reg_name(o[1].reg).startswith('d'):
            self.setd(num(o[0]), self.getd(num(o[1])))
        elif m == 'mov' and o[1].type == capstone.arm64.ARM64_OP_REG and md.reg_name(o[1].reg).startswith('d'):
            self.setd(num(o[0]), self.getd(num(o[1])))
        elif m == 'mov' and o[1].type == capstone.arm64.ARM64_OP_IMM:
            self.X[num(o[0])] = imm(1)
        elif m == 'movk':
            sh = o[2].imm if len(o) > 2 and o[2].type == capstone.arm64.ARM64_OP_IMM else (o[1].shift.value if o[1].shift.type else 0)
            self.X[num(o[0])] = (self.X[num(o[0])] & ~(0xFFFF << sh) | (imm(1) << sh)) & MASK
        elif m == 'movi':
            # movi vD.2d, #0
            self.V[num(o[0])] = [0.0, 0.0]
        elif m in ('stp', 'str', 'ldr', 'ldp'):
            self.memop(i, m, o, reg, imm)
        elif m == 'fcmp':
            a, b = self.getd(num(o[0])), (self.getd(num(o[1])) if o[1].type == capstone.arm64.ARM64_OP_REG else float(imm(1)))
            self.N = a < b
            self.Z = a == b
        elif m == 'fcsel':
            cond = i.cc
            take = {capstone.arm64.ARM64_CC_MI: self.N, capstone.arm64.ARM64_CC_NE: not self.Z,
                    capstone.arm64.ARM64_CC_EQ: self.Z}.get(cond, False)
            if take:
                self.setd(num(o[0]), self.getd(num(o[1])))
            else:
                self.setd(num(o[0]), self.getd(num(o[2])) if o[2].type == capstone.arm64.ARM64_OP_REG else float(imm(2)))
        elif m == 'subs':
            a = self.X[num(o[1])] - (imm(2) if o[2].type == capstone.arm64.ARM64_OP_IMM else self.X[num(o[2])])
            a &= MASK
            self.X[num(o[0])] = a
            self.Z = a == 0
            self.N = bool(a >> 63)
        elif m == 'tst':
            self.Z = (self.X[num(o[0])] & imm(1)) == 0
        elif m == 'cbz':
            if self.X[num(o[0])] == 0: nxt = imm(1)
        elif m == 'cbnz':
            if self.X[num(o[0])] != 0: nxt = imm(1)
        elif m == 'b':
            nxt = imm(0)
        elif m.startswith('b.'):
            cond = i.cc
            take = {capstone.arm64.ARM64_CC_NE: not self.Z, capstone.arm64.ARM64_CC_EQ: self.Z,
                    capstone.arm64.ARM64_CC_MI: self.N}.get(cond, False)
            if take:
                nxt = imm(0)
        elif m == 'bl':
            nxt = self.call(imm(0))
        elif m == 'blr':
            pass  # indirect runtime helpers (value witnesses / releases)
        elif m in ('ret', 'nop'):
            pass
        elif m == 'adrp':
            self.X[num(o[0])] = imm(1)
        elif m == 'add' and o[2].type == capstone.arm64.ARM64_OP_IMM:
            self.X[num(o[0])] = (self.X[num(o[1])] + imm(2)) & MASK
        else:
            raise RuntimeError(f'unhandled {m} {i.op_str} @ {pc:#x}')
        self.pc = nxt

    def memop(self, i, m, o, reg, imm):
        """str/stp/ldr/ldp with [base, #disp]; the base is sp (stack dict) or an
        adrp'd pointer into the image (read the binary's bytes)."""
        mem = next(op for op in o if op.type == capstone.arm64.ARM64_OP_MEM).mem
        base_id = mem.base
        base_name = md.reg_name(base_id)
        base_num = base_id - capstone.arm64.ARM64_REG_X0
        off = mem.disp
        key = (base_name, off)

        def is_int(k): return md.reg_name(o[k].reg).startswith(('x', 'w'))
        def is_q(k): return md.reg_name(o[k].reg).startswith('q')

        if m in ('ldr', 'ldp') and base_name.startswith('x') and base_name != 'sp' and 0x100000000 <= self.X[base_num] < 0x101000000:
            addr = self.X[base_num] + off
            def realk(k): return struct.unpack_from('<d', D, addr - BASE + 8 * k)[0]
            if is_q(0): self.V[num(o[0])] = [realk(0), realk(1)]
            elif not is_int(0): self.setd(num(o[0]), realk(0))
            else: self.X[num(o[0])] = struct.unpack_from('<Q', D, addr - BASE)[0]
            return
        # stack slots hold raw 64-bit words (hardware-faithful)
        if m == 'str':
            if is_int(0): self.mem[key] = self.X[num(o[0])]
            elif is_q(0): self.mem[key] = d2u(self.V[num(o[0])][0]); self.mem[(base_name, off + 8)] = d2u(self.V[num(o[0])][1])
            else: self.mem[key] = d2u(self.getd(num(o[0])))
        elif m == 'stp':
            cur = off
            for k in range(2):
                if is_int(k): self.mem[(base_name, cur)] = self.X[num(o[k])]; cur += 8
                elif is_q(k): self.mem[(base_name, cur)] = d2u(self.V[num(o[k])][0]); self.mem[(base_name, cur + 8)] = d2u(self.V[num(o[k])][1]); cur += 16
                else: self.mem[(base_name, cur)] = d2u(self.getd(num(o[k]))); cur += 8
        elif m == 'ldr':
            if is_int(0): self.X[num(o[0])] = self.mem[key]
            elif is_q(0): self.V[num(o[0])] = [u2d(self.mem[key]), u2d(self.mem[(base_name, off + 8)])]
            else: self.setd(num(o[0]), u2d(self.mem[key]))
        elif m == 'ldp':
            cur = off
            for k in range(2):
                if is_int(k): self.X[num(o[k])] = self.mem[(base_name, cur)]; cur += 8
                elif is_q(k): self.V[num(o[k])] = [u2d(self.mem[(base_name, cur)]), u2d(self.mem[(base_name, cur + 8)])]; cur += 16
                else: self.setd(num(o[k]), u2d(self.mem[(base_name, cur)])); cur += 8

    # vector loads/stores of q registers and d-register memory ops
    def call(self, target):
        s = sym(target) or ''
        if 'sincos' in s:
            a = self.getd(0)
            self.setd(0, math.sin(a)); self.setd(1, math.cos(a))
        elif 'CGColorCreateCopyWithAlpha' in s:
            self.colour = self.getd(0)  # alpha
            self.X[0] = 0x3000           # colour token
        elif 'SetFillColorWithColor' in s:
            self.events.append(('fillcolour', self.colour))
        elif 'FillEllipseInRect' in s:
            self.events.append(('speck', [self.getd(k) for k in range(4)], self.colour))
        elif 'SetStrokeColorWithColor' in s:
            self.events.append(('strokecolour', self.colour))
        elif 'SetLineWidth' in s:
            self.events.append(('linewidth', self.getd(0)))
        elif '4move2to' in s or 'MoveToPoint' in s:
            self.events.append(('move', self.getd(0), self.getd(1)))
        elif 'addQuadCurve' in s or 'AddQuadCurveToPoint' in s:
            self.events.append(('quad', [self.getd(k) for k in range(4)]))
        elif 'StrokePath' in s:
            self.events.append(('stroke',))
        elif 'SetLineCap' in s:
            self.events.append(('linecap', self.X[1]))
        elif 'CGBitmapContextCreateImage' in s:
            self.events.append(('image',))
        return self.pc + 4


cpu = CPU()
ev = cpu.run(0x100343f5c, 0x100344278)
specks = [e for e in ev if e[0] == 'speck']
fib = []
cur = {}
for e in ev:
    if e[0] == 'strokecolour':
        cur = {'alpha': e[1]}
    elif e[0] == 'linewidth':
        cur['width'] = e[1]
    elif e[0] == 'move':
        cur['start'] = (e[1], e[2])
    elif e[0] == 'quad':
        cur['to'] = (e[1][0], e[1][1]); cur['control'] = (e[1][2], e[1][3])
    elif e[0] == 'stroke':
        fib.append(cur)
print('specks:', len(specks), 'first:', [(round(s[1][0], 2), round(s[1][1], 2), round(s[1][2], 3), round(s[1][3], 3), round(s[2], 4)) for s in specks[:3]])
import statistics
print('speck w==h always:', all(abs(s[1][2]-s[1][3])<1e-12 for s in specks), ' w range', round(min(s[1][2] for s in specks),3), round(max(s[1][2] for s in specks),3), ' alpha range', round(min(s[2] for s in specks),4), round(max(s[2] for s in specks),4))
for f in fib:
    sx,sy=f['start']; ex,ey=f['to']; cx,cy=f['control']
    mx,my=(sx+ex)/2,(sy+ey)/2
    f['chord']=math.hypot(ex-sx,ey-sy); f['offmid']=math.hypot(cx-mx,cy-my)
print('fibre chord range', round(min(f['chord'] for f in fib),2), round(max(f['chord'] for f in fib),2), ' control offset from midpoint max', round(max(f['offmid'] for f in fib),3))
print('fibres:', len(fib))
for f in fib[:8]:
    print('  ', {k: (tuple(round(t, 2) for t in v) if isinstance(v, tuple) else round(v, 4)) for k, v in f.items()})
json.dump({'specks': [[s[1][0], s[1][1], s[1][2], s[1][3], s[2]] for s in specks],
           'fibres': [{k: (list(v) if isinstance(v, tuple) else v) for k, v in f.items()} for f in fib]},
          open(os.environ.get('WASHI_EVENTS', '/tmp/washi_events.json'), 'w'))
print('saved /tmp/washi_events.json')
