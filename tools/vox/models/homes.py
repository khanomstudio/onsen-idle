"""従業員の家 → art/vox/home/<romaji>.vox（冬は <romaji>_winter.vox）

雇った人ごとに、裏の「住まいの通り」に一軒ずつ建つ。名前ごとに家の形・屋根・壁・垣根・のれんの色・庭の物を変えて、
同じ家が二つとないようにする（組み合わせがかぶったら引き直す）。1 ボクセル = 0.1m、y=0 が通りに面した正面。
敷地は 72 x 66 ボクセル（7.2m x 6.6m）に収める。
使い方:  python3 tools/vox/models/homes.py
"""
import random
import re
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
sys.path.insert(0, str(ROOT / "tools" / "vox" / "models"))
from voxlib import write_vox  # noqa: E402
from voxkit import (B, BAMBOO, DARKWOOD, GOODS, LATTICE, MAPLE, NAVY, PINE, PLANK, PLANK2, POST, RED, SAKURA,  # noqa: E402
                    SHOJI, SOIL, SOIL2, STONE, STRAW, STRAW2, TILE, TILE2, TRUNK, WATER, WHITE, plank, plaster)
from town import BROWN_TILE, snowy  # noqa: E402

OUT = ROOT / "art" / "vox" / "home"
LOT_W, LOT_D = 72, 66

ROOFS = {
    "gray": (TILE, TILE2), "brown": BROWN_TILE, "black": ((58, 58, 64), (48, 48, 54)),
    "copper": ((84, 140, 120), (72, 124, 106)), "red": ((150, 70, 52), (132, 60, 46)),
    "slate": ((92, 104, 124), (80, 92, 110)), "plank": ((120, 92, 66), (106, 80, 58)),
}
WALLS = {
    "plank": plank, "plaster": plaster,
    "dark": lambda x, y, z: (70, 54, 44) if (x + z) % 5 else (60, 46, 38),
    "bengara": lambda x, y, z: (150, 64, 48) if z % 6 else (130, 54, 40),
    "cream": lambda x, y, z: (226, 206, 160) if z % 9 else (214, 194, 150),
    "clay": lambda x, y, z: (176, 140, 100) if (x * 3 + z) % 7 else (164, 128, 90),
    "board": lambda x, y, z: (96, 72, 54) if x % 3 else (84, 62, 46),
}
NOREN = [NAVY, (150, 60, 50), (60, 110, 90), (120, 80, 50), (90, 60, 120), (200, 160, 60),
         (60, 90, 150), (170, 90, 130), (80, 80, 80), (110, 140, 60)]
STYLES = ["hiraya", "tsuma", "kaya", "nikai", "kagi"]
FENCES = ["hedge", "bamboo", "stone", "board", "none"]
EXTRAS = ["kaki", "laundry", "firewood", "pots", "veg", "barrel", "daikon", "lantern", "bonsai",
          "ajisai", "bench", "pond", "sakura", "pine", "cat"]


def names():
    """game_state.gd の NAME_ART から（並びもそのまま）"""
    src = (ROOT / "scripts" / "game_state.gd").read_text()
    body = src[src.index("const NAME_ART"):]
    body = body[:body.index("}")]
    return re.findall(r'"[^"]+":\s*"([a-z]+)"', body)


# ---------------------------------------------------------------- 家の形

def door(b, x, y, z1, noren_c):
    """玄関：格子の引き戸と、のれん"""
    b.window(x - 4, x + 4, y, 2, z1, step=2, lit=(214, 190, 150))
    b.noren(x - 4, x + 4, y - 1, z1 - 7, z1 - 1, c=noren_c)


def shoji_row(b, x0, x1, y, z0, z1):
    for xs in range(x0, x1 - 6, 12):
        b.window(xs, xs + 8, y, z0, z1, lit=SHOJI)


