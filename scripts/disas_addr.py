#!/usr/bin/env python3
"""Disassemble by address in the original File Florist arm64 binary.
Usage: python3 -I disas_addr.py 0xADDR [len_bytes]"""
import sys, struct
import capstone

BIN = "/tmp/appbundle/File Florist.app/Contents/MacOS/File Florist"

data = open(BIN, "rb").read()
ncmds = struct.unpack_from("<I", data, 16)[0]
off = 32
segs = []
symoff = nsyms = stroff = strsize = 0
for _ in range(ncmds):
    cmd, cmdsize = struct.unpack_from("<II", data, off)
    if cmd == 0x19:  # LC_SEGMENT_64
        name = data[off+8:off+24].split(b"\0")[0].decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off+24)
        if name != "__PAGEZERO":  # vmaddr 0 / size 4 GiB shadows every address
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
    elif cmd == 0x2:  # LC_SYMTAB
        symoff, nsyms, stroff, strsize = struct.unpack_from("<IIII", data, off+8)
    off += cmdsize

syms = {}
for i in range(nsyms):
    e = symoff + i * 16
    n_strx = struct.unpack_from("<I", data, e)[0]
    n_value = struct.unpack_from("<Q", data, e+8)[0]
    if n_value == 0:
        continue
    nm = data[stroff+n_strx:data.index(b"\0", stroff+n_strx)].decode()
    if nm:
        syms.setdefault(n_value, nm)

addr = int(sys.argv[1], 16)
size = int(sys.argv[2]) if len(sys.argv) > 2 else 400
sec = None
for name, vmaddr, vmsize, fileoff, filesize in segs:
    if vmaddr <= addr < vmaddr + vmsize:
        sec = (name, vmaddr, vmsize, fileoff, filesize)
        break
name, vmaddr, vmsize, fileoff, filesize = sec
foff = fileoff + (addr - vmaddr)
code = data[foff:foff+size]
md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
md.skipdata = True
for i in md.disasm(code, addr):
    extra = ""
    if i.mnemonic in ("bl", "b") and i.op_str.startswith("#"):
        t = int(i.op_str[1:], 16)
        if t in syms:
            extra = "  ; " + syms[t]
    print(f"0x{i.address:x}  {i.mnemonic:<8} {i.op_str}{extra}")
