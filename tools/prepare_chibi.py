"""水彩の二頭身（全身）を白抜きして、景色で歩かせる大きさで art/chibi_wc/ に書き出す。

使い方:
    python3 tools/prepare_chibi.py 元の絵.webp yuzu
    python3 tools/prepare_chibi.py 元の絵.webp gen --check   # 確認用に暗い地に置いた絵も出す

- 名前は scripts/game_state.gd の NAME_ART（yuzu, gen, kohaku …）。横向きは yuzu_left / yuzu_right。
- 紙の白と、まわりの水彩のにじみ・飛び散りを消す：
  1. 明るくて色みの少ない画素を「紙」とし、外周からつながる紙を背景にする
  2. 残った部分のうち、絵の真ん中（体）とつながる一番大きなかたまりだけを残す（離れた飛び散りは消える）
- 余白を切り、高さ HEIGHT px に縮めて PNG で保存する。元の大きな絵はリポジトリに入れない。
- 背景透過の PNG（透明の部分がある絵）は切り抜かず、余白を切って縮めるだけ。--white などは効かない。
- --center X：元の絵で体の真ん中が x=X にそろえてあるとき、左右の余白を X を真ん中にして同じ幅で切る
  （片側だけの髪の束や飾りで体が横にずれないように）。Bスタイルの全身は --center 512。
- --match 正面.png：横向きの絵を、正面の絵と同じ縮尺にする。縦は正面の絵の高さぶんを足もとから切るので、
  歩き出して横向きになっても大きさが変わらない（景色では高さで縮尺を決めているため）。
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "art" / "chibi_wc"
WORK = 640            # 白抜きはこの高さに縮めてから行う（速さのため）。半径の px もこの大きさで
CLOSE_R = 6           # 輪郭の線のすきまをふさぐ太さ。ふさいだ内側（白い手ぬぐい・白いひげ）は体に入れる
HEIGHT = 256          # 書き出す高さ（景色では 64px ほどで出すので、拡大・大きい画面にも足りる）
PAPER_MIN = 205       # これより明るく
PAPER_SAT = 45        # 色みがこれより少ない画素は「紙」（うすいにじみも含む）
STRICT_MIN = 236      # 白に近い紙だけ（白髪・白い前掛けを消さないため）
STRICT_SAT = 22
REACH = 7            # 体からこの距離（px、元の絵で）までは、白に近くない所を体に戻す
CUT_R = 3             # 体と飛び散りの細いつながりを切る太さ（px、元の絵で）
PURE_CUT = False      # --white --gaps のとき True
EDGE = 4              # 境目を半透明にする幅（px、元の絵で）
ALPHA_DUST = 8        # 背景透過の絵：これより薄い所は消す（切り抜きの残りのちり）
ALPHA_SOLID = 250     # 背景透過の絵：これより濃い所は不透明にする（切り抜き道具が 254 にしていることがある）
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=true
"""


def _flood(mask: np.ndarray, seed) -> np.ndarray:
    """mask(True の所) のうち seed とつながる所だけを True で返す"""
    img = Image.fromarray(mask.astype(np.uint8) * 255, "L").copy()
    ImageDraw.floodfill(img, seed, 128, thresh=0)
    return np.asarray(img) == 128


