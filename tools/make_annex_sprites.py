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
