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
    "P": (150, 110, 170),   # 藤色
    "O": (220, 130, 50),    # 橙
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

# 横向き（右を向いて歩く）。左へ歩くときは Godot 側で左右反転する。
# 人の絵は3コマ：0 = 正面で立つ、1・2 = 横向きで歩く
PERSON_SIDE = [
    "...kkkk...",
    "..khhhhk..",
    ".khhhhhhk.",
    ".khhhsssk.",
    ".khhssksk.",
    ".khsssssk.",
    "..kssssk..",
    "..kXXwXk..",
    ".kXXXwXXk.",
    ".kXYYYYXk.",
    ".kXXXsXXk.",
    ".kXXXXXXk.",
    "..kXXXXk..",
    "..kXXXXk..",
]
LEGS_SIDE = [
    ["..kk..kk..", ".kk....kk."],   # 足を前後に開く
    ["...kkkk...", "....kk...."],   # 足をそろえる
]

HEADWEAR = {
    "band": {2: ".kwwwwwwk."},                                  # はちまき
    "cook": {0: "...kkkk...", 1: "..kwwwwk..", 2: ".kwwwwwwk."},  # 白い帽子
    "beret": {0: "..kkkkk...", 1: ".krrrrrk..", 2: ".khhhhhhk."},  # ベレー帽
    "towel": {0: "...wwww...", 1: "..wwwwww..", 2: ".kqqqqqqk."},  # 頭に手ぬぐい（白髪）
    "flag": {0: "...kkkk...", 1: "..kyyyyk..", 2: ".khhhhhhk."},   # 添乗員の帽子
    # 名物客
    "kabuto": {0: "u.kkkk..u.", 1: ".uDDDDDu..", 2: ".kDDDDDDk."},  # かぶと（金の角）
    "hood": {0: "...kkkk...", 1: "..kxxxxk..", 2: ".kxxxxxxk.", 3: ".kxsssxxk."},  # 忍びの頭巾
    "bald": {0: "...kkkk...", 1: "..kssssk..", 2: ".kssssssk."},  # 坊主頭（茶人）
    "kasa": {0: "..yyyyyy..", 1: ".yyyyyyyy.", 2: ".khhhhhhk."},  # 笠
    "chonmage": {0: "....kk....", 1: "..khhhhk..", 2: ".khhhhhhk."},  # ちょんまげ
    "tophat": {0: "..xxxxxx..", 1: "..xxxxxx..", 2: "xxxxxxxxxx"},  # 山高帽
    "cap": {0: "...kkkk...", 1: "..kzzzzk..", 2: ".kzzzzzzzk"},  # キャップ
    "glasses": {4: ".kGkGGkGk."},  # めがね
    "visor": {3: ".kcccccck.", 4: ".kcccccck."},  # バイザー
    "helmet": {0: "..wwwwww..", 1: ".wccccccw.", 2: "wccccccccw", 3: "wcssssscw.", 4: "wskssksw.."},  # 宇宙のヘルメット
    "antenna": {0: "k..kk..k..", 1: ".k.kk.k...", 2: ".kgggggk.."},  # 宇宙人の触角
    "captain": {0: "..nnnnnn..", 1: ".nnuunnnn.", 2: ".khhhhhhk."},  # 船長帽
    "cloak": {0: "...PPPP...", 1: "..PPPPPP..", 2: ".PPPPPPPP."},  # 旅人のフード
}

