"""普請の施設（29）・景色の飾り（14）・採掘機のボクセル → art/vox/annex_<id>.vox, art/vox/deco_<id>.vox, art/vox/drill.vox

水彩の絵（art/scene_wc/annex_*.png）を手本に、同じ見た目をボクセルで組む。
Godot（scene3d.gd）は 2D の絵の幅に合わせて大きさを変えるので、縦横の比だけそろえればよい。
y=0 が道に面した正面。MagicaVoxel で開いて手直ししてよい。
使い方:  python3 tools/vox/models/annexes.py
"""
import math
import zlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402
from voxkit import (B, BAMBOO, CAP, DARKWOOD, FIRE, GOODS, HOTWATER, LANTERN, LATTICE, MAPLE, NAVY, NAVY2,  # noqa: E402
                    PINE, PLANK, PLANK2, POST, RED, RED2, RIDGE, ROOM, SAKURA, SHOJI, SOIL, SOIL2, STONE, STRAW,
                    STRAW2, TEAL, TEAL2, TILE, TILE2, TRUNK, WATER, WHITE, plank, plaster)

OUT = ROOT / "art" / "vox"
MODELS = {}


def model(name):
    def deco(fn):
        MODELS[name] = fn
        return fn
    return deco


def house(b, x0, x1, y0, y1, h, wall=plank, roof=(TILE, TILE2), rise=0.7, over=3):
    """小さな家：床・四方の壁・切妻の屋根。屋根の下端の高さを返す"""
    b.box(x0 - 1, x1 + 1, y0 - 1, y1 + 1, 0, 1, STONE[1])
    b.floor(x0, x1, y0, y1, 2, PLANK2)
    b.walls(x0, x1, y0, y1, 3, h, wall)
    b.box(x0, x1, y0, y1, h + 1, h + 1, PLANK2)
    b.gable(x0 - over, x1 + over, y0 - over, y1 + over, h + 2, rise, c=roof, walls=(x0, x1))
    return h + 2


# ================================================================== 湯まわり

@model("annex_mushi")
def mushi(b):   # 蒸し風呂：岩室と小屋、湯けむり口
    b.rocks(0, 44, 2, 26, 0, 40)
    for x in range(4, 40):
        for y in range(4, 26):
            top = int(16 - ((x - 22) / 18) ** 2 * 10 - ((y - 15) / 11) ** 2 * 6)
            for z in range(0, max(2, top)):
                b.put(x, y, z, b.pick(STONE))
    b.box(17, 26, 3, 4, 2, 11, DARKWOOD)            # 入口
    b.box(18, 25, 3, 3, 3, 10, ROOM)
    b.noren(17, 26, 2, 8, 11, NAVY)
    b.box(36, 38, 18, 20, 12, 22, STONE[3])          # 煙出し
    b.stone_lantern(5, 4)


@model("annex_utase")
def utase(b):   # 打たせ湯：岩壁から落ちる湯と湯つぼ
    b.box(0, 60, 22, 30, 0, 34, lambda x, y, z: STONE[(x * 7 + z * 3) % 4])
    b.box(6, 54, 20, 21, 30, 32, DARKWOOD)           # 樋
    for i, x in enumerate(range(12, 52, 9)):
        for z in range(4, 30):
            b.put(x, 20, z, HOTWATER[(z + i) % 2])
            b.put(x + 1, 20, z, WATER[(z + i) % 2])
    b.cyl(31, 12, 14, 0, 2, STONE)
    b.cyl(31, 12, 12, 2, 2, HOTWATER)
    b.box(0, 8, 0, 20, 0, 0, STONE[1])
    house(b, 0, 10, 4, 16, 12, roof=(TILE, TILE2))
    b.pine(56, 16, 0, 30, 7)


@model("annex_kazoku")
def kazoku(b):   # 家族風呂：紺の小屋に丸窓、外に丸い湯船
    h = house(b, 2, 36, 8, 28, 18, wall=lambda x, y, z: NAVY if z > 6 else plank(x, y, z), roof=(TILE, TILE2))
    for x in range(14, 25):   # 丸窓
        for z in range(8, 17):
            if math.hypot(x - 19, z - 12) <= 4.5:
                b.put(x, 8, z, LATTICE if (x + z) % 3 == 0 else SHOJI)
    b.box(28, 33, 8, 8, 3, 14, DARKWOOD)
    b.cyl(48, 14, 9, 0, 4, lambda x, y, z: PLANK if x % 2 else PLANK2)
    b.cyl(48, 14, 8, 4, 4, HOTWATER)
    b.fence(40, 60, 26, 0, 12)
    b.pine(58, 20, 0, 26, 6)
    return h


