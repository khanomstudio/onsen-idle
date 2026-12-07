"""従業員の立ち絵（バストアップ）を作るスクリプト。

本番のイラストができるまでのつなぎだが、ドット絵ではなく、なめらかな線のイラスト調。
SVG を組み立てて PNG に書き出す。従業員ひとりにつき、役割（受付・湯番・料理人）ごとに3枚。
一覧の顔アイコンはゲーム側で立ち絵から切り抜く。

使い方:  pip install cairosvg
         python tools/make_portraits.py
出力先:  art/portraits/<名前>_<役割>.png（240x300）

本物のイラストに差し替えるときは、同じ名前の PNG（縦横比 4:5、例 480x600）で上書きすればよい。
役割の絵がないときは <名前>_desk.png が使われる。
"""
from pathlib import Path

import cairosvg

OUT = Path(__file__).resolve().parent.parent / "art" / "portraits"

W, H = 240, 300
LINE = "#3a2a22"

HAIR = {
    "chestnut": ("#9a6440", "#6e4129"),
    "gold": ("#e6c170", "#b98d3e"),
    "black": ("#3a3644", "#1f1c26"),
    "white": ("#e2ded8", "#a9a39b"),
    "auburn": ("#b0502f", "#7a3119"),
    "pink": ("#e891a6", "#b85f78"),
    "navy": ("#46598e", "#2a3864"),
}
SKIN = {"light": ("#fbe0c8", "#e9b99a"), "tan": ("#e0ac80", "#c08660")}

# 名前（ローマ字）→ 見た目
#   hair: 髪型 / color: 髪の色 / skin: 肌 / eyes: 目の形 / iris: 瞳の色 / mouth: 口 / extra: 小物
PEOPLE = {
    "yuzu": dict(hair="long", color="chestnut", skin="light", eyes="round", iris="#7a4a2a", mouth="open", extra=[]),
    "kohaku": dict(hair="short", color="gold", skin="light", eyes="sharp", iris="#c08a2a", mouth="small", extra=[]),
    "suzu": dict(hair="bun", color="black", skin="light", eyes="sleepy", iris="#4a3a5a", mouth="small", extra=["bell"]),
    "hana": dict(hair="long", color="auburn", skin="light", eyes="smile", iris="#6a3a2a", mouth="open", extra=["flower"]),
    "sora": dict(hair="spiky", color="black", skin="tan", eyes="round", iris="#3a5a8a", mouth="grin", extra=[]),
    "momo": dict(hair="bun", color="pink", skin="light", eyes="round", iris="#b0506a", mouth="open", extra=["flower"]),
    "rin": dict(hair="long", color="black", skin="light", eyes="sharp", iris="#5a3a6a", mouth="small", extra=["mole"]),
    "taro": dict(hair="short", color="chestnut", skin="light", eyes="round", iris="#5a3a22", mouth="small", extra=[]),
    "gen": dict(hair="elder", color="white", skin="tan", eyes="sleepy", iris="#3a2a22", mouth="flat", extra=["beard", "wrinkle"]),
    "ume": dict(hair="bun", color="white", skin="light", eyes="smile", iris="#3a2a22", mouth="small", extra=["wrinkle"]),
    "kiku": dict(hair="bob", color="navy", skin="light", eyes="round", iris="#2a3a6a", mouth="small", extra=["glasses"]),
    "pon": dict(hair="spiky", color="chestnut", skin="tan", eyes="round", iris="#5a3a22", mouth="grin", extra=["freckles"]),
    "nagi": dict(hair="bob", color="black", skin="light", eyes="sleepy", iris="#2a4a4a", mouth="flat", extra=[]),
    "chiyo": dict(hair="bun", color="auburn", skin="light", eyes="round", iris="#6a2a2a", mouth="open", extra=["ribbon"]),
}