PEOPLE = {
    # 従業員
    "staff_desk": {"X": "r", "Y": "y"},
    "staff_bath": {"X": "b", "Y": "w", "hat": "band"},
    "staff_cook": {"X": "w", "Y": "G", "hat": "cook"},
    # 客
    "guest_yukata": {"X": "n", "Y": "p"},
    "guest_yukata2": {"X": "p", "Y": "n"},
    "guest_yukata3": {"X": "g", "Y": "w", "h": "x"},
    "guest_yukata4": {"X": "e", "Y": "y", "h": "u"},
    "guest_yukata5": {"X": "z", "Y": "w", "h": "a"},
    "guest_elder": {"X": "o", "Y": "t", "h": "q"},
    "guest_painter": {"X": "g", "Y": "y", "hat": "beret"},
    "guest_regular": {"X": "G", "Y": "n", "hat": "towel"},
    "guest_guide": {"X": "y", "Y": "r", "hat": "flag"},
    # 名物客（id は scripts/famous.gd）と元従業員
    "guest_f_bushou": {"X": "v", "Y": "u", "hat": "kabuto"},
    "guest_f_shinobi": {"X": "x", "Y": "D", "hat": "hood"},
    "guest_f_chajin": {"X": "o", "Y": "t", "hat": "bald"},
    "guest_f_eshi": {"X": "b", "Y": "w", "hat": "kasa"},
    "guest_f_hikyaku": {"X": "w", "Y": "r", "hat": "chonmage"},
    "guest_f_yakusha": {"X": "z", "Y": "x", "hat": "chonmage"},
    "guest_f_kisha": {"X": "G", "Y": "w", "hat": "tophat", "h": "u"},
    "guest_f_bungou": {"X": "D", "Y": "t", "hat": "glasses"},
    "guest_f_haishin": {"X": "O", "Y": "w", "hat": "cap", "h": "u"},
    "guest_f_gakusha": {"X": "w", "Y": "G", "hat": "glasses", "h": "q"},
    "guest_f_android": {"X": "G", "Y": "c", "hat": "visor", "h": "q"},
    "guest_f_hikoushi": {"X": "w", "Y": "O", "hat": "helmet"},
    "guest_f_uchujin": {"X": "g", "Y": "P", "hat": "antenna", "s": "g"},
    "guest_f_senchou": {"X": "n", "Y": "u", "hat": "captain"},
    "guest_f_tabibito": {"X": "P", "Y": "u", "hat": "cloak"},
    "guest_legend": {"X": "o", "Y": "t", "hat": "towel"},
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
    "nakai": {"X": "P", "Y": "w"},
    "banto": {"X": "d", "Y": "x"},
    "niwashi": {"X": "g", "Y": "o"},
    "farmer": {"X": "e", "Y": "t"},
    "fisher": {"X": "w", "Y": "b"},
    "digger": {"X": "O", "Y": "D"},
    "hunter": {"X": "o", "Y": "O"},
    "forager": {"X": "g", "Y": "t"},
    "guard": {"X": "x", "Y": "D"},
    "engineer": {"X": "G", "Y": "y"},
    "pr": {"X": "z", "Y": "w"},
    "se": {"X": "D", "Y": "c"},
    "okami": {"X": "e", "Y": "y"},
    "itacho": {"X": "w", "Y": "x"},
    "yumori": {"X": "e", "Y": "y"},
    "shihainin": {"X": "x", "Y": "r"},
    "matagi": {"X": "o", "Y": "t"},
    "gishi": {"X": "D", "Y": "y"},
    "ookami": {"X": "P", "Y": "y"},
    "houchougami": {"X": "w", "Y": "y"},
    "yunokami": {"X": "w", "Y": "b"},
    "oodanna": {"X": "x", "Y": "o"},
    "yamagami": {"X": "g", "Y": "t"},
    "jikuu": {"X": "e", "Y": "P"},
    "zashiki": {"X": "r", "Y": "x"},
    "ninja": {"X": "x", "Y": "D"},
    "onmyouji": {"X": "w", "Y": "P"},
    "bard": {"X": "g", "Y": "y"},
    "alchemist": {"X": "P", "Y": "y"},
    "robot": {"X": "G", "Y": "c"},
}

