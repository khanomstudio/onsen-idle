"""ボクセルの建物を組み立てる道具（町家・普請の施設・飾り・街並みで共通に使う）。

Model = {(x, y, z): (r, g, b)}。x が右、y が奥（0 が道に面した正面）、z が上。1 ボクセル = 0.1m。
色の (r>=225, g>=170, b<g-20) は Godot で光る（障子・提灯・火）。光らせたくない明るい色は b を上げる。
"""
import math
import random

POST, PLANK, PLANK2 = (84, 56, 38), (172, 134, 94), (158, 120, 82)
DARKWOOD = (70, 50, 38)
PLASTER, PLASTER2 = (232, 224, 208), (220, 212, 196)
TILE, TILE2, RIDGE = (82, 88, 100), (70, 76, 88), (52, 56, 66)
TEAL, TEAL2 = (60, 104, 110), (50, 90, 96)
SHOJI, LATTICE, ROOM = (255, 228, 160), (110, 76, 52), (255, 206, 128)
LANTERN, CAP = (255, 196, 108), (60, 40, 30)
FIRE = [(255, 150, 60), (255, 190, 80), (240, 100, 40)]
STONE = [(140, 136, 128), (124, 120, 114), (156, 150, 142), (110, 106, 100)]
WATER = [(110, 170, 200), (130, 186, 214)]
HOTWATER = [(150, 200, 220), (170, 214, 230)]
RED, RED2 = (196, 52, 40), (172, 40, 34)
NAVY, NAVY2 = (44, 60, 98), (36, 50, 84)
WHITE = (238, 236, 232)
PINE = [(54, 96, 62), (64, 108, 66), (46, 84, 56)]
MAPLE = [(204, 72, 42), (226, 118, 50), (236, 158, 64)]
SAKURA = [(244, 186, 200), (236, 168, 186), (250, 206, 216)]
TRUNK = (96, 70, 52)
STRAW, STRAW2 = (204, 176, 108), (186, 156, 92)
BAMBOO = [(120, 160, 80), (100, 140, 64)]
SOIL, SOIL2 = (110, 84, 60), (96, 72, 52)
GOODS = [(220, 80, 70), (240, 200, 130), (120, 170, 210), (250, 240, 232), (160, 110, 180), (236, 150, 60)]