ROLES = {
    "desk": "受付", "bath": "湯番", "cook": "料理人", "nakai": "仲居", "banto": "番頭",
    "niwashi": "庭師", "farmer": "農家", "fisher": "漁師", "digger": "掘削師", "hunter": "猟師",
    "forager": "山菜採り", "guard": "用心棒", "engineer": "エンジニア", "pr": "広報", "se": "SE",
    # 上級職
    "okami": "女将", "itacho": "板長", "yumori": "湯守", "shihainin": "支配人", "matagi": "マタギ", "gishi": "技師長",
    # 最上級職
    "ookami": "大女将", "houchougami": "包丁の神", "yunokami": "湯の神", "oodanna": "大旦那", "yamagami": "山神", "jikuu": "時空技師",
    # レア役割
    "zashiki": "座敷わらし", "ninja": "忍者", "onmyouji": "陰陽師", "bard": "吟遊詩人", "alchemist": "錬金術師", "robot": "ロボット執事",
}

# 新しい役割の服：形（kimono / happi / coat / work / hoodie）と色
#   kimono … 着物と帯（受付と同じ形）   happi … 法被（湯番と同じ形）
#   coat   … 前ボタンの上着（料理人と同じ形）
#   work   … 作業着（胸ポケット）       hoodie … パーカー
OUTFITS = {
    "nakai": ("kimono", "#9a78b4", "#f6f0e4", "#e0d0ea"),
    "banto": ("happi", "#5a3e2c", "#2a2420", "#8a6a50"),
    "niwashi": ("happi", "#5b8a4a", "#e9d8b0", "#a8c890"),
    "farmer": ("work", "#46598e", "#d8b98a", "#7088c0"),
    "fisher": ("work", "#f6f0e4", "#4f7fb8", "#c0d8ee"),
    "digger": ("work", "#e08a36", "#4a4440", "#f2b070"),
    "hunter": ("work", "#8a6440", "#e08a36", "#b08a60"),
    "forager": ("happi", "#6a8a4a", "#d8b98a", "#a0b880"),
    "guard": ("kimono", "#2e2a30", "#6a6470", "#4a4450"),
    "engineer": ("work", "#8c8a86", "#e9c35c", "#b8b6b0"),
    "pr": ("happi", "#e891a6", "#f6f0e4", "#f6c0cc"),
    "se": ("hoodie", "#3e4450", "#7cc4e0", "#5a6270"),
    "okami": ("kimono", "#2e3e6a", "#d8b04a", "#e8e0f0"),
    "itacho": ("happi", "#f6f0e4", "#2e2a30", "#e0dad0"),
    "yumori": ("happi", "#2a4a7a", "#e9c35c", "#c0d8ee"),
    "shihainin": ("suit", "#33363e", "#c9483e", "#f6f0e4"),
    "matagi": ("work", "#7a5a3a", "#d8d0c0", "#a8886a"),
    "gishi": ("work", "#4a4a50", "#e9c35c", "#7a7a80"),
    "ookami": ("kimono", "#5a1e3a", "#e9c35c", "#f6e6ee"),
    "houchougami": ("happi", "#f6f0e4", "#d8b04a", "#fff8e0"),
    "yunokami": ("kimono", "#e8f0f8", "#4f7fb8", "#ffffff"),
    "oodanna": ("kimono", "#2a2420", "#8a6a50", "#d8d0c0"),
    "yamagami": ("work", "#4a5a3a", "#d8d0c0", "#7a8a6a"),
    "jikuu": ("hoodie", "#2a2a50", "#a080ff", "#6a6aa0"),
    "zashiki": ("kimono", "#c9483e", "#2e2a30", "#f6f0e4"),
    "ninja": ("kimono", "#23232b", "#3a3a48", "#4a4a58"),
    "onmyouji": ("kimono", "#f6f0e4", "#6a4a9a", "#e0d8f0"),
    "bard": ("hoodie", "#3a7a5a", "#e9c35c", "#a8d8b8"),
    "alchemist": ("hoodie", "#5a3a7a", "#e9c35c", "#8a6aa8"),
    "robot": ("work", "#b8bcc4", "#7cc4e0", "#e0e4ea"),
}


# ---------------------------------------------------------------- 部品

def defs(p):
    hair, hair_dark = HAIR[p["color"]]
    skin, skin_dark = SKIN[p["skin"]]
    return f"""
<defs>
  <linearGradient id="hair" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{hair}"/><stop offset="1" stop-color="{hair_dark}"/>
  </linearGradient>
  <linearGradient id="skin" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0.6" stop-color="{skin}"/><stop offset="1" stop-color="{skin_dark}"/>
  </linearGradient>
  <radialGradient id="iris" cx="0.5" cy="0.35" r="0.7">
    <stop offset="0" stop-color="{p['iris']}" stop-opacity="0.55"/><stop offset="1" stop-color="{p['iris']}"/>
  </radialGradient>
</defs>"""


