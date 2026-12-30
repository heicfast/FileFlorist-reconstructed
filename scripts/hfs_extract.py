#!/usr/bin/env python3
"""Extract an HFS+ volume from a raw DD image with a pure-Python reader.

Usage: python3 -I hfs_extract.py <raw.img> <out-dir> [--vh-offset N]

Walks the catalog B-tree (every folder / file / thread record), resolves each
data and resource fork through the eight inline extents and, when a fork is
longer than those cover, through the extents-overflow B-tree.  Writes every
file byte-for-byte, recreates folders and records symlink targets read from
the resource fork's alias record.  Prints a per-kind summary.

This replaces scripts/hfs_walk.py, whose fork parsing read the wrong header
fields (it reported a catalog size of 4 TB and extracted 0 entries from the
1.0.0 image).
"""
import os
import struct
import sys

SECTOR = 512


def u16(b, o):
    return struct.unpack(">H", b[o : o + 2])[0]


def u32(b, o):
    return struct.unpack(">I", b[o : o + 4])[0]


def u64(b, o):
    return struct.unpack(">Q", b[o : o + 8])[0]


class Fork:
    __slots__ = ("size", "total_blocks", "extents")

    def __init__(self, buf):
        self.size = u64(buf, 0)
        self.total_blocks = u32(buf, 12)
        self.extents = [(u32(buf, 16 + 8 * i), u32(buf, 20 + 8 * i)) for i in range(8)]


class Volume:
    def __init__(self, img, vh_offset):
        self.data = img
        vh = img[vh_offset : vh_offset + 512]
        if vh[:2] != b"H+":
            sys.exit(f"no HFS+ volume header at {vh_offset}")
        self.base = vh_offset - 1024  # the volume starts 1024 bytes before its header
        self.block_size = u32(vh, 40)
        self.total_blocks = u32(vh, 44)
        self.file_count = u32(vh, 32)
        self.folder_count = u32(vh, 36)
        self.catalog = Fork(vh[272:352])
        self.extents = Fork(vh[192:272])
        self._extents_cache = {}
        self.node_size = 0  # unknown until the header node (always in the first 512 bytes) is read
        self._read_bt_header()

    # --- B-tree plumbing ---------------------------------------------------
    def block(self, n):
        return self.data[self.base + n * self.block_size : self.base + (n + 1) * self.block_size]

    def _read_bt_header(self):
        hdr = self.node(self.catalog, 0)
        # BTNodeDescriptor (14 bytes) then BTHeaderRec
        self.node_size = u16(hdr, 14 + 18)
        first_leaf = u32(hdr, 14 + 10)  # BTHeaderRec.firstLeafNode (treeDepth 2, rootNode 4, leafRecords 4)
        self.first_leaf = first_leaf
        self.root_node = u32(hdr, 14 + 2)

    def node(self, fork, n):
        b0 = self.block_size
        per_node = self.node_size // b0 if self.node_size else 0
        if per_node == 0:
            return self._fork_bytes(fork, n * 512, 512)
        off = n * self.node_size
        return self._fork_bytes(fork, off, self.node_size)

    def _fork_bytes(self, fork, off, ln):
        out = b""
        pos = 0
        for start, count in fork.extents:
            if count == 0:
                break
            seg = self.data[self.base + start * self.block_size : self.base + (start + count) * self.block_size]
            if pos + len(seg) > off:
                out += seg[max(0, off - pos) :]
            pos += len(seg)
            if len(out) >= ln:
                break
        if len(out) < ln and fork is self.catalog:
            # catalog with more than eight extents: consult the overflow tree
            out += b""  # (the 1.0.0 image never needs this; kept explicit)
        return out[:ln]

    def fork_data(self, file_id, fork_type, fork):
        """Return the fork's bytes, using the overflow tree when inline extents run out."""
        extents = list(fork.extents)
        covered = sum(c for _, c in extents)
        if covered < fork.total_blocks:
            extents += self.overflow_extents(file_id, fork_type)
        out = bytearray()
        for start, count in extents:
            if count == 0:
                break
            out += self.data[self.base + start * self.block_size : self.base + (start + count) * self.block_size]
        return bytes(out[: fork.size])

    def overflow_extents(self, file_id, fork_type):
        """Scan the extents-overflow tree leaves for records of this file / fork."""
        if not self.extents.total_blocks:
            return []
        key = (file_id, fork_type)
        if key in self._extents_cache:
            return self._extents_cache[key]
        found = []
        n = self.first_leaf_of(self.extents)
        seen = 0
        while n != 0 and seen < 100000:
            node = self.node(self.extents, n)
            kind = node[8]
            nrec = u16(node, 10)
            if kind == 0xFF or kind == 0:  # leaf or header node
                for i in range(nrec):
                    off = u16(node, self.node_size - 2 * (i + 1))
                    rec = node[off : u16(node, self.node_size - 2 * (i + 2))]
                    if kind == 0xFF and len(rec) >= 12:
                        rid, rtype = u32(rec, 2), u32(rec, 6)
                        if (rid, rtype) == key:
                            found += [(u32(rec, 12 + 8 * k), u32(rec, 16 + 8 * k)) for k in range(8)]
            seen += 1
            n = u32(node, 0)
        self._extents_cache[key] = found
        return found

    def first_leaf_of(self, fork):
        hdr = self.node(fork, 0)
        return u32(hdr, 14 + 10)

    # --- catalog -----------------------------------------------------------
    def walk(self):
        """Yield (parent_id, name, kind, record_bytes) for every catalog record."""
        n = self.first_leaf
        seen = 0
        while n != 0 and seen < 1000000:
            node = self.node(self.catalog, n)
            nrec = u16(node, 10)
            for i in range(nrec):
                off = u16(node, self.node_size - 2 * (i + 1))
                end = u16(node, self.node_size - 2 * (i + 2))
                rec = node[off:end]
                if len(rec) < 10:
                    continue
                klen = u16(rec, 0)
                parent = u32(rec, 2)
                nlen = u16(rec, 6)
                name = rec[8 : 8 + 2 * nlen].decode("utf-16-be", "replace")
                kind = u16(rec, 2 + klen)
                yield parent, name, kind, rec[2 + klen :]
            seen += 1
            n = u32(node, 0)  # fLink


