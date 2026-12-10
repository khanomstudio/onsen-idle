"""景色の地面（石畳・草地・田畑・木・杉林・山）のボクセルを、季節ごとに作る。

1つの .vox は 256 までなので、横を CHUNK ずつに分けて書く:
    art/vox/field_<季節>_<番号>.vox   （番号 i のモデルは x = i*CHUNK に置く。焼き出しの背景用）
    art/vox/field3d_<季節>_<番号>.vox （3Dの景色用。横に長く、建物の場所を空けてある）
MagicaVoxel で開いて直してよい。焼き出しは tools/vox/make_backgrounds.py

使い方:  python3 tools/vox/models/field.py
"""
import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

W2D = 560        # 横の長さ（ボクセル）。斜投影で左にずれるぶん、絵より広め
W3D = 900        # 3Dの景色（建物の並びの左右に広い世界）
W = W2D
D = 110          # 奥行き
CHUNK = 180
SEASONS = ("spring", "summer", "autumn", "winter")

PAL = {
    "spring": dict(grass=[(128, 168, 88), (140, 178, 96), (118, 156, 80)], field=[(110, 140, 170), (120, 150, 176)],
                   tree=[(244, 186, 200), (236, 168, 186), (250, 206, 216)], cedar=[(58, 96, 64), (66, 106, 70)],
                   mount=[(104, 128, 104), (116, 140, 112), (96, 118, 98)], peak=None, scatter=[(248, 196, 210)]),
    "summer": dict(grass=[(96, 150, 70), (106, 160, 76), (88, 140, 64)], field=[(120, 170, 80), (108, 160, 72)],
                   tree=[(70, 130, 64), (82, 144, 70), (62, 118, 58)], cedar=[(44, 86, 54), (52, 96, 58)],
                   mount=[(78, 116, 82), (88, 126, 88), (70, 106, 76)], peak=None, scatter=[]),
    "autumn": dict(grass=[(170, 156, 98), (160, 146, 90), (180, 166, 106)], field=[(214, 182, 92), (200, 168, 82)],
                   tree=[(204, 72, 42), (226, 118, 50), (236, 158, 64), (184, 56, 38)], cedar=[(60, 88, 62), (70, 96, 64)],
                   mount=[(150, 112, 78), (172, 120, 70), (128, 110, 86), (110, 112, 90)], peak=None,
                   scatter=[(204, 72, 42), (226, 118, 50)]),
    "winter": dict(grass=[(236, 240, 246), (228, 234, 242), (244, 246, 250)], field=[(232, 236, 244), (222, 228, 238)],
                   tree=[(240, 242, 248), (120, 98, 82), (232, 236, 244)], cedar=[(70, 90, 80), (236, 240, 246)],
                   mount=[(214, 222, 234), (196, 206, 222), (150, 160, 170)], peak=None, scatter=[]),
}
STONE = [(150, 146, 140), (136, 132, 126), (162, 158, 150), (124, 120, 116)]
STONE_W = [(226, 230, 236), (210, 214, 222)]
TRUNK, TORII, LANTERN_STONE = (96, 70, 52), (196, 58, 40), (140, 136, 128)
WATER = [(112, 150, 182), (120, 160, 190)]


def noise1(x, seed, octaves=((60, 1.0), (23, 0.45), (9, 0.18))):
    rng = random.Random(seed)
    v = 0.0
    for period, amp in octaves:
        ph = rng.random() * 1000
        v += amp * math.sin((x + ph) / period * 2 * math.pi) * 0.5 + amp * math.sin((x * 0.61 + ph) / period * 2 * math.pi) * 0.5
    return v