_E = ".........."
HATS = {
    "band": [_E, _E, ".kwwwwwwk.", _E, _E, _E, _E],
    "cook": ["...kkkk...", "..kwwwwk..", ".kwwwwwwk.", _E, _E, _E, _E],
    "straw": [_E, "..kttttk..", "kttttttttk", _E, _E, _E, _E],          # 麦わら帽子
    "helmet": ["...kkkk...", "..kyyyyk..", ".kyyyyyyk.", _E, _E, _E, _E],  # ヘルメット
    "cap": ["...kkkk...", "..kOOOOk..", ".kOOOOOOOk", _E, _E, _E, _E],      # 帽子
    "kasa": ["....kk....", "..kttttk..", "kttttttttk", _E, _E, _E, _E],     # 笠
    "goggles": [_E, _E, ".kcckkcck.", _E, _E, _E, _E],                     # ゴーグル
    "headset": [_E, "..kDDDDk..", _E, _E, "D........D", _E, _E],           # ヘッドセット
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


# 横向きの頭（髪が後ろ＝左、顔が右）
HEAD_SIDE = {
    "short": [
        "...kkkk...",
        "..khhhhk..",
        ".khhhhhhk.",
        ".khhhsssk.",
        ".khhssksk.",
        ".khsssssk.",
        "..kssssk..",
    ],
    "long": [
        "...kkkk...",
        "..khhhhk..",
        ".khhhhhhk.",
        "khhhhsssk.",
        "khhhssksk.",
        "khhsssssk.",
        "khh.kssk..",
    ],
    "bun": [
        "..khk.....",
        ".khhhhhk..",
        ".khhhhhhk.",
        ".khhhsssk.",
        ".khhssksk.",
        ".khsssssk.",
        "..kssssk..",
    ],
    "spiky": [
        ".k.k.k.k..",
        ".khkhkhhk.",
        ".khhhhhhk.",
        ".khhhsssk.",
        ".khhssksk.",
        ".khsssssk.",
        "..kssssk..",
    ],
    "elder": [
        "...kkkk...",
        "..kssssk..",
        ".khsssssk.",
        ".khhssssk.",
        ".khhssksk.",
        ".khhhhhhk.",
        "..khhhhk..",
    ],
    "bob": [
        "..kkkkk...",
        ".khhhhhhk.",
        "khhhhhhhk.",
        "khhhhsssk.",
        "khhhssksk.",
        "khhsssssk.",
        ".kk.kssk..",
    ],
}

BODY_SIDE = [".........."] * 6 + PERSON_SIDE[6:]


def _sheet(frames):
    """同じ大きさの絵を横に並べた1枚（Godot の hframes で使う）"""
    w, h = frames[0].width, frames[0].height
    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, (w * i, 0))
    return sheet


def make_staff_parts():
    # 体：0 = 正面、1・2 = 横向きで歩く
    for role, colors in ROLE_BODY.items():
        frames = [from_rows(BODY, colors)]
        for legs in LEGS_SIDE:
            frames.append(from_rows(BODY_SIDE + legs, colors))
        _sheet(frames).save(OUT / f"body_{role}.png")
    # 頭と帽子：0 = 正面、1 = 横向き
    for name, (style, hair, skin) in STAFF_LOOKS.items():
        swap = {"h": hair, "s": skin}
        _sheet([from_rows(HEAD_STYLES[style], swap), from_rows(HEAD_SIDE[style], swap)]).save(OUT / f"head_{name}.png")
    for name, rows in HATS.items():
        _sheet([from_rows(rows), from_rows(rows)]).save(OUT / f"hat_{name}.png")


# ---------------------------------------------------------------- 装備（体の上に重ねる 10x16）

