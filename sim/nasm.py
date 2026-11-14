#!/usr/bin/env python3
"""Tiny Nyuzi assembler for sim tests. Supports the subset used by the test programs.
Usage: nasm.py prog.s out.hex [--swap32]   (--swap32 byte-swaps each word, the tapeout SPI byte order)
Syntax: one instruction per line, labels end with ':', comments with '#' or ';'.
  li   rD, imm32          (pseudo: movehi + or)
  movehi rD, imm19
  add/sub/or/and/xor/shl/shr/cmpeq/cmpne/cmplt/cmpgt rD, rA, rB|imm
  move rD, rA
  load_32 rD, off(rA)    store_32 rS, off(rA)
  b label    bz rA, label    bnz rA, label
  dflush off(rA)    membar    nop    .word imm    .org addr
"""
import sys, re
OPS = {'or':0,'and':1,'xor':3,'add':5,'sub':6,'mull':7,'ashr':9,'shr':10,'shl':11,
       'cmpeq':0x10,'cmpne':0x11,'cmpgt':0x12,'cmpge':0x13,'cmplt':0x14,'cmple':0x15,'move':0x0f}
VOPS = {'vadd':5,'vsub':6,'vmull':7,'vand':1,'vor':0,'vxor':3,'vshl':11,'fadd':0x20,'fsub':0x21,'fmul':0x22,'itof':0x2a,'ftoi':0x1b,'vmove':0x0f}
def reg(s):
    s = s.strip()
    assert s[0] in 'sr', s
    return int(s[1:])
def num(s, labels=None):
    s = s.strip()
    if labels is not None and s in labels: return labels[s]
    return int(s, 0)
def memop(s):
    m = re.match(r'(-?\w*)\((\w+)\)', s.replace(' ', ''))
    off = int(m.group(1), 0) if m.group(1) else 0
    return off, reg(m.group(2))
