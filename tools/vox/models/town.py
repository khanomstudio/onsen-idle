"""宿場町の街並みのボクセル → art/vox/town/<name>.vox（冬は <name>_winter.vox。屋根に雪）

町家（二階建て・格子・のれん）、平屋の店、蔵、ほかの宿、井戸、火の見やぐら、お地蔵さん、柳、街灯。
本物の大きさ（1 ボクセル = 0.1m）で作り、Godot ではそのまま置く。y=0 が通りに面した正面。
使い方:  python3 tools/vox/models/town.py
"""
import math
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


ROOFS = {"gray": (TILE, TILE2), "brown": BROWN_TILE, "black": ((58, 58, 64), (48, 48, 54)),
         "copper": ((84, 140, 120), (72, 124, 106))}
UPPER = {"white": plaster, "dark": lambda x, y, z: (70, 54, 44) if (x + z) % 5 else (60, 46, 38),
         "bengara": lambda x, y, z: (150, 64, 48) if z % 6 else (130, 54, 40),
         "cream": lambda x, y, z: (226, 206, 160), "wood": plank}
NOREN = [NAVY, (150, 60, 50), (60, 110, 90), (120, 80, 50), (90, 60, 120), (200, 160, 60)]


def umbrella_shop(b, W):
    b.box(3, W - 4, 3, 3, 2, 24, ROOM)
    for i, x in enumerate(range(6, W - 6, 8)):      # 軒に吊るした番傘・広げた傘
        c = [RED, (60, 110, 180), (240, 200, 80), (90, 60, 120)][i % 4]
        b.cyl(x, 0, 3.5, 2 + (i % 2), 2 + (i % 2), c)
        b.box(x, x, 0, 0, 3, 8, DARKWOOD)
        b.box(x + 3, x + 3, 1, 1, 14, 24, c)


def medicine_shop(b, W):   # 薬屋：大きな縦看板と白いのれん
    b.box(3, W - 4, 3, 3, 2, 24, ROOM)
    b.noren(8, W - 9, 2, 16, 24, WHITE, (40, 60, 120))
    b.box(1, 6, 0, 1, 2, 44, (40, 30, 26))
    b.box(2, 5, 0, 0, 6, 42, (230, 210, 150))
    for z in range(10, 40, 6):
        b.box(3, 4, -1, -1, z, z + 3, (40, 30, 26))


def soba_shop(b, W):   # そば屋：赤い大提灯
    b.box(3, W - 4, 3, 3, 2, 24, ROOM)
    b.noren(6, W - 7, 2, 15, 24, (40, 40, 44), WHITE)
    b.box(W - 9, W - 5, 0, 3, 14, 22, (230, 70, 50))
    b.box(W - 8, W - 6, 0, 0, 16, 20, (255, 190, 90))


def cloth_shop(b, W):   # 呉服屋：反物を並べた台
    b.box(3, W - 4, 3, 3, 2, 24, ROOM)
    b.noren(6, W - 7, 2, 18, 24, (90, 60, 120))
    b.box(4, W - 5, 0, 2, 2, 6, PLANK)
    for i, x in enumerate(range(5, W - 6, 4)):
        b.box(x, x + 2, 1, 1, 7, 12, [(220, 90, 110), (90, 130, 200), (240, 220, 160), (120, 170, 110)][i % 4])


SHOPS = {"koshi": None, "noren": "noren", "sake": "sake", "umbrella": umbrella_shop, "medicine": medicine_shop,
         "soba": soba_shop, "cloth": cloth_shop}


