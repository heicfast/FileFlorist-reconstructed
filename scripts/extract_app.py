#!/usr/bin/env python3
"""Walk the HFS+ partition of the extracted DMG and dump the tree + files."""
import pytsk3, os, sys, hashlib

IMG = "/tmp/dmg_raw.img"
PART_OFF = 40 * 512
OUT = "/tmp/appbundle"

img = pytsk3.Img_Info(IMG)
fs = pytsk3.FS_Info(img, offset=PART_OFF)

def walk(directory, path, depth=0):
    results = []
    try:
        d = fs.open_dir(path or "/")
    except Exception as e:
        print("ERR", path, e)
        return results
    for e in d:
        name = e.info.name.name.decode("utf-8", "replace")
        if name in (".", "..") or name.startswith("..namedfork"):
            continue
        fpath = (path.rstrip("/") + "/" + name) if path != "/" else "/" + name
        meta = e.info.meta
        if meta and meta.type == pytsk3.TSK_FS_META_TYPE_DIR:
            results.append(("d", fpath, 0))
            if depth < 12:
                results += walk(e, fpath, depth + 1)
        else:
            size = meta.size if meta else 0
            results.append(("f", fpath, size))
    return results

entries = walk(None, "/")
print(f"{len(entries)} entries")
os.makedirs(OUT, exist_ok=True)
for kind, fpath, size in entries:
    if kind == "d":
        os.makedirs(OUT + fpath, exist_ok=True)
        continue
    # extract file
    try:
        f = fs.open(fpath)
        data = f.read_random(0, size)
        with open(OUT + fpath, "wb") as fh:
            fh.write(data)
    except Exception as ex:
        print("EXTRACT FAIL", fpath, ex)
        open(OUT + fpath + ".FAILED", "w").write(str(ex))

# print tree summary
total = 0
for kind, fpath, size in entries:
    if kind == "f":
        total += size
    print(f"{'d' if kind=='d' else '-'} {size:>10} {fpath}")
print("total file bytes:", total)
