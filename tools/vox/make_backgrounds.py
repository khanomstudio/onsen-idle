"""季節×時間の背景（12枚、2880×480）を、景色のボクセルから焼き出す → art/voxel/bg_<季節>_<時間>.png

地面のモデルは art/vox/field_<季節>_<番号>.vox（tools/vox/models/field.py で作る。MagicaVoxel で直してよい）。
空は絵の具の帯（グラデーション）で、地面の奥は空の色に溶かす。時間で光の色を変える。

使い方:  python3 tools/vox/make_backgrounds.py [--only autumn_day]
"""
import argparse
import random
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voxlib import read_vox  # noqa: E402
from render_vox import render  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "voxel"
SIZE = (2880, 480)
CHUNK = 180
PX = 6
TIMES = {
    # 空の上・地平の色、光の色、奥の霞の濃さ
    "day": dict(top=(132, 178, 222), horizon=(214, 228, 236), tint=(1.0, 1.0, 1.0), fog=0.55, glow=1.0),
    "evening": dict(top=(112, 96, 150), horizon=(246, 178, 120), tint=(1.06, 0.8, 0.66), fog=0.5, glow=1.0),
    "night": dict(top=(16, 22, 52), horizon=(52, 62, 104), tint=(0.36, 0.42, 0.66), fog=0.45, glow=1.0),
}
SEASONS = ("spring", "summer", "autumn", "winter")


def load_field(season):
    model = {}
    i = 0
    while (p := ROOT / "art" / "vox" / f"field_{season}_{i}.vox").exists():
        model.update({(x + i * CHUNK, y, z): c for (x, y, z), c in read_vox(p).items()})
        i += 1
    if not model:
        raise SystemExit(f"art/vox/field_{season}_0.vox がない（tools/vox/models/field.py を先に）")
    return model


def sky(t):
    w, h = SIZE
    img = Image.new("RGBA", SIZE)
    px = img.load()
    for y in range(h):
        k = min(1.0, y / (h * 0.75))
        c = tuple(int(a * (1 - k) + b * k) for a, b in zip(t["top"], t["horizon"]))
        for x in range(w):
            px[x, y] = c + (255,)
    return img


def make(season, time, model):
    t = TIMES[time]
    ground = render(model, outline=0, tint=t["tint"], fog=(t["horizon"], 40, 108, t["fog"]),
                    px_per_voxel=PX, glow_boost=t["glow"])
    img = sky(t)
    if time == "night":
        rng = random.Random(9)
        for _ in range(260):
            x, y = rng.randrange(SIZE[0]), rng.randrange(int(SIZE[1] * 0.6))
            b = rng.randint(150, 255)
            img.putpixel((x, y), (b, b, int(b * 0.9 + 20) if b < 230 else 255, 255))
    # 右下をそろえて置く（斜投影で左上にずれた奥の分は、左にはみ出して切れる）
    x0 = SIZE[0] - ground.width + PX * 40
    y0 = SIZE[1] - ground.height + PX * 1
    img.paste(ground, (x0, y0), ground)
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", help="例：autumn_day")
    a = ap.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    for season in SEASONS:
        if a.only and not a.only.startswith(season):
            continue
        model = load_field(season)
        for time in TIMES:
            if a.only and a.only != f"{season}_{time}":
                continue
            p = OUT / f"bg_{season}_{time}.png"
            make(season, time, model).convert("RGB").save(p)
            print(p)


if __name__ == "__main__":
    main()
