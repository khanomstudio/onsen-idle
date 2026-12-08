"""普請の施設の仮のドット絵を作る（本番の水彩ができるまでのつなぎ）。

1マス = 1ピクセルの小さな建物（屋根・壁・戸口・目印）を作り、Godot で3倍にして出す。
art/scene_wc/annex_<id>.png（水彩）を置くと、そちらが使われる。

使い方:  python3 tools/make_annex_sprites.py
出力先:  art/placeholder/annex_<id>.png
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "art" / "placeholder"
INK = (43, 29, 22)

# id: (屋根の色, 壁の色, 目印の色, 形)  形：house＝瓦屋根の小屋 / hut＝茅葺き / open＝柱だけの東屋 / tower＝やぐら
SPECS = {
    "mushi": ((96, 88, 84), (150, 140, 128), (230, 230, 225), "hut"),
    "utase": ((70, 60, 52), (124, 196, 224), (244, 239, 230), "open"),
    "kazoku": ((58, 70, 110), (216, 185, 138), (232, 154, 160), "house"),
    "sunamushi": ((140, 110, 70), (226, 200, 150), (250, 220, 120), "open"),
    "yumomi": ((107, 70, 48), (216, 185, 138), (124, 196, 224), "open"),
    "yunohana": ((60, 80, 60), (236, 230, 210), (255, 255, 240), "house"),
    "chaya": ((180, 60, 50), (216, 185, 138), (232, 154, 160), "open"),
    "hatake": ((91, 138, 74), (140, 100, 60), (232, 195, 90), "field"),
    "ichi": ((200, 70, 60), (216, 185, 138), (232, 195, 90), "open"),
    "tsuribori": ((70, 60, 52), (74, 156, 196), (244, 239, 230), "pond"),
    "sakagura": ((40, 40, 44), (244, 239, 230), (107, 70, 48), "house"),
    "kaji": ((70, 62, 58), (150, 140, 128), (240, 120, 40), "house"),
    "kobo": ((140, 90, 60), (216, 185, 138), (200, 70, 60), "house"),
    "takkyu": ((79, 127, 184), (46, 92, 60), (244, 239, 230), "open"),
    "shateki": ((200, 70, 60), (244, 239, 230), (232, 195, 90), "open"),
    "shibai": ((150, 40, 40), (216, 185, 138), (232, 195, 90), "house"),
    "hanare": ((46, 62, 102), (236, 226, 200), (232, 195, 90), "house"),
    "jinja": ((200, 70, 60), (244, 239, 230), (200, 70, 60), "torii"),
    "azumaya": ((107, 70, 48), (216, 185, 138), (91, 138, 74), "open"),
    "shoro": ((70, 60, 52), (216, 185, 138), (180, 150, 80), "tower"),
    "namiki": ((232, 154, 160), (107, 70, 48), (220, 110, 60), "trees"),
    "tenbodai": ((107, 70, 48), (160, 100, 60), (124, 196, 224), "tower"),
    "nagaya": ((70, 62, 58), (216, 185, 138), (244, 239, 230), "house"),
    "dojo": ((40, 40, 44), (236, 226, 200), (150, 40, 40), "house"),
    "terakoya": ((96, 88, 84), (236, 226, 200), (46, 92, 60), "house"),
    "umaya": ((140, 110, 70), (160, 100, 60), (226, 200, 150), "hut"),
    "inugoya": ((180, 60, 50), (216, 185, 138), (244, 239, 230), "hut"),
    "kanban": ((107, 70, 48), (232, 195, 90), (40, 40, 44), "open"),
    "yagura": ((107, 70, 48), (140, 100, 60), (150, 140, 128), "tower"),
    "hatsuden": ((70, 70, 80), (150, 140, 128), (250, 220, 120), "house"),
}


def building(roof, wall, mark, shape):
    w, h = 26, 22
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if shape == "tower":
        d.rectangle([9, 4, 16, 21], fill=wall, outline=INK)
        d.polygon([(6, 5), (13, 0), (19, 5)], fill=roof, outline=INK)
        d.rectangle([11, 8, 14, 11], fill=mark)
        return im
    base_top = 10
    if shape == "torii":   # 鳥居と小さな社
        d.rectangle([4, 6, 5, 21], fill=roof)
        d.rectangle([20, 6, 21, 21], fill=roof)
        d.rectangle([1, 3, 24, 5], fill=roof, outline=INK)
        d.rectangle([3, 8, 22, 9], fill=roof)
        d.rectangle([9, 14, 16, 21], fill=wall, outline=INK)
        d.polygon([(8, 14), (12, 10), (17, 14)], fill=(107, 70, 48), outline=INK)
        return im
    if shape == "trees":   # 並んだ木
        for x, c in ((1, roof), (9, mark), (17, roof)):
            d.rectangle([x + 3, 13, x + 4, 21], fill=wall)
            d.ellipse([x, 3, x + 8, 14], fill=c, outline=INK)
        return im
    if shape == "field":   # 畝の並ぶ畑と、かかし
        for i, y in enumerate(range(13, 22, 3)):
            d.rectangle([1, y, 24, y + 1], fill=wall)
            d.rectangle([1, y + 2, 24, y + 2], fill=roof)
        d.rectangle([12, 4, 13, 13], fill=(107, 70, 48))
        d.rectangle([9, 6, 16, 7], fill=(107, 70, 48))
        d.ellipse([10, 1, 15, 5], fill=mark, outline=INK)
        return im
    if shape == "pond":   # 木の柵のついた池と小屋根
        d.ellipse([1, 12, 24, 21], fill=wall, outline=INK)
        d.ellipse([5, 14, 12, 17], fill=(124, 196, 224))
        d.polygon([(15, 8), (20, 3), (25, 8)], fill=roof, outline=INK)
        d.rectangle([16, 8, 17, 14], fill=(107, 70, 48))
        d.rectangle([23, 8, 24, 14], fill=(107, 70, 48))
        return im
    if shape == "open":   # 柱と屋根だけ。下に湯や砂
        d.polygon([(1, base_top), (13, 3), (24, base_top)], fill=roof, outline=INK)
        for x in (3, 21):
            d.rectangle([x, base_top, x + 1, 20], fill=(107, 70, 48))
        d.rectangle([2, 17, 23, 21], fill=wall, outline=INK)
        d.rectangle([9, 12, 16, 16], fill=mark)
        return im
    if shape == "hut":   # 茅葺きのまるい屋根
        d.rectangle([4, base_top + 1, 21, 21], fill=wall, outline=INK)
        d.ellipse([1, 2, 24, 18], fill=roof, outline=INK)
        d.rectangle([4, base_top + 4, 21, 21], fill=wall, outline=INK)
        d.rectangle([10, 15, 15, 21], fill=INK)
        d.point([(7, 13), (18, 13)], fill=mark)
        return im
    # house：瓦屋根の小屋
    d.rectangle([3, base_top, 22, 21], fill=wall, outline=INK)
    d.polygon([(0, base_top + 1), (13, 2), (25, base_top + 1)], fill=roof, outline=INK)
    d.rectangle([10, 14, 15, 21], fill=(107, 70, 48), outline=INK)
    d.rectangle([5, 13, 8, 16], fill=mark)
    d.rectangle([17, 13, 20, 16], fill=mark)
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in SPECS.items():
        building(*spec).save(OUT / f"annex_{name}.png")
        print("wrote", f"annex_{name}.png")


if __name__ == "__main__":
    main()
