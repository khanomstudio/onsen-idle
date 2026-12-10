"""人物のボクセル（art/vox/chibi/<名前>.vox、横向き用に <名前>_side.vox）を、ゲームの二頭身の絵に焼き出す → art/voxel/chibi/

水彩の二頭身（art/chibi_wc/）と同じ名前・同じ高さ（256px）で出す:
    <名前>.png（正面）・<名前>_left.png・<名前>_right.png（横向き）・<名前>_bath.png（肩から上、湯につかる）
使い方:  python3 tools/vox/make_chibi.py [名前 ...]
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from voxlib import read_vox  # noqa: E402
from render_vox import render  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "vox" / "chibi"
OUT = ROOT / "art" / "voxel" / "chibi"
H = 256
BATH_PART = 0.58    # 正面の絵の上から、この割合を湯につかった絵にする


def turn(model, to="right"):
    """正面（-y）を右（+x）に向ける"""
    m = {(-y, x, z): c for (x, y, z), c in model.items()}
    mx, my = min(k[0] for k in m), min(k[1] for k in m)
    return {(x - mx, y - my, z): c for (x, y, z), c in m.items()}


def fit(img):
    w = max(1, round(img.width * H / img.height))
    return img.resize((w, H), Image.LANCZOS)


def make(name):
    model = read_vox(SRC / f"{name}.vox")
    OUT.mkdir(parents=True, exist_ok=True)
    front = render(model, px_per_voxel=12, outline=3)
    fit(front).save(OUT / f"{name}.png")
    side_path = SRC / f"{name}_side.vox"   # 横向き用のモデル（横顔の目つき）があればそれを回す
    side_model = read_vox(side_path) if side_path.exists() else model
    # 右向きを焼いて、左向きはその鏡写し（斜投影は左の面が見えるので、左へ回すと正面の顔が見えてしまう）
    right = fit(render(turn(side_model, "right"), px_per_voxel=12, outline=3))
    right.save(OUT / f"{name}_right.png")
    right.transpose(Image.FLIP_LEFT_RIGHT).save(OUT / f"{name}_left.png")
    if name.startswith("guest_"):
        top = front.crop((0, 0, front.width, int(front.height * BATH_PART)))
        fit(top).save(OUT / f"{name}_bath.png")


def main():
    names = sys.argv[1:] or sorted(p.stem for p in SRC.glob("*.vox") if not p.stem.endswith("_side"))
    for n in names:
        make(n)
    print(len(names), "chibi →", OUT)


if __name__ == "__main__":
    main()
