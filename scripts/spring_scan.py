#!/usr/bin/env python3
"""Find all call sites of Animation.spring(response:dampingFraction:) [and
smoothSpring/bouncy/snappy variants] in the original binary and decode the
double constants at each site. Cross-references every bl to the spring GOT
stub, then reads backwards for the mov/movk constant loads.

Usage: spring_scan.py <macho> <fixups.json>
"""
import sys, struct, json
import capstone

LC_SEGMENT_64 = 0x19


def load_macho(path):
    data = open(path, "rb").read()
    ncmds = struct.unpack_from("<I", data, 16)[0]
    off = 32
    segs = []
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == LC_SEGMENT_64:
            name = data[off + 8:off + 24].split(b"\0")[0].decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from("<QQQQ", data, off + 24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        off += cmdsize
    return data, segs


def vm2off(segs, addr):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= addr < vmaddr + vmsize:
            return fileoff + (addr - vmaddr)
    return None


def main():
    macho, fixups_path = sys.argv[1], sys.argv[2]
    data, segs = load_macho(macho)
    fx = json.load(open(fixups_path))
    got = fx.get("got", {})

    # 1. find GOT entries for spring-ish symbols -> stub addresses
    # stubs: each bl goes to a stub that loads a GOT slot
    # map got-vmaddr -> symbol
    got_by_addr = {int(k): v for k, v in got.items()}

    # find the stub functions: scan __stubs section for adrp/ldr/br
    # Actually easier: disassemble whole __text and resolve each bl via the
    # stub-resolver logic inlined here.
    text = None
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if name == "__TEXT":
            # __text section is inside; use whole executable range
            text = (vmaddr, vmsize, fileoff, filesize)
    tvm, tsz, toff, tsz2 = text

    md = capstone.Cs(capstone.CS_ARCH_ARM64, capstone.CS_MODE_LITTLE_ENDIAN)
    md.detail = True

    # First pass: build stub map by disassembling the __stubs-like area.
    # Stubs in this binary: found empirically at 0x1005f7000-0x100600000.
    stub_map = {}  # stub_addr -> got_vmaddr
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if name == "__TEXT":
            continue
    # scan a stub region: try to locate stubs by pattern over __TEXT tail
    # Simpler: use FF_STUBS if exists
    import os
    stubs_path = os.path.join(os.path.dirname(fixups_path), "FF_STUBS.json")
    if os.path.exists(stubs_path):
        stub_map = {int(k): int(v) for k, v in json.load(open(stubs_path)).items()}
    else:
        # derive: disassemble region 0x1005f7000..0x100600000 as stubs
        for base in range(0x1005f0000, 0x100610000, 12):
            pass  # too slow; skip
    if not stub_map:
        print("no stub map; falling back to scanning for GOT-load stubs")
        # Build stub map by scanning every 12 bytes in a plausible stub range
        start, end = 0x1005f0000, 0x100610000
        a = start
        while a < end:
            off = vm2off(segs, a)
            if off is None:
                a += 4
                continue
            insns = list(md.disasm(data[off:off + 12], a))
            if len(insns) == 3 and insns[0].mnemonic == "adrp" and insns[1].mnemonic == "ldr" and insns[2].mnemonic == "br":
                adrp = insns[0]
                imm = (adrp.operands[1].imm) & 0xFFFFFFFFFFFF
                ldr = insns[1]
                ldr_imm = ldr.operands[1].mem.disp
                gotaddr = imm + ldr_imm
                stub_map[a] = gotaddr
                a += 12
            else:
                a += 4

    # target got symbols for spring
    spring_gots = {}
    for gaddr, sym in got_by_addr.items():
        if "AnimationV6spring" in sym or "AnimationV11smoothSpring" in sym or "AnimationV9bouncySpr" in sym:
            spring_gots[gaddr] = sym
    print(f"spring GOT slots: {len(spring_gots)}")
    for g, s in spring_gots.items():
        print(f"  0x{g:x} {s}")

    # 2. find bl to stubs that map to spring gots
    stub_to_spring = {sa: g for sa, g in stub_map.items() if g in spring_gots}
    print(f"spring stubs: {len(stub_to_spring)}")

    # 3. disassemble __text and find bl to those stubs, then decode constants
    #    from preceding mov/movk into x0/x1 (d0, d1 via fmov after)
    results = []
    code = data[toff:toff + tsz2]
    stubset = set(stub_to_spring.keys())
    for insn in md.disasm(code, tvm):
        if insn.mnemonic == "bl":
            try:
                target = insn.operands[0].imm
            except Exception:
                continue
            if target in stubset:
                results.append((insn.address, stub_to_spring[target]))
    print(f"spring call sites: {len(results)}")

    # 4. for each call site, read back ~30 insns for mov x0/x1 imm patterns
    off_by_addr = {}
    for addr, gaddr in results:
        # disassemble 120 bytes before
        start = addr - 120
        soff = vm2off(segs, start)
        if soff is None:
            continue
        insns = list(md.disasm(data[soff:soff + 124], start))
        consts = {}
        pending = {}
        for ins in insns:
            if ins.mnemonic in ("mov", "movz") and len(ins.operands) == 2 and ins.operands[0].type == capstone.x86.X86_OP_REG if False else True:
                pass
        # simpler: pattern mov xN, #imm ; movk xN, #imm, lsl #48 -> double
        regs = {}
        for ins in insns:
            m = ins.mnemonic
            try:
                ops = ins.operands
            except Exception:
                continue
            if m in ("mov", "movz") and len(ops) == 2 and ops[1].type == 2:  # imm
                regs[ops[0].reg] = (ops[1].imm, 0)
            elif m == "movk" and len(ops) == 2 and ops[1].type == 2:
                base = regs.get(ops[0].reg, (0, 0))
                # shift encoded in operand? capstone gives imm only; parse shift from op_str
                if "lsl #48" in ins.op_str:
                    regs[ops[0].reg] = (base[0], ops[1].imm)
        # reconstruct doubles for x0..x3
        vals = {}
        for reg, (lo, hi) in regs.items():
            if hi:
                v = (hi << 48) | (lo & 0xFFFFFFFFFFFF)
                try:
                    d = struct.unpack("<d", struct.pack("<Q", v))[0]
                    vals[reg] = d
                except Exception:
                    pass
        print(f"\ncall @ 0x{addr:x} -> {spring_gots[gaddr]}")
        for reg, d in sorted(vals.items()):
            print(f"    x{reg} = {d}")

    # save stub map for reuse
    with open(os.path.join(os.path.dirname(fixups_path), "FF_STUBS.json"), "w") as f:
        json.dump({str(k): str(v) for k, v in stub_map.items()}, f)


if __name__ == "__main__":
    main()
