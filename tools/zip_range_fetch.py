#!/usr/bin/env python3
"""List (and optionally fetch) individual files from Godot's official export-template archive.

The full .tpz is ~1.35 GB (all platforms). On slow links we only need the single-threaded
Web templates, so this script reads the ZIP central directory over HTTP Range requests and
downloads just the requested members, using parallel range-connections for large members.
"""
import argparse
import concurrent.futures
import os
import struct
import subprocess
import sys
import time
import urllib.request
import zlib

SOURCE = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz"


def resolve_url(src):
    out = subprocess.check_output(["curl", "-sIL", "--max-time", "40", "-o", "/dev/null", "-w", "%{url_effective}", src])
    return out.decode().strip()


def get_range(url, start, end, retries=5):
    last = None
    for a in range(retries):
        try:
            req = urllib.request.Request(url, headers={"Range": f"bytes={start}-{end}", "User-Agent": "rakkan-build/1.0"})
            with urllib.request.urlopen(req, timeout=900) as r:
                data = r.read()
            if len(data) != end - start + 1:
                raise IOError(f"short read {len(data)} != {end-start+1}")
            return data
        except Exception as e:
            last = e
            time.sleep(1.5 * (a + 1))
    raise last


def list_zip(url):
    # Content length
    req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "rakkan-build/1.0"})
    with urllib.request.urlopen(req, timeout=60) as r:
        size = int(r.headers["Content-Length"])
    tail_start = max(0, size - 131072)
    tail = get_range(url, tail_start, size - 1)
    i = tail.rfind(b"PK\x05\x06")
    if i < 0:
        raise RuntimeError("EOCD not found")
    (sig, disk, cd_disk, n_disk, n_total, cd_size, cd_off, comment_len) = struct.unpack_from("<IHHHHIIH", tail, i)
    if n_total == 0xFFFF or cd_off == 0xFFFFFFFF or cd_size == 0xFFFFFFFF:
        j = tail.rfind(b"PK\x06\x06")
        if j < 0:
            raise RuntimeError("zip64 EOCD not found")
        _, _, _, _, _, _, n_disk, n_total, cd_size, cd_off = struct.unpack_from("<IQHHIIQQQQ", tail, j)
    print(f"ZIP size={size:,} members={n_total} central_dir={cd_off:,}+{cd_size:,}")
    cd = get_range(url, cd_off, cd_off + cd_size - 1)
    entries = []
    p = 0
    while p < len(cd) and cd[p:p + 4] == b"PK\x01\x02":
        (csig, vm, vn, flag, method, mtime, mdate, crc, csize, usize, nlen, elen, clen, dstart, iattr, eattr, lho) = struct.unpack_from("<IHHHHHHIIIHHHHHII", cd, p)
        name = cd[p + 46:p + 46 + nlen].decode("utf-8", "replace")
        extra = cd[p + 46 + nlen:p + 46 + nlen + elen]
        # zip64 extra
        q = 0
        while q + 4 <= len(extra):
            hid, hlen = struct.unpack_from("<HH", extra, q)
            if hid == 0x0001:
                vals = extra[q + 4:q + 4 + hlen]
                k = 0
                if usize == 0xFFFFFFFF:
                    usize = struct.unpack_from("<Q", vals, k)[0]; k += 8
                if csize == 0xFFFFFFFF:
                    csize = struct.unpack_from("<Q", vals, k)[0]; k += 8
                if lho == 0xFFFFFFFF:
                    lho = struct.unpack_from("<Q", vals, k)[0]; k += 8
            q += 4 + hlen
        entries.append(dict(name=name, method=method, csize=csize, usize=usize, lho=lho, crc=crc))
        p += 46 + nlen + elen + clen
    return size, entries


def fetch_member(url, e, dest, threads=12, chunk=2 * 1024 * 1024):
    # Local header: 30 bytes + name + extra
    lh = get_range(url, e["lho"], e["lho"] + 29)
    sig, ver, flag, method, mtime, mdate, crc, csize, usize, nlen, elen = struct.unpack("<IHHHHHIIIHH", lh)
    assert sig == 0x04034B50, hex(sig)
    data_start = e["lho"] + 30 + nlen + elen
    csize = e["csize"]
    print(f"  fetching {e['name']}: {csize/1e6:.1f} MB compressed, method={method}, offsets {data_start:,}..{data_start+csize:,}")
    if method == 0 and csize == e["usize"]:
        ranges = []
        n = (csize + chunk - 1) // chunk
        for i in range(n):
            ranges.append((data_start + i * chunk, min(data_start + csize - 1, data_start + (i + 1) * chunk - 1)))
        buf = bytearray(csize)
        done = 0
        t0 = time.time()
        with concurrent.futures.ThreadPoolExecutor(max_workers=threads) as ex:
            futs = {ex.submit(get_range, url, a, b): (a, b) for a, b in ranges}
            for f in concurrent.futures.as_completed(futs):
                a, b = futs[f]
                d = f.result()
                buf[a - data_start:b - data_start + 1] = d
                done += len(d)
                print(f"    {done/1e6:.1f}/{csize/1e6:.1f} MB ({done/1e6/max(0.1,time.time()-t0):.2f} MB/s)", flush=True)
        raw = bytes(buf)
        if zlib.crc32(raw) & 0xffffffff != e["crc"]:
            raise RuntimeError("CRC mismatch")
        with open(dest, "wb") as f:
            f.write(raw)
    else:
        # compressed (deflate) members are fetched whole; Stream is split into chunks only if stored.
        raw = get_range(url, data_start, data_start + csize - 1, retries=8)
        data = zlib.decompress(raw, -15) if method == 8 else raw
        if zlib.crc32(data) & 0xffffffff != e["crc"]:
            raise RuntimeError("CRC mismatch")
        with open(dest, "wb") as f:
            f.write(data)
    print(f"  wrote {dest} ({os.path.getsize(dest)/1e6:.2f} MB)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--fetch", nargs="*", default=[])
    ap.add_argument("--outdir", default=os.path.expanduser("~/.hermes/tools/godot/data/godot/export_templates/4.8.stable"))
    ap.add_argument("--threads", type=int, default=16)
    args = ap.parse_args()
    url = resolve_url(SOURCE)
    print("Resolved release asset URL.")
    _, entries = list_zip(url)
    if args.list:
        for e in entries:
            print(f"{e['usize']:>12,}  {e['csize']:>12,}  m{e['method']}  {e['name']}")
    os.makedirs(args.outdir, exist_ok=True)
    for pat in args.fetch:
        hits = [e for e in entries if e["name"].endswith(pat)]
        if not hits:
            print("NO MATCH:", pat)
            continue
        for e in hits:
            fetch_member(url, e, os.path.join(args.outdir, os.path.basename(e["name"])), threads=args.threads)


if __name__ == "__main__":
    main()
