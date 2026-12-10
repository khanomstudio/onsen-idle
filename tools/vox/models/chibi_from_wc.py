"""水彩の二頭身（art/chibi_wc/<名前>.png）から、髪・着物・帯の色と髪型をざっと読み取って、
ボクセルの人物（art/vox/chibi/<名前>.vox と _side.vox）を作る。chibi.py の SPECS にある名前は、そちらを優先。

読み取り:
- 髪の色：絵の上 4〜22% の、肌でも白い紙でもない色の中央値
- 着物：高さ 68〜86% の真ん中あたり、帯：高さ 52〜60% の真ん中あたり
- 髪型：頭のてっぺんより上に細い髪のかたまり → bun、肩の高さ（40〜52%）の左右に髪 → long、あとは short
使い方:  python3 tools/vox/models/chibi_from_wc.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from voxlib import write_vox  # noqa: E402
import chibi  # noqa: E402

SRC = ROOT / "art" / "chibi_wc"


def is_skin(p):
    r, g, b = p[..., 0].astype(int), p[..., 1].astype(int), p[..., 2].astype(int)
    return (r > 200) & (g > 160) & (b > 130) & (r - b > 20) & (r - b < 90)


def median_color(px, mask):
    sel = px[mask]
    if len(sel) < 20:
        return None
    return tuple(int(v) for v in np.median(sel[:, :3], axis=0))


def read(path):
    im = np.asarray(Image.open(path).convert("RGBA"))
    h, w = im.shape[:2]
    a = im[..., 3] > 200
    light = im[..., :3].min(axis=2) > 225
    skin = is_skin(im)

    def band(y0, y1, x0=0.0, x1=1.0):
        m = np.zeros_like(a)
        m[int(h * y0):int(h * y1), int(w * x0):int(w * x1)] = True
        return m & a

    hair_mask = band(0.04, 0.22) & ~skin & ~light
    hair = median_color(im, hair_mask) or (60, 40, 30)
    if (im[band(0.04, 0.22)][:, :3].min(axis=1) > 175).mean() > 0.35:   # 白髪
        hair = (222, 220, 216)
    kimono = median_color(im, band(0.68, 0.86, 0.3, 0.7) & ~light) or (60, 60, 90)
    # 帯：黄色っぽい（金の）画素があればその色、なければ金茶
    yel = band(0.48, 0.64, 0.3, 0.7) & (im[..., 0].astype(int) > 170) & (im[..., 1].astype(int) > 140) & (im[..., 2].astype(int) < 140)
    obi = median_color(im, yel) or (214, 180, 100)
    rows = a.any(axis=1)
    top = int(np.argmax(rows))
    style = "short"
    head_w = a[int(h * 0.15)].sum()
    if a[top + int(h * 0.02)].sum() < head_w * 0.25 and top < h * 0.06:
        style = "bun"
    side = band(0.40, 0.52, 0.0, 0.22) & ~skin & ~light
    if side.sum() > 60 and median_color(im, side) is not None and np.abs(np.array(median_color(im, side)) - np.array(hair)).sum() < 90:
        style = "long"
    return dict(hair=style, hc=hair, kimono=kimono, obi=obi)


def main():
    names = sorted(p.stem for p in SRC.glob("*.png")
                   if not p.stem.startswith("guest_") and not p.stem.endswith(("_left", "_right")))
    out = ROOT / "art" / "vox" / "chibi"
    for n in names:
        spec = chibi.SPECS.get(n) or read(SRC / f"{n}.png")
        write_vox(out / f"{n}.vox", chibi.build(spec))
        write_vox(out / f"{n}_side.vox", chibi.build(spec, side=True))
        print(n, spec)


if __name__ == "__main__":
    main()