def assemble(lines):
    # pass 1: sizes / labels
    labels = {}; pc = 0; items = []
    for ln in lines:
        ln = re.split(r'[#;]', ln)[0].strip()
        if not ln: continue
        while ':' in ln:
            lab, ln = ln.split(':', 1); labels[lab.strip()] = pc; ln = ln.strip()
        if not ln: continue
        parts = ln.split(None, 1); mn = parts[0].lower(); args = [a.strip() for a in parts[1].split(',')] if len(parts) > 1 else []
        if mn == '.org': pc = num(args[0]); continue
        size = 8 if mn == 'li' else 4
        items.append((pc, mn, args)); pc += size
    out = {}
    def emit(addr, w): out[addr] = w & 0xffffffff
    for pc, mn, args in items:
        if mn == 'li':
            v = num(args[0+1], labels) & 0xffffffff; d = reg(args[0])
            hi = v >> 13; lo = v & 0x1fff
            emit(pc, (0b010 << 29) | (0x0f << 24) | ((hi >> 5) << 10) | (d << 5) | (hi & 0x1f))
            emit(pc + 4, (0 << 29) | (OPS['or'] << 24) | ((lo & 0x3fff) << 10) | (d << 5) | d)
        elif mn == 'movehi':
            d = reg(args[0]); hi = num(args[1]) & 0x7ffff
            emit(pc, (0b010 << 29) | (0x0f << 24) | ((hi >> 5) << 10) | (d << 5) | (hi & 0x1f))
        elif mn in OPS:
            d = reg(args[0]); a = reg(args[1]) if mn != 'move' else reg(args[1])
            if mn == 'move':
                emit(pc, (0b110 << 29) | (0 << 26) | (0x0f << 20) | (a << 15) | (d << 5)); continue
            b = args[2]
            if b[0] in 'sr' and b[1:].isdigit():
                emit(pc, (0b110 << 29) | (0 << 26) | (OPS[mn] << 20) | (reg(b) << 15) | (d << 5) | a)
            else:
                imm = num(b); assert -8192 <= imm < 8192, imm
                assert OPS[mn] < 32
                emit(pc, (OPS[mn] << 24) | ((imm & 0x3fff) << 10) | (d << 5) | a)
        elif mn in ('load_32', 'store_32'):
            s = reg(args[0]); off, p = memop(args[1]); assert -16384 <= off < 16384
            load = 1 if mn == 'load_32' else 0
            emit(pc, (0b10 << 30) | (load << 29) | (0b0100 << 25) | ((off & 0x7fff) << 10) | (s << 5) | p)
        elif mn == 'b':
            off = (labels[args[0]] - pc) >> 2
            emit(pc, (0b1111 << 28) | (0b011 << 25) | (off & 0x1ffffff))
        elif mn in ('bz', 'bnz'):
            r = reg(args[0]); off = (labels[args[1]] - pc) >> 2
            t = 0b001 if mn == 'bz' else 0b010
            emit(pc, (0b1111 << 28) | (t << 25) | ((off & 0xfffff) << 5) | r)
        elif mn in VOPS:
            # vector forms: vop vD, vA, vB | sB | imm      (v regs written as v<n>)
            op = VOPS[mn]; d = int(args[0][1:])
            unary = mn in ('itof','ftoi','vmove')
            if unary:
                b = args[1]
                if b[0] == 'v':
                    emit(pc, (0b110 << 29) | (0b100 << 26) | (op << 20) | (int(b[1:]) << 15) | (d << 5))
                else:
                    emit(pc, (0b110 << 29) | (0b001 << 26) | (op << 20) | (reg(b) << 15) | (d << 5))
                continue
            a = int(args[1][1:]); b = args[2]
            if b[0] == 'v':
                emit(pc, (0b110 << 29) | (0b100 << 26) | (op << 20) | (int(b[1:]) << 15) | (d << 5) | a)
            elif b[0] == 's':
                emit(pc, (0b110 << 29) | (0b001 << 26) | (op << 20) | (reg(b) << 15) | (d << 5) | a)
            else:
                imm = num(b); assert op < 32
                emit(pc, (0b001 << 29) | (op << 24) | ((imm & 0x3fff) << 10) | (d << 5) | a)
        elif mn == 'getlane':
            d = reg(args[0]); a = int(args[1][1:]); b = reg(args[2])
            emit(pc, (0b110 << 29) | (0b001 << 26) | (0x1a << 20) | (b << 15) | (d << 5) | a)
        elif mn in ('load_v', 'store_v'):
            v = int(args[0][1:]); off, p = memop(args[1])
            load = 1 if mn == 'load_v' else 0
            emit(pc, (0b10 << 30) | (load << 29) | (0b0111 << 25) | ((off & 0x7fff) << 10) | (v << 5) | p)
        elif mn == 'getcr':
            d = reg(args[0]); cr = num(args[1])
            emit(pc, (0b10 << 30) | (1 << 29) | (0b0110 << 25) | (d << 5) | cr)
        elif mn == 'setcr':
            sreg = reg(args[0]); cr = num(args[1])
            emit(pc, (0b10 << 30) | (0 << 29) | (0b0110 << 25) | (sreg << 5) | cr)
        elif mn == 'dflush':
            off, p = memop(args[0])
            emit(pc, (0b1110 << 28) | (0b010 << 25) | ((off & 0x3ff) << 15) | p)
        elif mn == 'membar':
            emit(pc, (0b1110 << 28) | (0b100 << 25))
        elif mn == 'nop':
            emit(pc, 0)
        elif mn == '.word':
            emit(pc, num(args[0], labels))
        else:
            raise SystemExit('unknown mnemonic ' + mn)
    return out
if __name__ == '__main__':
    src, dst = sys.argv[1], sys.argv[2]
    swap = '--swap32' in sys.argv
    words = assemble(open(src).read().splitlines())
    top = max(words) + 4
    image = bytearray(top)
    for a, w in words.items():
        b = w.to_bytes(4, 'big' if swap else 'little')
        image[a:a+4] = b
    with open(dst, 'w') as f:
        for x in image: f.write('%02x\n' % x)
    print(f'{len(words)} words, {top} bytes -> {dst}')