def back_hair(p):
    s = p["hair"]
    st = f'fill="url(#hair)" stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    if s == "long":
        return f'<path d="M50 112 Q36 220 56 292 L184 292 Q204 220 190 112 Q190 30 120 30 Q50 30 50 112 Z" {st}/>'
    if s == "bob":
        return f'<path d="M48 110 Q44 170 60 192 L180 192 Q196 170 192 110 Q192 30 120 30 Q48 30 48 110 Z" {st}/>'
    if s == "bun":
        return (f'<circle cx="120" cy="34" r="27" {st}/>'
                f'<path d="M54 120 Q50 34 120 34 Q190 34 186 120 Z" {st}/>')
    return f'<path d="M56 122 Q50 36 120 36 Q190 36 184 122 Z" {st}/>'


def outfit(role):
    body = "M24 300 Q28 226 88 208 L152 208 Q212 226 216 300 Z"
    st = f'stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    if role in OUTFITS:
        return outfit_styled(*OUTFITS[role], body, st)
    if role == "desk":       # 受付：朱色の着物と黄色の帯
        return f"""
<path d="{body}" fill="#c9483e" {st}/>
<g fill="#e8a29a" opacity="0.7"><circle cx="58" cy="262" r="5"/><circle cx="186" cy="250" r="5"/><circle cx="72" cy="290" r="4"/><circle cx="172" cy="286" r="4"/></g>
<path d="M92 208 L120 268 L148 208" fill="none" stroke="#f6f0e4" stroke-width="12" stroke-linejoin="round"/>
<path d="M86 206 L120 276 L154 206" fill="none" stroke="{LINE}" stroke-width="3" stroke-linejoin="round"/>
<rect x="40" y="280" width="160" height="22" fill="#e9c35c" {st}/>
<path d="M104 280 L136 280 L130 300 L110 300 Z" fill="#c9483e" opacity="0.6"/>"""
    if role == "bath":       # 湯番：紺の法被
        return f"""
<path d="{body}" fill="#4f7fb8" {st}/>
<path d="M82 210 L112 300 M158 210 L128 300" stroke="#f6f0e4" stroke-width="14"/>
<path d="M98 210 L120 262 L142 210 Z" fill="#f6f0e4" {st}/>
<g stroke="#9cc0e6" stroke-width="3" opacity="0.8"><path d="M40 262 L74 262"/><path d="M166 262 L200 262"/></g>"""
    # 料理人：白い調理着と赤いスカーフ
    return f"""
<path d="{body}" fill="#f7f3ea" {st}/>
<path d="M120 214 L120 300" stroke="#d9d2c4" stroke-width="3"/>
<g fill="#c9b9a0"><circle cx="104" cy="248" r="4"/><circle cx="104" cy="276" r="4"/><circle cx="136" cy="248" r="4"/><circle cx="136" cy="276" r="4"/></g>
<path d="M92 208 Q120 236 148 208 L136 230 Q120 240 104 230 Z" fill="#d0473e" {st}/>"""


