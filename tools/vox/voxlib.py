"""MagicaVoxel の .vox を読み書きする小さな道具（外の依存なし）。

Model = {(x, y, z): (r, g, b)}。z が上（MagicaVoxel と同じ）。
読むときは最初のモデルだけを使う（複数モデル・シーン構造は無視）。
"""
import struct
from pathlib import Path


def _chunk(cid: bytes, content: bytes, children: bytes = b"") -> bytes:
    return cid + struct.pack("<ii", len(content), len(children)) + content + children


def write_vox(path, model: dict, size=None):
    if not model:
        raise ValueError("空のモデル")
    xs, ys, zs = zip(*model.keys())
    if min(xs) < 0 or min(ys) < 0 or min(zs) < 0:
        raise ValueError("座標は 0 以上")
    sx, sy, sz = size or (max(xs) + 1, max(ys) + 1, max(zs) + 1)
    if max(sx, sy, sz) > 256:
        raise ValueError("1つのモデルは 256 まで")
    colors = sorted(set(model.values()))
    if len(colors) > 255:
        raise ValueError("色は 255 まで（%d 色）" % len(colors))
    index = {c: i + 1 for i, c in enumerate(colors)}
    xyzi = struct.pack("<i", len(model)) + b"".join(
        struct.pack("<BBBB", x, y, z, index[c]) for (x, y, z), c in sorted(model.items()))
    pal = b"".join(struct.pack("<BBBB", *c, 255) for c in colors)
    pal += b"\x00\x00\x00\xff" * (256 - len(colors))
    children = (_chunk(b"SIZE", struct.pack("<iii", sx, sy, sz)) + _chunk(b"XYZI", xyzi)
                + _chunk(b"RGBA", pal))
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    Path(path).write_bytes(b"VOX " + struct.pack("<i", 150) + _chunk(b"MAIN", b"", children))


def read_vox(path) -> dict:
    data = Path(path).read_bytes()
    if data[:4] != b"VOX ":
        raise ValueError("VOX ファイルではない")
    pos = 8
    palette = None
    voxels = None
    while pos < len(data):
        cid = data[pos:pos + 4]
        n, m = struct.unpack_from("<ii", data, pos + 4)
        body = data[pos + 12:pos + 12 + n]
        if cid == b"MAIN":
            pos += 12 + n          # 子のチャンクへ入る
            continue
        if cid == b"XYZI" and voxels is None:
            count = struct.unpack_from("<i", body)[0]
            voxels = [struct.unpack_from("<BBBB", body, 4 + i * 4) for i in range(count)]
        elif cid == b"RGBA":
            palette = [struct.unpack_from("<BBBB", body, i * 4)[:3] for i in range(256)]
        pos += 12 + n + m
    if voxels is None:
        raise ValueError("ボクセルがない")
    if palette is None:   # 既定パレットは使わない前提。灰色で代用
        palette = [(180, 180, 180)] * 256
    # .vox の色番号 i はパレットの i-1 番目
    return {(x, y, z): palette[(i - 1) % 256] for x, y, z, i in voxels}