@model("annex_sunamushi")
def sunamushi(b):   # 砂むし場：砂の庭と小屋と和傘
    b.box(0, 56, 0, 34, 0, 1, lambda x, y, z: (226, 200, 140) if (x + y) % 5 else (210, 184, 124))
    for (x, y) in ((14, 10), (26, 12), (38, 9)):     # うもれた人のふくらみと頭の手ぬぐい
        b.box(x, x + 7, y, y + 2, 2, 2, (214, 188, 128))
        b.box(x - 2, x - 1, y, y + 1, 2, 3, WHITE)
    house(b, 20, 36, 22, 32, 10, roof=(STRAW, STRAW2), rise=0.9)
    b.cyl(48, 14, 7, 14, 14, RED)                    # 和傘
    b.box(48, 48, 14, 14, 0, 13, DARKWOOD)
    b.fence(0, 56, 0, 0, 4, [(150, 120, 80)])
    b.pine(4, 28, 0, 26, 6)
    b.pine(54, 30, 0, 22, 5)


@model("annex_yumomi")
def yumomi(b):   # 湯もみ場：木の湯槽と板、見物の屋根
    b.box(0, 52, 0, 30, 0, 1, STONE[1])
    b.box(6, 46, 6, 24, 2, 6, lambda x, y, z: PLANK if x in (6, 46) or y in (6, 24) else HOTWATER[(x + y) % 2])
    for x in range(10, 44, 5):                       # もみ板
        b.box(x, x, 10, 20, 7, 7, PLANK)
        b.box(x, x, 15, 15, 8, 12, PLANK2)
    for x in (4, 48):
        for y in (4, 26):
            b.box(x, x, y, y, 2, 24, POST)
    b.gable(1, 51, 1, 29, 25, 0.5, c=(TEAL, TEAL2))
    b.red_lantern(10, 3, 18)
    b.red_lantern(40, 3, 18)


@model("annex_yunohana")
def yunohana(b):   # 湯の花小屋：わらの壁、黄色い湯の花の畝、かご
    house(b, 6, 40, 10, 28, 14, wall=lambda x, y, z: STRAW if (x + z) % 3 else STRAW2, roof=(TILE, TILE2))
    b.box(10, 36, 2, 8, 0, 2, lambda x, y, z: (236, 214, 90) if (x + y) % 3 else (222, 198, 80))
    for x in range(0, 46, 6):
        b.cyl(x + 2, 4, 2.5, 0, 3, STRAW2)
        b.cyl(x + 2, 4, 1.8, 4, 4, (240, 236, 200))
    b.pine(48, 22, 0, 24, 6)


# ================================================================== 食と商い

@model("annex_chaya")
def chaya(b):   # 茶屋：のれん、赤い提灯、縁台
    h = house(b, 2, 46, 6, 26, 17, wall=lambda x, y, z: (196, 150, 90) if z > 7 else plank(x, y, z))
    b.box(6, 22, 6, 6, 3, 14, ROOM)
    b.noren(6, 22, 5, 10, 14, NAVY)
    b.window(26, 40, 6, 6, 13)
    b.box(4, 42, 0, 3, 4, 4, RED)                   # 縁台の緋毛氈
    for x in (5, 41):
        b.box(x, x, 0, 3, 0, 3, POST)
    b.red_lantern(43, 4, 12)
    b.box(1, 47, 2, 6, h - 1, h - 1, TILE2)


@model("annex_hatake")
def hatake(b):   # 畑：畝・かかし・かぼちゃ
    for x in range(0, 96):
        for y in range(0, 28):
            b.put(x, y, 0, SOIL if y % 4 < 2 else SOIL2)
            if y % 4 == 0 and x % 3 == 0:
                b.put(x, y, 1, (90, 150, 70))
                if x % 6 == 0:
                    b.put(x, y, 2, (110, 170, 80))
    for x in range(4, 30, 6):
        b.ball(x, 2, 2, 2, 2, 1.6, [(236, 140, 50), (220, 120, 40)], 1.0)
    b.box(48, 48, 10, 10, 0, 22, DARKWOOD)          # かかし
    b.box(42, 54, 10, 10, 16, 16, DARKWOOD)
    b.box(45, 51, 10, 11, 10, 17, NAVY)
    b.ball(48, 10, 20, 2, 2, 2, (236, 220, 180), 1.0)
    b.cyl(48, 10, 4.5, 23, 23, STRAW)
    b.cyl(48, 10, 2, 24, 25, STRAW2)
    b.pine(92, 24, 0, 22, 5)