def outfit_styled(style, main, accent, light, body, st):
    if style == "kimono":
        return f"""
<path d="{body}" fill="{main}" {st}/>
<path d="M92 208 L120 268 L148 208" fill="none" stroke="{light}" stroke-width="12" stroke-linejoin="round"/>
<path d="M86 206 L120 276 L154 206" fill="none" stroke="{LINE}" stroke-width="3" stroke-linejoin="round"/>
<rect x="40" y="280" width="160" height="22" fill="{accent}" {st}/>"""
    if style == "happi":
        return f"""
<path d="{body}" fill="{main}" {st}/>
<path d="M82 210 L112 300 M158 210 L128 300" stroke="{accent}" stroke-width="14"/>
<path d="M98 210 L120 262 L142 210 Z" fill="{light}" {st}/>
<g stroke="{light}" stroke-width="3" opacity="0.8"><path d="M40 262 L74 262"/><path d="M166 262 L200 262"/></g>"""
    if style == "suit":     # 背広とネクタイ
        return f"""
<path d="{body}" fill="{main}" {st}/>
<path d="M94 208 L120 262 L146 208 Z" fill="{light}" {st}/>
<path d="M114 222 L126 222 L130 280 L120 292 L110 280 Z" fill="{accent}" {st}/>
<path d="M94 208 L110 250 L84 236 Z M146 208 L130 250 L156 236 Z" fill="{main}" {st}/>"""
    if style == "hoodie":
        return f"""
<path d="{body}" fill="{main}" {st}/>
<path d="M76 212 Q120 250 164 212 Q150 236 120 240 Q90 236 76 212 Z" fill="{light}" {st}/>
<path d="M108 238 L106 270 M132 238 L134 270" stroke="{accent}" stroke-width="3" stroke-linecap="round"/>
<path d="M84 286 Q120 276 156 286 L156 300 L84 300 Z" fill="{light}" {st}/>"""
    # work：作業着
    return f"""
<path d="{body}" fill="{main}" {st}/>
<path d="M96 208 L120 232 L144 208" fill="{light}" {st}/>
<path d="M120 232 L120 300" stroke="{LINE}" stroke-width="2.5"/>
<rect x="138" y="246" width="34" height="26" rx="3" fill="{light}" {st}/>
<path d="M138 254 L172 254" stroke="{LINE}" stroke-width="2"/>
<rect x="40" y="250" width="16" height="10" fill="{accent}" opacity="0.9"/>
<rect x="184" y="250" width="16" height="10" fill="{accent}" opacity="0.9"/>"""


def face(p):
    st = f'stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    out = [
        f'<rect x="104" y="176" width="32" height="38" rx="8" fill="url(#skin)" {st}/>',      # 首
        f'<ellipse cx="62" cy="128" rx="10" ry="14" fill="url(#skin)" {st}/>',                # 耳
        f'<ellipse cx="178" cy="128" rx="10" ry="14" fill="url(#skin)" {st}/>',
        f'<path d="M62 108 Q62 172 120 194 Q178 172 178 108 Q178 52 120 52 Q62 52 62 108 Z" fill="url(#skin)" {st}/>',
    ]
    out.append(eyes(p))
    out.append(f'<path d="M118 150 Q121 153 124 150" fill="none" stroke="{SKIN[p["skin"]][1]}" stroke-width="3" stroke-linecap="round"/>')
    out.append(mouth(p["mouth"]))
    out.append('<g fill="#f08a8a" opacity="0.35"><ellipse cx="88" cy="156" rx="12" ry="7"/><ellipse cx="152" cy="156" rx="12" ry="7"/></g>')
    return "\n".join(out)


def eyes(p):
    kind = p["eyes"]
    parts = []
    for cx, side in ((96, -1), (144, 1)):
        brow_y = 104 if kind != "sharp" else 106
        tilt = 4 * side if kind == "sharp" else 0
        parts.append(f'<path d="M{cx-14} {brow_y+tilt} Q{cx} {brow_y-6} {cx+14} {brow_y-tilt}" fill="none" stroke="{LINE}" stroke-width="3" stroke-linecap="round"/>')
        if kind == "smile":
            parts.append(f'<path d="M{cx-12} 132 Q{cx} 118 {cx+12} 132" fill="none" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/>')
            continue
        ry = {"round": 16, "sharp": 12, "sleepy": 13}[kind]
        cy = 130
        parts.append(f'<ellipse cx="{cx}" cy="{cy}" rx="12" ry="{ry}" fill="#ffffff"/>')
        parts.append(f'<ellipse cx="{cx}" cy="{cy+2}" rx="9" ry="{ry-3}" fill="url(#iris)"/>')
        parts.append(f'<ellipse cx="{cx}" cy="{cy+3}" rx="4" ry="{max(ry-8, 3)}" fill="{LINE}"/>')
        parts.append(f'<circle cx="{cx-3}" cy="{cy-4}" r="3.5" fill="#ffffff"/>')
        if kind == "sleepy":     # 半分閉じたまぶた
            parts.append(f'<path d="M{cx-13} {cy-ry} L{cx+13} {cy-ry} L{cx+13} {cy-3} Q{cx} {cy-7} {cx-13} {cy-3} Z" fill="url(#skin)"/>')
            parts.append(f'<path d="M{cx-14} {cy-3} Q{cx} {cy-8} {cx+14} {cy-3}" fill="none" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/>')
        else:
            lash = cy - ry + 1
            outer = cx + 15 * side
            parts.append(f'<path d="M{cx-14*side} {lash+4} Q{cx} {lash-5} {outer} {lash+2 + (3 if kind == "sharp" else 0)}" fill="none" stroke="{LINE}" stroke-width="4" stroke-linecap="round"/>')
    return "\n".join(parts)


