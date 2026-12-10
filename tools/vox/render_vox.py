"""MagicaVoxel の .vox を、景色に置く透過 PNG に焼き出す。

どの絵も同じカメラ・同じ光・同じ縁取りで描くので、だれが焼いても見た目がそろう。

使い方:
    python3 tools/vox/render_vox.py art/vox/inn.vox art/voxel/inn.png
    python3 tools/vox/render_vox.py art/vox/inn.vox out.png --yaw -30 --pitch 30 --width 640

- ふだんは斜投影（正面はゆがまず、奥が左上へずれる。左の面と上の面も見える）。景色の横の線が水平にそろう
- --perspective で yaw/pitch の正射影（yaw=0 で正面、マイナスで左から回り込む）
- 光は左上の手前から。上の面が明るく、横の面が暗い。上の面は真上が塞がっていると少し暗く（ひさしの下の影）
- 外側の輪郭に、ほかの絵と同じ墨色（43, 29, 22）の縁取り
- 発光色（PALETTE_GLOW の色。行灯・窓の明かり）は光の影響を受けない
"""
import argparse
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voxlib import read_vox  # noqa: E402

INK = (43, 29, 22)
SUPER = 3                      # 内部ではこの倍で描いてから縮める
LIGHT = np.array([-0.45, -0.55, 0.70])
AMBIENT = 0.58
DIFFUSE = 0.48
GLOW_MIN = 225                 # r と g がこれ以上で、b がそれより低い「あたたかい明るい色」は発光扱い

FACES = [  # 法線, その面の4隅（ボクセルの原点からの相対）
    ((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
    ((-1, 0, 0), [(0, 0, 0), (0, 1, 0), (0, 1, 1), (0, 0, 1)]),
    ((0, 1, 0), [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)]),
    ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
    ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
    ((0, 0, -1), [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)]),
]


def is_glow(c):
    r, g, b = c
    return r >= GLOW_MIN and g >= 170 and b < g - 20


OBLIQUE = (-0.34, 0.4)          # 斜投影：奥へ1つ進むと、画面で左へ0.38・上へ0.5ずれる


def camera(yaw_deg, pitch_deg, oblique=None):
    """画面の右・上の向き r, u と、カメラのほうを向く v。
    oblique=(dx, dy) なら斜投影（横の線が水平のまま、左の面と上の面も見える。景色の横長の絵向き）"""
    if oblique:
        dx, dy = oblique
        return np.array([dx, -1.0, dy]), np.array([1.0, dx, 0.0]), np.array([0.0, dy, 1.0])
    yaw, p = math.radians(yaw_deg), math.radians(pitch_deg)
    v = np.array([math.sin(yaw) * math.cos(p), -math.cos(yaw) * math.cos(p), math.sin(p)])
    r = np.array([math.cos(yaw), math.sin(yaw), 0.0])
    u = np.cross(v, r)
    return v, r, u


def render(model: dict, yaw=-22.0, pitch=18.0, width=640, outline=2.0, ao=True, oblique=OBLIQUE,
           tint=(1.0, 1.0, 1.0), fog=None, px_per_voxel=None, crop=True, glow_boost=1.0) -> Image.Image:
    """tint：光の色（夕方・夜）。発光色にはかからない。
    fog=(色, 始まる奥行きy, 濃くなりきる奥行きy, 最大の濃さ)：奥ほど空の色に溶ける。
    px_per_voxel を決めると width の代わりに1ボクセルの大きさで描く"""
    v, r, u = camera(yaw, pitch, oblique)
    light = LIGHT / np.linalg.norm(LIGHT)
    filled = set(model)
    faces = []   # (depth, poly3d, color)
    for (x, y, z), col in model.items():
        base = np.array([x, y, z], float)
        glow = is_glow(col)
        for n, corners in FACES:
            if np.dot(n, v) <= 1e-6 or (x + n[0], y + n[1], z + n[2]) in filled:
                continue
            if glow:
                shade = glow_boost
            else:
                shade = AMBIENT + DIFFUSE * max(0.0, float(np.dot(n, light)))
                if ao and n == (0, 0, 1):
                    above = sum((x + dx, y + dy, z + k) in filled
                                for k in (2, 3, 4) for dx, dy in ((0, 0),))
                    shade *= 1.0 - 0.12 * min(above, 2)
                elif ao and n[2] == 0:
                    # 横の面：すぐ上が手前に張り出している（ひさし）と暗く
                    if (x + n[0], y + n[1], z + 1) in filled or (x + n[0], y + n[1], z + 2) in filled:
                        shade *= 0.78
            if glow:
                c = tuple(min(255, int(ch * shade)) for ch in col)
            else:
                c = tuple(min(255, int(ch * shade * t)) for ch, t in zip(col, tint))
            if fog:
                f = min(1.0, max(0.0, (y - fog[1]) / (fog[2] - fog[1]))) * fog[3]
                c = tuple(int(a * (1 - f) + b * f) for a, b in zip(c, fog[0]))
            pts = base + np.array(corners, float)
            depth = float(np.dot(base + 0.5, v))
            faces.append((depth, pts, c))
    faces.sort(key=lambda f: f[0])
    allpts = np.concatenate([f[1] for f in faces])
    sx = allpts @ r
    sy = -(allpts @ u)
    span = sx.max() - sx.min()
    pad = outline * 2 + 2
    if px_per_voxel:
        width = int(span * px_per_voxel + 2 * pad)
    scale = (width - 2 * pad) / span * SUPER
    ox, oy = -sx.min() * scale + pad * SUPER, -sy.min() * scale + pad * SUPER
    W = width * SUPER
    H = int((sy.max() - sy.min()) * scale + 2 * pad * SUPER) + 1
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _, pts, c in faces:
        poly = [(float(p @ r) * scale + ox, float(-(p @ u)) * scale + oy) for p in pts]
        d.polygon(poly, fill=c + (255,), outline=c + (255,))
    img = img.resize((width, max(1, round(H / SUPER))), Image.LANCZOS)
    if outline > 0:
        a = img.getchannel("A")
        grow = a.filter(ImageFilter.MaxFilter(int(outline) * 2 + 1))
        ink = Image.new("RGBA", img.size, INK + (0,))
        ink.putalpha(grow)
        ink.alpha_composite(img)
        img = ink
    return img.crop(img.getbbox()) if crop else img


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--yaw", type=float, default=-22.0)
    ap.add_argument("--pitch", type=float, default=18.0)
    ap.add_argument("--width", type=int, default=640)
    ap.add_argument("--outline", type=float, default=2.0)
    ap.add_argument("--perspective", action="store_true", help="斜投影でなく、yaw/pitch の正射影で描く")
    a = ap.parse_args()
    img = render(read_vox(a.src), a.yaw, a.pitch, a.width, a.outline, oblique=None if a.perspective else OBLIQUE)
    Path(a.dst).parent.mkdir(parents=True, exist_ok=True)
    img.save(a.dst)
    print(a.dst, img.size)


if __name__ == "__main__":
    main()