class B:
    def __init__(self, seed=1):
        self.m = {}
        self.rng = random.Random(seed)

    # ------------------------------------------------------------ 基本
    def put(self, x, y, z, c):
        if z >= 0:   # 地面より下だけは作らない（x・y の負は done() で詰める）
            self.m[(int(x), int(y), int(z))] = c

    def get(self, x, y, z):
        return self.m.get((x, y, z))

    def box(self, x0, x1, y0, y1, z0, z1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    self.put(x, y, z, c(x, y, z) if callable(c) else c)

    def pick(self, cs):
        return self.rng.choice(cs) if isinstance(cs, list) else cs

    def cyl(self, cx, cy, r, z0, z1, c, hollow=False):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            for y in range(int(cy - r - 1), int(cy + r + 2)):
                d = math.hypot(x - cx, y - cy)
                if d <= r and (not hollow or d > r - 1.2):
                    for z in range(z0, z1 + 1):
                        self.put(x, y, z, c(x, y, z) if callable(c) else self.pick(c))

    def ball(self, cx, cy, cz, rx, ry, rz, c, keep=0.85):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            for y in range(int(cy - ry), int(cy + ry) + 1):
                for z in range(int(cz - rz), int(cz + rz) + 1):
                    if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2 <= 1 and self.rng.random() < keep:
                        self.put(x, y, z, self.pick(c))

    # ------------------------------------------------------------ 壁・窓
    def walls(self, x0, x1, y0, y1, z0, z1, c, posts=8):
        """四方の壁（柱は角と posts ごと）"""
        for z in range(z0, z1 + 1):
            for x in range(x0, x1 + 1):
                for y in (y0, y1):
                    self.put(x, y, z, POST if (x - x0) % posts == 0 or x == x1 else (c(x, y, z) if callable(c) else c))
            for y in range(y0, y1 + 1):
                for x in (x0, x1):
                    self.put(x, y, z, POST if (y - y0) % posts == 0 or y == y1 else (c(x, y, z) if callable(c) else c))

    def window(self, x0, x1, y, z0, z1, step=3, lit=SHOJI):
        for x in range(x0, x1 + 1):
            for z in range(z0, z1 + 1):
                edge = x in (x0, x1) or z in (z0, z1)
                lat = (x - x0) % step == 0 or (z - z0) % step == 0
                self.put(x, y, z, POST if edge else (LATTICE if lat else lit))

    def koshi(self, x0, x1, y, z0, z1):
        """町家の格子（縦の細い桟）"""
        for x in range(x0, x1 + 1):
            for z in range(z0, z1 + 1):
                self.put(x, y, z, DARKWOOD if x % 2 == 0 else (ROOM if z > z0 + 2 else PLANK2))
            self.put(x, y - 1, z1, POST)

    def noren(self, x0, x1, y, z0, z1, c=NAVY, mark=WHITE):
        mid = (x0 + x1) // 2
        for x in range(x0, x1 + 1):
            if (x - x0) % 5 == 4:
                continue
            for z in range(z0, z1 + 1):
                self.put(x, y, z, mark if abs(x - mid) <= 1 and abs(z - (z0 + z1) // 2) <= 1 else c)
        self.box(x0 - 1, x1 + 1, y, y, z1 + 1, z1 + 1, POST)

    def lantern(self, x, y, z, c=LANTERN):
        self.box(x, x + 1, y, y + 1, z, z + 2, c)
        self.box(x, x + 1, y, y + 1, z + 3, z + 3, CAP)
        self.box(x, x + 1, y, y + 1, z - 1, z - 1, CAP)

    def red_lantern(self, x, y, z):
        self.box(x, x + 1, y, y + 1, z, z + 2, (230, 70, 50))
        self.put(x, y, z + 1, (255, 180, 90))
        self.box(x, x + 1, y, y + 1, z + 3, z + 3, (40, 30, 26))

    # ------------------------------------------------------------ 屋根
    def gable(self, x0, x1, y0, y1, z0, rise=0.8, c=(TILE, TILE2), ridge=RIDGE, walls=(), wallc=PLANK2):
        """切妻：棟は x に沿う（正面に軒）"""
        ymid = (y0 + y1) / 2
        for y in range(y0, y1 + 1):
            h = int(min(y - y0, y1 - y) * rise)
            for x in range(x0, x1 + 1):
                col = ridge if abs(y - ymid) < 1 or x in (x0, x1) else (c[0] if h % 2 else c[1])   # 瓦の段
                self.put(x, y, z0 + h, col)
                self.put(x, y, z0 + h - 1, c[1])
            for wx in walls:
                for z in range(z0 - 1, z0 + h - 1):
                    self.put(wx, y, z, wallc)

    def hip(self, x0, x1, y0, y1, z0, c=(TILE, TILE2), ridge=RIDGE, step=1):
        """寄棟・宝形：四方から上へ縮める（縦横が同じなら宝形）。いちばん上の高さを返す"""
        k = 0
        z = z0
        while x0 + k <= x1 - k and y0 + k <= y1 - k:
            a0, a1, b0, b1 = x0 + k, x1 - k, y0 + k, y1 - k
            last = a0 + 1 > a1 - 1 or b0 + 1 > b1 - 1
            for x in range(a0, a1 + 1):
                for y in range(b0, b1 + 1):
                    if last or x in (a0, a1) or y in (b0, b1):
                        corner = x in (a0, a1) and y in (b0, b1)
                        self.put(x, y, z, ridge if corner or last else (c[0] if k % 2 else c[1]))
                        self.put(x, y, z - 1, c[1])
            k += 1
            z += step
        return z

    def shed(self, x0, x1, y0, y1, z0, drop=0.5, c=(TILE, TILE2)):
        """片流れのひさし：奥 (y1) が高く、手前 (y0) へ下がる"""
        for y in range(y0, y1 + 1):
            z = z0 + int((y - y0) * drop)
            for x in range(x0, x1 + 1):
                self.put(x, y, z, c[0] if (z - z0) % 2 else c[1])

    # ------------------------------------------------------------ 植物・小物
    def pine(self, x, y, z=0, h=26, r=7):
        for k in range(h):
            self.put(x + int(1.5 * math.sin(k / 5)), y, z + k, TRUNK)
        for (dz, dx, rr) in ((h - 2, 0, r), (h - 8, -r // 2 - 1, r - 2), (h - 13, r // 2 + 1, r - 3)):
            self.ball(x + dx, y, z + dz, rr, rr * 0.8, max(2, rr * 0.35), PINE, 0.9)

    def tree(self, x, y, z=0, h=18, r=8, leaves=MAPLE):
        for k in range(h):
            self.box(x, x + 1, y, y + 1, z + k, z + k, TRUNK)
        self.ball(x, y, z + h + r * 0.4, r, r, r * 0.8, leaves, 0.85)

    def stone_lantern(self, x, y, z=0):
        self.box(x - 2, x + 2, y - 2, y + 2, z, z, STONE[1])
        self.box(x - 1, x + 1, y - 1, y + 1, z + 1, z + 6, STONE[0])
        self.box(x - 2, x + 2, y - 2, y + 2, z + 7, z + 7, STONE[2])
        self.box(x - 1, x + 1, y - 1, y + 1, z + 8, z + 9, STONE[0])
        self.put(x, y - 1, z + 8, LANTERN)
        self.put(x, y - 2, z + 9, LANTERN)
        self.box(x - 3, x + 3, y - 3, y + 3, z + 10, z + 10, STONE[1])
        self.box(x - 1, x + 1, y - 1, y + 1, z + 11, z + 11, STONE[1])
        self.put(x, y, z + 12, STONE[2])

    def rocks(self, x0, x1, y0, y1, z=0, n=12):
        for _ in range(n):
            rx, ry = self.rng.randint(x0, x1), self.rng.randint(y0, y1)
            r = self.rng.uniform(1.5, 3.2)
            self.ball(rx, ry, z + 1, r, r, r * 0.7, STONE, 1.0)

    def fence(self, x0, x1, y, z=0, h=8, c=BAMBOO):
        for x in range(x0, x1 + 1):
            for k in range(h):
                if x % 3 == 0 or k in (2, h - 2):
                    self.put(x, y, z + k, self.pick(c))

    def floor(self, x0, x1, y0, y1, z, c):
        self.box(x0, x1, y0, y1, z, z, c)

    def done(self):
        """負の座標を出さないように詰めて返す"""
        if not self.m:
            return self.m
        mx = min(k[0] for k in self.m)
        my = min(k[1] for k in self.m)
        mz = min(k[2] for k in self.m)
        return {(x - mx, y - my, z - mz): c for (x, y, z), c in self.m.items()}


def plank(x, y, z):
    return PLANK if (z // 2) % 2 else PLANK2


def plaster(x, y, z):
    return PLASTER if z % 11 else PLASTER2
