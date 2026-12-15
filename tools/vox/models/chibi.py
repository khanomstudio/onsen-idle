"""二頭身の人物（従業員・客）のボクセルを作る → art/vox/chibi/<名前>.vox

体の型は1つ。髪型・髪の色・着物の色・帯・小物を SPECS で変える。正面は -y 向き。
焼き出し（正面・左右の横向き・湯につかった絵）は tools/vox/make_chibi.py
使い方:  python3 tools/vox/models/chibi.py [名前 ...]
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools" / "vox"))
from voxlib import write_vox  # noqa: E402

SKIN, SKIN_SH = (246, 214, 184), (232, 192, 162)
EYE, BLUSH, MOUTH = (44, 32, 30), (240, 160, 150), (190, 96, 90)
GETA, STRAP = (168, 126, 84), (180, 50, 40)
WHITE = (244, 240, 230)

# 髪型：short / spiky / bun / long / twin / bald_bun。kimono=着物、obi=帯、hat=小物
SPECS = {
    "taro": dict(hair="spiky", hc=(120, 78, 48), kimono=(48, 54, 84), obi=(214, 190, 120), hat="hachimaki"),
    "akane": dict(hair="bun", hc=(70, 40, 34), kimono=(196, 70, 58), obi=(240, 210, 120)),
    "guest_father": dict(hair="short", hc=(40, 36, 36), kimono=(58, 76, 120), obi=(60, 50, 44)),
    "guest_tourist": dict(hair="short", hc=(90, 60, 40), kimono=(214, 206, 180), obi=(90, 120, 160), hat="camera"),
    "guest_toji": dict(hair="short", hc=(150, 146, 140), kimono=(150, 150, 140), obi=(90, 80, 70), hat="towel"),
    "guest_woman": dict(hair="bun", hc=(50, 34, 30), kimono=(226, 150, 170), obi=(150, 60, 90)),
    "guest_child": dict(hair="short", hc=(60, 42, 36), kimono=(236, 150, 70), obi=(200, 60, 50), small=True),
    "guest_dad": dict(hair="short", hc=(56, 46, 40), kimono=(76, 120, 84), obi=(50, 60, 50)),
    "guest_mom": dict(hair="long", hc=(64, 40, 36), kimono=(140, 108, 170), obi=(230, 200, 220)),
    "guest_girl": dict(hair="twin", hc=(80, 50, 36), kimono=(240, 204, 90), obi=(220, 90, 110), small=True),
    "guest_granny": dict(hair="bald_bun", hc=(226, 224, 220), kimono=(132, 98, 76), obi=(80, 60, 50)),
    "guest_traveler": dict(hair="short", hc=(50, 40, 36), kimono=(190, 170, 130), obi=(110, 80, 60), hat="kasa"),
    # 町の人（3D の町を歩いて、普請の施設へ行く。客とは別の人）
    "town_merchant": dict(hair="short", hc=(44, 38, 36), kimono=(70, 90, 110), obi=(200, 180, 120), hat="hachimaki"),
    "town_musume": dict(hair="bun", hc=(40, 30, 28), kimono=(220, 90, 80), obi=(250, 220, 140)),
    "town_monk": dict(hair="bald_bun", hc=(200, 180, 160), kimono=(60, 56, 52), obi=(180, 140, 60)),
    "town_hikyaku": dict(hair="spiky", hc=(36, 30, 28), kimono=(240, 236, 226), obi=(60, 80, 140), hat="hachimaki"),
    "town_farmer": dict(hair="short", hc=(70, 52, 40), kimono=(150, 120, 80), obi=(90, 70, 50), hat="kasa"),
    "town_kid": dict(hair="twin", hc=(50, 36, 30), kimono=(120, 190, 210), obi=(240, 120, 140), small=True),
    "town_obasan": dict(hair="bun", hc=(120, 110, 104), kimono=(90, 120, 90), obi=(200, 170, 120)),
    "town_ronin": dict(hair="long", hc=(30, 28, 30), kimono=(60, 50, 80), obi=(140, 40, 40)),
}


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def build(spec, side=False):
    """side=True：横向き用。横の髪を後ろ半分だけにし、横顔の目と頬を付ける"""
    M = {}
    small = spec.get("small", False)
    hc, kim, obi = spec["hc"], spec["kimono"], spec["obi"]

    def put(x, y, z, c):
        M[(x, y, z)] = c

    def box(x0, x1, y0, y1, z0, z1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                for z in range(z0, z1 + 1):
                    put(x, y, z, c)

    body_top = 7 if small else 9
    # 下駄と足
    for fx in (3, 7):
        box(fx, fx + 1, 3, 6, 0, 0, GETA)
        box(fx, fx + 1, 3, 3, 1, 1, STRAP)
        box(fx, fx + 1, 4, 5, 1, 1, SKIN)
    # 体（着物）：裾は少し広がる
    for z in range(2, body_top + 1):
        flare = 1 if z <= 3 else 0
        box(3 - flare, 8 + flare, 3, 7, z, z, kim)
    box(3, 8, 3, 7, body_top - 3, body_top - 2, obi)                 # 帯
    for z in range(body_top - 1, body_top + 1):                      # 襟の合わせ
        put(5, 2 + 1, z, WHITE)
        put(6, 3, z, SKIN if z == body_top else WHITE)
    put(5, 3, body_top, SKIN)
    # 袖と手
    for sx in (1, 9):
        box(sx, sx + 1, 3, 7, body_top - 3, body_top, shade(kim, 0.92))
        box(sx, sx + 1, 4, 5, body_top - 4, body_top - 4, SKIN)
    # 頭（大きく）
    hz = body_top + 1
    box(0, 11, 0, 9, hz, hz + 10, SKIN)
    # 顔：目・頬・口（正面 y=0）
    for ex in (3, 8):
        box(ex, ex, 0, 0, hz + 3, hz + 4, EYE)
        put(ex, 0, hz + 5, (255, 255, 255)) if False else None
    put(2, 0, hz + 2, BLUSH)
    put(9, 0, hz + 2, BLUSH)
    put(5, 0, hz + 1, MOUTH)
    put(6, 0, hz + 1, MOUTH)
    if side:   # 横顔：前寄りに目と頬
        for x in (0, 11):
            box(x, x, 1, 1, hz + 3, hz + 4, EYE)
            put(x, 2, hz + 2, BLUSH)
    # 髪
    hair = spec["hair"]
    top = hz + 10
    if hair != "bald_bun":
        box(0, 11, 0, 9, top - 1, top + 1, hc)                       # 頭のてっぺん
        box(0, 11, 6, 9, hz + 2, top, hc)                            # 後ろ
        y_side = 5 if side else 1
        box(0, 0, y_side, 9, hz + 4, top, hc)                        # 横
        box(11, 11, y_side, 9, hz + 4, top, hc)
        if side:
            box(0, 0, 1, 4, top - 2, top, hc)
            box(11, 11, 1, 4, top - 2, top, hc)
        for x in range(0, 12):                                       # 前髪（ぎざぎざ）
            drop = 2 if x % 3 == 1 else 1
            box(x, x, 0, 0, top - drop - 1, top, hc)
    if hair == "spiky":
        for x, y in ((1, 2), (4, 1), (7, 3), (10, 2), (3, 6), (8, 7), (5, 4)):
            box(x, x + 1, y, y + 1, top + 2, top + 3, hc)
            put(x, y, top + 4, hc)
    elif hair == "bun" or hair == "bald_bun":
        if hair == "bald_bun":
            box(0, 11, 2, 9, top - 1, top + 1, hc)
            box(0, 11, 6, 9, hz + 3, top, hc)
        box(4, 7, 4, 7, top + 2, top + 4, hc)
        box(4, 7, 3, 3, top + 2, top + 2, (200, 70, 60))             # かんざし
    elif hair == "long":
        box(0, 11, 8, 10, hz - 5, top, hc)
        box(0, 1, 2, 9, hz - 2, hz + 4, hc)
        box(10, 11, 2, 9, hz - 2, hz + 4, hc)
    elif hair == "twin":
        for tx in (-2, 12):
            box(tx, tx + 1, 4, 6, hz - 2, top - 2, hc)
    # 小物
    hat = spec.get("hat")
    if hat == "hachimaki":
        box(-1, 12, -1, 10, top - 3, top - 2, WHITE)
        box(1, 2, 10, 11, top - 4, top - 3, WHITE)
    elif hat == "towel":
        box(2, 9, 2, 7, top + 2, top + 3, WHITE)
    elif hat == "kasa":
        for r in range(0, 9):
            for x in range(6 - r, 6 + r):
                for y in range(5 - r, 5 + r):
                    if (x - 5.5) ** 2 + (y - 4.5) ** 2 <= r * r:
                        put(x, y, top + 9 - r, (206, 176, 112) if r % 2 else (186, 156, 96))
    elif hat == "camera":
        box(5, 8, 1, 2, body_top - 2, body_top - 1, (40, 40, 44))
        put(6, 0, body_top - 1, (120, 140, 170))
    # 座標を 0 以上へ
    mx = min(k[0] for k in M)
    my = min(k[1] for k in M)
    return {(x - mx, y - my, z): c for (x, y, z), c in M.items()}


def main():
    names = sys.argv[1:] or list(SPECS)
    for n in names:
        write_vox(ROOT / "art" / "vox" / "chibi" / f"{n}.vox", build(SPECS[n]))
        write_vox(ROOT / "art" / "vox" / "chibi" / f"{n}_side.vox", build(SPECS[n], side=True))
    print(len(names), "chibi")


if __name__ == "__main__":
    main()