def build(season, seed=5, street=False):
    """street=True：3Dの景色用。横に長く（W3D）、建物を建てる y 10..40 は草地だけにする（木や田は置かない）"""
    global W
    W = W3D if street else W2D
    P = PAL[season]
    rng = random.Random(seed)
    M = {}

    def put(x, y, z, c):
        if 0 <= x < W and 0 <= y < D and z >= 0:
            M[(x, y, z)] = c

    def col(x, y, h, c, z0=0):
        for z in range(z0, h + 1):
            put(x, y, z, c)

    # 1) 手前の石畳（y 0..9）。石は 3〜5 ボクセルのかたまり
    for x in range(W):
        for y in range(10):
            stone = ((x // 4 + (y // 3) * 2) % 7 != 0) and not ((x % 4 == 0) and y % 3 == 0)
            pal = STONE_W if season == "winter" and rng.random() < 0.55 else STONE
            put(x, y, 0, pal[(x // 4 * 3 + y // 3) % len(pal)] if stone else rng.choice(P["grass"]))
    # 2) 草地と田畑（y 10..44）
    for x in range(W):
        for y in range(10, 45):
            in_field = 18 <= y <= 40 and (x // 46) % 3 != 1 and not street
            if in_field:
                c = P["field"][(y // 2) % 2]
                if season == "spring" and y % 4 == 0:
                    c = WATER[x % 2]          # 水を張った田
            else:
                c = rng.choice(P["grass"])
            put(x, y, 0, c)
            if in_field and season in ("summer", "autumn") and y % 3 == 0 and x % 2 == 0:
                put(x, y, 1, c)               # 稲の列
    # 散る花びら・葉
    for _ in range(260 if P["scatter"] else 0):
        put(rng.randrange(W), rng.randrange(0, 44), 1, rng.choice(P["scatter"]))

    def tree(cx, cy, h, r):
        for z in range(1, h):
            put(cx, cy, z, TRUNK)
        for x in range(cx - r, cx + r + 1):
            for y in range(cy - r, cy + r + 1):
                for z in range(h - 1, h + r + 2):
                    d = ((x - cx) / r) ** 2 + ((y - cy) / r) ** 2 + ((z - h - r * 0.4) / (r * 0.75)) ** 2
                    if d <= 1 and rng.random() < 0.82:
                        c = rng.choice(P["tree"])
                        if season == "winter" and z < h + r * 0.4:
                            c = TRUNK if rng.random() < 0.5 else (90, 76, 66)   # 冬は葉のない枝
                        put(x, y, z, c)

    def cedar(cx, cy, h):
        for z in range(1, h + 1):
            r = max(0, int((h - z) * 0.32))
            for x in range(cx - r, cx + r + 1):
                for y in range(cy - r, cy + r + 1):
                    if abs(x - cx) + abs(y - cy) <= r + 0.5:
                        c = P["cedar"][0]
                        if season == "winter" and (z + x) % 3 == 0:
                            c = (236, 240, 246)
                        put(x, y, z, c)
        put(cx, cy, h + 1, P["cedar"][-1])

    # 3) 手前の木（間をあけて）、鳥居と石灯籠
    x = 6
    while x < W:
        if rng.random() < 0.55:
            tree(x, rng.randint(40, 46) if street else rng.randint(20, 40), rng.randint(6, 9), rng.randint(4, 6))
        x += rng.randint(24, 46)
    tx = 30 if not street else 4000   # 鳥居（左端。3Dでは置かない）
    for z in range(1, 14):
        put(tx, 16, z, TORII)
        put(tx + 9, 16, z, TORII)
    for xx in range(tx - 2, tx + 12):
        put(xx, 16, 14, (40, 34, 30))
        put(xx, 16, 11, TORII)
    for lx in (() if street else (70, 300, 470)):
        for z in range(1, 4):
            put(lx, 12, z, LANTERN_STONE)
        for xx in (lx - 1, lx, lx + 1):
            put(xx, 12, 4, LANTERN_STONE)
        put(lx, 12, 5, (255, 210, 120))
        for xx in (lx - 1, lx, lx + 1):
            put(xx, 12, 6, (110, 106, 100))
    # 奥の地面（林と山の足もと）
    for x in range(W):
        for y in range(45, D):
            put(x, y, 0, P["cedar"][0] if season != "winter" else (226, 232, 240))
    # 4) 杉林（y 46..62）：群れをつくり、ところどころ途切れる
    x = 0
    while x < W:
        n = rng.randint(3, 9)
        for _ in range(n):
            cedar(x + rng.randint(0, 10), rng.randint(46, 62), rng.randint(7, 13))
        if rng.random() < 0.5:
            tree(x + rng.randint(0, 10), rng.randint(44, 52), rng.randint(5, 7), rng.randint(3, 5))
        x += rng.randint(10, 22)
    # 5) 山（y 62..109）：高さの地図。奥の峰ほど高い
    for x in range(W):
        for ridge, (y0, base, amp, s) in enumerate(((64, 5, 4, 21), (80, 9, 6, 37), (96, 13, 9, 53))):
            h_ridge = int(base + amp * noise1(x, s))
            for y in range(y0, y0 + 14):
                t = (y - y0) / 13          # 稜線の手前は低く、奥で一番高い
                h = max(1, int(h_ridge * (0.35 + 0.65 * math.sin(t * math.pi / 2))))
                prev = M.get((x, y - 1, 0))
                c_list = P["mount"]
                for z in range(max(0, h - 3), h + 1):
                    c = c_list[min(len(c_list) - 1, max(0, int(z / (h_ridge + 1) * len(c_list) + noise1(x + y, 70 + ridge, ((7, 0.9),)))))]
                    if season == "winter" or (season in ("spring", "autumn") and ridge == 2 and z > h_ridge - 3):
                        if z == h:
                            c = (240, 244, 250)
                    put(x, y, z, c)
    return M


def main():
    for prefix, street in (("field", False), ("field3d", True)):
        for season in SEASONS:
            M = build(season, street=street)
            for i in range(math.ceil(W / CHUNK)):
                part = {(x - i * CHUNK, y, z): c for (x, y, z), c in M.items() if i * CHUNK <= x < (i + 1) * CHUNK}
                write_vox(ROOT / "art" / "vox" / f"{prefix}_{season}_{i}.vox", part, size=(CHUNK, D, 128))
            print(prefix, season, len(M), "voxels")


if __name__ == "__main__":
    main()
