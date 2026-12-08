"""水彩の立ち絵を、ゲームで使う大きさにそろえて art/portraits_wc/ に書き出す。

使い方:
    python3 tools/prepare_portraits.py 元の絵.webp yuzu desk
    python3 tools/prepare_portraits.py 元の絵.png gen bath --top 0.04

- 名前は scripts/game_state.gd の NAME_ART（yuzu, gen, kohaku …）。
- 服は desk（受付）/ bath（湯番）/ cook（料理人）/ work（作業着）。客の顔は guest01 face のように face。ほかの役割は近い服を使う（main.gd の OUTFIT）。
- 縦横比が 4:5 でなければ 4:5 に切る（横は真ん中、縦は --top の割合だけ上をあけて上から）。
- 480x600 に縮めて PNG で保存し、縮小がきれいになるよう Godot の読み込み設定（ミップマップ）も書く。
- 元の大きな絵（960x1200 など）はリポジトリに入れず、手元に保管しておく。
"""
import argparse
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "art" / "portraits_wc"
SIZE = (480, 600)
OUTFITS = ("desk", "bath", "cook", "work", "face")   # face … 客の顔（肩から上）
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=true
"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("name")
    ap.add_argument("outfit", choices=OUTFITS)
    ap.add_argument("--top", type=float, default=0.0, help="縦が長いとき、上から切り落とす割合（0〜1、余った高さに対して）")
    a = ap.parse_args()

    im = Image.open(a.src).convert("RGB")
    w, h = im.size
    if w * 5 > h * 4:            # 横長すぎ → 横を真ん中で切る
        nw = h * 4 // 5
        x0 = (w - nw) // 2
        im = im.crop((x0, 0, x0 + nw, h))
    elif w * 5 < h * 4:          # 縦長すぎ → 縦を切る
        nh = w * 5 // 4
        y0 = int((h - nh) * a.top)
        im = im.crop((0, y0, w, y0 + nh))
    im = im.resize(SIZE, Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / f"{a.name}_{a.outfit}.png"
    im.save(dest, optimize=True)
    imp = dest.with_suffix(".png.import")
    if not imp.exists():
        imp.write_text(IMPORT)
    print(f"{dest}  ({dest.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
