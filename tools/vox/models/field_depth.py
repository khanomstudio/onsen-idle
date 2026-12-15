"""奥行きのある景色（箱庭）の地形を作る → art/vox/field/

- layout.json：道（奥へ曲がる石畳）の点の列、地面の範囲、置き物（木・杉・山）の位置。Godot の scene3d.gd が読む
- ground_<季節>.png：地面の色（1画素 = CELL m の正方形。道・草・花・雪）。Godot で板に貼り、画素をそのまま見せる
- tree_<季節>_<n>.vox / cedar_<季節>.vox（0.1m・0.2m のボクセル）、mountain_<季節>.vox（0.5m）

道は景色の「2D の横の並び」を、この道の上の長さに置き換えるためのもの（scene3d.gd）。
道はマップの端から端まで続く街道で、真ん中あたり（village_s0 から PERSON_M m/px）が宿場。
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
from voxlib import read_vox, write_vox  # noqa: E402

OUT = ROOT / "art" / "vox" / "field"
CELL = 0.25
X0, X1 = -210.0, 210.0        # 地面の範囲（m）。z は手前が大きい
Z0, Z1 = 66.0, -130.0
VILLAGE_X = (-95.0, 100.0)    # 宿場の区間（道の x）。広いほど施設どうしの間があく
BLD_M = 0.0761                # 施設の大きさ：2D の 1px を何 m にするか（並びの間隔 px_m より小さくして、間をあける）
PERSON_M = 0.05               # 人・動物：2D の 1px を何 m にするか（建物は宿場の長さから決まり、これより大きい）
VILLAGE_MARGIN = 5.0          # 宿場の区間の両端の余り（m）
ROAD_HALF = 3.2             # 道の幅の半分（m）。人が5筋に分かれて歩ける
BUILD_DEPTH = 20.0            # 道の奥側、建物を建てる深さ（木を置かない）
TOWN_PAD = 45.0               # 宿場の両外にも、これだけ町が続く（m）
BACK_ST = (32.0, 2.2)         # 裏通り：街道からの奥行き d と幅の半分
FRONT_ST = (-18.0, 2.2)       # 表の通り（手前）
LANE_HALF = 1.6               # 横丁の幅の半分
LANE_GAP = 24.0               # 横丁の間隔（m）
TOWN_D = (-31.0, 50.0)        # 町の奥行きの範囲（これより外は田畑と林）
HOME_ST = (64.0, 1.8)         # 住まいの通り：裏通りのさらに奥。雇った人の家がここに建つ
HOME_D = 74.0                 # 住まいの通りの奥側の家の、いちばん奥
HOME_LOT = (7.2, 6.6)         # 家一軒の敷地（m）。homes.py の LOT_W, LOT_D と同じ
HOME_GAP = 2.0                # 家と家のあいだ
HOME_PAD = 30.0               # 住まいの通りは、町のはしよりこれだけ長く続く
CORE_CLEAR = (-9.0, 22.0)     # 宿場の区間で、ゲームの建物と見通しのために空けておく d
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
    z = -15.0 + 4.0 * math.sin(2 * math.pi * 1.1 * u + 0.4) - 3.0 * u
    out = max(0.0, abs(x - 2.0) - 150.0)          # 町の外は、左は手前へ・右は奥へ大きく曲がる
    return z - math.copysign(1.0, x) * 0.018 * out * out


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
    return [(-177.6, -52.0, 8.0), (177.6, -70.0, 7.0), (87.2, -104.0, 9.0), (-63.4, -112.0, 6.0)]


def paddies():
    """田んぼ（四角）：(x0, z0, x1, z1)。宿場の外の手前と奥に"""
    return [(-200, -30, -159, 0), (-111, -98, -54, -114), (-32, -98, 48, -114), (155, -36, 200, -6),
            (-95, 28, -32, 44), (41, 26, 111, 42), (-190, 40, -133, 60), (133, 30, 196, 50), (-48, 50, 32, 62), (-196, -97, -152, -114)]


def ground(season, field, pts, town):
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
    # 町の地面：裏通り・表の通りは石畳、横丁は土の道（家のまわりは草のまま）
    st, ea = town.street_mask(along, side)
    earth = np.array([(156, 128, 96), (148, 120, 88)] if season != "winter" else [(206, 208, 214), (196, 198, 206)], np.uint8)
    img[ea] = earth[((X[ea] // 0.5 + Z[ea] // 0.5) % 2).astype(int)]
    stone = np.array(STONE_W if season == "winter" else STONE, np.uint8)
    idx0 = ((np.floor(X / 0.75) * 3 + np.floor(Z / 0.5)) % len(stone)).astype(int)
    img[st] = stone[idx0[st]]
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


def props(field, village_s, town):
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
        if town.in_town(s, sd, 3.0):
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

    while len(out) < 1150 and tries < 130000:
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


# ================================================================ 町（通り・横丁・家並み）

class Town:
    """街道に沿った曲がった座標（s：街道の上の長さ、d：街道からの奥行き。奥が +）で町割りをする"""

    def __init__(self, pts, s0, s1):
        self.P = np.array(pts)
        self.S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(self.P, axis=0).T))])
        self.s0, self.s1 = s0, s1                          # 宿場（ゲームの建物が並ぶ区間）
        self.sa, self.sb = s0 - TOWN_PAD, s1 + TOWN_PAD    # 町のはし
        n = int((self.sb - self.sa) // LANE_GAP)
        step = (self.sb - self.sa) / n
        self.lanes = []                                    # (s, d0, d1)
        self.taken = []                                    # 建てた物の (s0, s1, d0, d1)
        for k in range(n + 1):
            sl = self.sa + k * step
            core = s0 - 6 < sl < s1 + 6
            if core:
                self.lanes.append((sl, FRONT_ST[0], -ROAD_HALF))
                self.lanes.append((sl, BACK_ST[0], HOME_ST[0]))
            else:
                self.lanes.append((sl, TOWN_D[0], HOME_ST[0]))

    def frame(self, s):
        i = int(np.clip(np.searchsorted(self.S, s), 2, len(self.S) - 3))
        p = self.P[i - 1] + (self.P[i] - self.P[i - 1]) * ((s - self.S[i - 1]) / max(self.S[i] - self.S[i - 1], 1e-6))
        t = self.P[min(i + 4, len(self.P) - 1)] - self.P[max(i - 5, 0)]
        t = t / np.linalg.norm(t)
        return p, t, np.array([t[1], -t[0]])

    def speed(self, s, d):
        """奥行き d の線の上で、s が 1m 進むと何 m 進むか（曲がりの内側は縮む）"""
        a, _, na = self.frame(s - 0.5)
        b, _, nb = self.frame(s + 0.5)
        return float(np.linalg.norm((b + nb * d) - (a + na * d)))

    def core(self, s):
        return self.s0 - 6 <= s <= self.s1 + 6

    def street_mask(self, along, side):
        """(石畳, 土の道) の画素"""
        inside = (along >= self.sa - LANE_HALF) & (along <= self.sb + LANE_HALF)
        stone = np.zeros(along.shape, bool)
        earth = np.zeros(along.shape, bool)
        for d, h in (BACK_ST, FRONT_ST):
            stone |= inside & (np.abs(side - d) < h)
        earth_home = (along >= self.sa - HOME_PAD) & (along <= self.sb + HOME_PAD) & (np.abs(side - HOME_ST[0]) < HOME_ST[1])
        for (sl, d0, d1) in self.lanes:
            earth |= (np.abs(along - sl) < LANE_HALF) & (side >= d0) & (side <= d1)
        earth |= earth_home
        return stone, earth & ~stone

    def street_lines(self):
        """通り・横丁の折れ線（x, z の列）と幅の半分。Godot で客の歩く道と、施設を置けない所に使う"""
        out = []
        for d, h in (BACK_ST, FRONT_ST, HOME_ST):
            pts = []
            pad = HOME_PAD if d == HOME_ST[0] else 0.0
            s = self.sa - pad
            while s <= self.sb + pad + 0.01:
                p, _, n = self.frame(s)
                q = p + n * d
                pts.append([round(float(q[0]), 2), round(float(q[1]), 2)])
                s += 2.0
            out.append({"half": h, "pts": pts})
        for (sl, d0, d1) in self.lanes:
            p, _, n = self.frame(sl)
            pts = []
            d = d0
            while d <= d1 + 0.01:
                q = p + n * d
                pts.append([round(float(q[0]), 2), round(float(q[1]), 2)])
                d += 2.0
            out.append({"half": LANE_HALF, "pts": pts})
        return out

    def in_town(self, s, d, pad=0.0):
        if d > TOWN_D[1] + pad:                            # 住まいの通りのあたりは長い
            return self.sa - HOME_PAD - pad <= s <= self.sb + HOME_PAD + pad and d <= HOME_D + pad
        return self.sa - pad <= s <= self.sb + pad and TOWN_D[0] - pad <= d <= HOME_D + pad

    def free(self, s0, s1, d0, d1, pad=0.0):
        """この四角（s, d）に家を建ててよいか：通り・横丁・宿場の空き地に重ならない"""
        lo, hi = min(d0, d1), max(d0, d1)
        if s0 < self.sa - pad or s1 > self.sb + pad:
            return False
        if lo < ROAD_HALF + 0.4 and hi > -ROAD_HALF - 0.4:
            return False
        for d, h in (BACK_ST, FRONT_ST, HOME_ST):
            if lo < d + h + 0.4 and hi > d - h - 0.4:
                return False
        for (sl, a, b) in self.lanes:
            if s0 < sl + LANE_HALF + 0.5 and s1 > sl - LANE_HALF - 0.5 and lo < b and hi > a:
                return False
        if s1 > self.s0 - 6 and s0 < self.s1 + 6 and lo < CORE_CLEAR[1] and hi > CORE_CLEAR[0]:
            return False
        for (a0, a1, b0, b1) in self.taken:
            if s0 < a1 and s1 > a0 and lo < b1 and hi > b0:
                return False
        return lo >= TOWN_D[0] and hi <= HOME_D

    def homes(self):
        """住まいの通りの両側に、家の敷地を並べる。宿場の真ん中に近い順（雇った順にここから埋まる）"""
        out = []
        w, dep = HOME_LOT
        for sigma in (-1, +1):
            front = HOME_ST[0] + sigma * (HOME_ST[1] + 0.4)
            s = self.sa - HOME_PAD + 1.0
            while s < self.sb + HOME_PAD:
                k = min(self.speed(s + w / 2, front), self.speed(s + w / 2, front + sigma * dep))
                ws = w / max(k, 0.2)
                if self.free(s, s + ws, front, front + sigma * dep, HOME_PAD):
                    lot = []
                    self.place(lot, "home", (w * 10, dep * 10, 0), s + ws / 2, front, sigma)
                    lot[0]["s"] = round(s + ws / 2, 2)
                    out.append(lot[0])
                    self.taken.append((s, s + ws, min(front, front + sigma * dep), max(front, front + sigma * dep)))
                    s += ws + HOME_GAP
                else:
                    s += 0.5
        mid = (self.s0 + self.s1) / 2
        out.sort(key=lambda h: abs(h["s"] - mid))
        return out

    def place(self, out, name, dims, s_mid, front_d, sigma):
        """正面の真ん中を (s_mid, front_d) に、sigma の向き（+：奥へ建つ）に建てる"""
        p, t, n = self.frame(s_mid)
        depth = dims[1] * 0.1
        f = -sigma * n                                     # 正面の向き（通りの方）
        c = p + n * front_d + sigma * n * (depth / 2.0)
        out.append({"vox": name, "x": round(float(c[0]), 2), "z": round(float(c[1]), 2),
                    "rot": round(math.degrees(math.atan2(f[0], f[1])), 1),
                    "w": round(dims[0] * 0.1, 2), "d": round(depth, 2)})

    def row(self, out, dims, rng, street_d, half, sigma, kinds, low=False):
        """通りの片側に家を並べる"""
        front = street_d + sigma * (half + 0.5)
        s = self.sa + 0.5
        while s < self.sb:
            name = rng.choice(kinds)
            w, dep = dims[name][0] * 0.1, dims[name][1] * 0.1
            if low and dims[name][2] * 0.1 > 4.5:
                name = rng.choice([k for k in kinds if dims[k][2] * 0.1 <= 4.5] or kinds)
                w, dep = dims[name][0] * 0.1, dims[name][1] * 0.1
            k = min(self.speed(s + w / 2, front), self.speed(s + w / 2, front + sigma * dep))
            ws = w / max(k, 0.2)                           # s の上での幅
            if self.free(s, s + ws, front, front + sigma * dep):
                self.place(out, name, dims[name], s + ws / 2, front, sigma)
                self.taken.append((s, s + ws, min(front, front + sigma * dep), max(front, front + sigma * dep)))
                s += ws + rng.uniform(2.5, 4.5)            # 家と家のあいだにゆとり
                if rng.random() < 0.35:                    # ときどき庭か空き地の桜をはさむ
                    yard = rng.choice(["garden", "garden", "sakura_yard"])
                    yw, yd = dims[yard][0] * 0.1, dims[yard][1] * 0.1
                    if self.free(s, s + yw, front, front + sigma * yd):
                        self.place(out, yard, dims[yard], s + yw / 2, front, sigma)
                        self.taken.append((s, s + yw, min(front, front + sigma * yd), max(front, front + sigma * yd)))
                        s += yw + rng.uniform(2.5, 4.5)
            else:
                s += 1.0


def town_layout(town):
    dims = {}
    for f in sorted((ROOT / "art" / "vox" / "town").glob("*.vox")):
        if not f.stem.endswith("_winter"):
            xs, ys, zs = zip(*read_vox(f))
            dims[f.stem] = (max(xs) + 1, max(ys) + 1, max(zs) + 1)
    rng = random.Random(33)
    two = ["machiya_%d" % k for k in range(12)] + ["kura", "kura"]
    one = ["hiraya_a", "hiraya_b", "hiraya_c"]
    out = []
    # 辻の小物（先に置いて、家はこれをよける）：井戸・お地蔵さん・火の見やぐら・柳・街灯
    small = []
    for i, (sl, d0, d1) in enumerate(town.lanes):
        if d0 <= BACK_ST[0] <= d1:
            small.append(("well" if i % 2 else "jizo", sl + LANE_HALF + 1.6, BACK_ST[0] + BACK_ST[1] + 0.4, +1))
            small.append(("willow", sl - LANE_HALF - 1.4, BACK_ST[0] - BACK_ST[1] - 0.4, -1))
        if d0 <= FRONT_ST[0] <= d1:
            small.append(("streetlamp", sl + LANE_HALF + 0.8, FRONT_ST[0] - FRONT_ST[1] - 0.3, -1))
    small.append(("hinomi", (town.s0 + town.s1) / 2 + LANE_GAP * 1.5, BACK_ST[0] + BACK_ST[1] + 0.6, +1))
    sm = town.sa + 4
    while sm < town.sb:                                    # 街道の手前の側に常夜灯
        small.append(("streetlamp", sm, -ROAD_HALF - 0.4, -1))
        sm += 14.0
    # 町の目印：裏通りの奥にお寺と五重塔、表の通りの手前に銭湯、街道ぞいに三階の大きな宿
    mid = (town.s0 + town.s1) / 2
    small.append(("tera", mid - 22, BACK_ST[0] + BACK_ST[1] + 0.8, +1))
    small.append(("pagoda", mid + 2, BACK_ST[0] + BACK_ST[1] + 3.0, +1))
    small.append(("sento", mid - 4, FRONT_ST[0] - FRONT_ST[1] - 0.6, -1))
    small.append(("ryokan3", town.s1 + 6 + LANE_HALF + 10.0, ROAD_HALF + 0.6, +1))
    small.append(("ryokan3", town.s0 - 6 - LANE_HALF - 10.0, -ROAD_HALF - 0.6, -1))
    for name, sm, d, sigma in small:
        w, dep = dims[name][0] * 0.1, dims[name][1] * 0.1
        town.place(out, name, dims[name], sm, d, sigma)
        town.taken.append((sm - w / 2 - 0.6, sm + w / 2 + 0.6, min(d, d + sigma * dep) - 0.4, max(d, d + sigma * dep) + 0.4))
    # 街道の両側（宿場の外）：二階の町家と、ときどき宿
    town.row(out, dims, rng, 0.0, ROAD_HALF, +1, two + ["ryokan"])
    town.row(out, dims, rng, 0.0, ROAD_HALF, -1, two)
    # 裏通り：両側に町家・蔵・宿
    town.row(out, dims, rng, *BACK_ST, -1, one + ["kura", "machiya_0", "machiya_6"])
    town.row(out, dims, rng, *BACK_ST, +1, two + ["ryokan"])
    # 表の通り：街道の側は低い平屋（奥の宿場が見えるように）、手前の側は町家
    town.row(out, dims, rng, *FRONT_ST, +1, one, low=True)
    town.row(out, dims, rng, *FRONT_ST, -1, two + one)
    # 町の入口の木戸（街道をまたぐ）
    for sm in (town.sa + 1.0, town.sb - 1.0):
        p, t, n = town.frame(sm)
        out.append({"vox": "kido", "x": round(float(p[0]), 2), "z": round(float(p[1]), 2),
                    "rot": round(math.degrees(math.atan2(t[0], t[1])), 1), "w": 0.0, "d": 0.0})
    # 町はずれの竹やぶ
    for k in range(10):
        sm = town.sa - 6 + (k % 2) * (town.sb - town.sa + 12)
        town.place(out, "bamboo", dims["bamboo"], sm, -20 + k * 7.0, +1)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pts = road_points()
    s0 = arc_at_x(pts, VILLAGE_X[0]) + VILLAGE_MARGIN
    s1 = arc_at_x(pts, VILLAGE_X[1]) - VILLAGE_MARGIN
    field = dist_field(pts)
    town = Town(pts, s0, s1)
    layout = {"cell": CELL, "ground": [X0, Z1, X1, Z0], "road_half": ROAD_HALF, "build_depth": BUILD_DEPTH,
              "village_s0": round(s0, 3), "px_m": round((s1 - s0) / (620.0 * 3.0), 5), "person_m": PERSON_M, "bld_m": BLD_M,
              "road": [[round(x, 3), round(z, 3)] for x, z in pts],
              "props": props(field, (s0, s1), town),
              "homes": town.homes(),
              "town": town_layout(town),
              "streets": town.street_lines(),
              "mountains": [{"x": -215.0, "z": -128.0, "size": 0.5, "rot": 0}, {"x": -90.0, "z": -132.0, "size": 0.5, "rot": 0},
                            {"x": 35.0, "z": -126.0, "size": 0.5, "rot": 0}, {"x": 120.0, "z": -130.0, "size": 0.5, "rot": 0},
                            {"x": -222.0, "z": -30.0, "size": 0.5, "rot": -90}, {"x": 222.0, "z": -130.0, "size": 0.5, "rot": 90}]}
    (OUT / "layout.json").write_text(json.dumps(layout))
    for s in SEASONS:
        ground(s, field, pts, town)
        for k in range(3):
            write_vox(OUT / f"tree_{s}_{k}.vox", tree_vox(s, 100 + k))
        write_vox(OUT / f"cedar_{s}.vox", cedar_vox(s))
        write_vox(OUT / f"mountain_{s}.vox", mountain_vox(s))
        print(s)
    print("road %.1f m, village %.1f-%.1f m, px_m %.4f, props %d, town %d, homes %d" % (len(pts) * 0.25, s0, s1, layout["px_m"], len(layout["props"]), len(layout["town"]), len(layout["homes"])))


if __name__ == "__main__":
    main()
