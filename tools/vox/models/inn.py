"""宿（二階建ての木造の湯宿）のボクセルのたたき台を作る → art/vox/inn.vox

MagicaVoxel で開いて手直ししてよい（手直ししたら、このスクリプトはもう走らせない）。
使い方:  python3 tools/vox/models/inn.py
"""
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

STONE, STONE2 = (128, 122, 112), (108, 104, 98)
DECK = (150, 112, 78)
POST = (84, 56, 38)
PLANK, PLANK2 = (172, 134, 94), (160, 122, 84)
PLASTER = (226, 212, 186)
SHOJI = (255, 228, 160)          # 明かりのついた障子（発光）
LATTICE = (110, 76, 52)
ROOM = (255, 206, 128)           # 奥の部屋の明かり（発光）
TILE, TILE2, RIDGE = (82, 88, 100), (70, 76, 88), (52, 56, 66)
MOSS = (112, 128, 72)
LANTERN, CAP = (255, 196, 108), (60, 40, 30)
MAPLE = [(196, 70, 40), (222, 116, 48), (232, 150, 60), (178, 54, 36)]
LEAF, TRUNK, POT = (70, 112, 70), (96, 70, 50), (120, 84, 56)

M = {}


def put(x, y, z, c):
    if x >= 0 and y >= 0 and z >= 0:
        M[(x, y, z)] = c


def box(x0, x1, y0, y1, z0, z1, c):
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            for z in range(z0, z1 + 1):
                put(x, y, z, c(x, y, z) if callable(c) else c)


