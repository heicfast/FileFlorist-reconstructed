#!/usr/bin/env python3
"""Walk the HFS+ partition of the DMG raw image with a pure-Python HFS+ reader.
Dumps the complete volume tree INCLUDING furniture (.background, .DS_Store,
Applications symlink, .hidden) that tools often skip.
"""
import struct, os, sys

IMG = "/tmp/dmg_raw.img"
PART_OFF = 40 * 512  # bytes

data = open(IMG, "rb").read()
vol = data[PART_OFF:]

# HFS+ volume header at offset 1024 within the volume
vh = vol[1024:1024+512]
sig = vh[0:2]
assert sig == b"H+", f"bad signature {sig}"
signature, version, attributes = struct.unpack(">HHI", vh[0:8])
block_size = struct.unpack(">I", vh[20:24])[0]
total_blocks = struct.unpack(">I", vh[24:28])[0]
# catalog file B-tree
catFork = vh[272:272+88]   # HFSPlusCatalogFileNode? actually catalogFile fork at 272
extentsCount_off = 0
# Volume header layout:
# 0 signature(2) 2 version(2) 4 attributes(4) 8 lastMountedVersion(4) 12 journalInfo(4)
# 16 createDate(4) 20 modifyDate(4) 24 backupDate(4) 28 checkedDate(4)
# 32 fileCount(4) 36 folderCount(4) 40 blockSize(4) 44 totalBlocks(4)
# 48 freeBlocks(4) ... 72 nextAllocation? ... 76 rsrcClumpSize ...
# 80 dataClumpSize(4) 84 nextCatalogID(4) 88 writeCount(4) 92 encodingsBitmap(8)
# 100 finderInfo[8](32) 132 allocationsFile(fork,88) 220 extentsFile(fork,88)
# 308 catalogFile(fork,88) 396 attributesFile(fork,88) 484 startupFile(fork,88)

def parse_fork(buf):
    # HFSPlusForkData: logicalSize(8) clumpSize(4) totalBlocks(4)
    # + 8 extents (startBlock(4) blockCount(4))
    logicalSize = struct.unpack(">Q", buf[0:8])[0]
    totalBlocks = struct.unpack(">I", buf[12:16])[0]
    extents = []
    for i in range(8):
        st, cnt = struct.unpack(">II", buf[16 + i*8 : 24 + i*8])
        if cnt: extents.append((st, cnt))
    return logicalSize, extents

blockSize = struct.unpack(">I", vh[40:44])[0]
catLogical, catExtents = parse_fork(vh[288:288+88])
extLogical, extExtents = parse_fork(vh[200:200+88])

print(f"blockSize={blockSize} catalog size={catLogical} extents overflow size={extLogical}")

# read file extents B-tree overflow if the catalog has >8 extents — assume not needed
def read_extent_file(fork, extents):
    """Read a full B-tree file given its initial extents (extents-overflow ignored
    unless the file is huge — these are small)."""
    raw = b""
    for st, cnt in extents:
        off = st * blockSize
        raw += vol[off:off + cnt * blockSize]
    return raw[:fork if fork else len(raw)]

catRaw = read_extent_file(catLogical, catExtents)

# B-tree header node: first node, 14 bytes of header
nodeSize = struct.unpack(">H", catRaw[8:10])[0] if catRaw[0:4] == b"\x00\x00\x00\x00" else None
# BTHeaderRecord starts at node offset 14
btNodeSize = struct.unpack(">H", catRaw[14+6:14+8])[0]
print(f"catalog node size = {btNodeSize}")

firstLeafNode = struct.unpack(">I", catRaw[14+22:14+26])[0]

# CNID constants
kHFSRootParentID = 1
kHFSRootFolderID = 2
kHFSExtentsFileID = 3
kHFSCatalogFileID = 4

records = {}   # cnid -> (parentID, name, isFolder)
folder_children = {}  # folderCNID -> [(cnid, name, isFolder)]
catalog_thread = {}

nodeNum = firstLeafNode
count = 0
while nodeNum != 0:
    node = catRaw[nodeNum * btNodeSize : (nodeNum+1) * btNodeSize]
    kind = struct.unpack(">H", node[0:2])[0]
    numRecords = struct.unpack(">H", node[2:4])[0]
    if kind != 0xFF:  # not leaf... hmm -1
        pass
    for r in range(numRecords):
        # record offsets in the node footer (last 2 bytes * (numRecords+1))
        offPos = node[-2*(numRecords+1) + 2*r : -2*(numRecords+1) + 2*r + 2]
        recOff = struct.unpack(">H", node[-2*(numRecords+1) + 2*r : -2*(numRecords+1) + 2*r + 2])[0]
        rec = node[recOff:]
        recType = struct.unpack(">H", rec[0:2])[0]
        if recType in (1, 2, 3):  # folder/file/thread
            parentID = struct.unpack(">I", rec[4:8])[0]
            cnid = struct.unpack(">I", rec[8:12])[0]
            # name: length(2) + UTF16BE chars
            nameLen = struct.unpack(">H", rec[12:14])[0]
            name = rec[14:14+nameLen*2].decode("utf-16-be", "replace")
            if recType == 1:  # folder
                records[cnid] = (parentID, name, True, None)
            elif recType == 2:  # file
                # catalogFile record: 88 bytes std; fork data at +88 for data fork? 
                # HFSPlusCatalogFile: type(2) reserved(2) parent(4) cnid(4) ... name
                # ... 88 bytes total header then userInfo(16) finderInfo(16)
                # forkData at 88..88+88 (data fork), then rsrc fork
                forkData = rec[14+nameLen*2+0:14+nameLen*2+88]
                logicalSize, extents = parse_fork(rec[88:88+88]) if len(rec) > 176 else (0, [])
                records[cnid] = (parentID, name, False, (logicalSize, extents))
            elif recType == 3:  # thread
                catalog_thread[parentID] = name
    count += 1
    nodeNum = struct.unpack(">I", node[8:12])[0]  # fLink at node+8

# Build the tree from parent links
def path_of(cnid):
    parts = []
    cur = cnid
    while cur not in (kHFSRootFolderID,):
        if cur not in records:
            break
        parent, name, isf, _ = records[cur]
        parts.append(name)
        cur = parent
    return "/" + "/".join(reversed(parts))

def build_children():
    ch = {}
    for cnid, (parent, name, isf, forks) in records.items():
        if cnid in (kHFSRootFolderID,):
            continue
        ch.setdefault(parent, []).append((cnid, name, isf, forks))
    return ch

children = build_children()

def read_file(forks):
    logicalSize, extents = forks
    raw = b""
    for st, cnt in extents:
        off = st * blockSize
        raw += vol[off:off + cnt * blockSize]
    return raw[:logicalSize]

# Dump everything
OUTROOT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/dmg_volume"
os.makedirs(OUTROOT, exist_ok=True)
entries = []
def walk(cnid, path):
    kids = children.get(cnid, [])
    for kcnid, name, isf, forks in sorted(kids, key=lambda x: x[1]):
        fpath = path + "/" + name
        if isf:
            os.makedirs(OUTROOT + fpath, exist_ok=True)
            entries.append(("d", fpath, 0))
            walk(kcnid, fpath)
        else:
            data = read_file(forks)
            with open(OUTROOT + fpath, "wb") as f:
                f.write(data)
            entries.append(("f", fpath, len(data)))
walk(kHFSRootFolderID, "")
for kind, fpath, size in sorted(entries):
    print(f"{'d' if kind=='d' else '-'} {size:>10} {fpath}")
print(f"total entries: {len(entries)}")