def mouth(kind):
    if kind == "open":
        return (f'<path d="M110 166 Q120 180 130 166 Z" fill="#b8504a" stroke="{LINE}" stroke-width="2.5" stroke-linejoin="round"/>'
                '<path d="M114 172 Q120 177 126 172" fill="#f09090"/>')
    if kind == "grin":
        return (f'<path d="M106 164 Q120 184 134 164 Z" fill="#ffffff" stroke="{LINE}" stroke-width="2.5" stroke-linejoin="round"/>')
    if kind == "flat":
        return f'<path d="M112 168 L128 168" stroke="{LINE}" stroke-width="3" stroke-linecap="round"/>'
    return f'<path d="M112 166 Q120 172 128 166" fill="none" stroke="{LINE}" stroke-width="3" stroke-linecap="round"/>'


def front_hair(p):
    s = p["hair"]
    st = f'fill="url(#hair)" stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    hl = '<path d="M84 62 Q120 48 156 62" fill="none" stroke="#ffffff" stroke-opacity="0.35" stroke-width="6" stroke-linecap="round"/>'
    if s == "elder":
        # 頭頂ははげていて、横だけ髪がある
        return (f'<path d="M56 130 Q52 92 66 80 L74 120 Z" {st}/>'
                f'<path d="M184 130 Q188 92 174 80 L166 120 Z" {st}/>'
                '<path d="M80 66 Q120 50 160 66" fill="none" stroke="#ffffff" stroke-opacity="0.5" stroke-width="5" stroke-linecap="round"/>')
    if s == "bob":
        return (f'<path d="M54 170 Q46 40 120 40 Q194 40 186 170 L176 170 L172 100 Q120 90 68 100 L64 170 Z" {st}/>' + hl)
    if s == "spiky":
        return (f'<path d="M56 124 L44 70 L72 72 L70 36 L100 54 L112 22 L132 50 L160 28 L160 62 L192 60 L184 124 '
                f'L172 98 L158 112 L146 90 L132 106 L120 86 L106 106 L92 90 L80 112 L68 98 Z" {st}/>' + hl)
    if s == "short":
        return (f'<path d="M56 126 Q48 40 120 38 Q192 40 184 126 L174 100 L160 112 L148 88 L132 104 L120 84 '
                f'L106 104 L92 88 L80 112 L66 100 Z" {st}/>' + hl)
    # long / bun：前髪を左右に分ける
    return (f'<path d="M56 140 Q46 40 120 38 Q194 40 184 140 L174 112 Q168 86 150 78 Q138 96 126 104 '
            f'Q124 86 120 74 Q100 96 80 100 Q70 110 66 112 Z" {st}/>' + hl)


