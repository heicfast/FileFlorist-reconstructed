#!/usr/bin/env python3
"""Disassemble a function in the original File Florist binary by address.
Usage: python3 dis.py 0xADDR [len_bytes]
Resolves bl targets to demangled Swift symbols via the prebuilt map."""
import sys, json, bisect, lief
from capstone import *

BIN = "/home/z/my-project/analysis/original-bundle/File Florist.app/Contents/MacOS/File Florist"
b = lief.MachO.parse(BIN).at(0)
syms = {}
for s in b.symbols:
    if s.value:
        syms.setdefault(s.value, s.name)

MAP = json.load(open("/home/z/my-project/analysis/mangled2demangled.json"))
def demangle(name):
    return MAP.get(name, name)

addr = int(sys.argv[1], 16)
size = int(sys.argv[2]) if len(sys.argv) > 2 else 200
text = None
for s in b.sections:
    if s.virtual_address <= addr < s.virtual_address + s.size:
        text = s; break
if text is None:
    print("address not in any section"); sys.exit(1)
off = addr - text.virtual_address
code = bytes(text.content)[off:off+size]
md = Cs(CS_ARCH_ARM64, CS_MODE_LITTLE_ENDIAN)
md.skipdata = True
for i in md.disasm(code, addr):
    line = f"0x{i.address:x}  {i.mnemonic}\t{i.op_str}"
    if i.mnemonic in ("bl", "b") and i.op_str.startswith("#"):
        t = int(i.op_str[1:], 16)
        if t in syms:
            line += f"  ; {demangle(syms[t])[:130]}"
    print(line)
