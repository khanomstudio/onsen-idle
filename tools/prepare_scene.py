"""水彩の景色の絵（白い紙の背景）を、ゲームで使える透過PNGにして art/scene_wc/ に書き出す。

使い方:
    python3 tools/prepare_scene.py building 元の絵.webp inn shop     # 1枚に並んだ建物を左から順に切り分ける
    python3 tools/prepare_scene.py single   元の絵.webp pool_iwa       # 1つだけの絵（湯船など）
    python3 tools/prepare_scene.py noren    元の絵.webp                # 藍ののれん → 4色（ai・shu・wakaba・fuji）
    python3 tools/prepare_scene.py background 元の絵.webp              # 背景を大きな画面の景色の形（3:1）に切る

白抜きのしかた:
- 絵の外周につながっている「白に近い色」だけを背景とみなして消す（窓の障子や提灯の明かりは消えない）。
- 背景と絵の境目の数ピクセルは、白さに応じて半透明にする（水彩のにじみが残る）。
- 余白を切り詰め、長い辺が MAX_SIDE になるよう縮める。元の大きな絵はリポジトリに入れず手元に置く。
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "art" / "scene_wc"
MAX_SIDE = 640
WHITE_MIN = 226      # これより明るく
WHITE_SAT = 22       # 色みがこれより少ない画素が「紙の白」の候補
EDGE = 3             # 境目を半透明にする幅（px）
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=true
"""
# 藍ののれんから作る色（色相を回す量、彩度の倍率）
NOREN = {"ai": (0.0, 1.0), "shu": (0.40, 1.1), "wakaba": (-0.25, 0.9), "fuji": (0.17, 0.8)}