def hat(role):
    st = f'stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    if role == "bath":       # はちまき
        return (f'<path d="M58 84 Q120 62 182 84 L182 98 Q120 76 58 98 Z" fill="#f6f0e4" {st}/>'
                f'<path d="M182 88 L204 76 L200 98 Z" fill="#f6f0e4" {st}/>')
    if role == "cook":       # コック帽
        return (f'<path d="M70 70 Q50 20 92 18 Q104 0 128 6 Q152 -2 160 22 Q196 26 172 70 Z" fill="#ffffff" {st}/>'
                f'<rect x="70" y="58" width="102" height="20" rx="4" fill="#f4efe6" {st}/>')
    if role == "fisher":     # ねじりはちまき（青）
        return (f'<path d="M58 84 Q120 62 182 84 L182 98 Q120 76 58 98 Z" fill="#4f7fb8" {st}/>'
                f'<path d="M64 90 Q120 70 176 90" fill="none" stroke="#f6f0e4" stroke-width="3" stroke-dasharray="8 6"/>')
    if role == "itacho":     # 白いはちまき
        return (f'<path d="M58 84 Q120 62 182 84 L182 98 Q120 76 58 98 Z" fill="#ffffff" {st}/>')
    if role == "yumori":     # 金のはちまき
        return (f'<path d="M58 84 Q120 62 182 84 L182 98 Q120 76 58 98 Z" fill="#e9c35c" {st}/>'
                f'<path d="M182 88 L204 76 L200 98 Z" fill="#e9c35c" {st}/>')
    if role in ("farmer", "niwashi"):   # 麦わら帽子
        return (f'<ellipse cx="120" cy="74" rx="96" ry="20" fill="#e6c97a" {st}/>'
                f'<path d="M72 74 Q74 22 120 22 Q166 22 168 74 Z" fill="#edd48c" {st}/>'
                f'<path d="M73 62 Q120 52 167 62 L168 72 Q120 62 72 72 Z" fill="#c9483e"/>')
    if role == "digger":     # ヘルメット
        return (f'<path d="M62 86 Q60 24 120 24 Q180 24 178 86 Z" fill="#f2c94c" {st}/>'
                f'<rect x="50" y="80" width="140" height="12" rx="6" fill="#f2c94c" {st}/>'
                f'<rect x="108" y="30" width="24" height="50" rx="6" fill="#ffffff" opacity="0.5"/>')
    if role == "hunter":     # 帽子（つば付き）
        return (f'<path d="M64 86 Q62 30 120 30 Q178 30 176 86 Z" fill="#e08a36" {st}/>'
                f'<path d="M150 82 Q196 80 206 92 L150 94 Z" fill="#c06a20" {st}/>')
    if role in ("forager", "matagi"):    # 笠
        return (f'<path d="M30 86 L120 14 L210 86 Q120 98 30 86 Z" fill="#d8b98a" {st}/>'
                f'<path d="M120 14 L84 88 M120 14 L156 88" stroke="#b09060" stroke-width="2"/>')
    if role == "ninja":      # 黒い頭巾
        return (f'<path d="M52 120 Q50 30 120 30 Q190 30 188 120 L170 110 Q120 70 70 110 Z" fill="#23232b" {st}/>'
                f'<path d="M70 150 Q120 168 170 150 L172 196 Q120 214 68 196 Z" fill="#23232b" {st}/>')
    if role == "onmyouji":   # 烏帽子
        return (f'<path d="M82 70 Q78 10 120 0 Q164 10 158 70 Z" fill="#23232b" {st}/>'
                f'<rect x="76" y="62" width="88" height="14" rx="4" fill="#23232b" {st}/>')
    if role == "bard":       # 羽根つき帽子
        return (f'<path d="M50 84 Q60 30 120 30 Q182 30 190 84 Q120 70 50 84 Z" fill="#3a7a5a" {st}/>'
                f'<path d="M160 44 Q206 0 214 20 Q190 34 168 56 Z" fill="#e9c35c" {st}/>')
    if role == "robot":      # アンテナ
        return (f'<path d="M120 30 L120 4" stroke="{LINE}" stroke-width="4"/>'
                f'<circle cx="120" cy="4" r="7" fill="#e85a5a" {st}/>'
                f'<rect x="56" y="118" width="14" height="30" rx="4" fill="#b8bcc4" {st}/><rect x="170" y="118" width="14" height="30" rx="4" fill="#b8bcc4" {st}/>')
    if role == "yunokami":   # 湯気の冠
        return (f'<g fill="none" stroke="#9cc0e6" stroke-width="5" stroke-linecap="round">'
                '<path d="M90 40 Q80 24 92 10"/><path d="M120 34 Q110 18 122 2"/><path d="M150 40 Q140 24 152 10"/></g>')
    if role in ("engineer", "gishi", "alchemist", "jikuu"):   # ゴーグル
        return (f'<path d="M56 92 Q120 78 184 92" fill="none" stroke="#5a5450" stroke-width="10"/>'
                f'<g fill="#7cc4e0" {st}><circle cx="96" cy="84" r="16"/><circle cx="144" cy="84" r="16"/></g>'
                f'<g fill="#ffffff" opacity="0.6"><circle cx="90" cy="79" r="5"/><circle cx="138" cy="79" r="5"/></g>')
    if role == "se":         # ヘッドセット
        return (f'<path d="M58 120 Q56 40 120 40 Q184 40 182 120" fill="none" stroke="#3e4450" stroke-width="8"/>'
                f'<g fill="#3e4450" {st}><rect x="44" y="110" width="22" height="36" rx="8"/><rect x="174" y="110" width="22" height="36" rx="8"/></g>'
                f'<path d="M184 146 Q182 176 150 178" fill="none" stroke="#3e4450" stroke-width="4"/>'
                f'<circle cx="148" cy="178" r="5" fill="#7cc4e0" {st}/>')
    if role == "guard":      # 鉢金
        return (f'<path d="M58 84 Q120 62 182 84 L182 98 Q120 76 58 98 Z" fill="#2e2a30" {st}/>'
                f'<rect x="100" y="70" width="40" height="18" rx="3" fill="#b8b6b0" {st}/>')
    return ""


