"""仮のドット絵を作るスクリプト。

本番の絵ができるまでのつなぎ。1マス = 1ピクセルの小さな絵を作り、
Godot 側で 3 倍に拡大して（ぼかさずに）表示する。

使い方:  python tools/make_placeholder_sprites.py
出力先:  art/placeholder/*.png
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "art" / "placeholder"

PALETTE = {
    ".": None,
    "k": (43, 29, 22),      # 輪郭
    "s": (242, 200, 160),   # 肌
    "h": (58, 42, 34),      # 髪
    "w": (244, 239, 230),   # 白
    "r": (200, 70, 60),     # 朱
    "b": (79, 127, 184),    # 青
    "n": (46, 62, 102),     # 紺
    "g": (91, 138, 74),     # 緑
    "y": (232, 195, 90),    # 黄
    "o": (160, 100, 60),    # 茶
    "d": (107, 70, 48),     # こげ茶
    "t": (216, 185, 138),   # 薄茶
    "p": (232, 154, 160),   # 桃
    "m": (232, 168, 144),   # サルの顔
    "G": (150, 140, 128),   # 灰
    "D": (70, 62, 58),      # 濃い灰
    "B": (74, 50, 38),      # クマ
    "c": (124, 196, 224),   # 湯
    "C": (74, 156, 196),    # 深い湯
    # 髪と肌のバリエーション（従業員ごとの見た目）
    "a": (138, 90, 58),     # 栗色
    "u": (216, 176, 96),    # 金色
    "x": (36, 34, 44),      # 黒
    "q": (176, 172, 168),   # 白髪
    "v": (160, 68, 44),     # 赤茶
    "z": (216, 120, 144),   # 桃色
    "e": (58, 74, 122),     # 紺色
    "S": (217, 167, 122),   # 日焼けした肌
}

# ---------------------------------------------------------------- 人

PERSON = [
    "...kkkk...",
    "..khhhhk..",
    ".khhhhhhk.",
    ".khsssshk.",
    ".kskssksk.",
    ".kssssssk.",
    "..kssssk..",
    ".kXXwwXXk.",
    "kXXXwwXXXk",
    "kXXYYYYXXk",
    "ksXXXXXXsk",
    ".kXXXXXXk.",
    ".kXXXXXXk.",
    ".kXXXXXXk.",
    "..kk..kk..",
    "..kk..kk..",
]
LEGS_STEP = ["...kkkk...", "...k..k..."]

HEADWEAR = {
    "band": {2: ".kwwwwwwk."},                                  # はちまき
    "cook": {0: "...kkkk...", 1: "..kwwwwk..", 2: ".kwwwwwwk."},  # 白い帽子
    "beret": {0: "..kkkkk...", 1: ".krrrrrk..", 2: ".khhhhhhk."},  # ベレー帽
}

PEOPLE = {
    # 従業員
    "staff_desk": {"X": "r", "Y": "y"},
    "staff_bath": {"X": "b", "Y": "w", "hat": "band"},
    "staff_cook": {"X": "w", "Y": "G", "hat": "cook"},
    # 客
    "guest_yukata": {"X": "n", "Y": "p"},
    "guest_yukata2": {"X": "p", "Y": "n"},
    "guest_painter": {"X": "g", "Y": "y", "hat": "beret"},
}

# ---------------------------------------------------------------- 動物

ANIMALS = {
    "monkey": [
        "..dddddd..",
        ".dddddddd.",
        "ddmmmmmmdd",
        "dmkmmmmkmd",
        "dmmmmmmmmd",
        ".dmmkkmmd.",
        "..dddddd..",
        ".dddddddd.",
        "dd.dddd.dd",
        "...d..d...",
    ],
    "boar": [
        "...dddddddd...",
        ".dddddddddddd.",
        "ddddddddddddkd",
        "dddddddddddddt",
        "ddddddddddddtt",
        ".dddddddddddt.",
        "..dd..dd.dd...",
        "..kk..kk.kk...",
    ],
    "tanuki": [
        ".d......d.",
        ".dd....dd.",
        ".dGGGGGGd.",
        "dGGGGGGGGd",
        "dDDGGGGDDd",
        "dDkDGGDkDd",
        "dGGGkkGGGd",
        ".dGGGGGGd.",
        "..dGGGGd..",
        "...dddd...",
    ],
    "bear": [
        ".BB......BB.",
        "BBBB....BBBB",
        "BBBBBBBBBBBB",
        "BBBBBBBBBBBB",
        "BBkBBBBBBkBB",
        "BBBBttttBBBB",
        ".BBBtkktBBB.",
        "..BBBttBBB..",
        ".BBBBBBBBBB.",
        "BBBBBBBBBBBB",
        "BBB.BBBB.BBB",
        "BB...BB...BB",
    ],
}


# ---------------------------------------------------------------- 従業員（頭と体を重ねる）
# 体（役割ごと）と頭（従業員ごと）を別の画像にして、Godot 側で重ねて表示する。
# 帽子や装備も同じように重ねられる。

HEAD_STYLES = {
    "short": [
        "...kkkk...",
        "..khhhhk..",
        ".khhhhhhk.",
        ".khsssshk.",
        ".kskssksk.",
        ".kssssssk.",
        "..kssssk..",
    ],
    "long": [
        "...kkkk...",
        "..khhhhk..",
        ".khhhhhhk.",
        "khhsssshhk",
        "khsksskshk",
        "khsssssshk",
        "kh.kssk.hk",
    ],
    "bun": [
        "...khhk...",
        "..khhhhk..",
        ".khhhhhhk.",
        ".khsssshk.",
        ".kskssksk.",
        ".kssssssk.",
        "..kssssk..",
    ],
    "spiky": [
        ".k.k.kk.k.",
        ".khkhhkhk.",
        ".khhhhhhk.",
        ".khsssshk.",
        ".kskssksk.",
        ".kssssssk.",
        "..kssssk..",
    ],
    "elder": [
        "...kkkk...",
        "..khhhhk..",
        ".khssssh k".replace(" ", ""),
        ".kssssssk.",
        ".kskssksk.",
        ".khhhhhhk.",
        "..khhhhk..",
    ],
    "bob": [
        "..kkkkkk..",
        ".khhhhhhk.",
        "khhhhhhhhk",
        "khsssssshk",
        "khksskskhk",
        "khsssssshk",
        ".k.kssk.k.",
    ],
}

BODY = [
    "..........",
    "..........",
    "..........",
    "..........",
    "..........",
    "..........",
    "..kssssk..",
    ".kXXwwXXk.",
    "kXXXwwXXXk",
    "kXXYYYYXXk",
    "ksXXXXXXsk",
    ".kXXXXXXk.",
    ".kXXXXXXk.",
    ".kXXXXXXk.",
    "..kk..kk..",
    "..kk..kk..",
]

ROLE_BODY = {
    "desk": {"X": "r", "Y": "y"},
    "bath": {"X": "b", "Y": "w"},
    "cook": {"X": "w", "Y": "G"},
}

HATS = {
    "band": ["..........", "..........", ".kwwwwwwk.", "..........", "..........", "..........", ".........."],
    "cook": ["...kkkk...", "..kwwwwk..", ".kwwwwwwk.", "..........", "..........", "..........", ".........."],
}

# 名前（ローマ字）→ 髪型・髪の色・肌
STAFF_LOOKS = {
    "yuzu": ("long", "a", "s"),
    "kohaku": ("short", "u", "s"),
    "suzu": ("bun", "x", "s"),
    "hana": ("long", "v", "s"),
    "sora": ("spiky", "x", "S"),
    "momo": ("bun", "z", "s"),
    "rin": ("long", "x", "s"),
    "taro": ("short", "a", "s"),
    "gen": ("elder", "q", "S"),
    "ume": ("bun", "q", "s"),
    "kiku": ("bob", "e", "s"),
    "pon": ("spiky", "a", "S"),
    "nagi": ("bob", "x", "s"),
    "chiyo": ("bun", "v", "s"),
}


def make_staff_parts():
    for role, colors in ROLE_BODY.items():
        stand = from_rows(BODY, colors)
        walk = from_rows(BODY[:-2] + LEGS_STEP, colors)
        sheet = Image.new("RGBA", (20, 16), (0, 0, 0, 0))
        sheet.paste(stand, (0, 0))
        sheet.paste(walk, (10, 0))
        sheet.save(OUT / f"body_{role}.png")
    for name, (style, hair, skin) in STAFF_LOOKS.items():
        from_rows(HEAD_STYLES[style], {"h": hair, "s": skin}).save(OUT / f"head_{name}.png")
    for name, rows in HATS.items():
        from_rows(rows).save(OUT / f"hat_{name}.png")


# ---------------------------------------------------------------- 装備（体の上に重ねる 10x16）

EQUIP_PIXELS = {
    "tenugui": {"w": [(6, 7), (7, 7), (7, 8), (8, 8), (8, 9), (8, 10)]},
    "happi": {"n": [(1, 8), (1, 9), (1, 10), (2, 11), (2, 12), (2, 13), (8, 8), (8, 9), (8, 10), (7, 11), (7, 12), (7, 13)],
              "w": [(2, 12), (7, 12)]},
    "geta": {"o": [(2, 14), (3, 14), (6, 14), (7, 14)], "d": [(2, 15), (3, 15), (6, 15), (7, 15)]},
    "apron": {"w": [(x, y) for x in range(3, 7) for y in range(10, 14)], "G": [(3, 10), (6, 10)]},
    "omamori": {"r": [(6, 9), (7, 9), (6, 10), (7, 10)], "y": [(6, 8)]},
    "yudama": {"y": [(8, 0), (9, 1), (8, 1), (7, 1), (8, 2)], "w": [(8, 1)]},
}


def make_equipment():
    for name, pixels in EQUIP_PIXELS.items():
        img = Image.new("RGBA", (10, 16), (0, 0, 0, 0))
        for ch, pts in pixels.items():
            for (x, y) in pts:
                img.putpixel((x, y), PALETTE[ch] + (255,))
        img.save(OUT / f"equip_{name}.png")


def from_rows(rows, swap=None):
    swap = swap or {}
    h, w = len(rows), max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            ch = swap.get(ch, ch)
            color = PALETTE.get(ch)
            if color:
                img.putpixel((x, y), color + (255,))
    return img


def make_person(name, spec):
    rows = list(PERSON)
    for i, row in HEADWEAR.get(spec.get("hat"), {}).items():
        rows[i] = row
    swap = {"X": spec["X"], "Y": spec["Y"]}
    stand = from_rows(rows, swap)
    walk = from_rows(rows[:-2] + LEGS_STEP, swap)
    # 2コマを横に並べた1枚の画像（Godot の hframes=2 で使う）
    sheet = Image.new("RGBA", (stand.width * 2, stand.height), (0, 0, 0, 0))
    sheet.paste(stand, (0, 0))
    sheet.paste(walk, (stand.width, 0))
    sheet.save(OUT / f"{name}.png")


def make_inn():
    """木造の小さな温泉宿（56x40）"""
    img = Image.new("RGBA", (56, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k, wood, dark, roof = PALETTE["k"], PALETTE["o"], PALETTE["d"], PALETTE["D"]
    # 屋根
    d.polygon([(2, 14), (28, 2), (53, 14)], fill=roof, outline=k)
    d.line([(0, 15), (55, 15)], fill=k, width=2)
    # 壁と柱
    d.rectangle([5, 16, 50, 38], fill=wood, outline=k)
    for x in (5, 18, 37, 50):
        d.line([(x, 16), (x, 38)], fill=dark)
    # 窓（障子）
    for x0 in (8, 40):
        d.rectangle([x0, 20, x0 + 7, 27], fill=PALETTE["w"], outline=k)
        d.line([(x0 + 4, 20), (x0 + 4, 27)], fill=PALETTE["t"])
        d.line([(x0, 24), (x0 + 7, 24)], fill=PALETTE["t"])
    # 入口とのれん
    d.rectangle([21, 22, 34, 38], fill=dark, outline=k)
    d.rectangle([21, 22, 34, 28], fill=PALETTE["r"])
    d.line([(27, 22), (27, 28)], fill=PALETTE["k"])
    d.line([(24, 25), (24, 26)], fill=PALETTE["w"])  # ♨ の湯気っぽい白
    d.line([(31, 25), (31, 26)], fill=PALETTE["w"])
    # ちょうちん
    d.rectangle([16, 17, 17, 20], fill=PALETTE["r"])
    d.rectangle([38, 17, 39, 20], fill=PALETTE["r"])
    # 地面
    d.line([(0, 39), (55, 39)], fill=k)
    img.save(OUT / "inn.png")


def make_tub():
    """木の湯船（22x8）"""
    img = Image.new("RGBA", (22, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 1, 21, 7], radius=2, fill=PALETTE["o"], outline=PALETTE["k"])
    d.rectangle([2, 2, 19, 4], fill=PALETTE["c"])
    d.line([(3, 3), (18, 3)], fill=PALETTE["C"])
    img.save(OUT / "tub.png")


def make_steam():
    """湯気（3コマ、各 8x10）"""
    frames = [
        [(2, 8), (3, 6), (2, 4), (3, 2)],
        [(3, 8), (2, 6), (3, 4), (4, 2)],
        [(4, 8), (3, 6), (4, 4), (3, 1)],
    ]
    sheet = Image.new("RGBA", (24, 10), (0, 0, 0, 0))
    for i, pts in enumerate(frames):
        for (x, y) in pts:
            for dx in (0, 1):
                sheet.putpixel((i * 8 + x + dx, y), (255, 255, 255, 170))
                sheet.putpixel((i * 8 + x + dx + 2, y + 1), (255, 255, 255, 110))
    sheet.save(OUT / "steam.png")


def make_drill():
    """採掘やぐら（16x30）"""
    img = Image.new("RGBA", (16, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k, wood = PALETTE["k"], PALETTE["d"]
    d.line([(2, 29), (7, 1)], fill=wood, width=2)
    d.line([(13, 29), (8, 1)], fill=wood, width=2)
    for y in (8, 15, 22):
        d.line([(4, y), (11, y)], fill=PALETTE["o"])
    d.rectangle([5, 0, 10, 2], fill=k)
    d.line([(7, 3), (7, 20)], fill=PALETTE["G"])
    d.rectangle([5, 20, 9, 24], fill=PALETTE["G"], outline=k)
    d.rectangle([0, 27, 15, 29], fill=PALETTE["o"], outline=k)
    img.save(OUT / "drill.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in PEOPLE.items():
        make_person(name, spec)
    for name, rows in ANIMALS.items():
        from_rows(rows).save(OUT / f"{name}.png")
    make_inn()
    make_tub()
    make_steam()
    make_drill()
    make_staff_parts()
    make_equipment()
    print("書き出し先:", OUT)


if __name__ == "__main__":
    main()