def plank(x, y, z):
    return PLANK if (z // 2) % 2 else PLANK2


def wall_front(x0, x1, y, z0, z1, windows, door=None, post_step=8):
    """正面の壁：柱・腰板・障子の窓・入口"""
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            if (x - x0) % post_step == 0 or x == x1:
                put(x, y, z, POST)
            elif door and door[0] <= x <= door[1] and z <= door[2]:
                put(x, y + 3, z, ROOM)       # 入口：奥まった明かり
                if z == door[2]:
                    put(x, y, z, POST)
            elif windows[0] <= z <= windows[1]:
                lat = (x - x0) % 3 == 0 or (z - windows[0]) % 3 == 0
                put(x, y, z, LATTICE if lat else SHOJI)
            else:
                put(x, y, z, plank(x, y, z))


def wall_side(x, y0, y1, z0, z1, win):
    for y in range(y0, y1 + 1):
        for z in range(z0, z1 + 1):
            if (y - y0) % 9 == 0 or y == y1:
                put(x, y, z, POST)
            elif win[0] <= y <= win[1] and win[2] <= z <= win[3]:
                lat = (y - win[0]) % 3 == 0 or (z - win[2]) % 3 == 0
                put(x, y, z, LATTICE if lat else SHOJI)
            else:
                put(x, y, z, plank(x, y, z))


def skirt(x0, x1, y_wall, depth, z_top):
    """一階のひさし（正面）：壁から手前へ下がる瓦"""
    for i in range(depth + 1):
        y = y_wall - i
        z = z_top - i // 2
        for x in range(x0, x1 + 1):
            put(x, y, z, TILE if (x // 2) % 2 else TILE2)
            put(x, y, z - 1, POST if i == depth else TILE2)
    for x in range(x0, x1 + 1):
        put(x, y_wall, z_top + 1, RIDGE)


def skirt_side(x_wall, y0, y1, depth, z_top):
    for i in range(depth + 1):
        x = x_wall - i
        z = z_top - i // 2
        for y in range(y0, y1 + 1):
            put(x, y, z, TILE if (y // 2) % 2 else TILE2)
            put(x, y, z - 1, POST if i == depth else TILE2)


def gable_roof(x0, x1, y0, y1, z_eave, rise_per, wall_x=()):
    ymid = (y0 + y1) / 2
    for y in range(y0, y1 + 1):
        h = int(min(y - y0, y1 - y) * rise_per)
        for x in range(x0, x1 + 1):
            ridge = abs(y - ymid) < 1
            c = RIDGE if ridge or x in (x0, x1) else (TILE if (x // 2) % 2 else TILE2)
            put(x, y, z_eave + h, c)
            put(x, y, z_eave + h - 1, TILE2)
        for wx in wall_x:     # 妻壁（三角の壁）
            for z in range(z_eave - 1, z_eave + h - 1):
                put(wx, y, z, PLASTER if (y - y0) % 6 else POST)
    rng = random.Random(3)    # 苔
    for _ in range(40):
        x, y = rng.randint(x0, x1), rng.randint(y0, int(ymid) - 2)
        h = int(min(y - y0, y1 - y) * rise_per)
        put(x, y, z_eave + h, MOSS)


def lantern(x, y, z):
    box(x, x + 1, y, y + 1, z, z + 2, LANTERN)
    box(x, x + 1, y, y + 1, z + 3, z + 3, CAP)
    box(x, x + 1, y, y + 1, z - 1, z - 1, CAP)
    put(x, y, z + 4, POST)


def blob(cx, cy, cz, rx, ry, rz, colors, seed, density=0.75):
    rng = random.Random(seed)
    for x in range(cx - rx, cx + rx + 1):
        for y in range(cy - ry, cy + ry + 1):
            for z in range(cz - rz, cz + rz + 1):
                d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2
                if d <= 1 and rng.random() < density:
                    put(x, y, z, rng.choice(colors))


# 土台と縁側
box(2, 69, 6, 39, 0, 1, lambda x, y, z: STONE if (x + y) % 5 else STONE2)
box(4, 67, 3, 9, 2, 2, DECK)
box(36, 51, 0, 2, 0, 1, STONE)               # 入口の石段
box(36, 51, 3, 5, 0, 1, STONE2)
# 一階（中は空で、外の皮だけ）
wall_front(6, 65, 10, 3, 17, windows=(6, 13), door=(38, 49, 13))
wall_side(6, 10, 37, 3, 17, win=(14, 22, 7, 13))
box(6, 65, 10, 37, 18, 18, PLANK2)           # 一階の天井＝二階の床
skirt(2, 69, 10, 7, 20)
skirt_side(6, 4, 37, 4, 20)
# 縁側の柱
for x in (4, 20, 36, 52, 67):
    box(x, x, 4, 4, 3, 16, POST)
# 二階
wall_front(10, 61, 14, 21, 33, windows=(24, 30))
wall_side(10, 14, 35, 21, 33, win=(18, 30, 24, 30))
box(11, 60, 15, 34, 34, 34, PLANK2)
# 二階の欄干（右寄り）
box(32, 59, 11, 13, 21, 21, DECK)
for x in range(32, 60):
    put(x, 11, 25, POST)
    if x % 2 == 0:
        box(x, x, 11, 11, 22, 24, LATTICE)
for y in (11, 12, 13):
    put(59, y, 25, POST)
    box(59, 59, y, y, 22, 24, LATTICE)
# 大屋根（棟は x 方向、切妻）
gable_roof(6, 65, 8, 41, 34, 1.0, wall_x=(10, 61))
# 行灯
lantern(8, 4, 12)
lantern(26, 6, 13)
lantern(63, 4, 12)
lantern(20, 9, 28)
lantern(50, 9, 28)
# 盆栽（入口の左）
box(28, 32, 4, 7, 3, 5, POT)
box(30, 30, 5, 5, 6, 9, TRUNK)
blob(30, 5, 11, 4, 3, 2, [LEAF, (84, 128, 80)], seed=7, density=0.9)
# 紅葉の枝（右上から）
for i in range(10):
    put(66 + i // 3, 12, 30 + i // 2, TRUNK)
blob(70, 12, 37, 7, 5, 5, MAPLE, seed=11, density=0.55)
blob(62, 9, 38, 5, 4, 3, MAPLE, seed=12, density=0.45)
blob(24, 11, 21, 5, 3, 3, MAPLE, seed=13, density=0.4)   # 一階の屋根にかかる枝

out = ROOT / "art" / "vox" / "inn.vox"
write_vox(out, M)
print(out, len(M), "voxels")