def extras(p, role):
    st = f'stroke="{LINE}" stroke-width="3" stroke-linejoin="round"'
    out = []
    for e in p["extra"]:
        if e == "glasses":
            out.append(f'<g fill="#ffffff" fill-opacity="0.2" {st}><circle cx="96" cy="130" r="18"/><circle cx="144" cy="130" r="18"/></g>'
                       f'<path d="M114 128 Q120 124 126 128" fill="none" {st}/>')
        elif e == "beard":
            out.append(f'<path d="M84 160 Q84 204 120 210 Q156 204 156 160 Q140 176 120 170 Q100 176 84 160 Z" fill="#ece8e2" {st}/>'
                       f'<path d="M98 162 Q120 150 142 162 Q120 168 98 162 Z" fill="#ffffff" {st}/>')
        elif e == "wrinkle":
            out.append(f'<g fill="none" stroke="{SKIN[p["skin"]][1]}" stroke-width="2.5" stroke-linecap="round">'
                       '<path d="M70 132 L76 136"/><path d="M170 132 L164 136"/><path d="M106 90 L134 90"/></g>')
        elif e == "freckles":
            out.append('<g fill="#b07050" opacity="0.6"><circle cx="84" cy="150" r="2"/><circle cx="92" cy="154" r="2"/>'
                       '<circle cx="148" cy="154" r="2"/><circle cx="156" cy="150" r="2"/></g>')
        elif e == "mole":
            out.append(f'<circle cx="152" cy="148" r="2.5" fill="{LINE}"/>')
        elif e == "flower" and role in ("desk", "bath", "nakai", "pr", "okami", "ookami", "zashiki"):
            out.append(f'<g transform="translate(168 70)"><g fill="#f4a6b8" {st}>'
                       '<circle cx="0" cy="-9" r="7"/><circle cx="9" cy="-2" r="7"/><circle cx="5" cy="8" r="7"/>'
                       '<circle cx="-5" cy="8" r="7"/><circle cx="-9" cy="-2" r="7"/></g><circle r="4" fill="#f2cf5a"/></g>')
        elif e == "ribbon" and role in ("desk", "bath", "nakai", "pr", "guard", "okami", "ookami", "zashiki"):
            out.append(f'<g transform="translate(120 14)" fill="#d0473e" {st}><path d="M0 0 L-26 -14 L-24 14 Z"/>'
                       '<path d="M0 0 L26 -14 L24 14 Z"/><circle r="6"/></g>')
        elif e == "bell" and role in ("desk", "bath", "nakai", "pr", "guard", "banto"):
            out.append(f'<g transform="translate(146 18)"><path d="M0 0 L10 22" stroke="#c9483e" stroke-width="3"/>'
                       f'<circle cx="12" cy="28" r="8" fill="#e9c35c" {st}/></g>')
    return "\n".join(out)


def portrait_svg(name, role):
    p = PEOPLE[name]
    layers = [defs(p), back_hair(p), outfit(role), face(p), front_hair(p), hat(role), extras(p, role)]
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">' + "\n".join(layers) + "</svg>"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in PEOPLE:
        for role in ROLES:
            svg = portrait_svg(name, role)
            cairosvg.svg2png(bytestring=svg.encode(), write_to=str(OUT / f"{name}_{role}.png"))
    print("書き出し先:", OUT)


if __name__ == "__main__":
    main()
