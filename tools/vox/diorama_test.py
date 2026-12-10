"""奥行きのある景色のお試し：宿・露天風呂・人物を1つのボクセルの箱庭に置き、斜め上から焼く。
使い方:  python3 tools/vox/diorama_test.py 出力.png [--time day|evening|night]
"""
import argparse
import math
import random
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voxlib import read_vox  # noqa: E402
from render_vox import render  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
VOX = ROOT / "art" / "vox"
rng = random.Random(2)
W, D = 230, 170
GRASS = [(170, 156, 98), (160, 146, 90), (180, 166, 106)]
PATH = [(150, 146, 140), (136, 132, 126), (162, 158, 150)]
MAPLE = [(204, 72, 42), (226, 118, 50), (236, 158, 64), (184, 56, 38)]
CEDAR = [(58, 88, 62), (66, 98, 66)]
TRUNK = (96, 70, 52)
M = {}


def put(x, y, z, c):
    if x >= 0 and y >= 0 and z >= 0:
        M[(x, y, z)] = c


GROUND_ONLY = "--ground" in sys.argv   # 地面と木だけを art/vox/ground_autumn.vox に書く（Godot の3D試作用）


def place(model, ox, oy, oz=1, turn=0):
    if GROUND_ONLY:
        return
    for (x, y, z), c in model.items():
        if turn:   # 90° 回す（正面を +x へ）
            x, y = -y, x
        put(x + ox, y + oy, z + oz, c)


def tree(cx, cy, h, r, leaves):
    for z in range(1, h):
        put(cx, cy, z, TRUNK)
    for x in range(cx - r, cx + r + 1):
        for y in range(cy - r, cy + r + 1):
            for z in range(h - 1, h + 2 * r):
                if ((x - cx) / r) ** 2 + ((y - cy) / r) ** 2 + ((z - h - r * 0.6) / r) ** 2 <= 1 and rng.random() < 0.8:
                    put(x, y, z, rng.choice(leaves))


def cedar(cx, cy, h):
    for z in range(1, h + 1):
        r = int((h - z) * 0.3)
        for x in range(cx - r, cx + r + 1):
            for y in range(cy - r, cy + r + 1):
                if abs(x - cx) + abs(y - cy) <= r:
                    put(x, y, z, CEDAR[(z // 2) % 2])


# 地面と、手前から宿へ続く石畳の道（S字）
path_cells = set()
for y in range(D):
    cx = 120 + 28 * math.sin(y / 38)
    for x in range(int(cx - 5), int(cx + 6)):
        path_cells.add((x, y))
for x in range(W):
    for y in range(D):
        put(x, y, 0, rng.choice(PATH) if (x, y) in path_cells else rng.choice(GRASS))
        if (x, y) not in path_cells and rng.random() < 0.02:
            put(x, y, 1, rng.choice(MAPLE))
# 奥：宿（道の突き当たり）、右奥に二つ目の建物（宿をもう一つ＝別館の代わり）
inn = read_vox(VOX / "inn.vox")
place(inn, 90, 112)
pool = read_vox(VOX / "pool.vox")
place(pool, 20, 50)                 # 左の中ほどに露天風呂
place(pool, 150, 20)                # 右手前にもう一つ（湯船が増えた想定）
# 木：奥は杉林、ところどころ紅葉
for x in range(0, W, 7):
    cedar(x + rng.randint(0, 4), rng.randint(155, 168), rng.randint(14, 22))
for (x, y) in ((12, 120), (60, 96), (210, 110), (200, 60), (8, 20), (95, 40), (225, 150)):
    tree(x, y, rng.randint(8, 11), rng.randint(5, 7), MAPLE)
# 人：道や湯のまわりの、いろいろな奥行きに
people = [("guest_father", 118, 10, 0), ("guest_child", 132, 18, 0), ("taro", 108, 104, 0),
          ("guest_woman", 140, 60, 1), ("guest_traveler", 100, 80, 1), ("akane", 60, 72, 0),
          ("guest_mom", 200, 40, 0), ("guest_girl", 190, 30, 1)]
for name, x, y, turn in people:
    place(read_vox(VOX / "chibi" / f"{name}.vox"), x, y, 1, turn)
# 湯につかる客（湯面の高さまで沈める）
for name, x, y in (("guest_granny", 40, 58), ("guest_toji", 62, 60), ("guest_dad", 172, 28)):
    m = read_vox(VOX / "chibi" / f"{name}.vox")
    place({k: c for k, c in m.items() if k[2] >= 8}, x, y, -6)

TIMES = {"day": ((132, 178, 222), (214, 228, 236), (1, 1, 1)),
         "evening": ((112, 96, 150), (246, 178, 120), (1.06, 0.8, 0.66)),
         "night": ((16, 22, 52), (52, 62, 104), (0.38, 0.44, 0.68))}

if GROUND_ONLY:
    from voxlib import write_vox
    write_vox(VOX / "ground_autumn.vox", M)
    print("ground", len(M))
    sys.exit()
ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--time", default="day")
ap.add_argument("--yaw", type=float, default=-32)
ap.add_argument("--pitch", type=float, default=34)
a = ap.parse_args()
top, hor, tint = TIMES[a.time]
img = render(M, yaw=a.yaw, pitch=a.pitch, oblique=None, width=1800, outline=0, tint=tint,
             fog=(hor, 120, 175, 0.25))
bg = Image.new("RGBA", img.size)
for y in range(img.height):
    k = min(1, y / (img.height * 0.6))
    c = tuple(int(p * (1 - k) + q * k) for p, q in zip(top, hor)) + (255,)
    bg.paste(c, (0, y, img.width, y + 1))
bg.alpha_composite(img)
bg.convert("RGB").save(a.out)
print(a.out, bg.size, len(M))
