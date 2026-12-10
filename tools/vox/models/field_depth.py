"""奥行きのある景色（箱庭）の地形を作る → art/vox/field/

- layout.json：道（奥へ曲がる石畳）の点の列、地面の範囲、置き物（木・杉・山）の位置。Godot の scene3d.gd が読む
- ground_<季節>.png：地面の色（1画素 = CELL m の正方形。道・草・花・雪）。Godot で板に貼り、画素をそのまま見せる
- tree_<季節>_<n>.vox / cedar_<季節>.vox（0.1m・0.2m のボクセル）、mountain_<季節>.vox（0.5m）

道は景色の「2D の横の並び」をそのまま、この道の上の長さに置き換えるためのもの（scene3d.gd）。
建物は道の奥側（N の向き）に並ぶので、奥側の BUILD_DEPTH m までは木を置かない。
使い方:  python3 tools/vox/models/field_depth.py
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

OUT = ROOT / "art" / "vox" / "field"
CELL = 0.25
X0, X1 = -58.0, 62.0          # 地面の範囲（m）。z は手前が大きい
Z0, Z1 = 10.0, -64.0
ROAD_HALF = 3.2             # 道の幅の半分（m）。人が5筋に分かれて歩ける
BUILD_DEPTH = 20.0            # 道の奥側、建物を建てる深さ（木を置かない）
SEASONS = ("spring", "summer", "autumn", "winter")

PAL = {
    "spring": dict(grass=[(128, 168, 88), (140, 178, 96), (118, 156, 80)], flower=[(248, 196, 210), (250, 240, 120)],
                   tree=[(244, 186, 200), (236, 168, 186), (250, 206, 216)], cedar=[(58, 96, 64), (66, 106, 70)],
                   mount=[(96, 126, 100), (110, 138, 108), (130, 150, 120)], snowcap=True),
    "summer": dict(grass=[(96, 150, 70), (106, 160, 76), (88, 140, 64)], flower=[(250, 250, 250), (240, 200, 80)],
                   tree=[(70, 130, 64), (82, 144, 70), (62, 118, 58)], cedar=[(44, 86, 54), (52, 96, 58)],
                   mount=[(70, 110, 78), (80, 120, 84), (96, 132, 92)], snowcap=False),
    "autumn": dict(grass=[(170, 156, 98), (160, 146, 90), (180, 166, 106)], flower=[(204, 72, 42), (226, 118, 50)],
                   tree=[(204, 72, 42), (226, 118, 50), (236, 158, 64), (184, 56, 38)], cedar=[(60, 88, 62), (70, 96, 64)],
                   mount=[(150, 112, 78), (172, 120, 70), (128, 110, 86)], snowcap=True),
    "winter": dict(grass=[(236, 240, 246), (228, 234, 242), (244, 246, 250)], flower=[(214, 222, 234)],
                   tree=[(120, 98, 82), (100, 84, 72), (236, 240, 246)], cedar=[(70, 90, 80), (236, 240, 246)],
                   mount=[(214, 222, 234), (196, 206, 222), (170, 180, 194)], snowcap=True),
}
STONE = [(150, 146, 140), (136, 132, 126), (162, 158, 150), (124, 120, 116)]
STONE_W = [(190, 192, 198), (176, 178, 186)]
TRUNK = (96, 70, 52)


def road_points():
    """道の点（0.25m ごと）。左手前から、奥へ手前へと波打ちながら右へ"""
    raw = []
    n = 4000
    for i in range(n + 1):
        t = i / n
        x = -48.0 + 100.0 * t
        z = -15.0 + 8.0 * math.sin(2 * math.pi * 1.1 * t + 0.4) - 3.0 * t
        raw.append((x, z))
    pts = [raw[0]]
    acc = 0.0
    for a, b in zip(raw, raw[1:]):
        acc += math.dist(a, b)
        if acc >= 0.25:
            pts.append(b)
            acc = 0.0
    return pts


def nearest(pts, x, z, step=4):
    best, bi = 1e9, 0
    for i in range(0, len(pts), step):
        d = (pts[i][0] - x) ** 2 + (pts[i][1] - z) ** 2
        if d < best:
            best, bi = d, i
    lo, hi = max(0, bi - step), min(len(pts) - 1, bi + step)
    for i in range(lo, hi + 1):
        d = (pts[i][0] - x) ** 2 + (pts[i][1] - z) ** 2
        if d < best:
            best, bi = d, i
    i2 = min(bi + 1, len(pts) - 1)
    i1 = max(i2 - 1, 0)
    tx, tz = pts[i2][0] - pts[i1][0], pts[i2][1] - pts[i1][1]
    ln = math.hypot(tx, tz) or 1.0
    nx, nz = tz / ln, -tx / ln            # 奥側（-z 寄り）
    side = (x - pts[bi][0]) * nx + (z - pts[bi][1]) * nz
    return math.sqrt(best), side


def ground(season, pts):
    P = PAL[season]
    rng = random.Random(4)
    W = int((X1 - X0) / CELL)
    H = int((Z0 - Z1) / CELL)
    img = Image.new("RGB", (W, H))
    px = img.load()
    for j in range(H):            # 行 0 が奥（Z1）
        z = Z1 + (j + 0.5) * CELL
        for i in range(W):
            x = X0 + (i + 0.5) * CELL
            d, _ = nearest(pts, x, z, step=12) if True else (0, 0)
            if d < ROAD_HALF:
                pal = STONE_W if season == "winter" and rng.random() < 0.3 else STONE
                c = pal[(int(x / 0.75) * 3 + int(z / 0.5)) % len(pal)]
                if (int(x / 0.75) + int(z / 0.5)) % 9 == 0:
                    c = tuple(int(v * 0.85) for v in c)
            elif d < ROAD_HALF + 0.3:
                c = tuple(int(v * 0.82) for v in P["grass"][0])
            else:
                c = rng.choice(P["grass"])
                if rng.random() < 0.015:
                    c = rng.choice(P["flower"])
            px[i, j] = c
    img.save(OUT / f"ground_{season}.png")


def tree_vox(season, seed):
    P = PAL[season]
    rng = random.Random(seed)
    M = {}
    h, r = rng.randint(18, 24), rng.randint(11, 14)
    cx = cy = r + 1
    for z in range(0, h):
        for dx in (0, 1):
            for dy in (0, 1):
                M[(cx + dx, cy + dy, z)] = TRUNK
    for x in range(cx - r, cx + r + 2):
        for y in range(cy - r, cy + r + 2):
            for z in range(h - 3, h + 2 * r):
                d = ((x - cx) / r) ** 2 + ((y - cy) / r) ** 2 + ((z - h - r * 0.6) / (r * 0.8)) ** 2
                if d <= 1 and rng.random() < (0.55 if season == "winter" else 0.85):
                    c = rng.choice(P["tree"])
                    if season == "winter" and z > h + r * 0.9 and rng.random() < 0.7:
                        c = (240, 244, 250)
                    M[(x, y, z)] = c
    return M


def cedar_vox(season):
    P = PAL[season]
    M = {}
    h = 36
    for z in range(0, h + 1):
        r = 0 if z < 4 else max(0, int((h - z) * 0.28))
        for x in range(-r, r + 1):
            for y in range(-r, r + 1):
                if abs(x) + abs(y) <= r + 0.5:
                    c = P["cedar"][(z // 3) % 2] if z >= 4 else TRUNK
                    if season == "winter" and z >= 4 and (z + x * 3 + y) % 4 == 0:
                        c = (236, 240, 246)
                    M[(x + 11, y + 11, z)] = c
    return M


def mountain_vox(season):
    P = PAL[season]
    rng = random.Random(9)
    M = {}
    W, D = 250, 34
    ph = [rng.random() * 10 for _ in range(4)]
    for x in range(W):
        top = 14 + 10 * math.sin(x / 23 + ph[0]) + 6 * math.sin(x / 9 + ph[1]) + 4 * math.sin(x / 41 + ph[2])
        for y in range(D):
            t = y / (D - 1)
            h = max(1, int(top * (0.25 + 0.75 * math.sin(t * math.pi / 2))))
            for z in range(max(0, h - 4), h + 1):
                k = min(len(P["mount"]) - 1, int(z / max(top, 1) * len(P["mount"])))
                c = P["mount"][k]
                if P["snowcap"] and z == h and z > top * 0.75:
                    c = (240, 244, 250)
                M[(x, y, z)] = c
    return M


def props(pts):
    """木と杉の置き場所。道と建物の場所をよける"""
    rng = random.Random(21)
    out = []
    tries = 0
    while len(out) < 70 and tries < 5000:
        tries += 1
        x, z = rng.uniform(X0 + 2, X1 - 2), rng.uniform(Z1 + 8, Z0 - 1)
        d, side = nearest(pts, x, z)
        if d < ROAD_HALF + 2.0 or (side > 0 and d < BUILD_DEPTH):
            continue
        if side < 0 and d < 8.0:              # 道の手前側の近くは見通しをよくする
            continue
        if any(math.dist((x, z), (o["x"], o["z"])) < 4.0 for o in out):
            continue
        far = side > 0 and d > BUILD_DEPTH + 3
        out.append({"vox": "cedar" if far and rng.random() < 0.7 else "tree_%d" % rng.randint(0, 2),
                    "x": round(x, 2), "z": round(z, 2), "rot": rng.randint(0, 3) * 90,
                    "size": 0.2 if far else 0.1})
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pts = road_points()
    layout = {"cell": CELL, "ground": [X0, Z1, X1, Z0], "road_half": ROAD_HALF, "build_depth": BUILD_DEPTH,
              "road": [[round(x, 3), round(z, 3)] for x, z in pts],
              "props": props(pts),
              "mountain": {"x": -62.0, "z": -60.0, "size": 0.5}}
    (OUT / "layout.json").write_text(json.dumps(layout))
    for s in SEASONS:
        ground(s, pts)
        for k in range(3):
            write_vox(OUT / f"tree_{s}_{k}.vox", tree_vox(s, 100 + k))
        write_vox(OUT / f"cedar_{s}.vox", cedar_vox(s))
        write_vox(OUT / f"mountain_{s}.vox", mountain_vox(s))
        print(s)
    print("road", len(pts) * 0.25, "m, props", len(layout["props"]))


if __name__ == "__main__":
    main()
