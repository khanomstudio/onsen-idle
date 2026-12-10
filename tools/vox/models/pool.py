"""露天風呂（岩風呂）のボクセルのたたき台 → art/vox/pool.vox
湯の色はゲームが源泉の色で染めるので、湯はうすい水色にしておく。
使い方:  python3 tools/vox/models/pool.py
"""
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

ROCK = [(120, 116, 110), (104, 100, 96), (138, 132, 124), (92, 90, 88)]
WATER, WATER2 = (150, 200, 220), (170, 214, 230)
MOSS, WOOD, BAMBOO = (104, 128, 70), (130, 94, 64), (120, 150, 80)
rng = random.Random(4)
M = {}
W, D = 70, 28
cx, cy = W / 2, D / 2
for x in range(W):
    for y in range(D):
        e = ((x - cx) / (W / 2)) ** 2 + ((y - cy) / (D / 2)) ** 2
        if e > 1:
            continue
        if e > 0.62:        # 岩の縁
            h = 2 + int(rng.random() * 3) + (2 if y > cy else 0)
            for z in range(h):
                M[(x, y, z)] = rng.choice(ROCK)
            if rng.random() < 0.15:
                M[(x, y, h)] = MOSS
        else:
            M[(x, y, 0)] = ROCK[3]
            M[(x, y, 1)] = WATER if (x + y) % 5 else WATER2
# 奥の大岩と竹の湯口
for x in range(8, 22):
    for y in range(D - 6, D):
        for z in range(0, 9 - abs(x - 15) // 2):
            if ((x - 15) / 7) ** 2 + ((z) / 9) ** 2 <= 1:
                M[(x, y, z)] = rng.choice(ROCK)
for i in range(8):
    M[(20 + i, D - 5, 8 - i // 3)] = BAMBOO
for z in range(0, 8):
    M[(19, D - 5, z)] = WOOD
write_vox(ROOT / "art" / "vox" / "pool.vox", M)
print(len(M))