EQUIP_PIXELS = {
    "tenugui": {"w": [(6, 7), (7, 7), (7, 8), (8, 8), (8, 9), (8, 10)]},
    "happi": {"n": [(1, 8), (1, 9), (1, 10), (2, 11), (2, 12), (2, 13), (8, 8), (8, 9), (8, 10), (7, 11), (7, 12), (7, 13)],
              "w": [(2, 12), (7, 12)]},
    "geta": {"o": [(2, 14), (3, 14), (6, 14), (7, 14)], "d": [(2, 15), (3, 15), (6, 15), (7, 15)]},
    "apron": {"w": [(x, y) for x in range(3, 7) for y in range(10, 14)], "G": [(3, 10), (6, 10)]},
    "omamori": {"r": [(6, 9), (7, 9), (6, 10), (7, 10)], "y": [(6, 8)]},
    "yudama": {"y": [(8, 0), (9, 1), (8, 1), (7, 1), (8, 2)], "w": [(8, 1)]},
    # 遠征の装備
    "bokutou": {"o": [(9, 6), (9, 7), (9, 8), (9, 9), (9, 10)], "d": [(9, 11), (9, 12)]},
    "tsuruhashi": {"G": [(7, 7), (8, 6), (9, 7)], "o": [(8, 7), (8, 8), (8, 9), (8, 10), (8, 11), (8, 12)]},
    "kusari": {"G": [(x, y) for x in range(2, 8) for y in range(8, 12) if (x + y) % 2 == 0], "D": [(x, y) for x in range(2, 8) for y in range(8, 12) if (x + y) % 2 == 1]},
}


# 横向きのときの装備。書いていないものは正面と同じ位置に描く
EQUIP_SIDE_PIXELS = {
    "tenugui": {"w": [(5, 7), (6, 7), (6, 8), (7, 8), (7, 9)]},
    "happi": {"n": [(2, 8), (2, 9), (2, 10), (2, 11), (3, 12), (3, 13), (7, 8), (7, 9), (7, 10), (7, 11), (6, 12), (6, 13)],
              "w": [(3, 12)]},
    "geta": {"o": [(2, 14), (3, 14), (7, 14), (8, 14)], "d": [(1, 15), (2, 15), (7, 15), (8, 15)]},
    "apron": {"w": [(x, y) for x in range(5, 8) for y in range(10, 14)], "G": [(7, 10)]},
    "omamori": {"r": [(5, 9), (6, 9), (5, 10), (6, 10)], "y": [(5, 8)]},
    "kusari": {"G": [(x, y) for x in range(3, 8) for y in range(8, 12) if (x + y) % 2 == 0], "D": [(x, y) for x in range(3, 8) for y in range(8, 12) if (x + y) % 2 == 1]},
}


def _equip_frame(pixels):
    img = Image.new("RGBA", (10, 16), (0, 0, 0, 0))
    for ch, pts in pixels.items():
        for (x, y) in pts:
            img.putpixel((x, y), PALETTE[ch] + (255,))
    return img


def make_equipment():
    # 体と同じ3コマ（正面・横・横）
    for name, pixels in EQUIP_PIXELS.items():
        side = _equip_frame(EQUIP_SIDE_PIXELS.get(name, pixels))
        _sheet([_equip_frame(pixels), side, side]).save(OUT / f"equip_{name}.png")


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
    swap = {"X": spec["X"], "Y": spec["Y"]}
    for key in ("h", "s"):
        if key in spec:
            swap[key] = spec[key]
    front = list(PERSON)
    side = list(PERSON_SIDE)
    for i, row in HEADWEAR.get(spec.get("hat"), {}).items():
        front[i] = row
        side[i] = row
    # 4コマ：正面で立つ、横向きで歩く×2、湯につかる（肩から上だけ。Godot の hframes=4 で使う）
    soak = front[:8] + ["." * 10] * (len(front) - 8)
    frames = [from_rows(front, swap)] + [from_rows(side + legs, swap) for legs in LEGS_SIDE] + [from_rows(soak, swap)]
    _sheet(frames).save(OUT / f"{name}.png")


# のれんの見た目（scripts/skins.gd の noren）
NOREN = {"shu": (200, 70, 60), "ai": (46, 62, 102), "wakaba": (110, 160, 80), "fuji": (150, 110, 170)}


