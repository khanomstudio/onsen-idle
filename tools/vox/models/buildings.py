"""雇用所（office）とお土産屋（shop）のボクセルのたたき台 → art/vox/office.vox, art/vox/shop.vox
MagicaVoxel で開いて手直ししてよい。使い方:  python3 tools/vox/models/buildings.py
"""
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

POST, PLANK, PLANK2 = (84, 56, 38), (172, 134, 94), (158, 120, 82)
PLASTER = (226, 206, 170)
TILE, TILE2, RIDGE = (92, 90, 96), (78, 76, 84), (56, 54, 60)
SHOJI, LATTICE, ROOM = (255, 228, 160), (110, 76, 52), (255, 206, 128)
DOOR, STEP = (120, 84, 56), (140, 120, 100)
LANTERN, CAP = (255, 196, 108), (60, 40, 30)
MAPLE = [(204, 72, 42), (226, 118, 50), (236, 158, 64)]
BAMBOO = [(120, 160, 80), (100, 140, 64)]
GOODS = [(220, 80, 70), (240, 200, 90), (120, 170, 210), (250, 240, 230), (160, 110, 180)]
POT = (150, 100, 70)


class B:
    def __init__(self):
        self.m = {}

    def put(self, x, y, z, c):
        if x >= 0 and y >= 0 and z >= 0:
            self.m[(x, y, z)] = c

    def box(self, x0, x1, y0, y1, z0, z1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    self.put(x, y, z, c(x, y, z) if callable(c) else c)

    def window(self, x0, x1, y, z0, z1, step=3):
        for x in range(x0, x1 + 1):
            for z in range(z0, z1 + 1):
                edge = x in (x0, x1) or z in (z0, z1)
                lat = (x - x0) % step == 0 or (z - z0) % step == 0
                self.put(x, y, z, POST if edge else (LATTICE if lat else SHOJI))

    def gable(self, x0, x1, y0, y1, z0, rise, walls=()):
        ymid = (y0 + y1) / 2
        for y in range(y0, y1 + 1):
            h = int(min(y - y0, y1 - y) * rise)
            for x in range(x0, x1 + 1):
                c = RIDGE if abs(y - ymid) < 1 or x in (x0, x1) else (TILE if (x // 2) % 2 else TILE2)
                self.put(x, y, z0 + h, c)
                self.put(x, y, z0 + h - 1, TILE2)
            for wx in walls:
                for z in range(z0 - 1, z0 + h - 1):
                    self.put(wx, y, z, PLANK2 if (y + z) % 4 else POST)

    def lantern(self, x, y, z):
        self.box(x, x + 1, y, y + 1, z, z + 2, LANTERN)
        self.box(x, x + 1, y, y + 1, z + 3, z + 3, CAP)
        self.box(x, x + 1, y, y + 1, z - 1, z - 1, CAP)


def plank(x, y, z):
    return PLANK if (z // 2) % 2 else PLANK2


def office():
    b = B()
    W, D = 40, 26
    b.box(1, W - 2, 2, D - 2, 0, 1, STEP)                      # 床下
    b.box(3, W - 4, 5, D - 4, 2, 2, PLANK2)                    # 床
    # 壁（正面 y=5）：腰板＋しっくい、左右に窓、真ん中に戸
    for x in range(3, W - 3):
        for z in range(3, 19):
            post = x in (3, W - 4, 14, 25)
            if post:
                b.put(x, 5, z, POST)
            elif z <= 7:
                b.put(x, 5, z, plank(x, 5, z))
            else:
                b.put(x, 5, z, PLASTER)
    for y in range(5, D - 3):                                  # 横の壁
        for z in range(3, 19):
            for x in (3, W - 4):
                b.put(x, y, z, POST if y in (5, D - 4) else (plank(x, y, z) if z <= 7 else PLASTER))
    b.window(5, 12, 5, 9, 15)
    b.window(27, 34, 5, 9, 15)
    b.window(3, 3, 9, 9, 15) if False else None
    for y in range(10, 18):                                    # 横の窓
        for z in range(9, 15):
            lat = (y - 10) % 3 == 0 or (z - 9) % 3 == 0
            b.put(3, y, z, LATTICE if lat else SHOJI)
    b.box(16, 23, 5, 5, 3, 15, DOOR)                           # 戸
    for z in range(3, 16, 3):
        b.box(16, 23, 4, 4, z, z, (104, 72, 48))
    b.put(22, 4, 9, (200, 180, 120))                           # 取っ手
    # 戸の上の小さなひさしと柱、石段
    b.box(13, 26, 1, 5, 17, 17, TILE2)
    b.box(13, 26, 1, 1, 16, 16, POST)
    for x in (13, 26):
        b.box(x, x, 1, 1, 2, 16, POST)
    b.box(14, 25, 0, 4, 1, 1, STEP)
    b.box(15, 24, 0, 2, 0, 0, (120, 104, 88))
    # 看板
    b.box(15, 24, 4, 4, 19, 22, (60, 40, 28))
    for x in range(16, 24, 2):
        b.put(x, 3, 20 + (x % 3 == 0), (240, 230, 210))
    # 屋根
    b.box(3, W - 4, 5, D - 4, 19, 19, PLANK2)
    b.gable(0, W - 1, 1, D, 20, 0.9, walls=(3, W - 4))
    return b.m


def shop():
    rng = random.Random(8)
    b = B()
    W, D = 48, 28
    b.box(1, W - 2, 3, D - 2, 0, 1, STEP)
    b.box(3, W - 4, 6, D - 4, 2, 2, PLANK2)
    # 正面は開け放した店先：柱、奥の棚に品物
    for x in (3, 18, 32, W - 4):
        b.box(x, x, 6, 6, 3, 18, POST)
    for x in range(3, W - 3):                                  # 奥の壁と棚
        for z in range(3, 19):
            b.put(x, D - 4, z, plank(x, D - 4, z))
        for shelf in (6, 10, 14):
            b.put(x, D - 5, shelf, PLANK2)
            if x % 2 and rng.random() < 0.8:
                b.put(x, D - 5, shelf + 1, rng.choice(GOODS))
                b.put(x, D - 6, shelf + 1, rng.choice(GOODS))
    for y in range(6, D - 3):                                  # 横の壁
        for z in range(3, 19):
            for x in (3, W - 4):
                b.put(x, y, z, POST if y in (6, D - 4) else plank(x, y, z))
    # 店先の台と品物
    b.box(6, 30, 4, 7, 2, 5, PLANK)
    for x in range(7, 30, 2):
        b.put(x, 5, 6, rng.choice(GOODS))
        if rng.random() < 0.5:
            b.put(x, 5, 7, rng.choice(GOODS))
    # 右は障子の窓
    for x in range(34, W - 5):
        for z in range(3, 19):
            b.put(x, 6, z, plank(x, 6, z) if z <= 7 else (LATTICE if (x - 34) % 3 == 0 or (z - 8) % 3 == 0 else SHOJI))
    # 店の奥の明かり
    b.box(5, 30, D - 6, D - 6, 16, 17, ROOM)
    # 腰掛け（右手前）
    b.box(35, 44, 1, 3, 3, 3, PLANK)
    for x in (36, 43):
        b.box(x, x, 1, 3, 0, 2, POST)
    # ひさし（店先）と行灯
    for i in range(6):
        for x in range(2, W - 2):
            b.put(x, 6 - i, 19 - i // 2, TILE if (x // 2) % 2 else TILE2)
    b.lantern(5, 1, 12)
    b.lantern(31, 1, 12)
    b.lantern(44, 1, 12)
    # 屋根
    b.box(3, W - 4, 6, D - 4, 20, 20, PLANK2)
    b.gable(1, W - 2, 4, D, 21, 0.85, walls=(3, W - 4))
    # 竹と紅葉の鉢
    for z in range(0, 30):
        b.put(W - 1, 10, z, BAMBOO[z % 2])
        if z > 18 and z % 3 == 0:
            b.put(W, 9, z, BAMBOO[0])
    b.box(1, 3, 0, 2, 0, 2, POT)
    for _ in range(30):
        b.put(rng.randint(0, 5), rng.randint(0, 3), rng.randint(3, 7), rng.choice(MAPLE))
    return b.m


write_vox(ROOT / "art" / "vox" / "office.vox", office())
write_vox(ROOT / "art" / "vox" / "shop.vox", shop())
print("ok")