def machiya_v(b, W, D, roof, upper, shop, noren_c, extras, floors=2):
    """町家の組み立て：一階の店・二階（三階）の壁・屋根の色・付け足し（看板・うだつ・手すり・鉢・提灯）"""
    top = 30 + 22 * (floors - 1)
    base(b, W, D)
    b.walls(1, W - 2, 3, D - 2, 2, 30, plank, posts=12)
    b.walls(1, W - 2, 6, D - 2, 31, top, upper, posts=12)
    fn = SHOPS[shop]
    if fn is None:
        b.koshi(3, W - 4, 3, 4, 24)
        b.box(W // 2 - 4, W // 2 + 4, 3, 3, 2, 24, DARKWOOD)
    elif fn == "noren":
        noren_shop(noren_c)(b, W)
    elif fn == "sake":
        sake_shop(b, W)
    else:
        fn(b, W)
    for y in range(0, 7):                              # 一階のひさし
        for x in range(0, W):
            b.put(x, y, 31 - y // 2, roof[0] if y % 2 else roof[1])
    for fl in range(floors - 1):                       # 二階・三階の窓
        z0 = 38 + fl * 22
        if "balcony" in extras and fl == floors - 2:
            b.window(4, W - 5, 6, z0 - 2, z0 + 10, lit=SHOJI)
            b.box(1, W - 2, 2, 5, z0 - 4, z0 - 4, PLANK)
            for x in range(1, W - 1):
                if x % 3 == 0:
                    b.box(x, x, 2, 2, z0 - 3, z0 + 1, DARKWOOD)
            b.box(1, W - 2, 2, 2, z0 + 2, z0 + 2, DARKWOOD)
        else:
            for x0 in range(6, W - 12, 18):
                for x in range(x0, x0 + 12):
                    for z in range(z0, z0 + 8):
                        b.put(x, 6, z, (230, 226, 214) if x % 2 else LATTICE)
    b.box(1, W - 2, 6, D - 2, top + 1, top + 1, PLANK2)
    wallc = upper(0, 0, 0) if callable(upper) else upper
    b.gable(-1, W, 3, D + 1, top + 2, 0.45, c=roof, walls=(1, W - 2), wallc=wallc)
    if "udatsu" in extras:                            # うだつ（両はしの小さな防火壁と屋根）
        for x in (0, W - 1):
            b.box(x, x, 6, 14, top - 6, top + 4, (240, 238, 232))
            b.box(x - 1, x + 1, 5, 15, top + 5, top + 5, roof[1])
    if "sign" in extras:                              # 屋根の上の看板
        b.box(W // 2 - 12, W // 2 + 12, 6, 6, top + 4, top + 14, (60, 40, 28))
        b.box(W // 2 - 10, W // 2 + 10, 5, 5, top + 6, top + 12, (236, 220, 170))
        for x in range(W // 2 - 8, W // 2 + 9, 4):
            b.box(x, x + 1, 4, 4, top + 7, top + 11, (40, 30, 26))
    if "lanterns" in extras:                          # 軒の提灯の列
        for x in range(4, W - 4, 9):
            b.red_lantern(x, 0, 26)
    if "plants" in extras:                            # 店先の鉢植え
        for x in (1, W - 4):
            b.box(x, x + 2, 0, 2, 0, 3, (150, 100, 70))
            b.ball(x + 1, 1, 6, 2.5, 2.5, 3, [(80, 140, 70), (100, 160, 80)], 1.0)
    if "laundry" in extras:                           # 二階に干した着物
        b.box(4, W - 5, 4, 4, 52, 52, DARKWOOD)
        for x in range(6, W - 8, 7):
            b.box(x, x + 4, 4, 4, 44, 51, b.pick(GOODS))


def make_machiya(k):
    import random
    r = random.Random(1000 + k)
    floors = 3 if k in (3, 9) else 2
    W = r.choice([56, 60, 64, 70, 76, 84]) if floors == 2 else 84
    shop = list(SHOPS)[k % len(SHOPS)]
    roof = list(ROOFS)[[0, 1, 0, 2, 1, 0, 3, 2, 0, 1, 2, 0][k]]
    upper = list(UPPER)[k % len(UPPER)]
    extras = r.sample(["udatsu", "sign", "lanterns", "plants", "laundry", "balcony"], r.choice([2, 3]))
    if floors == 3:
        extras = list(set(extras) | {"balcony", "lanterns"})

    def fn(b):
        machiya_v(b, W, r.choice([70, 76, 82]), ROOFS[roof], UPPER[upper], shop, NOREN[k % len(NOREN)], extras, floors)
    return fn


for _k in range(12):
    MODELS["machiya_%d" % _k] = make_machiya(_k)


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


# ================================================================== 町の目印（ひとつずつ）

@model("tera")
def tera(b):   # お寺の本堂：大きな寄棟、石段、賽銭箱、灯籠
    W, D = 150, 120
    b.box(0, W - 1, 0, D - 1, 0, 6, lambda x, y, z: STONE[(x // 4 + y // 4 + z) % 4])
    for k in range(4):
        b.box(55, 95, 0 + k * 3, 2 + k * 3, 0, 6 - k * 2 + 1, STONE[k % 3])
    b.walls(20, W - 21, 24, D - 16, 7, 50, lambda x, y, z: (176, 60, 40) if z > 40 else plank(x, y, z), posts=10)
    for x in range(30, W - 30, 10):
        b.window(x + 1, x + 8, 24, 14, 38, lit=SHOJI)
    b.box(65, 85, 22, 26, 7, 12, (90, 60, 40))
    b.box(16, W - 17, 16, 23, 8, 8, PLANK)               # 縁
    for x in range(16, W - 16, 10):
        b.box(x, x + 1, 16, 17, 9, 52, (150, 50, 36))
    b.hip(4, W - 5, 4, D - 4, 53, c=((64, 66, 74), (54, 56, 64)))
    b.box(70, 80, 50, 70, 108, 114, (54, 56, 64))
    for x in (12, W - 13):
        b.stone_lantern(x, 6, 7)
    b.pine(4, D - 10, 7, 46, 12)
    b.pine(W - 6, D - 12, 7, 40, 10)


@model("pagoda")
def pagoda(b):   # 五重塔
    W = 70
    b.box(0, W - 1, 0, W - 1, 0, 5, lambda x, y, z: STONE[(x + y) % 4])
    z = 6
    for k in range(5):
        r = 22 - k * 2
        c = W // 2
        b.walls(c - r, c + r, c - r, c + r, z, z + 26, lambda x, y, zz: (176, 60, 40) if (x + y) % 9 else (150, 50, 36), posts=6)
        b.box(c - r - 2, c + r + 2, c - r - 2, c + r + 2, z + 27, z + 27, PLANK)
        rr = r + 10
        for j in range(6):
            b.walls(c - rr + j, c + rr - j, c - rr + j, c + rr - j, z + 28 + j, z + 28 + j, (64, 66, 74), posts=999)
        b.box(c - rr + 6, c + rr - 6, c - rr + 6, c + rr - 6, z + 33, z + 33, (54, 56, 64))
        z += 38
    c = W // 2
    for k in range(40):                                # 相輪
        b.box(c - 1, c + 1, c - 1, c + 1, z + k, z + k, (150, 120, 60) if k % 5 else (190, 160, 80))


@model("sento")
def sento(b):   # 銭湯：唐破風の入口、♨ののれん、高い煙突
    W, D = 110, 80
    base(b, W, D)
    b.walls(1, W - 2, 4, D - 2, 2, 46, lambda x, y, z: plank(x, y, z) if z < 20 else (232, 226, 214), posts=12)
    b.box(35, 75, 4, 4, 2, 26, ROOM)
    b.noren(38, 72, 3, 14, 26, (60, 110, 180))
    for x in range(48, 62):
        for z in range(18, 24):
            if (x - 48) % 5 in (1, 2):
                b.put(x, 2, z, WHITE)
    for x in range(30, 81):                            # 唐破風（まんなかが盛り上がる）
        h = int(8 * math.cos((x - 55) / 25 * math.pi / 2))
        for y in range(0, 8):
            b.put(x, y, 30 + h, TILE if y % 2 else TILE2)
    b.window(6, 28, 4, 30, 42)
    b.window(82, 104, 4, 30, 42)
    b.box(1, W - 2, 4, D - 2, 47, 47, PLANK2)
    b.gable(-2, W + 1, 2, D + 1, 48, 0.4)
    b.cyl(96, 66, 5, 0, 150, lambda x, y, z: (170, 80, 60) if z % 12 else (60, 50, 50))
    b.box(10, 30, 2, 3, 50, 62, (60, 40, 28))
    b.box(12, 28, 1, 1, 52, 60, (236, 220, 170))


@model("ryokan3")
def ryokan3(b):   # 三階建ての大きな宿：赤い欄干の手すりと提灯
    W, D = 140, 90
    base(b, W, D)
    b.walls(1, W - 2, 4, D - 2, 2, 30, plank, posts=14)
    b.walls(1, W - 2, 6, D - 2, 31, 80, plaster, posts=14)
    b.box(55, 85, 4, 4, 2, 24, ROOM)
    b.noren(57, 83, 3, 15, 24, NAVY)
    for x0 in (6, 90):
        b.window(x0, x0 + 40, 4, 8, 22)
    for fl, z0 in enumerate((36, 60)):
        b.window(4, W - 5, 6, z0, z0 + 14)
        b.box(1, W - 2, 1, 5, z0 - 2, z0 - 2, PLANK)
        for x in range(1, W - 1):
            if x % 4 == 0:
                b.box(x, x, 1, 1, z0 - 1, z0 + 3, RED)
        b.box(1, W - 2, 1, 1, z0 + 4, z0 + 4, RED)
        for y in range(0, 6):
            for x in range(0, W):
                b.put(x, y, z0 + 18 - y // 2, TILE if y % 2 else TILE2)
    for y in range(0, 8):
        for x in range(0, W):
            b.put(x, y, 32 - y // 2, TILE if y % 2 else TILE2)
    for x in range(8, W - 8, 16):
        b.lantern(x, 0, 20)
    b.box(1, W - 2, 6, D - 2, 81, 81, PLANK2)
    b.hip(-2, W + 1, 2, D + 2, 82)
    b.box(50, 90, 3, 3, 84, 96, (60, 40, 28))          # 屋根の大看板
    b.box(52, 88, 2, 2, 86, 94, (236, 220, 170))
    for x in range(55, 86, 7):
        b.box(x, x + 3, 1, 1, 87, 93, (40, 30, 26))


@model("kido")
def kido(b):   # 町の入口の木戸（街道をまたぐ門）
    W = 92
    for x in (0, W - 4):
        b.box(x, x + 3, 0, 3, 0, 62, DARKWOOD)
        b.box(x - 1, x + 4, -1, 4, 0, 3, STONE[1])
    b.box(-4, W + 3, 0, 3, 54, 57, DARKWOOD)
    b.gable(-8, W + 7, -4, 7, 60, 0.6)
    b.box(W // 2 - 14, W // 2 + 14, 0, 0, 44, 53, (60, 40, 28))
    b.box(W // 2 - 12, W // 2 + 12, -1, -1, 46, 51, (236, 220, 170))
    for x in (8, W - 12):
        b.red_lantern(x, -2, 40)


@model("garden")
def garden(b):   # 家と家のあいだの小さな庭：松・灯籠・石・低い竹垣
    W, D = 46, 40
    for x in range(W):
        for y in range(D):
            b.put(x, y, 0, (96, 140, 74) if (x + y) % 5 else (88, 130, 68))
    b.pine(16, 22, 1, 30, 9)
    b.stone_lantern(36, 12, 1)
    b.rocks(4, 40, 4, 34, 1, 6)
    for x in range(0, W, 2):
        for z in range(1, 6):
            b.put(x, 0, z, BAMBOO[(x // 2) % 2])
    b.box(0, W - 1, 0, 0, 5, 5, (120, 90, 60))


@model("sakura_yard")
def sakura_yard(b):   # 空き地の桜と縁台
    b.tree(20, 20, 0, 22, 13, [(244, 186, 200), (236, 168, 186), (250, 206, 216)])
    b.box(4, 22, 2, 6, 4, 4, RED)
    for x in (5, 21):
        b.box(x, x, 2, 6, 0, 3, POST)


def bamboo_fence(b, h):
    """竹垣のひとこま（1m 幅）：柱・横の押縁・すき間なく並んだ竹"""
    for x in range(10):
        for z in range(h):
            b.put(x, 0, z, BAMBOO[(x + z // 7) % 2] if x % 2 == 0 else (110, 146, 72))
    for z in (2, h // 2, h - 2):
        b.box(0, 9, 1, 1, z, z, (120, 90, 60))
    b.box(0, 0, 1, 1, 0, h, DARKWOOD)
    b.box(0, 9, 0, 1, h, h, (120, 90, 60))


@model("fence_high")
def fence_high(b):   # 風呂のまわりの高い竹垣（1.8m）
    bamboo_fence(b, 18)


@model("fence_low")
def fence_low(b):   # 正面の低い竹垣（1.0m。湯船が見える高さ）
    bamboo_fence(b, 10)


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
