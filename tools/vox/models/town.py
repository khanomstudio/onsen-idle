"""宿場町の街並みのボクセル → art/vox/town/<name>.vox（冬は <name>_winter.vox。屋根に雪）

町家（二階建て・格子・のれん）、平屋の店、蔵、ほかの宿、井戸、火の見やぐら、お地蔵さん、柳、街灯。
本物の大きさ（1 ボクセル = 0.1m）で作り、Godot ではそのまま置く。y=0 が通りに面した正面。
使い方:  python3 tools/vox/models/town.py
"""
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402
from voxkit import (B, BAMBOO, DARKWOOD, GOODS, LATTICE, NAVY, PLANK, PLANK2, POST, RED, ROOM, SHOJI,  # noqa: E402
                    STONE, TILE, TILE2, TRUNK, WATER, WHITE, plank, plaster)

OUT = ROOT / "art" / "vox" / "town"
SNOW = [(238, 242, 248), (226, 232, 242)]
BROWN_TILE = ((110, 92, 80), (96, 80, 70))
MODELS = {}


def model(name):
    def deco(fn):
        MODELS[name] = fn
        return fn
    return deco


def base(b, W, D):
    b.box(0, W - 1, 0, D - 1, 0, 1, STONE[1])


def machiya(b, W, D, lower, upper_wall, roof=(TILE, TILE2), shop=None):
    """二階建ての町家：一階は格子かのれんの店先、二階は低い虫籠窓。正面に一階のひさし"""
    base(b, W, D)
    b.walls(1, W - 2, 3, D - 2, 2, 30, plank, posts=12)
    b.walls(1, W - 2, 6, D - 2, 31, 52, upper_wall, posts=12)
    # 一階の正面
    if shop:
        shop(b, W)
    else:
        b.koshi(3, W - 4, 3, 4, 24)
        b.box(W // 2 - 4, W // 2 + 4, 3, 3, 2, 24, DARKWOOD)
    # 一階のひさし
    for y in range(0, 7):
        for x in range(0, W):
            b.put(x, y, 31 - y // 2, roof[0] if y % 2 else roof[1])
    # 二階の虫籠窓
    for x0 in range(6, W - 12, 18):
        for x in range(x0, x0 + 12):
            for z in range(38, 46):
                b.put(x, 6, z, (230, 226, 214) if x % 2 else LATTICE)
    # 屋根（切妻、棟は通りに平行）
    b.box(1, W - 2, 6, D - 2, 53, 53, PLANK2)
    b.gable(-1, W, 3, D + 1, 54, 0.45, c=roof, walls=(1, W - 2), wallc=upper_wall(0, 0, 0) if callable(upper_wall) else upper_wall)


def noren_shop(color, goods=True):
    def f(b, W):
        b.box(3, W - 4, 3, 3, 2, 24, ROOM)
        b.box(3, W - 4, 4, 4, 2, 24, (70, 54, 44))
        b.noren(6, W - 7, 2, 16, 24, color)
        if goods:
            b.box(4, W - 5, 0, 2, 2, 7, PLANK)
            for x in range(5, W - 5, 3):
                b.box(x, x + 1, 1, 1, 8, 9, b.pick(GOODS))
    return f


def sake_shop(b, W):
    b.box(3, W - 4, 3, 3, 2, 24, ROOM)
    b.noren(5, W // 2, 2, 16, 24, (120, 80, 50))
    b.koshi(W // 2 + 2, W - 4, 3, 4, 24)
    b.ball(W // 2, 1, 27, 3, 3, 3, (110, 130, 70), 1.0)   # 杉玉
    b.red_lantern(3, 0, 18)


@model("machiya_a")
def machiya_a(b):
    machiya(b, 64, 80, None, plaster)


@model("machiya_b")
def machiya_b(b):
    machiya(b, 60, 76, None, lambda x, y, z: (70, 54, 44) if (x + z) % 5 else (60, 46, 38), shop=noren_shop(NAVY))


@model("machiya_c")
def machiya_c(b):
    machiya(b, 70, 80, None, plaster, roof=BROWN_TILE, shop=sake_shop)


@model("machiya_d")
def machiya_d(b):
    machiya(b, 56, 72, None, lambda x, y, z: (140, 100, 70) if (z // 3) % 2 else (128, 92, 64),
            shop=noren_shop((150, 60, 50)))


def hiraya(b, W, D, front, roof=(TILE, TILE2)):
    """平屋の店（低い：通りの手前側に建てても奥が見える）"""
    base(b, W, D)
    b.walls(1, W - 2, 4, D - 2, 2, 28, plank, posts=12)
    front(b, W)
    for y in range(0, 8):
        for x in range(0, W):
            b.put(x, y, 30 - y // 2, roof[0] if y % 2 else roof[1])
    b.box(1, W - 2, 4, D - 2, 29, 29, PLANK2)
    b.gable(-1, W, 4, D + 1, 30, 0.4, c=roof, walls=(1, W - 2))


@model("hiraya_a")
def hiraya_a(b):
    def f(b, W):
        b.koshi(3, W - 4, 4, 4, 22)
    hiraya(b, 54, 56, f)


@model("hiraya_b")
def hiraya_b(b):   # 茶店：緋毛氈の縁台と赤い傘
    def f(b, W):
        b.box(3, W - 4, 4, 4, 2, 24, ROOM)
        b.noren(6, W - 7, 3, 16, 23, (60, 110, 90))
        b.box(4, 26, 0, 3, 5, 5, RED)
        for x in (5, 25):
            b.box(x, x, 0, 3, 0, 4, POST)
        b.cyl(40, 2, 8, 26, 26, RED)
        b.box(40, 40, 2, 2, 0, 25, DARKWOOD)
    hiraya(b, 56, 56, f)


@model("hiraya_c")
def hiraya_c(b):   # 八百屋：店先に野菜のかご
    def f(b, W):
        b.box(3, W - 4, 4, 4, 2, 24, ROOM)
        b.box(2, W - 3, 0, 3, 2, 6, PLANK)
        for x in range(3, W - 4, 4):
            b.cyl(x + 1, 1.5, 1.6, 7, 7, b.pick([(236, 140, 50), (110, 170, 70), (220, 70, 60), (250, 220, 100)]))
        b.noren(8, W - 9, 3, 18, 24, NAVY)
    hiraya(b, 52, 52, f, roof=BROWN_TILE)


@model("kura")
def kura(b):   # 蔵：黒い腰（なまこ壁）と白いしっくい
    W, D = 48, 60
    base(b, W, D)

    def wall(x, y, z):
        if z < 16:
            return (60, 62, 68) if (x + y + z) % 6 else WHITE
        return (240, 238, 232)
    b.walls(1, W - 2, 2, D - 2, 2, 52, wall, posts=999)
    b.box(18, 29, 2, 2, 2, 22, (54, 50, 48))
    b.box(19, 28, 1, 1, 3, 21, (40, 38, 36))
    b.box(20, 27, 2, 2, 38, 44, (54, 50, 48))
    b.box(1, W - 2, 2, D - 2, 53, 53, (60, 62, 68))
    b.gable(-2, W + 1, 0, D + 1, 54, 0.6, c=(TILE, TILE2), walls=(1, W - 2), wallc=(240, 238, 232))


@model("ryokan")
def ryokan(b):   # 町のほかの宿：大きめの二階建て、提灯と灯りの障子
    W, D = 100, 80
    base(b, W, D)
    b.walls(1, W - 2, 4, D - 2, 2, 30, plank, posts=12)
    b.walls(1, W - 2, 4, D - 2, 31, 56, plaster, posts=12)
    b.box(38, 62, 4, 4, 2, 24, ROOM)
    b.noren(40, 60, 3, 16, 24, NAVY)
    for x0 in (6, 66):
        b.window(x0, x0 + 26, 4, 8, 22)
    for x0 in range(6, W - 20, 22):
        b.window(x0, x0 + 18, 4, 36, 50)
    for y in range(0, 8):
        for x in range(0, W):
            b.put(x, y, 32 - y // 2, TILE if y % 2 else TILE2)
    b.lantern(34, 1, 20)
    b.lantern(64, 1, 20)
    b.box(1, W - 2, 4, D - 2, 57, 57, PLANK2)
    b.hip(-2, W + 1, 1, D + 2, 58, step=1)


@model("well")
def well(b):   # 井戸：石の井筒、つるべ、小さな屋根
    b.cyl(12, 12, 6, 0, 8, STONE)
    b.cyl(12, 12, 4.5, 1, 8, lambda x, y, z: None)
    b.cyl(12, 12, 4.5, 2, 2, WATER)
    for x in (4, 20):
        b.box(x, x, 12, 12, 0, 24, DARKWOOD)
    b.box(4, 20, 12, 12, 20, 20, DARKWOOD)
    b.cyl(12, 12, 1.2, 17, 19, PLANK)
    b.gable(1, 23, 5, 19, 25, 0.6)


@model("hinomi")
def hinomi(b):   # 火の見やぐら
    for k in range(110):
        r = 9 - k // 18
        for (x, y) in ((-r, -r), (r, -r), (-r, r), (r, r)):
            b.box(12 + x, 12 + x, 12 + y, 12 + y, k, k, DARKWOOD)
        if k % 14 == 0 and k:
            b.walls(12 - r, 12 + r, 12 - r, 12 + r, k, k, PLANK2, posts=99)
    b.box(6, 18, 6, 18, 110, 110, PLANK)
    b.walls(6, 18, 6, 18, 111, 114, DARKWOOD, posts=4)
    b.cyl(12, 12, 2, 115, 119, (150, 110, 60))
    b.hip(4, 20, 4, 20, 122)
    for x in range(6, 19, 2):
        b.box(x, x, 12, 12, 120, 121, DARKWOOD)


@model("jizo")
def jizo(b):   # お地蔵さん：小さなほこら
    b.box(0, 16, 0, 12, 0, 1, STONE[1])
    for x in (1, 15):
        for y in (2, 11):
            b.box(x, x, y, y, 2, 16, DARKWOOD)
    b.box(6, 10, 5, 8, 2, 9, STONE[0])
    b.box(7, 9, 6, 7, 10, 12, STONE[2])
    b.box(6, 10, 4, 4, 7, 8, RED)
    b.gable(-1, 17, 0, 13, 17, 0.6)


@model("willow")
def willow(b):   # 柳
    for k in range(34):
        b.box(10, 11, 10, 11, k, k, TRUNK)
    leaves = [(150, 190, 90), (130, 176, 80), (166, 200, 104)]
    for i in range(70):
        x, y = b.rng.randint(0, 21), b.rng.randint(0, 21)
        if (x - 10.5) ** 2 + (y - 10.5) ** 2 > 110:
            continue
        top = 38 - int(((x - 10.5) ** 2 + (y - 10.5) ** 2) / 12)
        for z in range(top - b.rng.randint(12, 26), top + 1):
            b.put(x, y, z, b.pick(leaves))


@model("streetlamp")
def streetlamp(b):   # 街灯（常夜灯）
    b.box(0, 4, 0, 4, 0, 1, STONE[1])
    b.box(1, 3, 1, 3, 2, 18, DARKWOOD)
    b.box(0, 4, 0, 4, 19, 23, SHOJI)
    b.box(-1, 5, -1, 5, 24, 25, (50, 40, 34))


@model("bamboo")
def bamboo(b):   # 竹やぶ（町はずれ）
    for i in range(14):
        x, y = b.rng.randint(0, 18), b.rng.randint(0, 18)
        h = b.rng.randint(36, 60)
        for z in range(h):
            b.put(x, y, z, BAMBOO[(z // 6) % 2])
        b.ball(x, y, h, 4, 4, 3, [(110, 160, 80), (90, 144, 70)], 0.6)


def snowy(m):
    """いちばん上のボクセルが屋根・木なら雪にする（冬）"""
    top = {}
    for (x, y, z) in m:
        if z > top.get((x, y), -1):
            top[(x, y)] = z
    out = dict(m)
    for (x, y), z in top.items():
        c = m[(x, y, z)]
        if z > 10 and not (c[0] >= 225 and c[1] >= 170):
            out[(x, y, z)] = SNOW[(x + y) % 2]
    return out


def main():
    dims = {}
    for name, fn in MODELS.items():
        b = B(zlib.crc32(name.encode()))
        fn(b)
        m = {k: v for k, v in b.done().items() if v is not None}
        write_vox(OUT / f"{name}.vox", m)
        write_vox(OUT / f"{name}_winter.vox", snowy(m))
        xs, ys, zs = zip(*m)
        dims[name] = [max(xs) + 1, max(ys) + 1, max(zs) + 1]
        print("%-12s %3d x %3d x %3d  %6d" % (name, *dims[name], len(m)))
    return dims


if __name__ == "__main__":
    main()
