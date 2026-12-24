#!/usr/bin/env python3
"""Dump all symbols from a Mach-O binary (using lief), then demangle Swift symbols.

Usage: python3 macho_extract.py <binary> <outdir> <prefix>
Outputs:
  <outdir>/<prefix>_symbols.txt   — raw symbol names (nm-like, one per line)
  <outdir>/<prefix>_demangled.txt — swift-demangle output, aligned with _symbols
"""
import sys, os, subprocess
import lief

SWIFT_DEMANGLE = "/tmp/toolchain/swift-6.2-RELEASE-debian12/usr/bin/swift-demangle"
LD_LIB = "/tmp/toolchain/swift-6.2-RELEASE-debian12/usr/lib/swift/linux"


def main():
    binpath, outdir, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(outdir, exist_ok=True)
    fat = lief.MachO.parse(binpath)
    # take the last (usually only arm64) slice
    binaries = [b for b in fat]
    all_syms = set()
    sections = {}
    for b in binaries:
        for s in b.symbols:
            name = s.name
            if not name:
                continue
            # strip leading underscore for swift mangling check later; keep raw
            all_syms.add(name)
        for sec in b.sections:
            sections[sec.name] = sec
    syms = sorted(all_syms)
    with open(f"{outdir}/{prefix}_symbols.txt", "w") as f:
        f.write("\n".join(syms) + "\n")

    # Demangle in one batch via stdin
    env = dict(os.environ, LD_LIBRARY_PATH=LD_LIB)
    p = subprocess.run([SWIFT_DEMANGLE], input="\n".join(syms).encode(),
                       capture_output=True, env=env)
    with open(f"{outdir}/{prefix}_demangled.txt", "wb") as f:
        f.write(p.stdout)

    # Dump sections of interest
    with open(f"{outdir}/{prefix}_sections.txt", "w") as f:
        for sec in b.sections:
            f.write(f"{sec.name}\t{sec.virtual_address:#x}\t{sec.size}\t{sec.offset}\t{sec.content_size if hasattr(sec,'content_size') else ''}\n")

    print(f"{binpath}: {len(syms)} symbols, {len(sections)} sections -> {outdir}/{prefix}_*")


if __name__ == "__main__":
    main()