def make_inn(noren=None, name="inn"):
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
    d.rectangle([21, 22, 34, 28], fill=noren or PALETTE["r"])
    d.line([(27, 22), (27, 28)], fill=PALETTE["k"])
    d.line([(24, 25), (24, 26)], fill=PALETTE["w"])  # ♨ の湯気っぽい白
    d.line([(31, 25), (31, 26)], fill=PALETTE["w"])
    # ちょうちん
    d.rectangle([16, 17, 17, 20], fill=PALETTE["r"])
    d.rectangle([38, 17, 39, 20], fill=PALETTE["r"])
    # 地面
    d.line([(0, 39), (55, 39)], fill=k)
    img.save(OUT / f"{name}.png")


def make_buildings():
    """雇用所とお土産屋（各 30x28）。景色の中でクリックできる建物"""
    k = PALETTE["k"]
    # 雇用所：白壁に紺の屋根、入口の上に「人」の看板
    img = Image.new("RGBA", (30, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(1, 10), (15, 2), (28, 10)], fill=PALETTE["e"], outline=k)
    d.rectangle([3, 11, 26, 27], fill=PALETTE["w"], outline=k)
    d.rectangle([6, 13, 23, 16], fill=PALETTE["n"], outline=k)          # 看板
    d.point((14, 14), fill=PALETTE["w"]); d.point((13, 15), fill=PALETTE["w"]); d.point((15, 15), fill=PALETTE["w"])
    d.rectangle([11, 19, 18, 27], fill=PALETTE["d"], outline=k)          # 入口
    d.rectangle([11, 19, 18, 22], fill=PALETTE["b"])
    d.rectangle([4, 19, 8, 23], fill=PALETTE["t"], outline=k)           # 窓
    d.rectangle([21, 19, 25, 23], fill=PALETTE["t"], outline=k)
    img.save(OUT / "office.png")
    # お土産屋：赤い屋根、店先に箱が並ぶ
    img = Image.new("RGBA", (30, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 10), (15, 1), (29, 10)], fill=PALETTE["r"], outline=k)
    d.rectangle([3, 11, 26, 27], fill=(240, 225, 190), outline=k)
    d.rectangle([5, 12, 24, 14], fill=PALETTE["y"])                      # 看板
    d.rectangle([10, 16, 19, 27], fill=PALETTE["d"], outline=k)
    d.rectangle([10, 16, 19, 19], fill=PALETTE["r"])
    for x, c in ((4, "p"), (21, "y")):                                   # 店先の品
        d.rectangle([x, 22, x + 4, 26], fill=PALETTE[c], outline=k)
    img.save(OUT / "shop.png")


# 湯船の見た目（scripts/skins.gd の bath）：縁の色
POOL = {
    "iwa": [(150, 140, 128), (110, 104, 98)],
    "hinoki": [(222, 188, 130), (180, 140, 90)],
    "ishi": [(200, 200, 205), (160, 160, 170)],
}