@model("annex_ichi")
def ichi(b):   # 市の屋台：紅白のしま屋根、果物の山
    for x in (2, 42):
        for y in (2, 20):
            b.box(x, x, y, y, 0, 20, POST)
    b.box(2, 42, 2, 18, 8, 9, PLANK)
    for x in range(3, 42):
        for y in range(3, 18):
            if (x + y) % 2 == 0:
                b.put(x, y, 10, b.pick([(236, 130, 40), (220, 60, 40), (250, 190, 60), (110, 160, 70)]))
    for y in range(0, 23):
        z = 21 + int((y if y < 11 else 22 - y) * 0.5)
        for x in range(0, 45):
            b.put(x, y, z, RED if (x // 3) % 2 else (240, 236, 228))
    for x in range(4, 42, 8):
        b.red_lantern(x, 1, 16)
    for x in range(0, 44, 5):
        b.cyl(x + 2, 0, 2, 0, 3, STRAW2)
        b.cyl(x + 2, 0, 1.5, 4, 4, b.pick(GOODS))


@model("annex_tsuribori")
def tsuribori(b):   # 釣り堀：石の縁の池、鯉、桟橋
    b.cyl(30, 16, 16, 0, 2, STONE)
    b.cyl(30, 16, 14, 1, 1, WATER)
    b.cyl(30, 16, 14, 2, 2, lambda x, y, z: None)
    for k in range(-14, 15):
        for j in range(-14, 15):
            if math.hypot(k, j) < 14:
                b.m.pop((30 + k, 16 + j, 2), None)
    for (x, y) in ((24, 12), (34, 20), (28, 22), (38, 12), (20, 18)):
        b.box(x, x + 2, y, y, 1, 1, (236, 120, 50))
    b.box(40, 56, 18, 24, 3, 3, PLANK)               # 桟橋
    for x in (42, 54):
        b.box(x, x, 18, 24, 0, 2, POST)
    b.box(50, 50, 20, 20, 4, 16, BAMBOO[1])         # 竿
    for i in range(12):
        b.put(50 - i, 20 - i // 3, 16 + i // 4, BAMBOO[0])
    b.stone_lantern(4, 28)
    b.pine(56, 30, 0, 26, 6)


@model("annex_sakagura")
def sakagura(b):   # 酒蔵：しっくいの長い蔵、杉玉、樽
    house(b, 2, 76, 8, 26, 20, wall=lambda x, y, z: (60, 46, 36) if z < 9 else plaster(x, y, z), roof=(TILE, TILE2), rise=0.6)
    b.box(30, 40, 8, 8, 3, 16, DARKWOOD)
    b.box(31, 39, 7, 7, 4, 15, (40, 32, 26))
    b.ball(44, 6, 18, 3, 3, 3, (90, 120, 60), 1.0)   # 杉玉
    for x in range(6, 28, 5):
        b.cyl(x, 4, 2.4, 0, 5, lambda x, y, z: PLANK if z % 3 else DARKWOOD)
    b.box(82, 82, 14, 14, 0, 32, POST)
    b.box(78, 86, 14, 14, 30, 30, POST)


@model("annex_kaji")
def kaji(b):   # 鍛冶屋：開いた作業場、火床、金床、煙突
    b.box(0, 60, 4, 30, 0, 1, STONE[1])
    b.box(4, 56, 28, 28, 2, 22, plank)
    for x in (4, 22, 40, 56):
        b.box(x, x, 6, 6, 2, 22, POST)
    for y in range(6, 29):
        for z in range(2, 23):
            b.put(4, y, z, plank(4, y, z))
    b.box(12, 22, 18, 26, 2, 7, STONE[3])            # 火床
    b.box(14, 20, 18, 22, 8, 9, lambda x, y, z: b.pick(FIRE))
    b.box(30, 34, 14, 16, 2, 7, (60, 60, 66))         # 金床
    b.box(28, 36, 14, 16, 8, 9, (80, 80, 88))
    b.box(46, 50, 22, 26, 2, 40, (150, 70, 50))        # 煙突
    b.gable(1, 59, 2, 32, 23, 0.55, c=(TILE, TILE2))
    b.box(40, 54, 2, 6, 2, 6, PLANK2)               # 道具箱


# ================================================================== もてなしと遊び

@model("annex_kobo")
def kobo(b):   # 土産物の工房：棚の焼き物、れんがの窯
    house(b, 4, 34, 8, 24, 22, wall=lambda x, y, z: (176, 66, 46) if z > 12 else plank(x, y, z), roof=(TILE, TILE2))
    b.box(6, 32, 8, 8, 3, 20, PLANK2)
    for z in (6, 11, 16):
        b.box(6, 32, 7, 7, z, z, PLANK)
        for x in range(7, 32, 3):
            b.box(x, x + 1, 6, 6, z + 1, z + 2, b.pick(GOODS))
    b.box(38, 46, 12, 20, 0, 10, (170, 80, 60))       # 窯
    b.box(40, 44, 11, 11, 2, 6, FIRE[0])
    b.box(41, 43, 15, 17, 11, 36, (160, 70, 54))
    for x in range(0, 10, 4):
        b.cyl(x + 2, 3, 2, 0, 4, (150, 100, 70))


@model("annex_takkyu")
def takkyu(b):   # 卓球台：あずま屋の屋根の下の緑の台
    for x in (2, 44):
        for y in (2, 26):
            b.box(x, x, y, y, 0, 22, POST)
    b.gable(0, 46, 0, 28, 23, 0.5, c=(TILE, TILE2))
    b.box(10, 36, 8, 20, 7, 7, (40, 130, 80))
    b.box(10, 36, 14, 14, 8, 9, WHITE)
    for x in (12, 34):
        for y in (9, 19):
            b.box(x, x, y, y, 0, 6, DARKWOOD)
    b.box(8, 9, 13, 14, 8, 8, RED)
    b.red_lantern(42, 2, 16)


@model("annex_shateki")
def shateki(b):   # 射的：紅白の屋根、的とだるまの棚
    b.box(2, 34, 10, 26, 0, 26, plank)
    b.box(4, 32, 9, 9, 4, 24, (236, 220, 180))
    for x in range(6, 31, 4):
        for z in range(6, 23, 5):
            b.box(x, x + 2, 8, 8, z, z + 2, b.pick(GOODS))
    b.box(2, 34, 0, 6, 0, 7, PLANK)
    for y in range(0, 28):
        z = 27 + int((27 - y) * 0.3)
        for x in range(0, 37):
            b.put(x, y, z, RED if (x // 3) % 2 else WHITE)
    for x in range(4, 34, 7):
        b.red_lantern(x, 1, 22)


@model("annex_shibai")
def shibai(b):   # 芝居小屋：赤い幕の舞台、のぼり
    b.box(2, 46, 8, 28, 0, 6, PLANK2)
    b.box(4, 44, 26, 28, 7, 30, plank)
    for x in (4, 44):
        b.box(x, x, 8, 26, 7, 30, POST)
    for x in range(5, 44):
        for z in range(20, 30):
            b.put(x, 9, z, RED if (x // 2) % 2 else RED2)
    b.hip(0, 48, 4, 32, 31, c=(NAVY, NAVY2))
    for x in (0, 50):
        b.box(x, x, 2, 2, 0, 36, DARKWOOD)
        b.box(x + 1, x + 2, 2, 2, 12, 34, RED)
    b.box(18, 30, 6, 6, 1, 2, (40, 40, 40))           # 太鼓
    b.cyl(24, 4, 3, 3, 6, RED2)


@model("annex_hanare")
def hanare(b):   # 離れ：紺の二階、灯りの障子、紅葉と松
    house(b, 6, 40, 10, 30, 14, wall=lambda x, y, z: NAVY if z > 6 else plank(x, y, z))
    b.window(9, 36, 10, 6, 12, lit=SHOJI)
    b.box(12, 34, 14, 26, 17, 28, lambda x, y, z: NAVY2)
    b.window(14, 32, 14, 19, 26, lit=SHOJI)
    b.hip(9, 37, 11, 29, 29, c=(TILE, TILE2))
    b.tree(44, 8, 0, 14, 7, MAPLE)
    b.pine(2, 28, 0, 34, 8)
    b.stone_lantern(44, 22)


# ================================================================== 景色と縁起

@model("annex_jinja")
def jinja(b):   # 神社：石段、朱の鳥居、小さな社、狐
    for k in range(10):
        b.box(16, 34, 4 + k * 2, 5 + k * 2, 0, k * 2 + 1, STONE[k % 3])
    b.box(4, 46, 24, 50, 0, 20, lambda x, y, z: STONE[(x + y) % 4])
    house(b, 16, 34, 32, 44, 32, wall=lambda x, y, z: RED if z > 22 else plank(x, y, z), roof=(TEAL, TEAL2), rise=0.8)
    for x in (12, 38):                                # 鳥居
        b.box(x, x + 1, 3, 4, 0, 26, RED)
    b.box(9, 41, 3, 4, 27, 28, (40, 30, 30))
    b.box(11, 39, 3, 4, 22, 22, RED)
    for x in (8, 41):                                 # 狐
        b.box(x - 2, x + 2, 2, 5, 0, 4, STONE[1])
        b.box(x - 1, x + 1, 3, 4, 5, 10, WHITE)
        b.box(x - 1, x - 1, 3, 3, 11, 12, WHITE)
        b.box(x + 1, x + 1, 3, 3, 11, 12, WHITE)
    for x in (2, 48):
        for k in range(46):
            r = max(0, int((46 - k) * 0.2))
            b.box(x - r, x + r, 40 - r, 40 + r, k, k, PINE[k % 2] if k > 6 else TRUNK)


@model("annex_azumaya")
def azumaya(b):   # 東屋：朱の柱の六角堂（宝形）、蓮の池、灯籠
    for a in range(6):
        x = 24 + int(11 * math.cos(a * math.pi / 3))
        y = 16 + int(11 * math.sin(a * math.pi / 3))
        b.box(x, x, y, y, 0, 20, RED)
    b.cyl(24, 16, 12, 0, 1, STONE[1])
    b.cyl(24, 16, 10, 6, 6, RED2, hollow=True)
    for k in range(10):
        b.cyl(24, 16, 15 - k * 1.5, 21 + k, 21 + k, [TEAL, TEAL2] if k < 9 else RIDGE, hollow=k < 9)
    b.box(24, 24, 16, 16, 31, 34, RIDGE)
    b.cyl(6, 2, 6, 0, 0, WATER)
    b.cyl(8, 3, 1.5, 1, 1, (90, 150, 70))
    b.stone_lantern(44, 6)
    b.pine(46, 24, 0, 26, 6)


@model("annex_shoro")
def shoro(b):   # 鐘楼：石の基壇、四本柱、釣り鐘
    b.box(0, 36, 0, 30, 0, 6, lambda x, y, z: STONE[(x // 3 + z // 2) % 4])
    for x in (6, 30):
        for y in (6, 24):
            b.box(x, x + 1, y, y + 1, 7, 36, DARKWOOD)
    b.box(6, 31, 6, 25, 22, 22, DARKWOOD)
    b.cyl(18, 15, 5, 20, 30, (110, 90, 60))           # 鐘
    b.cyl(18, 15, 4, 31, 32, (110, 90, 60))
    b.box(18, 18, 15, 15, 33, 36, POST)
    b.box(0, 12, 14, 14, 26, 26, PLANK)               # 撞木
    b.hip(0, 37, 0, 31, 37, c=(TILE, TILE2))
    b.pine(40, 20, 0, 34, 7)


@model("annex_namiki")
def namiki(b):   # 桜並木・紅葉の小道：石畳の小道に桜と紅葉
    for y in range(0, 40):
        x0 = 30 + int(6 * math.sin(y / 9))
        b.box(x0 - 5, x0 + 5, y, y, 0, 0, STONE[(y // 2) % 4])
    for i, y in enumerate(range(4, 40, 9)):
        b.tree(12, y, 0, 18, 9, SAKURA if i % 2 == 0 else MAPLE)
        b.tree(50, y + 4, 0, 18, 9, MAPLE if i % 2 == 0 else SAKURA)
    b.stone_lantern(40, 2)


@model("annex_tenbodai")
def tenbodai(b):   # 展望台：木組みの高い台と手すり
    for x in (4, 28):
        for y in (4, 22):
            b.box(x, x + 1, y, y + 1, 0, 40, DARKWOOD)
    for z in (10, 22, 34):
        b.box(4, 29, 4, 23, z, z, POST)
    b.box(0, 33, 0, 27, 40, 41, PLANK)
    b.walls(0, 33, 0, 27, 42, 46, PLANK2, posts=6)
    for k in range(20):                               # はしご
        b.box(30, 32, 0 + k, 0 + k, k * 2, k * 2, PLANK2)
    b.gable(-2, 35, -2, 29, 50, 0.6, c=(TILE, TILE2))
    b.pine(40, 18, 0, 30, 7)


# ================================================================== 人と仕事

@model("annex_nagaya")
def nagaya(b):   # 長屋：紺の長い平屋、赤い提灯、洗濯物
    house(b, 2, 78, 8, 26, 18, wall=lambda x, y, z: NAVY if z > 7 else plank(x, y, z), rise=0.55)
    for x in range(5, 76, 15):
        b.box(x, x + 6, 8, 8, 3, 15, DARKWOOD)
        b.window(x + 8, x + 13, 8, 8, 14)
        b.red_lantern(x + 7, 6, 14)
    b.box(10, 70, 3, 3, 14, 14, (200, 200, 200))
    for x in range(14, 68, 6):
        b.box(x, x + 3, 3, 3, 9, 13, b.pick(GOODS))
    b.stone_lantern(82, 6)
    b.pine(86, 22, 0, 26, 6)


@model("annex_dojo")
def dojo(b):   # 道場：緑の板壁、開いた縁側、松
    house(b, 4, 60, 8, 30, 20, wall=lambda x, y, z: (60, 96, 70) if z > 6 else plank(x, y, z), roof=(TILE, TILE2), rise=0.65)
    b.box(14, 50, 8, 8, 4, 18, (200, 170, 110))      # 開いた戸の奥の板の間
    for x in range(14, 51, 9):
        b.box(x, x, 8, 8, 3, 18, POST)
    b.box(2, 62, 2, 7, 4, 4, PLANK)                  # 縁側
    b.box(30, 34, 9, 9, 10, 14, (60, 40, 30))          # 掛け軸
    b.stone_lantern(2, 2)
    b.pine(66, 20, 0, 30, 8)


@model("annex_terakoya")
def terakoya(b):   # 寺子屋：紺の小さなお堂、黒板の窓
    house(b, 6, 38, 8, 28, 20, wall=lambda x, y, z: NAVY if z > 6 else plank(x, y, z), roof=(TILE, TILE2))
    b.box(14, 30, 8, 8, 8, 16, (50, 70, 60))
    b.box(16, 28, 7, 7, 10, 12, WHITE)
    b.box(10, 12, 8, 8, 3, 15, DARKWOOD)
    b.stone_lantern(2, 4)
    b.pine(42, 22, 0, 34, 7)


@model("annex_umaya")
def umaya(b):   # 馬小屋・駕籠屋：馬房と馬、わら、駕籠
    house(b, 2, 30, 6, 26, 22, rise=0.7)
    b.box(4, 28, 6, 6, 3, 10, PLANK)
    b.box(6, 26, 7, 7, 11, 20, (60, 44, 34))
    b.box(12, 18, 5, 8, 10, 18, (124, 80, 50))         # 馬の顔
    b.box(13, 17, 3, 4, 13, 16, (124, 80, 50))
    b.put(13, 4, 17, (30, 20, 20))
    b.put(17, 4, 17, (30, 20, 20))
    b.box(2, 12, 0, 4, 0, 4, STRAW)
    b.box(36, 46, 6, 18, 6, 18, (40, 34, 32))          # 駕籠
    b.box(37, 45, 5, 5, 8, 16, RED2)
    b.box(30, 52, 12, 12, 19, 20, DARKWOOD)
    b.stone_lantern(50, 4)


@model("annex_inugoya")
def inugoya(b):   # 犬小屋：青い屋根の小屋、寝ている猫、骨と皿
    house(b, 6, 26, 8, 24, 13, wall=lambda x, y, z: TEAL if z > 4 else plank(x, y, z), roof=(TEAL, TEAL2), rise=0.9)
    for x in range(12, 21):
        for z in range(3, 11):
            if math.hypot(x - 16, z - 4) < 5:
                b.put(x, 8, z, (30, 30, 34))
    b.ball(16, 16, 26, 4, 3, 2, [(236, 150, 60), (240, 170, 80)], 1.0)   # 屋根の上の猫
    b.cyl(30, 4, 2.5, 0, 1, RED)
    b.box(2, 6, 2, 2, 0, 0, WHITE)
    b.fence(0, 5, 14, 0, 6, [(140, 100, 70)])
    b.pine(32, 20, 0, 22, 5)


# ================================================================== 時代で変わる施設

@model("annex_kanban")
def kanban(b):   # 宿場の看板：石の台、木の枠、湯の印
    b.box(0, 40, 4, 14, 0, 4, lambda x, y, z: STONE[(x // 3 + z) % 4])
    for x in (6, 34):
        b.box(x, x + 1, 8, 9, 5, 30, DARKWOOD)
    b.box(4, 38, 8, 8, 10, 28, (130, 60, 44))
    b.box(3, 39, 7, 9, 29, 30, DARKWOOD)
    b.cyl(29, 8, 4.5, 0, 0, None)
    for x in range(10, 24):                         # ♨ の三本の湯気
        for z in range(12, 26):
            if (x - 10) % 5 in (1, 2) and 13 + int(2 * math.sin(z / 2)) <= z:
                b.put(x + int(math.sin(z / 2)), 7, z, (110, 170, 200))
    for x in range(25, 34):
        for z in range(15, 24):
            if math.hypot(x - 29.5, z - 19.5) <= 4:
                b.put(x, 7, z, (210, 60, 40))
    b.stone_lantern(2, 4, 5)


@model("annex_yagura")
def yagura(b):   # 掘削やぐら：高い木組みの塔と丸太の山
    for k in range(60):
        r = 10 - k // 8
        for (x, y) in ((-r, -r), (r, -r), (-r, r), (r, r)):
            b.box(20 + x, 21 + x, 16 + y, 17 + y, k, k, DARKWOOD)
        if k % 10 == 0:
            b.walls(20 - r, 21 + r, 16 - r, 17 + r, k, k, PLANK2, posts=50)
    b.box(18, 23, 14, 19, 60, 62, PLANK)
    b.cyl(21, 17, 2, 63, 64, (80, 80, 86))
    for i in range(5):
        b.box(0, 12, 2 + i * 2, 3 + i * 2, i % 2 * 2, i % 2 * 2 + 2, (140, 100, 66))
    b.stone_lantern(38, 4)


@model("annex_hatsuden")
def hatsuden(b):   # 温泉熱の発電小屋：赤い小屋、水車、管と湯気
    house(b, 12, 40, 8, 26, 30, wall=lambda x, y, z: (176, 54, 44) if (x + y) % 6 else (150, 44, 36), rise=0.6)
    b.window(18, 26, 8, 16, 24, lit=SHOJI)
    for a in range(24):                              # 水車
        ang = a * math.pi / 12
        for r in range(2, 11):
            b.put(6, 14 + int(r * math.cos(ang)), 12 + int(r * math.sin(ang)), DARKWOOD if r % 9 else PLANK)
    b.box(30, 32, 18, 20, 33, 52, (80, 80, 86))          # 管
    b.box(30, 46, 18, 20, 50, 52, (80, 80, 86))
    b.rocks(0, 46, 0, 8, 0, 18)
    b.pine(48, 22, 0, 34, 7)


# ================================================================== 景色の飾り

@model("deco_toro")
def toro(b):
    b.stone_lantern(4, 4)


@model("deco_bench")
def bench(b):
    b.box(0, 24, 0, 7, 4, 5, RED)
    for x in (1, 23):
        b.box(x, x, 0, 7, 0, 3, POST)
    b.cyl(30, 4, 4, 14, 14, RED)
    b.box(30, 30, 4, 4, 0, 13, DARKWOOD)


@model("deco_nobori")
def nobori(b):
    for i, x in enumerate((0, 8, 16)):
        b.box(x, x, 0, 0, 0, 34, DARKWOOD)
        b.box(x + 1, x + 5, 0, 0, 10, 32, RED if i % 2 == 0 else NAVY)
        b.box(x + 2, x + 4, 0, 0, 24, 30, WHITE)


@model("deco_sakura")
def sakura(b):
    b.tree(14, 14, 0, 20, 13, SAKURA)


@model("deco_torii")
def torii(b):
    for x in (2, 20):
        b.box(x, x + 1, 1, 2, 0, 22, RED)
    b.box(0, 23, 1, 2, 23, 24, (40, 30, 30))
    b.box(1, 22, 1, 2, 18, 18, RED)


@model("deco_kaki")
def kaki(b):
    b.fence(0, 60, 0, 0, 14)
    b.box(0, 60, 0, 0, 14, 14, BAMBOO[1])


@model("deco_tanuki")
def tanuki(b):
    b.ball(6, 6, 5, 5, 4, 5, (140, 100, 70), 1.0)
    b.ball(6, 6, 12, 4, 3, 3.5, (150, 108, 76), 1.0)
    b.box(4, 8, 2, 2, 11, 12, (236, 220, 190))
    b.cyl(6, 6, 4.5, 16, 16, STRAW)
    b.box(11, 12, 5, 6, 2, 8, (236, 220, 190))


@model("deco_hana")
def hana(b):
    b.box(0, 30, 0, 8, 0, 2, STONE[1])
    for x in range(1, 30):
        for y in range(1, 8):
            if (x + y) % 2 == 0:
                b.put(x, y, 3, b.pick([(236, 90, 110), (250, 220, 90), (240, 240, 250), (180, 110, 200)]))
            else:
                b.put(x, y, 3, (90, 150, 70))


@model("deco_ishi")
def ishi(b):
    for x in range(0, 40):
        for y in range(0, 20):
            b.put(x, y, 0, (226, 222, 214) if (y + int(2 * math.sin(x / 3))) % 3 else (206, 202, 194))
    b.rocks(6, 34, 4, 16, 1, 5)


@model("deco_ike")
def ike(b):
    b.cyl(14, 8, 9, 0, 1, STONE)
    b.cyl(14, 8, 7.5, 1, 1, WATER)
    b.box(10, 12, 8, 8, 1, 1, (236, 120, 50))


@model("deco_matsu")
def matsu(b):
    b.pine(14, 10, 0, 30, 9)


@model("deco_momiji")
def momiji(b):
    b.tree(14, 14, 0, 18, 12, MAPLE)


@model("deco_ashiyu")
def ashiyu(b):
    b.box(0, 40, 0, 12, 0, 3, lambda x, y, z: PLANK if x % 2 else PLANK2)
    b.box(2, 38, 2, 10, 3, 3, HOTWATER[0])
    b.box(0, 40, 13, 16, 0, 5, PLANK)
    for x in (0, 40):
        b.box(x, x, 14, 14, 0, 18, POST)
    b.gable(-2, 42, 0, 18, 19, 0.4, c=(TILE, TILE2))


@model("deco_uchiyu")
def uchiyu(b):
    house(b, 2, 34, 4, 22, 16, wall=lambda x, y, z: PLANK if z > 4 else STONE[1])
    b.window(6, 30, 4, 7, 13, lit=SHOJI)
    b.box(24, 26, 14, 16, 22, 30, STONE[3])


@model("drill")
def drill(b):   # 採掘機：木の台と回る錐、トロッコ
    for (x, y) in ((4, 4), (30, 4), (4, 22), (30, 22)):
        b.box(x, x + 1, y, y + 1, 0, 30, PLANK2)
    b.box(4, 31, 4, 23, 30, 31, DARKWOOD)
    b.box(10, 26, 8, 20, 32, 40, PLANK)                # 箱
    b.cyl(18, 14, 3, 0, 29, lambda x, y, z: (180, 180, 186) if (z + x) % 3 else (120, 120, 126))
    b.box(34, 46, 6, 14, 2, 7, (90, 80, 76))           # トロッコ
    b.box(35, 45, 7, 13, 8, 8, (110, 106, 100))
    b.cyl(36, 15, 2, 0, 1, (40, 40, 40))
    b.cyl(44, 15, 2, 0, 1, (40, 40, 40))


def main():
    for name, fn in MODELS.items():
        b = B(zlib.crc32(name.encode()))
        fn(b)
        m = {k: v for k, v in b.done().items() if v is not None}
        write_vox(OUT / f"{name}.vox", m)
        xs, ys, zs = zip(*m)
        print("%-18s %3d x %3d x %3d  %6d" % (name, max(xs) + 1, max(ys) + 1, max(zs) + 1, len(m)))


if __name__ == "__main__":
    main()