def cut_white(im: Image.Image) -> Image.Image:
    rgb = np.asarray(im.convert("RGB")).astype(np.int16)
    lo = rgb.min(axis=2)
    sat = rgb.max(axis=2) - lo
    cand = ((lo >= WHITE_MIN) & (sat <= WHITE_SAT)).astype(np.uint8) * 255
    h, w = cand.shape
    pad = np.full((h + 2, w + 2), 255, np.uint8)
    pad[1:-1, 1:-1] = cand
    m = Image.fromarray(pad, "L").copy()
    ImageDraw.floodfill(m, (0, 0), 128, thresh=0)   # 外周につながる白だけ
    bg = (np.asarray(m)[1:-1, 1:-1] == 128)
    # 境目：背景を EDGE だけ広げた帯は、白さに応じて半透明に（色は白を引いて戻す）
    grown = np.asarray(Image.fromarray(bg.astype(np.uint8) * 255, "L").filter(ImageFilter.MaxFilter(EDGE * 2 + 1))) > 0
    band = grown & ~bg
    a = np.ones((h, w), np.float32)
    a[bg] = 0.0
    soft = np.clip((255.0 - lo.astype(np.float32)) / (255.0 - 150.0), 0.0, 1.0)
    a[band] = soft[band]
    col = rgb.astype(np.float32)
    aa = np.maximum(a, 0.05)[..., None]
    col = np.where(band[..., None], (col - 255.0 * (1.0 - aa)) / aa, col)
    out = np.dstack([np.clip(col, 0, 255), a * 255.0]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def trim(im: Image.Image, cut: int = 8) -> Image.Image:
    """ほぼ透明な余白（cut 以下）を切り詰める。湯気のうすいにじみは cut を上げると落とせる"""
    box = im.getchannel("A").point(lambda v: 255 if v > cut else 0).getbbox()
    return im.crop(box) if box else im


def shrink(im: Image.Image) -> Image.Image:
    s = MAX_SIDE / max(im.size)
    if s < 1.0:
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    return im


def save(im: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / f"{name}.png"
    im.save(dest, optimize=True)
    imp = dest.with_suffix(".png.import")
    if not imp.exists():
        imp.write_text(IMPORT)
    print(f"{dest}  {im.size}  ({dest.stat().st_size // 1024} KB)")


def split_columns(im: Image.Image) -> list:
    """透過にした絵を、絵のない縦の帯で左右に切り分ける"""
    a = np.asarray(im.getchannel("A")) > 8
    cols = a.any(axis=0)
    parts, start = [], None
    for x, on in enumerate(cols):
        if on and start is None:
            start = x
        elif not on and start is not None:
            if x - start > 40:
                parts.append((start, x))
            start = None
    if start is not None:
        parts.append((start, len(cols)))
    return [trim(im.crop((x0, 0, x1, im.height))) for x0, x1 in parts]


def recolor_np(im: Image.Image, shift: float, sat_mul: float) -> Image.Image:
    """青い布の部分だけ色相を回す（棒や紐の茶色・白はそのまま）"""
    arr = np.asarray(im).astype(np.float32) / 255.0
    r, g, b, a = arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3]
    mx = np.max(arr[..., :3], axis=2)
    mn = np.min(arr[..., :3], axis=2)
    d = mx - mn
    hue = np.zeros_like(mx)
    m = d > 1e-6
    rc = np.where(m, (mx - r) / np.where(m, d, 1), 0)
    gc = np.where(m, (mx - g) / np.where(m, d, 1), 0)
    bc = np.where(m, (mx - b) / np.where(m, d, 1), 0)
    hue = np.where(r == mx, bc - gc, np.where(g == mx, 2.0 + rc - bc, 4.0 + gc - rc))
    hue = (hue / 6.0) % 1.0
    sat = np.where(mx > 1e-6, d / np.where(mx > 1e-6, mx, 1), 0)
    val = mx
    blue = (hue > 0.5) & (hue < 0.75) & (sat > 0.12)   # 藍の布だけ
    hue = np.where(blue, (hue + shift) % 1.0, hue)
    sat = np.where(blue, np.clip(sat * sat_mul, 0, 1), sat)
    i = np.floor(hue * 6.0)
    f = hue * 6.0 - i
    p = val * (1 - sat)
    q = val * (1 - sat * f)
    t = val * (1 - sat * (1 - f))
    i = i.astype(int) % 6
    out_r = np.choose(i, [val, q, p, p, t, val])
    out_g = np.choose(i, [t, val, val, q, p, p])
    out_b = np.choose(i, [p, p, t, val, val, q])
    out = np.dstack([out_r, out_g, out_b, a]) * 255.0
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["building", "single", "noren", "background"])
    ap.add_argument("src")
    ap.add_argument("names", nargs="*")
    a = ap.parse_args()
    src = Image.open(a.src)
    if a.kind == "background":
        im = src.convert("RGB")
        w, h = im.size
        nh = w // 3                       # 大きな画面の景色は横長（およそ 3:1）
        y0 = int((h - nh) * 0.55)          # 山と紅葉が入るよう、少し下寄りに切る
        im = im.crop((0, y0, w, y0 + nh)).resize((1440, 480), Image.LANCZOS)
        save(im, "background")
        return
    im = cut_white(src)
    if a.kind == "building":
        parts = split_columns(im)
        if len(parts) != len(a.names):
            raise SystemExit(f"絵が{len(parts)}つに分かれました（名前は{len(a.names)}つ）")
        for part, name in zip(parts, a.names):
            save(shrink(part), name)
    elif a.kind == "single":
        # 湯船のまわりのうすい湯気は残さず、絵のしっかりした部分（白っぽくない所）で切る
        rgb = np.asarray(im.convert("RGB")).astype(np.int16)
        solid = (rgb.min(axis=2) < 205) & (np.asarray(im.getchannel("A")) > 200)
        box = Image.fromarray(solid.astype(np.uint8) * 255, "L").getbbox()
        save(shrink(im.crop(box) if box else trim(im)), a.names[0])
    else:
        base = shrink(trim(im))
        for name, (shift, sat_mul) in NOREN.items():
            save(base if name == "ai" else recolor_np(base, shift, sat_mul), f"noren_{name}")


if __name__ == "__main__":
    main()
