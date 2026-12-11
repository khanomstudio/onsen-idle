"""奥行きのある景色（箱庭）の地形を作る → art/vox/field/

- layout.json：道（奥へ曲がる石畳）の点の列、地面の範囲、置き物（木・杉・山）の位置。Godot の scene3d.gd が読む
- ground_<季節>.png：地面の色（1画素 = CELL m の正方形。道・草・花・雪）。Godot で板に貼り、画素をそのまま見せる
- tree_<季節>_<n>.vox / cedar_<季節>.vox（0.1m・0.2m のボクセル）、mountain_<季節>.vox（0.5m）

道は景色の「2D の横の並び」を、この道の上の長さに置き換えるためのもの（scene3d.gd）。
道はマップの端から端まで続く街道で、真ん中あたり（village_s0 から PX_M m/px）が宿場。
宿場の区間では、建物は道の奥側（N の向き）に並ぶので、奥側の BUILD_DEPTH m までは木を置かない。
宿場の外は、林・杉林・田んぼ・池・山が広がる。
使い方:  python3 tools/vox/models/field_depth.py
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

OUT = ROOT / "art" / "vox" / "field"
CELL = 0.25
X0, X1 = -130.0, 130.0        # 地面の範囲（m）。z は手前が大きい
Z0, Z1 = 34.0, -130.0
VILLAGE_X = (-48.0, 52.0)     # 宿場の区間（道の x）
PX_M = 0.05                   # 2D の景色の 1px を道の上の何 m にするか（建物の大きさもこれで決まる）
VILLAGE_MARGIN = 5.0          # 宿場の区間の両端の余り（m）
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


def road_z(x):
    u = (x - VILLAGE_X[0]) / (VILLAGE_X[1] - VILLAGE_X[0])
    return -15.0 + 8.0 * math.sin(2 * math.pi * 1.1 * u + 0.4) - 3.0 * u


def road_points():
    """道の点（0.25m ごと）。マップの左の端から右の端まで、奥へ手前へと波打つ街道"""
    raw = []
    n = 16000
    for i in range(n + 1):
        x = X0 + (X1 - X0) * i / n
        raw.append((x, road_z(x)))
    pts = [raw[0]]
    acc = 0.0
    for a, b in zip(raw, raw[1:]):
        acc += math.dist(a, b)
        if acc >= 0.25:
            pts.append(b)
            acc = 0.0
    return pts


def arc_at_x(pts, x):
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        if b[0] >= x:
            return acc
        acc += math.dist(a, b)
    return acc


def dist_field(pts):
    """地面の画素ごとの、道までの距離と、奥側（+）か手前側（-）か、道の上での長さ。numpy でまとめて"""
    W = int((X1 - X0) / CELL)
    H = int((Z0 - Z1) / CELL)
    xs = X0 + (np.arange(W) + 0.5) * CELL
    zs = Z1 + (np.arange(H) + 0.5) * CELL
    P = np.array(pts[::2])                 # 0.5m ごと
    seg_s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
    T = np.gradient(P, axis=0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    N = np.stack([T[:, 1], -T[:, 0]], axis=1)
    dist = np.empty((H, W), np.float32)
    side = np.empty((H, W), np.float32)
    along = np.empty((H, W), np.float32)
    X = xs[None, :]
    for j, z in enumerate(zs):
        # x の近い道の点だけを見る（道は x にそって進むので）
        d2 = (P[:, 0][:, None] - X) ** 2 + (P[:, 1][:, None] - z) ** 2
        k = np.argmin(d2, axis=0)
        dist[j] = np.sqrt(d2[k, np.arange(W)])
        side[j] = (X[0] - P[k, 0]) * N[k, 0] + (z - P[k, 1]) * N[k, 1]
        along[j] = seg_s[k]
    return xs, zs, dist, side, along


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


PADDY = {"spring": [(110, 140, 170), (120, 150, 176)], "summer": [(120, 170, 80), (108, 160, 72)],
         "autumn": [(214, 182, 92), (200, 168, 82)], "winter": [(226, 230, 238), (214, 220, 230)]}
POND = [(96, 140, 176), (110, 154, 188)]
POND_W = [(200, 214, 228), (186, 202, 220)]


def ponds():
    return [(-95.0, -60.0, 9.0), (88.0, -48.0, 7.0), (20.0, 18.0, 6.0)]


def paddies():
    """田んぼ（四角）：(x0, z0, x1, z1)。宿場の外の手前と奥に"""
    return [(-120, 8, -80, 26), (-75, 10, -55, 28), (60, 6, 100, 24), (105, 4, 126, -14),
            (-122, -90, -95, -110), (70, -85, 110, -105)]


def ground(season, field, pts):
    P = PAL[season]
    rng = np.random.default_rng(4)
    xs, zs, dist, side, along = field
    H, W = dist.shape
    grass = np.array(P["grass"], np.uint8)
    img = grass[rng.integers(0, len(grass), size=(H, W))]
    flowers = np.array(P["flower"], np.uint8)
    fl = rng.random((H, W)) < 0.012
    img[fl] = flowers[rng.integers(0, len(flowers), size=fl.sum())]
    X, Z = np.meshgrid(xs, zs)
    for (x0, z0, x1, z1) in paddies():
        m = (X >= min(x0, x1)) & (X <= max(x0, x1)) & (Z >= min(z0, z1)) & (Z <= max(z0, z1)) & (dist > ROAD_HALF + 2)
        rows = (np.floor(Z / 0.5) % 2).astype(int)
        pal = np.array(PADDY[season], np.uint8)
        img[m] = pal[rows[m]]
        edge = m & ((np.abs(X - x0) < 0.3) | (np.abs(X - x1) < 0.3) | (np.abs(Z - z0) < 0.3) | (np.abs(Z - z1) < 0.3))
        img[edge] = (120, 100, 70)
    for (px, pz, r) in ponds():
        d = np.hypot(X - px, Z - pz)
        pal = np.array(POND_W if season == "winter" else POND, np.uint8)
        img[d < r] = pal[((X[d < r] // 1 + Z[d < r] // 1) % 2).astype(int)]
        img[(d >= r) & (d < r + 0.5)] = (120, 116, 108)
    stone = np.array(STONE_W if season == "winter" else STONE, np.uint8)
    road = dist < ROAD_HALF
    idx = ((np.floor(X / 0.75) * 3 + np.floor(Z / 0.5)) % len(stone)).astype(int)
    img[road] = stone[idx[road]]
    dark = road & (((np.floor(X / 0.75) + np.floor(Z / 0.5)) % 9) == 0)
    img[dark] = (img[dark] * 0.85).astype(np.uint8)
    rim = (dist >= ROAD_HALF) & (dist < ROAD_HALF + 0.3)
    img[rim] = (np.array(P["grass"][0]) * 0.82).astype(np.uint8)
    Image.fromarray(img, "RGB").save(OUT / f"ground_{season}.png")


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


def props(field, village_s):
    """木と杉の置き場所。道・宿場の建物の場所・田んぼ・池をよける。宿場の外は林を多めに"""
    xs, zs, dist, side, along = field
    rng = random.Random(21)
    out = []
    tries = 0

    def cell(x, z):
        i = int((x - X0) / CELL)
        j = int((z - Z1) / CELL)
        return dist[j, i], side[j, i], along[j, i]

    def blocked(x, z, d, sd, s):
        if d < ROAD_HALF + 2.0:
            return True
        in_village = village_s[0] - 6 <= s <= village_s[1] + 6
        if in_village and sd > 0 and d < BUILD_DEPTH:
            return True
        if in_village and sd < 0 and d < 9.0:          # 宿場の手前側は見通しよく
            return True
        for (x0, z0, x1, z1) in paddies():
            if min(x0, x1) - 1 <= x <= max(x0, x1) + 1 and min(z0, z1) - 1 <= z <= max(z0, z1) + 1:
                return True
        return any(math.hypot(x - px, z - pz) < r + 2 for px, pz, r in ponds())

    while len(out) < 420 and tries < 40000:
        tries += 1
        x, z = rng.uniform(X0 + 2, X1 - 2), rng.uniform(Z1 + 14, Z0 - 2)
        d, sd, s = cell(x, z)
        if blocked(x, z, d, sd, s):
            continue
        gap = 3.2 if z < -40 else 4.5                  # 奥は林らしく詰める
        if any(abs(x - o["x"]) < gap and math.hypot(x - o["x"], z - o["z"]) < gap for o in out):
            continue
        cedar = z < -38 or (sd > 0 and d > BUILD_DEPTH + 3 and rng.random() < 0.6)
        out.append({"vox": "cedar" if cedar else "tree_%d" % rng.randint(0, 2),
                    "x": round(x, 2), "z": round(z, 2), "rot": rng.randint(0, 3) * 90,
                    "size": 0.2 if cedar else 0.1})
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pts = road_points()
    s0 = arc_at_x(pts, VILLAGE_X[0]) + VILLAGE_MARGIN
    s1 = arc_at_x(pts, VILLAGE_X[1]) - VILLAGE_MARGIN
    field = dist_field(pts)
    layout = {"cell": CELL, "ground": [X0, Z1, X1, Z0], "road_half": ROAD_HALF, "build_depth": BUILD_DEPTH,
              "village_s0": round(s0, 3), "px_m": round((s1 - s0) / (620.0 * 3.0), 5),
              "road": [[round(x, 3), round(z, 3)] for x, z in pts],
              "props": props(field, (s0, s1)),
              "mountains": [{"x": -132.0, "z": -128.0, "size": 0.5, "rot": 0}, {"x": -7.0, "z": -132.0, "size": 0.5, "rot": 0},
                            {"x": 118.0, "z": -126.0, "size": 0.5, "rot": 0},
                            {"x": -140.0, "z": 30.0, "size": 0.5, "rot": -90}, {"x": 140.0, "z": -130.0, "size": 0.5, "rot": 90}]}
    (OUT / "layout.json").write_text(json.dumps(layout))
    for s in SEASONS:
        ground(s, field, pts)
        for k in range(3):
            write_vox(OUT / f"tree_{s}_{k}.vox", tree_vox(s, 100 + k))
        write_vox(OUT / f"cedar_{s}.vox", cedar_vox(s))
        write_vox(OUT / f"mountain_{s}.vox", mountain_vox(s))
        print(s)
    print("road %.1f m, village %.1f-%.1f m, px_m %.4f, props %d" % (len(pts) * 0.25, s0, s1, layout["px_m"], len(layout["props"])))


if __name__ == "__main__":
    main()