def hiraya(b, p, x0, y0, W, D):
    """平屋：棟は通りに平行（切妻）、正面に縁側"""
    b.box(x0, x0 + W - 1, y0, y0 + D - 1, 0, 1, STONE[1])
    b.walls(x0 + 1, x0 + W - 2, y0 + 2, y0 + D - 2, 2, 24, p["wall"], posts=10)
    shoji_row(b, x0 + 4, x0 + W // 2 - 6, y0 + 2, 8, 20)
    door(b, x0 + W * 3 // 4, y0 + 2, 22, p["noren"])
    b.box(x0 + 1, x0 + W // 2 - 4, y0, y0 + 1, 3, 3, PLANK)          # 縁側
    b.box(x0 + 1, x0 + W - 2, y0 + 2, y0 + D - 2, 25, 25, PLANK2)
    b.gable(x0 - 2, x0 + W + 1, y0 - 2, y0 + D + 1, 26, 0.5, c=p["roof"], walls=(x0 + 1, x0 + W - 2),
            wallc=p["wall"](0, 0, 0))
    return 26 + D // 4


def tsuma(b, p, x0, y0, W, D):
    """妻入り：棟が奥へ向かい、正面に三角の妻"""
    b.box(x0, x0 + W - 1, y0, y0 + D - 1, 0, 1, STONE[1])
    b.walls(x0 + 1, x0 + W - 2, y0 + 2, y0 + D - 2, 2, 26, p["wall"], posts=10)
    door(b, x0 + W // 2, y0 + 2, 22, p["noren"])
    for y in range(y0 + 8, y0 + D - 8, 12):                          # 横の障子
        for x in (x0 + 1, x0 + W - 2):
            for z in range(9, 20):
                for yy in range(y, y + 7):
                    b.put(x, yy, z, LATTICE if (yy + z) % 3 == 0 else SHOJI)
    xm = (x0 + x0 + W - 1) / 2
    top = 27
    for x in range(x0 - 2, x0 + W + 2):
        h = int(min(x - (x0 - 2), x0 + W + 1 - x) * 0.6)
        for y in range(y0 - 3, y0 + D + 2):
            col = (52, 56, 66) if abs(x - xm) < 1 or y in (y0 - 3, y0 + D + 1) else (p["roof"][0] if h % 2 else p["roof"][1])
            b.put(x, y, top + h, col)
            b.put(x, y, top + h - 1, p["roof"][1])
        for y in (y0 + 2, y0 + D - 2):                               # 妻の壁
            if x0 + 1 <= x <= x0 + W - 2:
                for z in range(top - 1, top + h - 1):
                    b.put(x, y, z, p["wall"](x, y, z))
    b.box(int(xm) - 2, int(xm) + 2, y0 + 2, y0 + 2, top + 4, top + 7, LATTICE)   # 妻の小窓
    return top + W // 3


def kaya(b, p, x0, y0, W, D):
    """茅葺き：厚い寄棟の屋根、低い土壁"""
    thatch = [STRAW, STRAW2, (176, 146, 84)]
    b.box(x0, x0 + W - 1, y0, y0 + D - 1, 0, 1, STONE[1])
    b.walls(x0 + 2, x0 + W - 3, y0 + 3, y0 + D - 3, 2, 20, p["wall"], posts=9)
    door(b, x0 + W // 3, y0 + 3, 18, p["noren"])
    shoji_row(b, x0 + W // 2, x0 + W - 4, y0 + 3, 7, 16)
    k = 0
    z = 21
    while x0 - 2 + k <= x0 + W + 1 - k and y0 - 2 + k <= y0 + D + 1 - k:
        a0, a1, c0, c1 = x0 - 2 + k, x0 + W + 1 - k, y0 - 2 + k, y0 + D + 1 - k
        for x in range(a0, a1 + 1):
            for y in range(c0, c1 + 1):
                if x in (a0, a1) or y in (c0, c1) or a0 + 2 > a1 - 2:
                    for t in range(3):                               # 厚み
                        b.put(x, y, z - t, b.pick(thatch))
        k += 1
        z += 1
    b.box(x0 + W // 2 - 6, x0 + W // 2 + 6, (2 * y0 + D) // 2 - 1, (2 * y0 + D) // 2 + 1, z, z + 1, (96, 80, 60))   # 棟押さえ
    return z + 2


def nikai(b, p, x0, y0, W, D):
    """小さな二階屋：二階に手すりと物干し"""
    b.box(x0, x0 + W - 1, y0, y0 + D - 1, 0, 1, STONE[1])
    b.walls(x0 + 1, x0 + W - 2, y0 + 2, y0 + D - 2, 2, 24, p["wall"], posts=10)
    b.walls(x0 + 1, x0 + W - 2, y0 + 6, y0 + D - 2, 25, 44, p["wall2"], posts=10)
    door(b, x0 + W // 3, y0 + 2, 22, p["noren"])
    b.window(x0 + W // 2 + 2, x0 + W - 6, y0 + 2, 8, 20)
    for y in range(y0, y0 + 6):                                      # 一階のひさし
        for x in range(x0, x0 + W):
            b.put(x, y, 26 - (y - y0) // 2, p["roof"][0] if y % 2 else p["roof"][1])
    b.window(x0 + 5, x0 + W - 6, y0 + 6, 30, 40)
    b.box(x0 + 1, x0 + W - 2, y0 + 2, y0 + 5, 28, 28, PLANK)         # 二階の手すり
    for x in range(x0 + 1, x0 + W - 1, 3):
        b.box(x, x, y0 + 2, y0 + 2, 29, 32, DARKWOOD)
    b.box(x0 + 1, x0 + W - 2, y0 + 2, y0 + 2, 33, 33, DARKWOOD)
    b.box(x0 + 1, x0 + W - 2, y0 + 6, y0 + D - 2, 45, 45, PLANK2)
    b.gable(x0 - 2, x0 + W + 1, y0 + 3, y0 + D + 1, 46, 0.5, c=p["roof"], walls=(x0 + 1, x0 + W - 2),
            wallc=p["wall2"](0, 0, 0))
    return 46 + D // 4


def kagi(b, p, x0, y0, W, D):
    """鉤の手：平屋に、片流れの離れ（物置）を足す"""
    top = hiraya(b, p, x0, y0 + 10, W - 14, D - 10)
    xs = x0 + W - 14
    b.box(xs, xs + 13, y0, y0 + 22, 0, 1, STONE[1])
    b.walls(xs + 1, xs + 12, y0 + 1, y0 + 21, 2, 18, WALLS["board"], posts=6)
    b.box(xs + 3, xs + 10, y0 + 1, y0 + 1, 2, 14, DARKWOOD)            # 物置の板戸
    for y in range(y0 - 1, y0 + 24):
        z = 19 + (y - y0) // 3
        for x in range(xs - 1, xs + 15):
            b.put(x, y, z, p["roof"][0] if (z % 2) else p["roof"][1])
    return top


SHAPES = {"hiraya": hiraya, "tsuma": tsuma, "kaya": kaya, "nikai": nikai, "kagi": kagi}


# ---------------------------------------------------------------- 垣根と庭

def fence(b, kind, x0, x1, y, gate):
    """敷地の正面の垣根。gate の前後はあける"""
    for x in range(x0, x1 + 1):
        if abs(x - gate) <= 5:
            continue
        if kind == "hedge":
            for z in range(0, 7):
                for yy in (y, y + 1):
                    b.put(x, yy, z, PINE[(x + z + yy) % 3])
        elif kind == "bamboo":
            for z in range(0, 8):
                if x % 2 == 0 or z in (2, 6):
                    b.put(x, y, z, BAMBOO[(x // 2) % 2])
        elif kind == "stone":
            for z in range(0, 5):
                b.put(x, y, z, STONE[(x // 3 + z) % 4])
                b.put(x, y + 1, z, STONE[(x // 3 + z + 1) % 4])
        elif kind == "board":
            for z in range(0, 12):
                b.put(x, y, z, (96, 72, 54) if x % 3 else (84, 62, 46))
            b.put(x, y, 12, (60, 46, 38))
    if kind != "none":
        for gx in (gate - 6, gate + 6):                              # 門柱
            b.box(gx, gx, y, y + 1, 0, 13, POST)


def extra(b, kind, x, y):
    """庭の物を (x, y) あたりに置く"""
    if kind == "kaki":                                               # 柿の木
        b.tree(x, y, 0, 18, 7, [(70, 120, 60), (84, 136, 66), (236, 130, 40)])
    elif kind == "sakura":
        b.tree(x, y, 0, 18, 7, SAKURA)
    elif kind == "pine":
        b.pine(x, y, 0, 22, 6)
    elif kind == "laundry":                                          # 物干し竿と着物・手ぬぐい
        for px in (x - 7, x + 7):
            b.box(px, px, y, y, 0, 16, POST)
        b.box(x - 7, x + 7, y, y, 16, 16, BAMBOO[0])
        for k, xx in enumerate(range(x - 5, x + 6, 4)):
            b.box(xx, xx + 2, y, y, 9, 15, GOODS[(x + k) % len(GOODS)])
    elif kind == "firewood":                                         # 薪の山
        for z in range(0, 7):
            for xx in range(x - 5, x + 6):
                b.put(xx, y, z, (150, 110, 70) if (xx + z) % 2 else (120, 86, 56))
                b.put(xx, y + 1, z, (176, 136, 90))
        b.box(x - 6, x + 6, y - 1, y + 2, 7, 7, (100, 84, 70))
    elif kind == "pots":                                             # 鉢植えの列
        for xx in range(x - 6, x + 7, 4):
            b.box(xx, xx + 1, y, y + 1, 0, 2, (150, 100, 70))
            b.ball(xx + 0.5, y + 0.5, 4, 1.8, 1.8, 2, [(80, 140, 70), (230, 90, 110), (100, 160, 80)], 1.0)
    elif kind == "veg":                                              # 小さな畑（うね）
        for yy in range(y - 4, y + 5):
            for xx in range(x - 7, x + 8):
                b.put(xx, yy, 0, SOIL if yy % 3 else SOIL2)
                if yy % 3 == 0 and xx % 2 == 0:
                    b.put(xx, yy, 1, (90, 160, 70))
                    b.put(xx, yy, 2, (110, 176, 80))
    elif kind == "barrel":                                           # 天水桶
        b.cyl(x, y, 3, 0, 7, (120, 86, 56))
        b.cyl(x, y, 2, 7, 7, WATER[0])
        b.box(x - 3, x + 3, y - 3, y - 3, 2, 2, (60, 46, 38))
    elif kind == "daikon":                                           # 軒に吊るした干し大根
        b.box(x - 6, x + 6, y, y, 18, 18, BAMBOO[1])
        for xx in range(x - 5, x + 6, 2):
            b.box(xx, xx, y, y, 10, 17, (240, 236, 222))
            b.put(xx, y, 17, (110, 170, 80))
    elif kind == "lantern":
        b.stone_lantern(x, y, 0)
    elif kind == "bonsai":                                           # 盆栽の棚
        b.box(x - 7, x + 7, y, y + 2, 5, 5, PLANK)
        for px in (x - 7, x + 7):
            b.box(px, px, y, y + 2, 0, 4, POST)
        for xx in (x - 4, x, x + 4):
            b.box(xx - 1, xx + 1, y, y + 2, 6, 6, (110, 90, 120))
            b.ball(xx, y + 1, 9, 2.2, 1.6, 1.6, PINE, 1.0)
    elif kind == "ajisai":                                           # あじさい
        for dx in (-4, 0, 4):
            b.ball(x + dx, y, 3, 2.6, 2.6, 3, [(120, 130, 210), (170, 120, 200), (80, 130, 80)], 1.0)
    elif kind == "bench":                                            # 縁台と緋毛氈
        b.box(x - 7, x + 7, y - 2, y + 2, 4, 4, RED)
        for px in (x - 6, x + 6):
            b.box(px, px, y - 2, y + 2, 0, 3, POST)
    elif kind == "pond":                                             # 小さな池
        for xx in range(x - 6, x + 7):
            for yy in range(y - 4, y + 5):
                d = ((xx - x) / 6.5) ** 2 + ((yy - y) / 4.5) ** 2
                if d <= 1:
                    b.put(xx, yy, 0, WATER[(xx + yy) % 2] if d < 0.7 else STONE[(xx + yy) % 4])
        b.put(x - 2, y, 1, (236, 120, 60))
    elif kind == "cat":                                              # 縁側でひなたぼっこの猫
        b.box(x - 1, x + 2, y, y + 1, 0, 1, (236, 170, 90) if x % 2 else (60, 56, 54))
        b.box(x + 2, x + 3, y, y + 1, 2, 3, (236, 170, 90) if x % 2 else (60, 56, 54))
        b.put(x - 2, y, 2, (236, 170, 90) if x % 2 else (60, 56, 54))


def roll(rng):
    style = rng.choice(STYLES)
    walls = list(WALLS)
    p = {
        "style": style,
        "roof": rng.choice(list(ROOFS)) if style != "kaya" else "thatch",
        "wall": rng.choice(walls),
        "wall2": rng.choice(walls),
        "fence": rng.choice(FENCES),
        "noren": rng.randrange(len(NOREN)),
        "extras": tuple(sorted(rng.sample(EXTRAS, 2))),
        "W": rng.choice([42, 46, 50, 54]) if style != "kagi" else 62,
        "D": rng.choice([36, 40, 44]) if style != "kagi" else 48,
        "flip": rng.random() < 0.5,
    }
    return p


def build(p):
    b = B(zlib.crc32(repr(p).encode()))
    q = dict(p)
    q["wall"] = WALLS[p["wall"]]
    q["wall2"] = WALLS[p["wall2"]]
    q["roof"] = ROOFS.get(p["roof"], (STRAW, STRAW2))
    q["noren"] = NOREN[p["noren"]]
    W, D = p["W"], p["D"]
    yard = LOT_D - D - 2                                             # 前庭の奥行き
    x0 = (LOT_W - W) // 2 if p["style"] != "kagi" else 4
    SHAPES[p["style"]](b, q, x0, yard, W, D)
    # 敷地：前庭の地面（踏み石）と垣根
    gate = x0 + W * 3 // 4 if p["style"] == "hiraya" else (x0 + W // 2 if p["style"] == "tsuma" else x0 + W // 3)
    for y in range(2, yard):
        for gx in (gate - 1, gate, gate + 1):
            if y % 4 != 0:
                b.put(gx, y, 0, STONE[(y // 4) % 4])
    fence(b, p["fence"], 0, LOT_W - 1, 0, gate)
    # 庭の物：前庭の左右に一つずつ
    spots = [(10, yard // 2 + 2), (LOT_W - 11, yard // 2 + 2)]
    if abs(gate - spots[0][0]) < 10:
        spots[0] = (gate + 14, yard // 2 + 2)
    if abs(gate - spots[1][0]) < 10:
        spots[1] = (gate - 14, yard // 2 + 2)
    for kind, (ex, ey) in zip(p["extras"], spots):
        if kind == "daikon" or kind == "cat":                        # 家の軒先に
            ey = yard - 2
        extra(b, kind, ex, ey)
    m = {k: v for k, v in b.done().items() if v is not None}
    if p["flip"]:                                                    # 左右反転で、さらに顔ぶれを変える
        mx = max(k[0] for k in m)
        m = {(mx - x, y, z): c for (x, y, z), c in m.items()}
    return m


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    seen = set()
    for name in names():
        rng = random.Random(zlib.crc32(("home:" + name).encode()))
        while True:
            p = roll(rng)
            key = (p["style"], p["roof"], p["wall"], p["fence"], p["noren"], p["extras"])
            look = (p["style"], p["roof"], p["wall"])
            if key not in seen and look not in {k[:3] for k in seen}:   # 形・屋根・壁の三つがそろう家も作らない
                seen.add(key)
                break
        m = build(p)
        write_vox(OUT / f"{name}.vox", m)
        write_vox(OUT / f"{name}_winter.vox", snowy(m))
        xs, ys, zs = zip(*m)
        print("%-10s %-6s %-6s %-7s %-6s %-22s %3dx%3dx%3d" % (name, p["style"], p["roof"], p["wall"], p["fence"],
                                                              ",".join(p["extras"]), max(xs) + 1, max(ys) + 1, max(zs) + 1))


if __name__ == "__main__":
    main()