def cut(im: Image.Image) -> Image.Image:
    im = im.convert("RGB")
    im = im.resize((round(im.width * WORK / im.height), WORK), Image.LANCZOS)
    rgb = np.asarray(im).astype(np.int16)
    lo = rgb.min(axis=2)
    sat = rgb.max(axis=2) - lo
    paper = (lo >= PAPER_MIN) & (sat <= PAPER_SAT)
    h, w = paper.shape
    pad = np.ones((h + 2, w + 2), bool)
    pad[1:-1, 1:-1] = paper
    bg = _flood(pad, (0, 0))[1:-1, 1:-1]
    fig = ~bg
    spad = np.ones((h + 2, w + 2), bool)
    spad[1:-1, 1:-1] = (lo >= STRICT_MIN) & (sat <= STRICT_SAT)
    strict_fig = ~_flood(spad, (0, 0))[1:-1, 1:-1]
    # 体のかたまり：いったん細らせて飛び散りとの細いつながりを切り、真ん中の列の絵から始めて広げ直す
    k = CUT_R * 2 + 1
    thin = np.asarray(Image.fromarray(fig.astype(np.uint8) * 255, "L").filter(ImageFilter.MinFilter(k))) > 0
    col = thin[:, w // 2]
    ys = np.nonzero(col)[0]
    seed_y = int(ys[len(ys) // 2]) if len(ys) else h // 2
    core = _flood(thin, (w // 2, seed_y))
    grown = np.asarray(Image.fromarray(core.astype(np.uint8) * 255, "L").filter(ImageFilter.MaxFilter(k + 2))) > 0
    body = fig & grown
    # うすい色で消えすぎた所（白髪の端など）を、体のそばだけ戻す
    near = np.asarray(Image.fromarray(body.astype(np.uint8) * 255, "L").filter(ImageFilter.MaxFilter(REACH * 2 + 1))) > 0
    body = body | (strict_fig & near)
    # 輪郭のすきまをふさいで、内側の白（手ぬぐい・ひげ）を体に入れる
    kc = CLOSE_R * 2 + 1
    closed = np.asarray(Image.fromarray(body.astype(np.uint8) * 255, "L").filter(ImageFilter.MaxFilter(kc)).filter(ImageFilter.MinFilter(kc))) > 0
    opad = np.ones((h + 2, w + 2), bool)
    opad[1:-1, 1:-1] = ~closed
    inside = ~_flood(opad, (0, 0))[1:-1, 1:-1]
    if PURE_CUT:   # まっ白な背景の絵：腕と体のすきまなど、ふさいで入った「まっ白な紙」は抜き直す
        pure = (lo >= 254) & (sat <= 2)
        inside = inside & ~(pure & ~body)
    body = body | inside
    a = body.astype(np.float32)
    # 境目：少しだけ内側をぼかして、白っぽい画素ほど透かす
    inner = np.asarray(Image.fromarray(body.astype(np.uint8) * 255, "L").filter(ImageFilter.MinFilter(EDGE * 2 + 1))) > 0
    band = body & ~inner
    soft = np.clip((255.0 - lo.astype(np.float32)) / (255.0 - 200.0), 0.0, 1.0)
    a[band] = soft[band]
    colr = rgb.astype(np.float32)
    aa = np.maximum(a, 0.05)[..., None]
    colr = np.where(band[..., None], (colr - 255.0 * (1.0 - aa)) / aa, colr)
    out = np.dstack([np.clip(colr, 0, 255), a * 255.0]).astype(np.uint8)
    res = Image.fromarray(out, "RGBA")
    box = res.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    return res.crop(box) if box else res


def alpha_box(im: Image.Image):
    return im.convert("RGBA").getchannel("A").point(lambda v: 255 if v > max(8, ALPHA_DUST) else 0).getbbox()


def from_alpha(im: Image.Image, center=None, height=None) -> Image.Image:
    """背景透過で作った絵：切り抜きはせず、ほぼ透明のちりを消し、ほぼ不透明を不透明にして余白を切る"""
    rgba = np.asarray(im.convert("RGBA")).copy()
    a = rgba[..., 3]
    a[a < ALPHA_DUST] = 0
    a[a >= ALPHA_SOLID] = 255
    res = Image.fromarray(rgba, "RGBA")
    box = res.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if box and center is not None:   # 体の真ん中を中心に、左右同じ幅で切る
        half = max(center - box[0], box[2] - center)
        box = (center - half, box[1], center + half, box[3])
    if box and height is not None:   # 足もとをそろえて、縦を height px にする（上が足りなければ透明で足す）
        box = (box[0], box[3] - max(height, box[3] - box[1]), box[2], box[3])   # 正面より背が高ければ頭を切らない
    return res.crop(box) if box else res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("name")
    ap.add_argument("--check", action="store_true", help="暗い地に置いた確認用の絵も /tmp に出す")
    ap.add_argument("--white", action="store_true",
                    help="背景がまっ白な絵用：紙とみなす白をきびしくする（白髪や色白の顔が消えるとき）")
    ap.add_argument("--gaps", action="store_true",
                    help="--white といっしょに：腕と体のすきまに残った白い紙を抜く（白髪のてっぺんが欠けるときは付けない）")
    ap.add_argument("--center", type=int, default=None,
                    help="背景透過の絵で、体の真ん中の x（元の絵の px）。左右をこの x を中心に同じ幅で切る")
    ap.add_argument("--match", default=None,
                    help="正面の絵（背景透過・元の大きさ）。横向きの絵をこれと同じ縮尺・同じ高さで切る")
    args = ap.parse_args()
    if args.white:
        global PAPER_MIN, PAPER_SAT, STRICT_MIN, STRICT_SAT, CLOSE_R, PURE_CUT
        PAPER_MIN, PAPER_SAT, STRICT_MIN, STRICT_SAT, CLOSE_R = 253, 4, 254, 3, 16
        PURE_CUT = args.gaps
    src = Image.open(args.src)
    if src.mode in ("RGBA", "LA") or "transparency" in src.info:
        height = None
        if args.match:
            mb = alpha_box(Image.open(args.match))
            height = mb[3] - mb[1]
        im = from_alpha(src, args.center, height)   # 背景透過の絵は切り抜かない
    else:
        im = cut(src)
    s = HEIGHT / im.height
    im = im.resize((max(1, round(im.width * s)), HEIGHT), Image.LANCZOS)
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / f"{args.name}.png"
    im.save(dest, optimize=True)
    imp = dest.with_suffix(".png.import")
    if not imp.exists():
        imp.write_text(IMPORT)
    print(f"{dest}  {im.size}  ({dest.stat().st_size // 1024} KB)")
    if args.check:
        bgc = Image.new("RGBA", im.size, (40, 60, 50, 255))
        bgc.alpha_composite(im)
        bgc.save(f"/tmp/chibi_check_{args.name}.png")


if __name__ == "__main__":
    main()