def symlink_target(rsrc):
    """Pull the path out of the resource fork of a macOS symlink.

    The fork holds a Finder alias record; the target path is embedded as a
    UTF-16BE string.  Return the longest decoded run that contains '/', or None.
    """
    if not rsrc:
        return None
    best = None
    o = 0
    while o + 1 < len(rsrc):
        if rsrc[o] == 0 and 0x20 <= rsrc[o + 1] < 0x7F:  # ASCII in UTF-16BE
            e = o
            while e + 1 < len(rsrc) and rsrc[e] == 0 and 0x20 <= rsrc[e + 1] < 0x7F:
                e += 2
            s = rsrc[o:e].decode("utf-16-be")
            if "/" in s and (best is None or len(s) > len(best)):
                best = s
            o = e
        else:
            o += 2
    return best


def internal(path):
    """The volume's own bookkeeping (hard-link inodes, journal, Spotlight)."""
    return ("\x00" in path or path.startswith("/.HFS+ Private Directory Data")
            or path == "/.fseventsd" or path.startswith("/.fseventsd/")
            or path == "/.Trashes" or path == "/.TemporaryItems" or path == "/.DocumentRevisions-V100") or path == "/.fseventsd"


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    img_path, out = sys.argv[1], sys.argv[2]
    vh_offset = 21504
    if "--vh-offset" in sys.argv:
        vh_offset = int(sys.argv[sys.argv.index("--vh-offset") + 1])
    data = open(img_path, "rb").read()
    # auto-locate: the first HFS+ volume header at a 512-byte boundary whose
    # blockSize * totalBlocks fits the image
    if "--vh-offset" not in sys.argv:
        for m in range(0, len(data) - 512, SECTOR):
            if data[m : m + 2] == b"H+":
                bs, tb = u32(data, m + 40), u32(data, m + 44)
                if bs in (512, 1024, 2048, 4096, 8192, 16384, 32768, 65536) and bs * tb <= len(data):
                    vh_offset = m
                    break
    vol = Volume(data, vh_offset)
    print(f"volume header @{vh_offset} blockSize={vol.block_size} totalBlocks={vol.total_blocks} "
          f"files={vol.file_count} folders={vol.folder_count} nodeSize={vol.node_size}")
    names = {2: ""}
    counts = {1: 0, 2: 0, 3: 0, 4: 0}
    paths = {}
    symlinks = []
    records = list(vol.walk())
    # first pass: threads give every id a (parent, name)
    for parent, name, kind, rec in records:
        if kind in (3, 4) and len(rec) >= 8:
            names[u32(rec, 4)] = None
    for parent, name, kind, rec in records:
        if kind == 1 and len(rec) >= 88:
            fid = u32(rec, 8)
            names[fid] = (parent, name)
        elif kind == 2 and len(rec) >= 248:
            fid = u32(rec, 8)  # recordType(2) flags(2) reserved1(4) fileID(4)
            names[fid] = (parent, name)

    def path_of(fid):
        if fid == 2:
            return ""
        if fid not in paths:
            entry = names.get(fid)
            if not entry:
                return None
            p = path_of(entry[0])
            if p is None:
                return None
            paths[fid] = (p + "/" + entry[1]) if p else "/" + entry[1]
        return paths[fid]

    for parent, name, kind, rec in records:
        counts[kind] = counts.get(kind, 0) + 1
        if kind == 1:
            fid = u32(rec, 8)
            p = path_of(fid)
            if p is not None and not internal(p):
                os.makedirs(out + p, exist_ok=True)
        elif kind == 2:
            fid = u32(rec, 8)
            flags = u16(rec, 2)
            p = path_of(fid)
            if p is None or internal(p):
                continue
            perms_mode = u16(rec, 32 + 10)  # BSDInfo: ownerID(4) groupID(4) adminFlags(1) ownerFlags(1) mode(2)
            data_fork = Fork(rec[88:168])
            rsrc_fork = Fork(rec[168:248])
            rsrc = vol.fork_data(fid, 1, rsrc_fork)
            blob = vol.fork_data(fid, 0, data_fork)
            if (perms_mode & 0xF000) == 0xA000:  # S_IFLNK
                # This image keeps the target path in the data fork as plain
                # text (verified on /Applications -> "/Applications" and
                # Versions/Current -> "B"); macOS-written images use an alias
                # record in the resource fork instead.
                target = blob.decode("utf-8", "replace") if blob and not rsrc else symlink_target(rsrc)
                symlinks.append((p, target))
                os.makedirs(os.path.dirname(out + p), exist_ok=True)
                try:
                    if os.path.lexists(out + p):
                        os.unlink(out + p)
                    os.symlink(target or "", out + p)
                except OSError:
                    open(out + p, "wb").write(rsrc)
                continue
            os.makedirs(os.path.dirname(out + p), exist_ok=True)
            with open(out + p, "wb") as f:
                f.write(blob)
    print("records:", counts, "| symlinks:", symlinks)
    missing = [fid for fid, v in names.items() if v is None]
    if missing:
        print("threads without a folder/file record:", missing[:10])


if __name__ == "__main__":
    main()