def make_pools():
    """大きな露天風呂（80x12）。湯気は別の絵"""
    for name, (rim, rim2) in POOL.items():
        img = Image.new("RGBA", (80, 12), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([0, 1, 79, 11], radius=4, fill=rim, outline=PALETTE["k"])
        d.rounded_rectangle([3, 3, 76, 8], radius=2, fill=PALETTE["c"])
        d.line([(6, 6), (73, 6)], fill=PALETTE["C"])
        if name == "iwa":
            for x in range(4, 76, 9):
                d.line([(x, 1), (x + 2, 1)], fill=rim2)
                d.line([(x + 4, 10), (x + 6, 10)], fill=rim2)
        elif name == "hinoki":
            for x in range(2, 78, 6):
                d.line([(x, 2), (x, 10)], fill=rim2)
            d.rounded_rectangle([3, 3, 76, 8], radius=2, fill=PALETTE["c"])
            d.line([(6, 6), (73, 6)], fill=PALETTE["C"])
        else:
            for x in range(1, 79, 4):
                d.point((x, 10), fill=rim2)
                d.point((x + 2, 1), fill=rim2)
        img.save(OUT / f"pool_{name}.png")


# 宿の浴衣（scripts/skins.gd の yukata）：浴衣の色と帯。客は髪の色ちがいで5人
YUKATA = {"aizome": ("n", "w"), "sakura": ("z", "w"), "wakatake": ("g", "y")}
YUKATA_HAIR = ["h", "x", "u", "a", "q"]


def make_yukata_guests():
    for name, (x, y) in YUKATA.items():
        for i, hair in enumerate(YUKATA_HAIR):
            make_person(f"guest_y_{name}_{i}", {"X": x, "Y": y, "h": hair})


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


# ---------------------------------------------------------------- イベントの絵
# 突発イベントが起きたとき、イベントの帯の左に出す小さな一枚絵（32x18）。

CARD_W, CARD_H = 32, 18


def _card_bg(top, bottom, ground=None):
    img = Image.new("RGBA", (CARD_W, CARD_H), (0, 0, 0, 0))
    for y in range(CARD_H):
        t = y / (CARD_H - 1)
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(CARD_W):
            img.putpixel((x, y), c + (255,))
    d = ImageDraw.Draw(img)
    if ground:
        d.rectangle([0, CARD_H - 3, CARD_W - 1, CARD_H - 1], fill=ground)
    return img, d


def _person(spec, frame=0):
    rows = list(PERSON)
    for i, row in HEADWEAR.get(spec.get("hat"), {}).items():
        rows[i] = row
    if frame:
        rows = rows[:-2] + LEGS_STEP
    swap = {"X": spec["X"], "Y": spec["Y"]}
    for key in ("h", "s"):
        if key in spec:
            swap[key] = spec[key]
    return from_rows(rows, swap)


def _paste(img, sprite, x, y_bottom):
    img.alpha_composite(sprite, (x, y_bottom - sprite.height))


def _steam(d, x, y):
    white = (255, 255, 255)
    for (dx, dy) in [(0, 0), (1, -2), (0, -4)]:
        d.point((x + dx, y + dy), fill=white)


def make_event_cards():
    sky, dusk, night = (150, 200, 235), (240, 170, 120), (40, 46, 80)
    grass = PALETTE["g"]
    cards = {}

    # 旅の画家：青空の下でイーゼルに向かう
    img, d = _card_bg(sky, (210, 230, 240), grass)
    d.polygon([(0, 15), (8, 7), (16, 15)], fill=(120, 150, 170))       # 遠くの山
    d.polygon([(10, 15), (20, 5), (31, 15)], fill=(100, 130, 155))
    d.line([(19, 6), (21, 4), (23, 6)], fill=PALETTE["w"])             # 雪
    d.line([(22, 15), (24, 7)], fill=PALETTE["d"])                      # イーゼル
    d.line([(28, 15), (26, 7)], fill=PALETTE["d"])
    d.rectangle([21, 6, 29, 12], fill=PALETTE["w"], outline=PALETTE["k"])
    d.point((24, 9), fill=PALETTE["r"]); d.point((26, 8), fill=PALETTE["b"]); d.point((25, 10), fill=PALETTE["y"])
    _paste(img, _person(PEOPLE["guest_painter"]), 8, 17)
    cards["painter"] = img

    # 常連さん：夕暮れ、のれんの前で手ぬぐいを頭にのせたおじいさん
    img, d = _card_bg(dusk, (250, 210, 160), PALETTE["t"])
    d.rectangle([2, 2, 16, 15], fill=PALETTE["o"], outline=PALETTE["k"])
    d.rectangle([4, 4, 14, 9], fill=PALETTE["r"])
    d.line([(9, 4), (9, 9)], fill=PALETTE["k"])
    d.rectangle([4, 10, 14, 15], fill=PALETTE["d"])
    d.rectangle([19, 3, 20, 6], fill=PALETTE["r"])                      # ちょうちん
    _paste(img, _person(PEOPLE["guest_regular"]), 18, 17)
    d = ImageDraw.Draw(img)
    for (x, y) in [(29, 4), (30, 3), (30, 5)]:                         # ♪
        d.point((x, y), fill=PALETTE["k"])
    cards["regular"] = img

    # 団体客：旗を持った添乗員と浴衣の客たち、紙吹雪
    img, d = _card_bg((255, 236, 170), (250, 210, 120), PALETTE["t"])
    for i, (x, y) in enumerate([(3, 3), (12, 2), (20, 4), (28, 2), (7, 7), (25, 8)]):
        d.point((x, y), fill=[PALETTE["r"], PALETTE["b"], PALETTE["g"], PALETTE["p"]][i % 4])
    d.line([(9, 1), (9, 10)], fill=PALETTE["k"])                        # 旗
    d.rectangle([3, 1, 8, 4], fill=PALETTE["r"], outline=PALETTE["k"])
    _paste(img, _person(PEOPLE["guest_guide"]), 1, 17)
    _paste(img, _person(PEOPLE["guest_yukata"], 1), 11, 17)
    _paste(img, _person(PEOPLE["guest_yukata2"]), 17, 17)
    _paste(img, _person(PEOPLE["guest_yukata"]), 23, 17)
    cards["group"] = img

    # サル：湯船につかってくつろぐ
    img, d = _card_bg((190, 210, 220), (230, 235, 235), None)
    d.rounded_rectangle([1, 9, 30, 17], radius=2, fill=PALETTE["o"], outline=PALETTE["k"])
    d.rectangle([3, 10, 28, 14], fill=PALETTE["c"])
    monkey = from_rows(ANIMALS["monkey"])
    img.alpha_composite(monkey.crop((0, 0, 10, 7)), (11, 5))
    d = ImageDraw.Draw(img)
    d.rectangle([3, 12, 28, 14], fill=PALETTE["c"])
    d.line([(4, 13), (27, 13)], fill=PALETTE["C"])
    for x in (5, 24, 28):
        _steam(d, x, 7)
    d.point((17, 3), fill=PALETTE["w"]); d.point((18, 2), fill=PALETTE["w"])   # 湯気（頭の上）
    cards["monkey"] = img

    # イノシシ：庭を掘り返す
    img, d = _card_bg(sky, (200, 225, 210), grass)
    for x in (3, 7, 26):                                                # 草
        d.line([(x, 15), (x, 12)], fill=(60, 110, 50))
    d.ellipse([2, 13, 10, 17], fill=PALETTE["d"])                       # 掘った穴
    d.ellipse([22, 14, 29, 17], fill=PALETTE["d"])
    for (x, y) in [(4, 11), (9, 10), (24, 11)]:                         # 土くれ
        d.point((x, y), fill=PALETTE["o"])
    _paste(img, from_rows(ANIMALS["boar"]), 10, 16)
    cards["boar"] = img

    # タヌキ：夜、だんごをねらう
    img, d = _card_bg(night, (70, 70, 110), (60, 80, 60))
    d.ellipse([24, 2, 28, 6], fill=(250, 240, 190))                     # 月
    for (x, y) in [(4, 3), (12, 2), (19, 5)]:
        d.point((x, y), fill=(255, 255, 220))
    d.rectangle([2, 12, 12, 13], fill=PALETTE["w"], outline=PALETTE["k"])   # お皿
    for x in (4, 7, 10):                                                # だんご
        d.ellipse([x - 1, 9, x + 1, 11], fill=PALETTE["p"] if x != 7 else PALETTE["w"], outline=PALETTE["k"])
    _paste(img, from_rows(ANIMALS["tanuki"]), 16, 16)
    cards["tanuki"] = img

    # クマ：赤い警報の中に大きなクマ
    img, d = _card_bg((200, 70, 60), (120, 40, 40), (60, 40, 30))
    d.polygon([(1, 15), (5, 3), (9, 15)], fill=(40, 70, 40))
    d.polygon([(22, 15), (27, 4), (31, 15)], fill=(40, 70, 40))
    _paste(img, from_rows(ANIMALS["bear"]), 10, 16)
    d = ImageDraw.Draw(img)
    for x in (3, 28):                                                   # ！
        d.line([(x, 1), (x, 4)], fill=PALETTE["y"])
        d.point((x, 6), fill=PALETTE["y"])
    cards["bear"] = img

    cards.update(make_famous_cards())

    for name, img in cards.items():
        ImageDraw.Draw(img).rectangle([0, 0, CARD_W - 1, CARD_H - 1], outline=PALETTE["k"])
        img.save(OUT / f"event_{name}.png")


# 名物客のカード：時代ごとの背景、のれん、名物客と湯気。四すみの金の点が名物客のしるし
FAMOUS_ERA_BG = {
    "戦国": ((200, 120, 90), (240, 200, 150), PALETTE["t"]),
    "江戸": ((150, 200, 235), (220, 235, 240), PALETTE["t"]),
    "明治": ((230, 200, 160), (245, 225, 200), PALETTE["o"]),
    "現代": ((170, 215, 245), (235, 245, 250), PALETTE["G"]),
    "近未来": ((60, 80, 120), (120, 160, 200), PALETTE["D"]),
    "宇宙": ((20, 20, 50), (50, 40, 90), PALETTE["G"]),
    "果て": ((90, 60, 130), (230, 180, 120), PALETTE["P"]),
}
FAMOUS_ERA = {
    "f_bushou": "戦国", "f_shinobi": "戦国", "f_chajin": "戦国",
    "f_eshi": "江戸", "f_hikyaku": "江戸", "f_yakusha": "江戸",
    "f_kisha": "明治", "f_bungou": "明治", "f_haishin": "現代", "f_gakusha": "現代",
    "f_android": "近未来", "f_hikoushi": "近未来", "f_uchujin": "宇宙", "f_senchou": "宇宙",
    "f_tabibito": "果て", "legend": "江戸",
}


def make_famous_cards():
    cards = {}
    for fid, era in FAMOUS_ERA.items():
        top, bottom, ground = FAMOUS_ERA_BG[era]
        img, d = _card_bg(top, bottom, ground)
        if era in ("宇宙", "近未来", "果て"):
            for (x, y) in [(3, 2), (11, 5), (27, 3), (22, 7), (15, 1)]:   # 星
                d.point((x, y), fill=PALETTE["w"])
        d.rectangle([18, 2, 30, 15], fill=PALETTE["o"], outline=PALETTE["k"])   # 宿の入り口とのれん
        d.rectangle([19, 3, 29, 8], fill=PALETTE["n"] if fid != "legend" else PALETTE["r"])
        d.line([(24, 3), (24, 8)], fill=PALETTE["k"])
        d.rectangle([19, 9, 29, 15], fill=PALETTE["d"])
        _paste(img, _person(PEOPLE["guest_" + fid]), 6, 17)
        d = ImageDraw.Draw(img)
        _steam(d, 3, 9)
        _steam(d, 18, 13)
        for (x, y) in [(1, 1), (CARD_W - 2, 1), (1, CARD_H - 2), (CARD_W - 2, CARD_H - 2)]:
            d.point((x, y), fill=PALETTE["u"])
        cards[fid] = img
    return cards


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in PEOPLE.items():
        make_person(name, spec)
    for name, rows in ANIMALS.items():
        from_rows(rows).save(OUT / f"{name}.png")
    make_inn()
    for name, color in NOREN.items():
        make_inn(color, f"inn_{name}")
    make_buildings()
    make_pools()
    make_yukata_guests()
    make_tub()
    make_steam()
    make_drill()
    make_staff_parts()
    make_equipment()
    make_event_cards()
    print("書き出し先:", OUT)


if __name__ == "__main__":
    main()
