extends Node
## ゲーム全体の状態（お金・施設・従業員）と、セーブ／ロード、放置中の進行を管理する。
## project.godot で「GameState」という名前の自動読み込み（Autoload）に登録している。

signal changed
signal era_preview(text: String)   # 初代で30分遊んだら、次の時代を一度だけ見せる
signal staff_leveled(member: Dictionary)
signal spring_found(spring: Dictionary)
signal blend_made(def: Dictionary, first: bool)   # 湯を混ぜた（first は図鑑にはじめて載ったとき）
signal married(a: Dictionary, b: Dictionary)
signal raid_changed(phase: String)               # 襲撃："warn" / "wave" / "won" / "lost" / "clear"
signal stray_arrived(species: String)            # 時代の珍しい子が軒下に来た（迎えるまで待っている）
signal combo_found(def: Dictionary)                 # 組み合わせをはじめて見つけた
signal day_started(daily: Dictionary, birthdays: Array)   # 日付が変わった（今日の小さな出来事・誕生日の人）
signal story_page(chapter: int, page: int)         # 女将の日記に新しいページ
signal book_milestone(level: int)                  # 宿の図鑑が10件ふえた（level = 10件ごとの段）
signal bustle_changed(on: bool)                   # 大繁盛が始まった／終わった
signal bout_ended(won: bool, rank_up: bool)       # 湯比べが終わった
signal shard_found(def: Dictionary)               # 幻の湯のかけらを見つけた
signal maboroshi_revived                           # 幻の湯がよみがえった（7つそろった）
signal title_earned(def: Dictionary)                # 宿に称号が付いた
signal dish_found(def: Dictionary)                 # 名物料理の開発で新しい料理ができた
signal review_posted(review: Dictionary)           # 口コミが1つ流れてきた {text, stars, who}
signal festival_started(def: Dictionary)          # 湯の勢いが戻って復活祭が始まった
signal reputation_up(total: int)
signal item_found(item: Dictionary)
signal license_got(member: Dictionary, license: Dictionary)
signal license_failed(member: Dictionary, license: Dictionary)
signal career_up(member: Dictionary, role: String, rank: String)
signal succeeded(generation: int, rule: Dictionary)
signal quest_done(result: Dictionary)
signal journal_added(entry: Dictionary)
signal guest_visit(visit: Dictionary)           # 客が来た {uses: [施設の id], party: 人数}（景色の演出用）
signal facility_paid(facility: String, amount: float)   # 客が施設を使って払った（景色の演出用）

const Skills := preload("res://scripts/skills.gd")
const Items := preload("res://scripts/items.gd")
const StaffSkills := preload("res://scripts/staff_skills.gd")
const StaffTraits := preload("res://scripts/staff_traits.gd")
const Roles := preload("res://scripts/roles.gd")
const Licenses := preload("res://scripts/licenses.gd")
const Eras := preload("res://scripts/eras.gd")
const Heirlooms := preload("res://scripts/heirlooms.gd")
const Quests := preload("res://scripts/quests.gd")
const Famous := preload("res://scripts/famous.gd")
const Maboroshi := preload("res://scripts/maboroshi.gd")
const Banzuke := preload("res://scripts/banzuke.gd")
const Skins := preload("res://scripts/skins.gd")
const Blends := preload("res://scripts/blends.gd")
const Policies := preload("res://scripts/policies.gd")
const Raids := preload("res://scripts/raids.gd")
const Ads := preload("res://scripts/ads.gd")
const Annexes := preload("res://scripts/annexes.gd")
const Pets := preload("res://scripts/pets.gd")
const Requests := preload("res://scripts/requests.gd")
const Shop := preload("res://scripts/shop.gd")
const Story := preload("res://scripts/story.gd")
const Seasons := preload("res://scripts/seasons.gd")
const Regulars := preload("res://scripts/regulars.gd")
const GuestTypes := preload("res://scripts/guest_types.gd")
const IdleBonus := preload("res://scripts/idle_bonus.gd")
const Titles := preload("res://scripts/titles.gd")
const Reviews := preload("res://scripts/reviews.gd")
const Combos := preload("res://scripts/combos.gd")
const EraMoments := preload("res://scripts/era_moments.gd")

const SAVE_PATH := "user://save.json"
const OFFLINE_CAP_SEC := 8 * 3600   # 留守中に進むのは最大8時間ぶん
const AUTOSAVE_SEC := 30.0

# --- 従業員の定義 ---
# 役割（受付・湯番・料理人・仲居・農家…）は roles.gd にまとめてある
const NAMES := ["ゆず", "こはく", "すず", "はな", "そら", "もも", "りん", "たろう", "げん", "うめ", "きく", "ぽん", "なぎ", "ちよ",
	"わかば", "しん", "とめ", "てつ", "さくら",   # 15〜19人目（Bスタイルで追加）
	"あかね", "まさ", "ひかり", "けい",   # 20〜23人目
	"まつ", "はやて", "すみれ", "とく",   # 24〜27人目
	"ちとせ", "ろく", "くるみ", "あおい",   # 28〜31人目
	"こむぎ", "まめ", "ゆき", "だいご",   # 32〜35人目
	"もえ", "しゅう", "ほのか", "きいち",   # 36〜39人目
	"しず", "かえで", "ぎん", "へい",   # 40〜43人目
	"ふじ", "いさむ", "つばめ", "げんさい",   # 44〜47人目
	"みかん", "あさひ", "しらゆき",   # 48〜50人目
	"さよ", "おさむ", "なつ", "たけ", "ふみ",   # 51〜55人目（30〜40代）
	"りょう", "ちか", "じん", "えま", "ごろう"]   # 56〜60人目（30〜40代）
# 名前 → 絵のファイル名（art/placeholder/head_<名前>.png）
const NAME_ART := {
	"ゆず": "yuzu", "こはく": "kohaku", "すず": "suzu", "はな": "hana", "そら": "sora",
	"もも": "momo", "りん": "rin", "たろう": "taro", "げん": "gen", "うめ": "ume",
	"きく": "kiku", "ぽん": "pon", "なぎ": "nagi", "ちよ": "chiyo",
	"わかば": "wakaba", "しん": "shin", "とめ": "tome", "てつ": "tetsu", "さくら": "sakura",
	"あかね": "akane", "まさ": "masa", "ひかり": "hikari", "けい": "kei",
	"まつ": "matsu", "はやて": "hayate", "すみれ": "sumire", "とく": "toku",
	"ちとせ": "chitose", "ろく": "roku", "くるみ": "kurumi", "あおい": "aoi",
	"こむぎ": "komugi", "まめ": "mame", "ゆき": "yuki", "だいご": "daigo",
	"もえ": "moe", "しゅう": "shuu", "ほのか": "honoka", "きいち": "kiichi",
	"しず": "shizu", "かえで": "kaede", "ぎん": "gin", "へい": "hei",
	"ふじ": "fuji", "いさむ": "isamu", "つばめ": "tsubame", "げんさい": "gensai",
	"みかん": "mikan", "あさひ": "asahi", "しらゆき": "shirayuki",
	"さよ": "sayo", "おさむ": "osamu", "なつ": "natsu", "たけ": "take", "ふみ": "fumi",
	"りょう": "ryou", "ちか": "chika", "じん": "jin", "えま": "ema", "ごろう": "gorou",
}
## 役割 → [体の絵, 帽子の絵（なければ空）]
func role_art(role: String) -> Array:
	var def := Roles.get_def(role)
	return [def.get("art", "desk"), def.get("hat", "")]

# --- 温泉採掘 ---
# 掘り始めると、留守中も含めて少しずつ深く掘り進む。目標の深さに届くと源泉が見つかる。
# 見つけた源泉のうち一番良いものの倍率が、収入全体にかかる。
## 源泉（浅い順）。深いほど珍しい泉質。50mまでは普通の湯、100mまで少し珍しい、200mまでレア、305mは最深の湯。
## 掘れるのは「時代の深さ」と「採掘機の深さ」の浅いほうまで（depth_cap）
const SPRINGS := [
	{"id": "simple", "name": "単純泉", "depth": 5.0, "mult": 1.10, "cost": 200},
	{"id": "soda", "name": "炭酸泉", "depth": 12.0, "mult": 1.20, "cost": 1500},
	{"id": "enso", "name": "塩化物泉", "depth": 20.0, "mult": 1.28, "cost": 4000},
	{"id": "sulfur", "name": "硫黄泉", "depth": 30.0, "mult": 1.35, "cost": 8000},
	{"id": "tetsu", "name": "含鉄泉", "depth": 40.0, "mult": 1.42, "cost": 20000},
	{"id": "nigori", "name": "にごり湯", "depth": 50.0, "mult": 1.50, "cost": 40000},
	{"id": "sansei", "name": "酸性泉", "depth": 70.0, "mult": 1.65, "cost": 100000},
	{"id": "kinsen", "name": "金泉", "depth": 100.0, "mult": 1.80, "cost": 200000},
	{"id": "ginsen", "name": "銀泉", "depth": 140.0, "mult": 1.95, "cost": 600000},
	{"id": "radium", "name": "ラジウム泉", "depth": 200.0, "mult": 2.10, "cost": 2000000},
	{"id": "shinen", "name": "世界一深い湯", "depth": 305.0, "mult": 2.50, "cost": 8000000},
]
const DRILL_SPEED := 0.0055         # 1秒に掘り進む深さ（m）。従業員1人につき +10%、採掘機の Lv でも速くなる
## 時代ごとに掘れる深さ（m）：戦国・江戸・明治・大正昭和・現代。近未来から先は 305m のまま
const ERA_DEPTH := [30.0, 50.0, 100.0, 200.0, 305.0]
## 採掘機（代を越えて残る）。Lv ごとに 掘れる深さ・速さ・値段の割引・次の源泉を自動で掘り始めるか・上げる値段
const DRILL_LV := [
	{"depth": 30.0, "speed": 1.0, "discount": 0.0, "auto": false, "cost": 0},
	{"depth": 50.0, "speed": 1.4, "discount": 0.08, "auto": false, "cost": 20000},
	{"depth": 100.0, "speed": 1.9, "discount": 0.16, "auto": true, "cost": 400000},
	{"depth": 200.0, "speed": 2.5, "discount": 0.24, "auto": true, "cost": 15000000},
	{"depth": 305.0, "speed": 3.2, "discount": 0.32, "auto": true, "cost": 400000000},
]

var coins: float = 0.0
var baths: int = 1
var staff: Array = []               # [{name, role, trait, level, xp, item, skills, stats, talents}, ...]
var candidates: Array = []          # 雇用所に来ている人（雇う前に能力と特技が見える）
var office_level: int = 1           # 雇用所のランク（1〜OFFICE_MAX）
var fac_levels: Dictionary = {}     # 持ち場のLv（湯殿・板場・客間・売り場・詰所）。ここで働く人のLvの上限。代が替わると最初から
var office_refresh_left: float = 0.0   # 候補が入れ替わるまでの秒数
var depth: float = 0.0              # いま掘れている深さ（m）
var drill_level: int = 1            # 採掘機の Lv（1〜5。代を越えて残る）
var drilling: bool = false
var springs: Array = []             # 見つけた源泉の id
var skills: Array = []              # 覚えたスキルの id
var total_earned: float = 0.0       # これまでに稼いだ合計（評判ポイントのもと）
var items: Dictionary = {}          # 持っているアイテム（装備していないもの）: キー（"id|ランク|強化"）→ 個数
var inn_level: int = 0              # 宿の改装の段階
## 建てた施設。新しく始めると宿場だけで、温泉（露天風呂）・雇用所・お土産屋はお金をためて建てる。
## 古いセーブ（この項目がない）は全部建っていることにする。代を譲っても建物は残る
var built: Array = ["inn", "pool", "office", "shop"]
const BUILDINGS := {
	"pool": {"name": "温泉（露天風呂）", "cost": 100, "desc": "露天風呂ができて、客が入浴料を払うようになります。最初の源泉も湧きます"},
	"office": {"name": "雇用所", "cost": 300, "desc": "人を雇えるようになります"},
	"shop": {"name": "お土産屋", "cost": 1500, "desc": "客がお土産を買い、装備を仕入れられるようになります"},
}
const BUILD_ORDER := ["pool", "office", "shop"]
const PRE_POOL_MULT := 0.6   # 温泉ができる前（宿場の宿泊だけ）の稼ぎの割合
var kitchen_level: int = 0          # 台所の拡張の段階
var ingredients: Dictionary = {}    # 食材の id → 倉庫にある量
var _last_rep := 0

# 代替わり（代を越えて残るもの）
var generation: int = 1             # いまが何代目か（時代は Eras.era(generation)）
var house_rules: Array = []         # 代々の家訓 [{id, generation, era}]（代を譲るときに1つずつ増える）
var heirlooms: Array = []           # 時代の遺産 [{id, generation, era}]（代を譲るときに1つずつ増える。scripts/heirlooms.gd）
var feats: Dictionary = {}          # この代の功績（家訓の候補を決める）: 名前 → 数
var _rule_choices: Array = []       # いま出ている家訓の候補（代を譲るまで同じものを出す）
var legends: Array = []             # 伝説の従業員 [{name, role, stats, talents, generation, spouse?}]
var policy: String = ""             # 宿の方針（その代だけ。Policies.POLICIES の id）
var policy_changes: int = 0         # この代で方針を選んだ回数（2回目から有料）
var dish: String = ""               # 名物料理（その代だけ）
var dish_choices: Array = []        # 名物料理の候補（台所をはじめて広げたときに3つ出る）
var bonds: Dictionary = {}          # 従業員どうしの縁（その代だけ）："名前|名前" → 0〜BOND_MAX
var spouses: Dictionary = {}        # 夫婦（その代だけ）：名前 → 相手の名前
var _bond_tick := 0.0
var annexes: Array = []             # 建てた施設（普請、annexes.gd）。代を越えて残る
var annex_place: Dictionary = {}     # 普請の施設を3Dの町のどこに建てたか：id → [x, z, 向き（0〜3、90度ずつ）]。ないものは景色の並びの所
var ad_points: int = 0              # 宣伝の腕（宣伝Lvのもと）。下がらず、代を越えて残る
var fame: float = 0.0               # 知名度（0〜Ads.MAX）。自然に少しずつ上がり、宣伝でさらに上がる。下がらず、代を越えて残る
var pets: Array = []                # 飼っている子 {species, name, bond, pet_wait, feed_wait}。代を越えて残る
var stray: String = ""              # 軒下で待っている迷い子（species）。迎えるか見送るまで残る
var stray_done: bool = false        # この代の迷い子はもう来た
var _stray_wait: float = -1.0       # 迷い子が来るまでの秒数
var pet_book: Dictionary = {}       # 図鑑（代を越えて残る）：飼ったことのある子の species → 1
var dish_book: Dictionary = {}      # 図鑑：名物にしたことのある料理の id → 回数
var ashiyu: bool = false            # 足湯（その代だけ）：客がよく来る。晴れの日はもっと
var uchiyu: bool = false            # 内湯（その代だけ）：入浴料が上がる。雨の日はもっと
var garden_work: float = 0.0        # 庭の手入れ（代を越えて残る）。庭師がいると早く育つ
var recipe_book: Dictionary = {}    # 開発で見つけた料理（代を越えて残る）：id → 見つけた代
var dish_dev: Dictionary = {}       # いま工夫している料理 {id, left}（その代だけ）
var festival_book: Dictionary = {}  # 図鑑：見たことのある復活祭の id → 回数
var era_book: Dictionary = {}       # 図鑑：営んだことのある時代の名前 → 1
var combo_book: Dictionary = {}     # 見つけた組み合わせ（代を越えて残る）：id → 1
var shards: Dictionary = {}         # 幻の湯のかけら（代を越えて残る）：id → 見つけた代
var maboroshi: bool = false         # 幻の湯がよみがえったか（代を越えて残る）
var titles: Dictionary = {}         # 宿の称号（代を越えて残る）：id → 付いた代
var title_now: String = ""          # 看板に出す称号（いちばん新しく付いたもの）
var _review_wait := 20.0            # 次の口コミまで（セーブしない）
var _last_visit: Dictionary = {}    # いちばん新しく来た客 {type, uses}（口コミのもと）
var banzuke_rank: int = 0           # 湯の番付（Banzuke.RANKS の番号、代を越えて残る）
var bout_wins: int = 0              # 湯比べに勝った回数（ずっと）
var bout_left: float = Banzuke.BOUT_SEC   # いまの湯比べの残り（遊んでいる秒）
var bout_base: float = 0.0          # 湯比べを始めたときの total_earned
var bout_target: float = 0.0        # ライバルの目標（この額を稼げば勝ち）
var combos_on: Array = []           # いまそろっている組み合わせの id（2秒ごとに見る）
var regulars: Dictionary = {}       # 常連客（代を越えて残る）：id → {friend, gens, last_gen}
var last_day: String = ""          # 今日の出来事を知らせた日（"2026-12-07"）
var _date: Dictionary = {}          # いまの日付（2秒ごとに読む）
var story_pages: Dictionary = {}    # 女将の日記：読めるようになったページ "章-ページ" → 1（代を越えて残る）
var story_unread: int = 0           # まだ開いていない新しいページの数
var book_level: int = 0             # 図鑑の段（10件ごと）。段ごとに収入が少し上がる
var _book_tick: float = 0.0
var tally: Dictionary = {}          # 頼みごとのために数えるもの（ずっと増える）：key → 数
var shop_genre: String = Shop.DEFAULT_GENRE   # お土産屋で仕入れるジャンル（次の仕入れから）
var shop_stock: Array = []           # お土産屋の棚：{key, price, sold}
var shop_restock_left := 0.0         # 次の仕入れまで（秒）
var requests: Array = []            # 来ている頼みごと Requests.SLOTS 個。{id, need, base} か、次が来るまでの {wait}
var requests_done: int = 0          # 片づけた頼みごとの数（ずっと）
var seen_buttons: Array = []        # 一度押したボタン（「新」の印を消す）
var _swap_wait: float = 0.0         # 頼みごとを次に取り替えられるまでの秒数
var _ad_ready: Dictionary = {}      # 宣伝の名前 → また打てるまでの秒数（セーブしない）
var bustle_left: float = 0.0        # 大繁盛の残り秒数（0 ならふだん）
var _bustle_wait: float = 0.0       # 次の大繁盛までの秒数（起動のたびに決め直す。セーブしない）
var guestbook: Dictionary = {}      # 宿帳（代を越えて残る）：名物客の id → もてなした回数
var keepsakes: Array = []           # 宿の蔵（代を越えて残る）：忘れ物 [{id, name, from, era, generation, found}]
var inn_name: String = ""            # 宿の名前（開業のときに決める。代を越えて残る）
var opening: String = ""             # 開業の途中なら "name" / "spring" / "staff"（終わったら ""）
var opening_choices: Array = []     # 開業で選べる最初の従業員（3人）
var spring_book: Dictionary = {}    # 泉質図鑑（代を越えて残る）：源泉の id → 掘り当てた回数
var blend_book: Dictionary = {}     # ブレンド図鑑（代を越えて残る）：鍵（"simple+soda" など）→ 混ぜた回数
var blend: String = ""              # いま使っている混ぜ湯の鍵（その代だけ）
var vigor: float = 1.0              # 湯の勢い（Blends.VIGOR_MIN〜1.0）。入浴料にかかる
var resting: bool = false           # 湯を休ませている（入浴料が入らない代わりに勢いが早く戻る）
var festival: Dictionary = {}       # 復活祭の最中なら {id, left}
var _vigor_low: float = 1.0         # 全快するまでに一番落ちた勢い（復活祭を起こすか決める）
var skins: Dictionary = {}          # 見た目（代を越えて残る）：枠 → スキンの id（Skins.SLOTS）
var gen_famous: Array = []          # この代に来た名物客の id（手紙の文面に使う）
var expeditions: Array = []        # 遠征中 [{quest, party: [名前], ends_at: unix秒, sec: かかる秒数, repeat}]
var journal: Array = []            # 宿の日誌（新しい順）[{t: unix秒, text, rare}]。留守番日誌と遠征の土産話
var journal_unread: int = 0         # まだ読んでいない日誌の数
var offline_away: float = 0.0
var _quiet_items := false
var _quest_time := 0.0              # いま片づけている遠征が帰ってきた時刻           # 遠征のおみやげは土産話に書くので、アイテムの行は書かない       # 前回からの留守の秒数（起動時）
var quest_log: Array = []           # 最近の遠征の結果（新しい順、最大 QUEST_LOG_MAX）
var history: Array = []
var gen_log: Array = []             # この代の主な出来事（日誌の珍しい出来事、古い順、最大 GEN_LOG_MAX）。代を譲ると年表に残る
var gen_started: float = 0.0        # この代が始まった時刻（unix秒）
var revealed_more: bool = false     # ★3に一度届いた（能力5つ・性格・特技を見せる）。代を越えて残る
var era_previewed: bool = false     # 次の時代の予告を見せた（初代で30分）
const GEN_LOG_MAX := 40
var auto_mode: bool = false         # オート（おまかせ）全体のオン／オフ
var auto: Dictionary = {}           # オートで任せること → オンか（AUTO_KINDS）
var _auto_tick := 0.0
var last_saved: float = 0.0         # 最後にセーブした時刻（unix秒）。システム画面に出す
var no_save := false                # tools/simulate.gd で測るときはセーブしない             # 代々の記録 [{generation, era, earned, stars, springs, legends}]

# 起動時に計算した「留守中の出来事」
var offline_earned: float = 0.0
var offline_levelups: int = 0
var offline_events: Dictionary = {}   # Events.simulate_offline() の結果
var idle_gift: Dictionary = {}          # 放置ボーナス：留守中に来た特別な客（戻ったときの知らせ用。セーブしない）
var offline_spring: String = ""        # 留守中に見つかった源泉の名前

var _ui_tick := 0.0
var _save_tick := 0.0
var _rng := RandomNumberGenerator.new()
var _hour := 12                     # いまの時刻（早起き・夜型の特技に使う）


func _ready() -> void:
	_rng.randomize()
	Events.ended.connect(_on_event_ended)
	# 日誌に書くこと（留守中に起きたことも、読み込みの間にここで書かれる）
	staff_leveled.connect(_jot_level)
	career_up.connect(func(m, role, rank): jot("%sが%sとして「%s」になった" % [m["name"], role, rank]))
	license_got.connect(func(m, def): jot("%sが「%s」に合格した" % [m["name"], def["name"]], Licenses.is_rare(def.get("id", ""))))
	license_failed.connect(func(m, def): jot("%sは「%s」に落ちてしまった。また挑戦するそうだ" % [m["name"], def["name"]]))
	spring_found.connect(func(sp): jot("%sを掘り当てた！ 収入 ×%.2f" % [sp["name"], sp["mult"]], true))
	item_found.connect(_jot_item)
	quest_done.connect(_jot_quest)
	Rhythm.break_ended.connect(_on_break_ended)
	_update_hour()
	load_game()
	if not has_save():
		opening = "name"   # はじめて遊ぶときは開業から
		built = ["inn"]    # 宿場だけで開業。お金をためて温泉（露天風呂）を建てると最初の源泉が湧く


func _process(delta: float) -> void:
	_tick_visits(delta)
	var rep := reputation_total()
	if rep > _last_rep:
		_last_rep = rep
		reputation_up.emit(rep)
	for member in staff:
		_gain_xp(member, delta)
		_work_time(member, delta)
	_drill(delta)
	_tick_vigor(delta)
	_tick_bonds(delta)
	_tick_bustle(delta)
	_tick_raid(delta)
	_tick_era_moment(delta)
	_tick_fame(delta)
	_tick_bout(delta)
	_tick_review(delta)
	_tick_dish_dev(delta)
	_tick_garden(delta)
	_tick_pets(delta)
	_tick_book(delta)
	_tick_requests(delta)
	_tick_shop(delta)
	_tick_ingredients(delta)
	_tick_expeditions()
	_auto_tick += delta
	if _auto_tick >= 1.0:
		_auto_tick = 0.0
		_run_auto()
		_drill_machine_auto()
		_check_era_preview()
	office_refresh_left -= delta
	if office_refresh_left <= 0.0:
		_refill_candidates()

	_ui_tick += delta
	if _ui_tick >= 0.25:
		_ui_tick = 0.0
		_update_hour()
		changed.emit()

	_save_tick += delta
	if _save_tick >= AUTOSAVE_SEC:
		_save_tick = 0.0
		save_game()


# ---------------------------------------------------------------- 収入

## 1秒あたりの収入
func rate() -> float:
	var item_income := 0.0
	for member in staff:
		item_income += Items.effect(member.get("item", ""), "income")
	var base := (baths * 1.0 * (1.0 + role_sum("bath")) + role_sum("flat")) * (1.0 + role_sum("mult"))
	if not built.has("pool"):
		base *= PRE_POOL_MULT
	return base * (1.0 + skill_sum("income") + item_income + kakun_sum("income")) * onsen_multiplier() * star_multiplier() * spring_multiplier() * Events.income_multiplier() * totonoi_multiplier() * (1.0 + blend_effect("income")) * festival_multiplier("matsuri", 1.5) * book_multiplier() * combo_multiplier() * maboroshi_multiplier()


## ととのいの倍率（家訓「湯治の極意」で上がる）
func totonoi_multiplier() -> float:
	var m := Rhythm.multiplier()
	return m + kakun_sum("totonoi") if m > 1.0 else m


## 役割の効果（roles.gd の per_lv）を、全員ぶん「働きの強さ」を掛けて足したもの
func role_sum(key: String) -> float:
	var total := 0.0
	for m in staff:
		var v := float(Roles.get_def(m["role"]).get("per_lv", {}).get(key, 0.0))
		if v != 0.0:
			total += v * work_level(m)
	return total


# ---------------------------------------------------------------- 客と施設の利用
# お金は時間で増えるのではなく、客が施設を使ったときに入る。
# 客は VISIT_GAP 秒くらいごとに来て、湯（入浴料）→ 食事 → 宿泊 → お土産 の順に使い、そのたびに払う。
# 1組の支払いの合計は「収入の目安（rate）× 客が来る間隔」なので、平均すると rate() 円／秒になる。
# 留守中は、来た客の支払いをまとめて計算する（offline_earned）。

const FACILITIES := {
	"bath": {"name": "入浴料", "weight": 5.0, "at": 4.5},
	"food": {"name": "お食事", "weight": 3.0, "at": 8.0},
	"stay": {"name": "宿泊", "weight": 2.0, "at": 11.0},
	"shop": {"name": "お土産", "weight": 1.0, "at": 15.0},
}
var _visit_timer := 2.0
var _payments: Array = []   # これから払われる [{left: 秒, facility, amount}]


## 客が来る間隔（秒）。宿の★が高いほどよく来る
func visit_gap() -> float:
	var gap := clampf(4.0 / (1.0 + 0.15 * (stars() - 1)), 1.2, 4.0)
	return gap / ((1.0 + blend_effect("visit") + pet_effect("visit") + season_effect("visit") + garden_effect("visit") + annex_effect("visit")) * festival_multiplier("odori", 2.0) * (BUSTLE_MULT if bustle_left > 0.0 else 1.0) * (1.0 + fame_visit()))


## いま客が使える施設（湯といつでもあるお土産屋のほか、台所や改装があれば食事・宿泊）
func open_facilities() -> Array:
	var out := []
	if built.has("pool"):
		out.append("bath")
	if kitchen_level > 0 or role_sum("cook") > 0.0:
		out.append("food")
	if inn_level > 0 or not built.has("pool"):   # 温泉ができるまでは、宿場の宿泊だけ
		out.append("stay")
	if built.has("shop"):
		out.append("shop")
	return out


func _tick_visits(delta: float) -> void:
	_visit_timer -= delta
	while _visit_timer <= 0.0:
		var gap := visit_gap()
		_visit_timer += gap * _rng.randf_range(0.6, 1.4)
		_new_visit(rate() * gap)
	var i := 0
	while i < _payments.size():
		var p: Dictionary = _payments[i]
		p["left"] = float(p["left"]) - delta
		if p["left"] <= 0.0:
			earn(float(p["amount"]))
			if p["facility"] == "shop":
				tally_add("shop_yen", float(p["amount"]))
			facility_paid.emit(p["facility"], float(p["amount"]))
			_payments.remove_at(i)
		else:
			i += 1


## いま来やすい客のタイプ（id → 割合 0〜1）。宿の方針・年中行事・天気で変わる
func guest_type_odds() -> Dictionary:
	var w := GuestTypes.weights(mini(generation, Eras.ERAS.size()) - 1, policy, str(season_event().get("id", "")), str(weather()["id"]))
	var total := 0.0
	for k in w:
		total += float(w[k])
	var out := {}
	for k in w:
		out[k] = float(w[k]) / total
	return out


## 1組の客：タイプを決め、使う施設を決めて、それぞれの支払いを予約する。
## タイプの好みで施設ごとの割り振りが変わる（1組が使う合計は同じ）
func _new_visit(spend: float) -> void:
	var gtype := GuestTypes.pick(GuestTypes.weights(mini(generation, Eras.ERAS.size()) - 1, policy, str(season_event().get("id", "")), str(weather()["id"])), _rng)
	var pref: Dictionary = GuestTypes.get_def(gtype)["pref"]
	var uses := open_facilities()
	var total_w := 0.0
	for f in uses:
		total_w += float(FACILITIES[f]["weight"]) * float(pref.get(f, 1.0))
	spend *= _rng.randf_range(0.7, 1.3)
	if resting:
		uses.erase("bath")   # 休ませている湯には入れない（その分の入浴料は入らない）
	for f in uses:
		var amount := spend * float(FACILITIES[f]["weight"]) * float(pref.get(f, 1.0)) / total_w
		amount *= (1.0 + inn_effect("pay_" + f)) * (1.0 + post_bonus(f))
		if f == "bath":
			amount *= vigor
			_use_vigor()
		_payments.append({"left": float(FACILITIES[f]["at"]), "facility": f, "amount": amount})
	tally_add("visits")
	tally_add("gt_" + gtype)
	_last_visit = {"type": gtype, "uses": uses}
	var pr: Array = GuestTypes.get_def(gtype)["party"]
	guest_visit.emit({"uses": uses, "type": gtype, "party": _rng.randi_range(int(pr[0]), int(pr[1]))})


# ---------------------------------------------------------------- 施設への配置
# 従業員を湯・食事・宿泊・お土産屋・見張り・裏方のどこかに置く。置いた人の能力（施設ごとに効く能力）と
# レベルで、その施設の支払いが上がる（見張りは動物を追い払ったご褒美。防衛でも使う）。裏方は配置の効果なし（役割の仕事だけ）。
# 雇ったときは、役割に合った所に置かれる。遠征に出ている人は数えない。
# color：景色で足もとに出す色（どこに置いた人か、ひと目でわかるように）

const POSTS := {
	"bath": {"name": "湯", "stat": "体力", "desc": "入浴料", "color": Color(0.35, 0.65, 1.0)},
	"food": {"name": "食事", "stat": "器用", "desc": "お食事", "color": Color(1.0, 0.6, 0.25)},
	"stay": {"name": "宿泊", "stat": "愛想", "desc": "宿泊", "color": Color(1.0, 0.5, 0.7)},
	"shop": {"name": "お土産屋", "stat": "知恵", "desc": "お土産", "color": Color(0.45, 0.85, 0.4)},
	"guard": {"name": "見張り", "stat": "知恵", "desc": "腕試しの相手を早く見つけて勢いを削る・動物のご褒美", "color": Color(0.7, 0.55, 1.0)},
	"defense": {"name": "防衛", "stat": "胆力", "desc": "腕試しで迎え撃つ（攻撃と守り）。負けても何も失わない", "color": Color(0.95, 0.3, 0.3)},
	"back": {"name": "裏方", "stat": "", "desc": "役割の仕事だけ", "color": Color(0.7, 0.7, 0.7)},
}
const POST_PER := 0.025      # 能力50・Lv1の人1人ぶんの上乗せ
const POST_CAP := 0.6        # 1つの施設の上乗せの上限
# 役割の絵 → 雇ったときの配置
const POST_BY_ART := {
	"desk": "stay", "nakai": "stay", "okami": "stay", "shihainin": "stay", "oodanna": "stay", "zashiki": "stay",
	"bath": "bath", "yumori": "bath", "yunokami": "bath", "niwashi": "bath",
	"cook": "food", "itacho": "food", "houchougami": "food",
	"banto": "shop", "pr": "shop", "bard": "shop",
	"ninja": "guard", "onmyouji": "guard",
	"guard": "defense", "matagi": "defense", "hunter": "defense", "ookami": "defense",
}


func default_post(m: Dictionary) -> String:
	return POST_BY_ART.get(role_art(str(m.get("role", "")))[0], "back")


## 1人がその配置で出す上乗せ
func post_power(m: Dictionary, post: String) -> float:
	var stat: String = POSTS.get(post, {}).get("stat", "")
	if stat == "" or post == "defense" or is_away(m):
		return 0.0
	return POST_PER * (StaffTraits.stat(m, stat) / 50.0) * (1.0 + 0.05 * (int(m["level"]) - 1))


## 施設の上乗せの合計（0.2 なら +20%）
func post_bonus(post: String) -> float:
	var v := 0.0
	for m in staff:
		if m.get("post", "") == post:
			v += post_power(m, post)
	return minf(v, POST_CAP)


## おすすめの配置先（効く能力が高い順に [施設, 能力の値]）。裏方は入れない。同じ能力なら POSTS の順（お土産屋が見張りより先）
func recommended_posts(m: Dictionary) -> Array:
	var out := []
	for p in POSTS:
		var stat: String = POSTS[p]["stat"]
		if stat != "":
			out.append([p, StaffTraits.stat(m, stat)])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out


# ---------------------------------------------------------------- 持ち場のLv
# 持ち場ごとにLvがあり、そこで働く人のLvは持ち場のLvまでしか上がらない。
# 見張りと防衛は「詰所」を一緒に使う。裏方はいちばん高い持ち場まで。

const FACS := {
	"bath": {"name": "湯殿", "posts": ["bath"]},
	"food": {"name": "板場", "posts": ["food"]},
	"stay": {"name": "客間", "posts": ["stay"]},
	"shop": {"name": "売り場", "posts": ["shop"]},
	"guard": {"name": "詰所", "posts": ["guard", "defense"]},
}
const FAC_START := 5      # はじめのLv
const FAC_MAX := 99
const FAC_BASE := 150.0   # Lv6に上げる値段
const FAC_GROWTH := 1.45


func fac_level(id: String) -> int:
	return int(fac_levels.get(id, FAC_START))


## その配置先の持ち場（裏方は ""）
func fac_of_post(post: String) -> String:
	for id in FACS:
		if post in FACS[id]["posts"]:
			return id
	return ""


## その人のLvの上限（いまの配置先の持ち場のLv）
func level_cap(m: Dictionary) -> int:
	var id := fac_of_post(str(m.get("post", "")))
	if id != "":
		return fac_level(id)
	var best := FAC_START
	for k in FACS:
		best = maxi(best, fac_level(k))
	return best


func fac_cost(id: String) -> int:
	return int(FAC_BASE * pow(FAC_GROWTH, fac_level(id) - FAC_START) * (1.0 - bonus("cost_discount")))


## その持ち場で、Lvが上限で止まっている人の数
func fac_capped(id: String) -> int:
	var n := 0
	for m in staff:
		if fac_of_post(str(m.get("post", ""))) == id and int(m["level"]) >= fac_level(id):
			n += 1
	return n


func can_upgrade_fac(id: String) -> bool:
	return FACS.has(id) and fac_level(id) < FAC_MAX and coins >= fac_cost(id)


func upgrade_fac(id: String) -> bool:
	if not can_upgrade_fac(id):
		return false
	coins -= fac_cost(id)
	fac_levels[id] = fac_level(id) + 1
	save_game()
	changed.emit()
	return true


## オート：湯の人の体力が足りなくて湯の質が上げられないとき、湯の外でいちばん体力のある人を湯に回す
## 湯に回すのは従業員の半分まで（ほかの持ち場を空にしない）
func _auto_bath_helper() -> void:
	if staff.filter(func(m): return m.get("post", "") == "bath").size() * 2 >= staff.size():
		return
	var best := -1
	for i in staff.size():
		var m: Dictionary = staff[i]
		if m.get("post", "") == "bath" or is_away(m):
			continue
		if best < 0 or StaffTraits.stat(m, "体力") > StaffTraits.stat(staff[best], "体力"):
			best = i
	if best >= 0:
		set_post(best, "bath")


# ---------------------------------------------------------------- 見せる数字の段階
# 中の仕組みは最初から全部動いている。画面に出すものだけを、遊ぶほど増やす。
#   stats：能力5つ・性格・特技（★3に届いてから。2代目からはいつも）
#   deep ：宿スキル・技・装備・資格（2代目から）
#   book ：図鑑の湯のブレンド・組み合わせ・復活祭の頁（3代目から）

## 初代で30分遊んだら、次の時代（江戸）の宿と客を一度だけ予告する（日誌にも残す）
const ERA_PREVIEW_SEC := 1800.0


func _check_era_preview() -> void:
	if era_previewed or generation != 1 or opening != "" or gen_started <= 0.0:
		return
	if Time.get_unix_time_from_system() - gen_started < ERA_PREVIEW_SEC:
		return
	era_previewed = true
	var nx: Dictionary = Eras.ERAS[1]
	var text := "次の時代は%s。「%s」になる。%s。代を譲ると行けます" % [nx["name"], nx["title"], nx["desc"]]
	jot(text)
	era_preview.emit(text)


func shows(key: String) -> bool:
	match key:
		"stats":
			if not revealed_more and (generation >= 2 or stars() >= 3):
				revealed_more = true
			return revealed_more
		"deep":
			return generation >= 2
		"book":
			return generation >= 3
	return true
func mark_seen(id: String) -> void:
	if not seen_buttons.has(id):
		seen_buttons.append(id)
		save_game()


func set_post(index: int, post: String) -> void:
	if index < 0 or index >= staff.size() or not POSTS.has(post):
		return
	staff[index]["post"] = post
	save_game()
	changed.emit()


# ---------------------------------------------------------------- 襲撃と防衛（決まりは raids.gd）

var raid: Dictionary = {}           # 襲撃の最中なら {enemy, phase: "warn"/"wave", wave, left, power}
var _raid_wait: float = 0.0         # 次の襲撃までの秒数（セーブしない）


## 防衛に配置した人の力（攻撃と守りの平均の合計）
func defense_power() -> float:
	var v := 0.0
	for m in staff:
		if m.get("post", "") == "defense" and not is_away(m):
			var cb := combat(m)
			v += (float(cb["attack"]) + float(cb["defense"])) / 2.0
	return v * (1.0 + pet_effect("defense") + regular_effect("defense") + annex_effect("defense"))


## 見張りの力（知恵とレベル）。相手の勢いを削る割合
func watch_cut() -> float:
	var v := 0.0
	for m in staff:
		if m.get("post", "") == "guard" and not is_away(m):
			v += float(StaffTraits.stat(m, "知恵")) * (1.0 + 0.05 * (int(m["level"]) - 1))
	return minf(Raids.WATCH_CUT_MAX, v / 400.0 + pet_effect("watch"))


func has_watch() -> bool:
	return staff.any(func(m): return m.get("post", "") == "guard" and not is_away(m))


## 波の相手の強さ
func raid_strength(wave: int) -> float:
	var s := Raids.BASE * (1.0 + Raids.STAR_STEP * (stars() - 1)) * pow(Raids.ERA_STEP, generation - 1) * float(Raids.WAVE_MULT[wave])
	if has_watch():
		s *= 1.0 - watch_cut()
	else:
		s *= Raids.NO_WATCH_PENALTY
	return s


func _tick_raid(delta: float) -> void:
	if raid.is_empty():
		if _raid_wait <= 0.0:
			_raid_wait = _rng.randf_range(Raids.GAP[0], Raids.GAP[1])
		_raid_wait -= delta
		if _raid_wait <= 0.0 and opening == "" and staff.size() >= 2:
			start_raid()
		return
	raid["left"] = float(raid["left"]) - delta
	if raid["left"] > 0.0:
		return
	if raid["phase"] == "warn":
		raid["phase"] = "wave"
		raid["wave"] = 0
		raid["left"] = Raids.WAVE_SEC
		raid_changed.emit("wave")
		return
	# 1波の勝ち負け
	var wave: int = raid["wave"]
	var need := raid_strength(wave)
	var mine := defense_power() * _rng.randf_range(0.85, 1.15)
	var name_: String = raid["enemy"]["name"]
	if mine >= need:
		earn(rate() * Raids.WIN_SEC * (wave + 1))
		add_feat("chased", 2.0)
		if wave + 1 >= Raids.WAVES:
			earn(rate() * Raids.CLEAR_SEC)
			jot("%sを%d波とも追い返した！" % [name_, Raids.WAVES], true)
			if _rng.randf() < Raids.CLEAR_ITEM:
				give_item()   # 落とし物（日誌には give_item が書く）
			raid = {}
			tally_add("raid")
			raid_changed.emit("clear")
			return
		raid_changed.emit("won")
		raid["wave"] = wave + 1
		raid["left"] = Raids.WAVE_SEC
		raid_changed.emit("wave")
	else:
		for m in staff:   # 負けても何も失わない。防衛の人にはいい稽古になる
			if m.get("post", "") == "defense" and not is_away(m):
				_gain_xp(m, Raids.LOSE_XP_SEC)
		jot("腕試し：%sの%d波目で、今回は相手が一枚上手だった。けが人も損もなし。防衛の人にはいい稽古になった" % [name_, wave + 1])
		raid = {}
		raid_changed.emit("lost")


func start_raid() -> void:
	var enemy := Raids.pick(era()["name"], _rng)
	var watch := has_watch()
	raid = {"enemy": enemy, "phase": "warn", "wave": 0, "left": Raids.WARN_SEC if watch else Raids.WARN_SEC_NONE}
	_raid_wait = 0.0
	if watch:
		jot("腕試し：見張りが%sを見つけた！ 防衛に人を回して迎え撃とう（負けても何も失わない）" % enemy["name"])
	else:
		jot("腕試し：%sがやってきた！（見張りがいなかった。負けても何も失わない）" % enemy["name"])
	raid_changed.emit("warn")


# ---------------------------------------------------------------- 時代の小さな出来事（決まりは era_moments.gd）

var _moment_wait: float = -1.0      # 次の出来事までの秒数（セーブしない）


func _tick_era_moment(delta: float) -> void:
	if _moment_wait < 0.0:
		_moment_wait = _rng.randf_range(EraMoments.GAP[0], EraMoments.GAP[1])
	_moment_wait -= delta
	if _moment_wait > 0.0 or opening != "":
		return
	_moment_wait = _rng.randf_range(EraMoments.GAP[0], EraMoments.GAP[1])
	var m := EraMoments.pick(era()["name"], _rng)
	var text: String = m["text"]
	var sec := float(m.get("sec", 0.0))
	if sec > 0.0:
		earn(rate() * sec)
	var f := float(m.get("fame", 0.0))
	if f > 0.0:
		fame = minf(Ads.MAX, fame + f)
		text += "（知名度 +%d）" % int(f)
	jot(text)


# ---------------------------------------------------------------- 宣伝と知名度（決まりは ads.gd）

func _tick_fame(delta: float) -> void:
	_grow_fame(delta)
	for k in _ad_ready.keys():
		_ad_ready[k] = float(_ad_ready[k]) - delta
		if _ad_ready[k] <= 0.0:
			_ad_ready.erase(k)


# ---------------------------------------------------------------- 普請（景色に建てる施設、決まりは annexes.gd）

func annex_effect(kind: String) -> float:
	var v := 0.0
	for id in annexes:
		var eff: Dictionary = Annexes.get_def(id).get("effect", {})
		v += float(eff.get(kind, 0.0))
		if kind == "pay_bath" and Rhythm.totonoi_left > 0.0:   # 砂むし場など：ととのい中だけ上乗せ
			v += float(eff.get("totonoi_bath", 0.0))
		if kind == "visit" and str(weather().get("id", "")) == "hare":   # 東屋・展望台：晴れの日だけ上乗せ
			v += float(eff.get("hare_visit", 0.0))
		if kind == "visit" and (_hour >= 18 or _hour < 5):   # 発電小屋：夜だけ上乗せ
			v += float(eff.get("night_visit", 0.0))
		if kind == "pay_shop" and str(daily().get("name", "")) == "市の日":   # 市の屋台：市の日だけ上乗せ
			v += float(eff.get("ichi_shop", 0.0))
	return v


func annex_cost(id: String) -> int:
	return int(float(Annexes.get_def(id).get("cost", 0)) * (1.0 - bonus("cost_discount")))


## 建てられる状態か（お金は見ない）。理由があれば文字で返す（空なら建てられる）
func annex_lock(id: String) -> String:
	var d := Annexes.get_def(id)
	if d.is_empty() or annexes.has(id):
		return "建てた"
	if generation - 1 < int(d.get("era", 0)):
		return "%sの時代から" % Eras.ERAS[int(d["era"])]["name"]
	if stars() < int(d.get("stars", 0)):
		return "★%dから" % int(d["stars"])
	var need := str(d.get("need", ""))
	if need != "" and not has_built(need):
		return "%sが要る" % BUILDINGS[need]["name"]
	return ""


func can_build_annex(id: String) -> bool:
	return annex_lock(id) == "" and coins >= annex_cost(id)


func build_annex(id: String) -> bool:
	if not can_build_annex(id):
		return false
	coins -= annex_cost(id)
	annexes.append(id)
	var d := Annexes.get_def(id)
	jot("%sを建てた（%s）" % [d["name"], d["desc"]], true)
	save_game()
	changed.emit()
	return true


## 普請の施設の置き場所を決める（3Dの町。x, z は m、rot は 90度ずつの向き）。clear なら景色の並びの所へ戻す
func set_annex_place(id: String, x: float, z: float, rot: int, clear := false) -> void:
	if not annexes.has(id):
		return
	if clear:
		annex_place.erase(id)
	else:
		annex_place[id] = [snappedf(x, 0.01), snappedf(z, 0.01), posmod(rot, 4)]
	save_game()
	changed.emit()


## まだ建てていなくて、いま建てられる（お金以外の条件を満たす）施設のうち、いちばん安いもの
func cheapest_annex() -> String:
	var best := ""
	for d in Annexes.LIST:
		if annex_lock(d["id"]) == "" and (best == "" or annex_cost(d["id"]) < annex_cost(best)):
			best = d["id"]
	return best


func ad_level() -> int:
	return Ads.level(ad_points)


## 知名度が自然に上がる上限（★が増えるほど高い）。宣伝ならこれを越えて MAX まで上がる
func fame_natural_cap() -> float:
	return minf(Ads.MAX, Ads.NATURAL_BASE + Ads.NATURAL_STAR * stars())


## 知名度が自然に上がる量（1分あたり。宣伝Lv・鐘つき堂で速くなる）
func fame_grow_per_min() -> float:
	return Ads.GROW * (1.0 + Ads.LV_GROW * (ad_level() - 1) + annex_effect("fame_keep"))


## 知名度を自然に上げる（上限まで。上限より上にあるときは何もしない＝下がらない）
func _grow_fame(seconds: float) -> void:
	var cap := fame_natural_cap()
	if fame < cap:
		fame = minf(cap, fame + fame_grow_per_min() * seconds / 60.0)


# ---------------------------------------------------------------- 宿の図鑑
# 泉質・湯のブレンド・名物客・ペット・名物料理・復活祭・時代を1つの図鑑にまとめる（代を越えて残る）。
# 10件そろうごとに、収入がずっと少し上がる。

const BOOK_STEP := 10
const BOOK_BONUS := 0.02   # 10件ごとに収入 +2%


func _load_counts(d) -> Dictionary:
	var out := {}
	if typeof(d) == TYPE_DICTIONARY:
		for k in d:
			out[str(k)] = int(d[k])
	return out


func book_multiplier() -> float:
	return 1.0 + BOOK_BONUS * book_level


## 図鑑の章：[{name, entries: [{name, got}]}]
func book_sections() -> Array:
	var out := []
	var e := []
	for sp in SPRINGS:
		e.append({"name": sp["name"], "got": spring_book.has(sp["id"])})
	out.append({"name": "泉質", "entries": e})
	e = []
	for k in Blends.RECIPES:
		e.append({"name": Blends.RECIPES[k]["name"], "got": blend_book.has(k)})
	out.append({"name": "湯のブレンド", "entries": e})
	e = []
	for g in Famous.GUESTS:
		e.append({"name": g["name"], "got": guestbook.has(g["id"]), "hint": "%s・%sで来る" % [g["era"], Famous.need_text(g)]})
	out.append({"name": "名物客", "entries": e})
	e = []
	for id in Pets.SPECIES:
		e.append({"name": Pets.SPECIES[id]["name"], "got": pet_book.has(id)})
	out.append({"name": "ペット", "entries": e})
	e = []
	for d in Policies.DISHES:
		e.append({"name": d["name"], "got": dish_book.has(d["id"])})
	for d in Policies.DEV_DISHES:
		var need: String = "と".join(d["need"].map(func(i): return Roles.INGREDIENTS[i]["name"]))
		e.append({"name": d["name"] + "（開発）", "got": recipe_book.has(d["id"]), "hint": "%sがそろうと料理人が工夫する%s" % [need, "・%sから" % Eras.ERAS[int(d["min_era"])]["name"] if int(d["min_era"]) > 0 else ""]})
	out.append({"name": "名物料理", "entries": e})
	e = []
	for f in Blends.FESTIVALS:
		e.append({"name": f["name"], "got": festival_book.has(f["id"])})
	out.append({"name": "復活祭", "entries": e})
	e = []
	for d in Combos.LIST:
		e.append({"name": d["name"] + ("（いまそろっている）" if d["id"] in combos_on else ""), "got": combo_book.has(d["id"]), "hint": d["hint"]})
	out.append({"name": "組み合わせ", "entries": e})
	e = []
	for d in Regulars.LIST:
		e.append({"name": d["short"], "got": regulars.has(d["id"])})
	out.append({"name": "常連客", "entries": e})
	e = []
	for id in GuestTypes.TYPES:
		var n := int(tally.get("gt_" + id, 0))
		var t: Dictionary = GuestTypes.TYPES[id]
		e.append({"name": "%s（%d組）" % [t["name"], n] if n > 0 else t["name"], "got": n > 0, "hint": t["desc"] + ("・%sから" % Eras.ERAS[int(t["min_era"])]["name"] if int(t["min_era"]) > 0 else "")})
	out.append({"name": "客のタイプ", "entries": e})
	e = []
	for d in IdleBonus.LIST:
		e.append({"name": d["name"], "got": int(tally.get("idle_" + str(d["id"]), 0)) > 0, "hint": "%d時間以上留守にすると来るかも" % int(d["min_h"])})
	out.append({"name": "留守中の客", "entries": e})
	e = []
	for er in Eras.ERAS:
		e.append({"name": er["name"], "got": era_book.has(er["name"])})
	out.append({"name": "時代", "entries": e})
	e = []
	for d in Maboroshi.SHARDS:
		e.append({"name": d["name"], "got": shards.has(d["id"]), "hint": "%s・%s" % [d["era"], Famous.need_text(d)]})
	e.append({"name": "幻の湯", "got": maboroshi, "hint": "かけらが7つそろう"})
	out.append({"name": "幻の湯", "entries": e})
	e = []
	for d in Titles.LIST:
		e.append({"name": "〈%s〉" % d["name"], "got": titles.has(d["id"]), "hint": d["hint"]})
	out.append({"name": "称号", "entries": e})
	return out


func book_count() -> Vector2i:
	var got := 0
	var all := 0
	for sec in book_sections():
		for en in sec["entries"]:
			all += 1
			if en["got"]:
				got += 1
	return Vector2i(got, all)


func _tick_book(delta: float) -> void:
	_book_tick -= delta
	if _book_tick > 0.0:
		return
	_book_tick = 2.0
	_tick_titles()
	if opening == "" and not era_book.has(era()["name"]):
		era_book[era()["name"]] = 1
	for p in pets:
		pet_book[p["species"]] = 1
	for h in history:   # 前からのセーブにも、通ってきた時代を載せる
		if str(h.get("era", "")) != "":
			era_book[str(h["era"])] = 1
	if dish != "" and not dish_book.has(dish):
		dish_book[dish] = 1
	_tick_story()
	_tick_day()
	_tick_combos()
	_tick_shards()
	var lv := book_count().x / BOOK_STEP
	if lv > book_level:
		book_level = lv
		jot("宿の図鑑が%d件になった。収入がずっと +%d%%" % [lv * BOOK_STEP, int(round(BOOK_BONUS * 100.0 * lv))], true)
		book_milestone.emit(lv)
		changed.emit()


# ---------------------------------------------------------------- 組み合わせの発見

func combo_met(def: Dictionary) -> bool:
	var need: Dictionary = def["need"]
	for k in need:
		var want := str(need[k])
		match k:
			"spring":
				if not springs.has(want):
					return false
			"blend":
				if blend != want:
					return false
			"dish":
				if dish != want:
					return false
			"season":
				if Seasons.season_id(int(today()["month"])) != want:
					return false
			"policy":
				if policy != want:
					return false
	return true


func _tick_combos() -> void:
	if opening != "":
		return
	var on := []
	for def in Combos.LIST:
		if combo_met(def):
			on.append(def["id"])
			if not combo_book.has(def["id"]):
				combo_book[def["id"]] = 1
				earn(rate() * Combos.FOUND_SEC)
				jot("組み合わせ「%s」を見つけた！ %s" % [def["name"], def["line"]], true)
				combo_found.emit(def)
	if on != combos_on:
		combos_on = on
		changed.emit()


# ---------------------------------------------------------------- 湯の番付

func _tick_bout(delta: float) -> void:
	if opening != "":
		return
	if bout_target <= 0.0:
		_start_bout()
		return
	bout_left -= delta
	if bout_left > 0.0:
		return
	var won := total_earned - bout_base >= bout_target
	var up := false
	if won:
		bout_wins += 1
		earn(rate() * (Banzuke.REWARD_SEC + Banzuke.REWARD_STEP_SEC * banzuke_rank))
		if banzuke_rank < Banzuke.RANKS.size() - 1:
			banzuke_rank += 1
			up = true
			jot("湯比べで「%s」に勝ち、番付が%sに上がった" % [Banzuke.rival(era()["name"]), Banzuke.RANKS[banzuke_rank]], true)
	bout_ended.emit(won, up)
	_start_bout()


func _start_bout() -> void:
	bout_left = Banzuke.BOUT_SEC
	bout_base = total_earned
	bout_target = maxf(1.0, rate() * Banzuke.BOUT_SEC * (1.0 + float(Banzuke.EDGE[banzuke_rank])))


## 湯比べの段：[あなたの稼ぎ, ライバルの目標]
func bout_score() -> Vector2:
	return Vector2(maxf(0.0, total_earned - bout_base), bout_target)


func _goal_bout() -> Dictionary:
	var s := bout_score()
	var rank: String = Banzuke.RANKS[banzuke_rank]
	var left := int(ceil(bout_left / 60.0))
	return {"tier": "番付", "text": "%s　湯比べ：宿 %s円 ／ %s %s円　あと%d分" % [rank, _short_yen(s.x), Banzuke.rival(era()["name"]), _short_yen(s.y), left],
		"frac": clampf(s.x / maxf(1.0, s.y), 0.0, 1.0), "action": ""}


# ---------------------------------------------------------------- 幻の湯

## そのかけらを、いまの時代で見つけられるか（その時代か、最後の時代「時空の果て」）
func shard_here(def: Dictionary) -> bool:
	return def["era"] == era()["name"] or era()["name"] == "時空の果て"


func _tick_shards() -> void:
	if opening != "" or maboroshi:
		return
	for def in Maboroshi.SHARDS:
		if shards.has(def["id"]) or not shard_here(def) or not need_met(def["need"]):
			continue
		# 最後のかけらは、ほかの6つがそろってから
		if def["id"] == "kagi" and shards.size() < Maboroshi.SHARDS.size() - 1:
			continue
		shards[def["id"]] = generation
		earn(rate() * Maboroshi.FOUND_SEC)
		jot("幻の湯のかけら「%s」を見つけた（%d/%d）。%s" % [def["name"], shards.size(), Maboroshi.SHARDS.size(), def["line"]], true)
		shard_found.emit(def)
		if shards.size() >= Maboroshi.SHARDS.size():
			_revive_maboroshi()
		changed.emit()


# ---------------------------------------------------------------- 宿の称号（決まりは titles.gd）

func _title_met(id: String) -> bool:
	match id:
		"meito": return param_onsen() >= 80
		"meiten": return param_food() >= 80
		"kutsurogi": return param_inn() >= 80
		"gosei": return stars() >= 5
		"senkyaku": return float(tally.get("visits", 0.0)) >= 3000.0
		"family": return float(tally.get("gt_family", 0.0)) >= 300.0
		"couple": return float(tally.get("gt_couple", 0.0)) >= 200.0
		"toji": return float(tally.get("gt_toji", 0.0)) >= 300.0
		"kokusai": return float(tally.get("gt_foreign", 0.0)) >= 100.0
		"yokozuna": return banzuke_rank >= Banzuke.RANKS.size() - 1
		"jojuku": return guestbook.size() >= 8
		"ninjo":
			for k in regulars:
				if float(regulars[k]["friend"]) >= Regulars.MAX:
					return true
			return false
		"ohjotai": return staff.size() >= 10
		"shinise": return generation >= 3
		"hyakunen": return generation >= 5
		"maboroshi": return maboroshi
		"sekaiichi": return spring_book.has("shinen")
	return false


func _tick_titles() -> void:
	if opening != "":
		return
	for d in Titles.LIST:
		if not titles.has(d["id"]) and _title_met(d["id"]):
			titles[d["id"]] = generation
			title_now = d["id"]
			jot("宿に「%s」の称号が付いた" % d["name"], true)
			title_earned.emit(d)


## 口コミ：ときどき、さっき来た客の感想が流れてくる（見るだけ）
func _tick_review(delta: float) -> void:
	if opening != "" or _last_visit.is_empty():
		return
	_review_wait -= delta
	if _review_wait > 0.0:
		return
	_review_wait = _rng.randf_range(Reviews.GAP[0], Reviews.GAP[1])
	var names := staff.filter(func(m): return not is_away(m)).map(func(m): return m["name"])
	var uses: Array = _last_visit["uses"]
	var r := 0.0
	for f in uses:
		r = maxf(r, {"bath": param_onsen(), "food": param_food(), "stay": param_inn(), "shop": param_inn()}.get(f, 0))
	var ctx := {"type": _last_visit["type"], "uses": uses, "spring": best_spring_name(), "dish": str(Policies.dish_def(dish).get("name", "")),
		"staff": names[_rng.randi_range(0, names.size() - 1)] if not names.is_empty() else "", "season": Seasons.season_id(int(today()["month"])),
		"weather": weather()["id"], "event": str(season_event().get("name", "")), "rating": r}
	var rv := Reviews.make(ctx, _rng)
	rv["board"] = Reviews.board_name(era()["name"])
	review_posted.emit(rv)


## 看板に出す称号の名前（なければ空）
func title_name() -> String:
	return str(Titles.get_def(title_now).get("name", ""))


func _revive_maboroshi() -> void:
	maboroshi = true
	earn(rate() * Maboroshi.REVIVED_SEC)
	jot("幻の湯がよみがえった！ 七つの時代のかけらが一つの湯になり、宿じゅうで復活祭が開かれた。この湯は、これからずっと宿の名物になる", true)
	maboroshi_revived.emit()


func maboroshi_multiplier() -> float:
	return (1.0 + Maboroshi.SHARD_BONUS * shards.size()) * (Maboroshi.REVIVED_MULT if maboroshi else 1.0)


## 長期の目標：幻の湯
func _goal_maboroshi() -> Dictionary:
	var n := shards.size()
	var all := Maboroshi.SHARDS.size()
	if maboroshi:
		return {"tier": "いつか", "text": "幻の湯がよみがえりました。収入 ×%.1f" % Maboroshi.REVIVED_MULT, "frac": 1.0, "action": "book"}
	var hint := ""
	for def in Maboroshi.SHARDS:
		if shards.has(def["id"]):
			continue
		if shard_here(def):
			hint = "この時代は %s で見つかる" % Famous.need_text(def)
		elif hint == "":
			hint = "次は「%s」の時代" % def["era"]
		if shard_here(def):
			break
	return {"tier": "いつか", "text": "幻の湯のかけら %d/%d　%s" % [n, all, hint], "frac": float(n) / float(all), "action": "book"}


func combo_multiplier() -> float:
	var v := 0.0
	for id in combos_on:
		v += float(Combos.get_def(id).get("value", 0.0))
	return 1.0 + v


# ---------------------------------------------------------------- 常連客

## 「常連さんがふらっと来た」ときに来る人。なじみの人ほど来やすい
func pick_regular() -> String:
	var total := 0.0
	var w := {}
	for d in Regulars.LIST:
		w[d["id"]] = 2.0 if regulars.has(d["id"]) else 1.0
		total += w[d["id"]]
	var r := _rng.randf() * total
	for id in w:
		r -= w[id]
		if r <= 0.0:
			return id
	return Regulars.LIST[0]["id"]


func regular_friend(id: String) -> float:
	return float(regulars.get(id, {}).get("friend", 0.0))


## 何代目の人か（宿の代が替わるたびに、向こうも代替わりする）
func regular_gen(id: String) -> int:
	var r: Dictionary = regulars.get(id, {})
	if r.is_empty():
		return 1
	return int(r["gens"]) + (1 if int(r["last_gen"]) != generation else 0)


func regular_name(id: String) -> String:
	var def := Regulars.get_def(id)
	var g := regular_gen(id)
	return str(def["name"]) if g <= 1 else "%s（%d代目）" % [def["name"], g]


## 心づけの倍率（親しさ100で1.5倍）
func regular_tip(id: String) -> float:
	return 1.0 + Regulars.TIP_MAX * regular_friend(id) / Regulars.MAX


func regular_effect(kind: String) -> float:
	var v := 0.0
	for id in regulars:
		var def := Regulars.get_def(id)
		if def.get("effect", "") == kind:
			v += float(def["value"]) * regular_friend(id) / Regulars.MAX
	return v


func _regular_welcomed(def: Dictionary, by_hand: bool) -> void:
	var id: String = def["regular"]
	var rd := Regulars.get_def(id)
	if not regulars.has(id):
		regulars[id] = {"friend": 0.0, "gens": 1, "last_gen": generation}
		jot("はじめての常連さん：%s「%s」" % [rd["name"], Regulars.line(rd, 0.0)], true)
	var r: Dictionary = regulars[id]
	if int(r["last_gen"]) != generation:   # 新しい代になって、はじめて来た
		r["gens"] = int(r["gens"]) + 1
		r["last_gen"] = generation
	var before := Regulars.word(float(r["friend"]))
	r["friend"] = minf(Regulars.MAX, float(r["friend"]) + Regulars.GAIN * (1.0 if by_hand else 0.9))
	var after := Regulars.word(float(r["friend"]))
	if after != before:
		jot("%sと「%s」になった。「%s」" % [regular_name(id), after, Regulars.line(rd, float(r["friend"]))], true)
		if float(r["friend"]) >= Regulars.MAX:
			give_item()   # 家族同然になったお祝いの品


# ---------------------------------------------------------------- 季節・今日の小さな出来事・誕生日

func today() -> Dictionary:
	if _date.is_empty():
		_date = Time.get_date_dict_from_system()
	return _date


func season() -> Dictionary:
	return Seasons.SEASONS[Seasons.season_id(int(today()["month"]))]


func daily() -> Dictionary:
	var d := today()
	return Seasons.daily_for(int(d["year"]), int(d["month"]), int(d["day"]))


## いまの年中行事（なければ空）
func season_event() -> Dictionary:
	return Seasons.event_for(Seasons.md_key(today()), mini(generation, Eras.ERAS.size()) - 1)


## いまの天気（6時間ごとに変わる）
func weather() -> Dictionary:
	var d := today()
	var id := Seasons.weather_for(int(d["year"]), int(d["month"]), int(d["day"]), int(_hour / 6))
	var w: Dictionary = Seasons.WEATHERS[id].duplicate()
	w["id"] = id
	return w


## 季節・今日の出来事・年中行事・天気の効き目
func season_effect(kind: String) -> float:
	var v := 0.0
	for def in [season(), daily(), weather()]:
		if def.get("effect", "") == kind:
			v += float(def["value"])
	for pair in season_event().get("effects", []):
		if pair[0] == kind:
			v += float(pair[1])
	return v * (1.0 + annex_effect("season_boost"))   # 桜並木・紅葉の小道


func _roll_birthday() -> String:
	var days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var mo := _rng.randi_range(1, 12)
	return "%02d-%02d" % [mo, _rng.randi_range(1, days[mo - 1])]


func is_birthday(member: Dictionary) -> bool:
	return str(member.get("birthday", "")) == Seasons.md_key(today())


func birthday_text(member: Dictionary) -> String:
	var b := str(member.get("birthday", ""))
	if b.length() != 5:
		return ""
	return "%d月%d日" % [int(b.substr(0, 2)), int(b.substr(3, 2))]


## 日付が変わったら（はじめて開いた日も）今日の出来事と誕生日を知らせる
func _tick_day() -> void:
	_date = Time.get_date_dict_from_system()
	if opening != "":
		return
	var key := Seasons.today_key(_date)
	if key == last_day:
		return
	last_day = key
	var dl := daily()
	jot("%s。今日は「%s」：%s" % [season()["line"], dl["name"], dl["line"]])
	var ev := season_event()
	if not ev.is_empty():
		jot("いまは%s：%s" % [ev["name"], ev["line"]])
	var names := []
	for m in staff:
		if is_birthday(m):
			names.append(m["name"])
			jot("今日は%sの誕生日。みんなでお祝いした（今日は経験 +%d%%）" % [m["name"], int(Seasons.BIRTHDAY_XP * 100.0)], true)
	day_started.emit(dl, names)
	changed.emit()


# ---------------------------------------------------------------- 女将の日記（7章の話）

func _tick_story() -> void:
	if opening != "":
		return
	# 通ってきた時代は3ページとも読める
	for h in history:
		var c := Story.chapter_of(str(h.get("era", "")))
		for p in 3:
			_unlock_page(c, p, true)
	var ch := Story.chapter_of(str(era()["name"]))
	_unlock_page(ch, 0)
	if stars() >= Story.PAGE_STARS:
		_unlock_page(ch, 1)
	if era_goal_met():
		_unlock_page(ch, 2)


func _unlock_page(chapter: int, page: int, quiet := false) -> void:
	if chapter < 0 or story_pages.has(Story.key(chapter, page)):
		return
	story_pages[Story.key(chapter, page)] = 1
	story_unread += 1
	if not quiet:   # 前の時代のページをまとめて載せるときは、知らせを出さない
		story_page.emit(chapter, page)
	changed.emit()


func story_read() -> void:
	if story_unread > 0:
		story_unread = 0
		changed.emit()


## その時代の蔵の忘れ物（話の手がかり）
func story_clues(chapter: int) -> Array:
	var era_name: String = Story.CHAPTERS[chapter]["era"]
	return keepsakes.filter(func(k): return str(k.get("era", "")) == era_name)


# ---------------------------------------------------------------- 頼みごと

func tally_add(key: String, n: float = 1.0) -> void:
	tally[key] = float(tally.get(key, 0.0)) + n


## その頼みを、いま出してよいか（まだできないことは頼まれない）
func request_allowed(def: Dictionary) -> bool:
	match str(def.get("needs", "")):
		"shop", "pool":
			return built.has(str(def["needs"]))   # まだ建てていない施設の頼みは来ない
		"ads":
			return staff.size() >= 3
		"pets":
			return not pets.is_empty()
		"raids":
			return staff.size() >= 2 and opening == ""
		"blend":
			return springs.size() >= 2
		"expedition":
			return staff.size() >= 2 and Quests.LIST.any(func(d): return quest_unlocked(d))
	return true


func _new_request() -> Dictionary:
	var held := []
	for r in requests:
		held.append(str(r.get("id", "")))
	var pool := Requests.LIST.filter(func(d): return not d["id"] in held and request_allowed(d))
	if pool.is_empty():
		return {"wait": Requests.NEXT_SEC}
	var def: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
	var need := float(_rng.randi_range(int(def["need"][0]), int(def["need"][1])))
	if def.get("scale", "") == "rate":
		need = maxf(10.0, round(rate() * need))
	return {"id": def["id"], "need": need, "base": float(tally.get(def["key"], 0.0))}


func _tick_requests(delta: float) -> void:
	_swap_wait = maxf(0.0, _swap_wait - delta)
	if opening != "":
		return
	while requests.size() < Requests.SLOTS:
		requests.append({"wait": 0.0})
	for i in requests.size():
		var r: Dictionary = requests[i]
		if not r.has("wait"):
			continue
		r["wait"] = float(r["wait"]) - delta
		if r["wait"] <= 0.0:
			requests[i] = {}   # _new_request が自分を「持っている頼み」に数えないように
			requests[i] = _new_request()


func request_def(i: int) -> Dictionary:
	if i < 0 or i >= requests.size():
		return {}
	return Requests.get_def(str(requests[i].get("id", "")))


func request_progress(i: int) -> float:
	var def := request_def(i)
	if def.is_empty():
		return 0.0
	var r: Dictionary = requests[i]
	return clampf(float(tally.get(def["key"], 0.0)) - float(r["base"]), 0.0, float(r["need"]))


func request_done(i: int) -> bool:
	var def := request_def(i)
	return not def.is_empty() and request_progress(i) >= float(requests[i]["need"])


func request_reward(i: int) -> float:
	var def := request_def(i)
	return 0.0 if def.is_empty() else maxf(20.0, rate() * float(def["reward"]))


## お礼を受け取る。空いた所には少しして次の頼みが来る
func claim_request(i: int) -> bool:
	if not request_done(i):
		return false
	var def := request_def(i)
	earn(request_reward(i))
	if def.has("fame"):
		fame = minf(Ads.MAX, fame + float(def["fame"]))
	if def.has("bond"):
		for p in pets:
			_add_pet_bond(p, float(def["bond"]))
	requests_done += 1
	jot("%sの頼み（%s）を片づけた" % [Requests.from_name(def), request_text(i)])
	requests[i] = {"wait": Requests.NEXT_SEC}
	save_game()
	changed.emit()
	return true


func can_swap_request(i: int) -> bool:
	return _swap_wait <= 0.0 and not request_def(i).is_empty() and not request_done(i)


func swap_wait() -> float:
	return _swap_wait


## 気が乗らない頼みを取り替える（そのあと少し待つ）
func swap_request(i: int) -> bool:
	if not can_swap_request(i):
		return false
	var old: Dictionary = requests[i]
	requests[i] = _new_request()
	if requests[i].has("wait"):   # ほかに頼めることがない
		requests[i] = old
		return false
	_swap_wait = Requests.SWAP_SEC
	changed.emit()
	return true


func request_text(i: int) -> String:
	var def := request_def(i)
	if def.is_empty():
		return ""
	var need := float(requests[i]["need"])
	if def.get("scale", "") == "rate":
		return str(def["text"]) % _short_yen(need)
	return str(def["text"]) % int(need)


func _short_yen(v: float) -> String:
	if v >= 100000000.0:
		return "%.1f億" % (v / 100000000.0)
	if v >= 10000.0:
		return "%.1f万" % (v / 10000.0)
	return str(int(v))


# ---------------------------------------------------------------- ペット

func _tick_pets(delta: float) -> void:
	for p in pets:
		p["pet_wait"] = maxf(0.0, float(p["pet_wait"]) - delta)
		p["feed_wait"] = maxf(0.0, float(p["feed_wait"]) - delta)
	# この時代の迷い子：まだ飼っていなければ、代のうちに一度だけ軒下に来る
	if stray != "" or stray_done:
		return
	var id := Pets.stray_for_era(str(era()["name"]))
	if id == "" or has_pet(id):
		return
	if _stray_wait < 0.0:
		_stray_wait = randf_range(Pets.STRAY_GAP.x, Pets.STRAY_GAP.y)
	_stray_wait -= delta
	if _stray_wait <= 0.0:
		stray = id
		stray_done = true
		jot(Pets.STRAY_LINES.get(id, "迷い子が来た"))
		stray_arrived.emit(id)
		changed.emit()


## 飼っている子の助けの合計（effect の種類ごと）
func pet_effect(kind: String) -> float:
	var v := 0.0
	for p in pets:
		if Pets.get_def(p["species"]).get("effect", "") == kind:
			v += Pets.effect_value(p)
	return v


func has_pet(species: String) -> bool:
	return pets.any(func(p): return p["species"] == species)


## いま迎えられる子：餌づけで懐いた動物と、軒下で待っている迷い子（飼っていない子だけ）
func adoptable() -> Array:
	var out := []
	for id in ["tanuki", "monkey", "boar"]:
		if Events.is_tamed(id) and not has_pet(id):
			out.append(id)
	if stray != "" and not has_pet(stray):
		out.append(stray)
	return out


func adopt(species: String) -> bool:
	if pets.size() >= Pets.MAX or not species in adoptable():
		return false
	var def := Pets.get_def(species)
	var names: Array = def["names"]
	pets.append({"species": species, "name": names[randi() % names.size()], "bond": 0.0, "pet_wait": 0.0, "feed_wait": 0.0})
	pet_book[species] = 1
	if species == stray:
		stray = ""
	jot("%sを宿で飼うことにした" % def["name"])
	save_game()
	changed.emit()
	return true


## 軒下の迷い子を見送る（次の代で、また来ることがある）
func decline_stray() -> void:
	if stray == "":
		return
	stray = ""
	stray_done = false   # この代のうちに、もう一度来ることもある
	_stray_wait = -1.0
	changed.emit()


## 飼っている子を里に帰す（懐いた動物はまた迎えられ、迷い子は先の代でまた来ることがある）
func release_pet(i: int) -> void:
	if i < 0 or i >= pets.size():
		return
	var p: Dictionary = pets[i]
	pets.remove_at(i)
	jot("%sの%sを見送った" % [Pets.get_def(p["species"])["name"], p["name"]])
	save_game()
	changed.emit()


func rename_pet(i: int, new_name: String) -> void:
	new_name = new_name.strip_edges().left(8)
	if i < 0 or i >= pets.size() or new_name == "":
		return
	pets[i]["name"] = new_name
	save_game()
	changed.emit()


func pet_feed_cost() -> int:
	return maxi(5, int(rate() * Pets.FEED_COST_SEC))


func can_pet(i: int) -> bool:
	return i >= 0 and i < pets.size() and float(pets[i]["pet_wait"]) <= 0.0


func can_feed_pet(i: int) -> bool:
	return i >= 0 and i < pets.size() and float(pets[i]["feed_wait"]) <= 0.0 and coins >= pet_feed_cost()


## なでる（ただ）。なつき度が少し上がる
func pet_pet(i: int) -> bool:
	if not can_pet(i):
		return false
	_add_pet_bond(pets[i], Pets.PET_GAIN)
	tally_add("pet")
	pets[i]["pet_wait"] = Pets.PET_SEC
	changed.emit()
	return true


## ごはん（お金がいる）。なつき度がたくさん上がる
func feed_pet(i: int) -> bool:
	if not can_feed_pet(i):
		return false
	coins -= pet_feed_cost()
	_add_pet_bond(pets[i], Pets.FEED_GAIN)
	tally_add("pet")
	pets[i]["feed_wait"] = Pets.FEED_SEC
	save_game()
	changed.emit()
	return true


func _add_pet_bond(p: Dictionary, gain: float) -> void:
	gain *= 1.0 + annex_effect("pet_bond")   # 犬小屋・猫の寝床
	var before := Pets.bond_word(float(p["bond"]))
	p["bond"] = minf(Pets.BOND_MAX, float(p["bond"]) + gain)
	var after := Pets.bond_word(float(p["bond"]))
	if after != before:
		jot("%sが「%s」になった" % [p["name"], after])


## 知名度で客がよく来る割合（0.25 なら +25%）
func fame_visit() -> float:
	return Ads.VISIT_MAX * fame / Ads.MAX


## 知名度で名物客が来やすくなる倍率
## 名物客の来てもらう条件を、この代で満たしているか
func famous_ready(g: Dictionary) -> bool:
	return need_met(g.get("need", {}))


## 条件（名物客・幻の湯のかけらの need）を、この代で満たしているか
func need_met(n: Dictionary) -> bool:
	if n.has("stars") and stars() < int(n["stars"]):
		return false
	if n.has("springs") and springs.size() < int(n["springs"]):
		return false
	if n.has("spring") and not springs.has(n["spring"]):
		return false
	if n.has("baths") and baths < int(n["baths"]):
		return false
	if n.has("kitchen") and kitchen_level < int(n["kitchen"]):
		return false
	if n.has("blend") and blend == "":
		return false
	return true


## この時代に来られる名物客（条件を満たした人だけ）
func famous_now() -> Array:
	return Famous.for_era(era()["name"]).filter(func(g): return famous_ready(g))


func fame_famous() -> float:
	return (1.0 + Ads.FAMOUS_MAX * fame / Ads.MAX) * (1.0 + pet_effect("famous") + annex_effect("famous"))


func ad_methods() -> Array:
	return Ads.methods(era()["name"])


func ad_cost(def: Dictionary) -> int:
	return maxi(10, int(rate() * float(def["sec"])))


func ad_wait(def: Dictionary) -> float:
	return float(_ad_ready.get(def["name"], 0.0))


func can_advertise(i: int) -> bool:
	var list := ad_methods()
	if i < 0 or i >= list.size():
		return false
	return ad_wait(list[i]) <= 0.0 and coins >= ad_cost(list[i])


## 宣伝を打つ（i は ad_methods() の番号）
func advertise(i: int) -> bool:
	if not can_advertise(i):
		return false
	var def: Dictionary = ad_methods()[i]
	coins -= ad_cost(def)
	fame = minf(Ads.MAX, fame + float(def["fame"]) * (1.0 + pet_effect("fame") + regular_effect("fame") + Ads.LV_FAME * (ad_level() - 1)))
	_ad_ready[def["name"]] = Ads.COOLDOWN
	tally_add("ads")
	jot("%s。知名度が %d になった" % [def["line"], int(fame)])
	var before := ad_level()
	ad_points += int(Ads.POINTS[mini(i, Ads.POINTS.size() - 1)])
	if ad_level() > before:
		jot("宣伝の腕が上がった：宣伝Lv%d（宣伝の効き目 +%d%%・自然に上がる速さ +%d%%）" % [ad_level(), int(Ads.LV_FAME * (ad_level() - 1) * 100), int(Ads.LV_GROW * (ad_level() - 1) * 100)], true)
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- 大繁盛
# ときどき（遊んでいる時間で20〜40分に1回）客がどっと来る。30秒のあいだ客が3倍来て、そのぶん支払いも増える。
# 見ているだけで気持ちいい放置のご褒美。留守中には起きない

const BUSTLE_SEC := 30.0
const BUSTLE_MULT := 3.0
const BUSTLE_GAP := [1200.0, 2400.0]


func _tick_bustle(delta: float) -> void:
	if bustle_left > 0.0:
		bustle_left -= delta
		if bustle_left <= 0.0:
			bustle_left = 0.0
			bustle_changed.emit(false)
		return
	if _bustle_wait <= 0.0:
		_bustle_wait = _rng.randf_range(BUSTLE_GAP[0], BUSTLE_GAP[1])
	_bustle_wait -= delta * (1.0 + annex_effect("bustle"))   # 芝居小屋があると早く来る
	if _bustle_wait <= 0.0 and opening == "" and not staff.is_empty():
		start_bustle()


func start_bustle() -> void:
	bustle_left = BUSTLE_SEC
	_bustle_wait = 0.0
	jot("大繁盛！ 客がどっと押し寄せた")
	bustle_changed.emit(true)


# ---------------------------------------------------------------- 湯船

## 湯船の値段の曲線。初代がおよそ1時間半で代替わりできるように合わせてある
## （tools/simulate.tscn で、オートで遊んだときの時間を測れる）
const BATH_BASE := 15.0
const BATH_GROWTH := 1.2

## 次の湯船の値段（放置ゲームでよく使う、少しずつ上がる曲線）
func bath_cost() -> int:
	return int(BATH_BASE * pow(BATH_GROWTH, baths - 1) * (1.0 - skill_sum("bath_discount")) * (1.0 - bonus("cost_discount")))


## 湯の質を次のLvに上げるのに要る「湯で働く人の体力の合計」。Lv BATH_NEED_FROM までは要らない
const BATH_NEED_FROM := 10
const BATH_NEED_BASE := 40.0
const BATH_NEED_STEP := 3.0


func bath_need() -> int:
	if baths < BATH_NEED_FROM:
		return 0
	return int(BATH_NEED_BASE + BATH_NEED_STEP * (baths - BATH_NEED_FROM))


## 湯に配置している人（遠征に出ていない人）の体力の合計
func bath_power() -> int:
	var v := 0
	for m in staff:
		if m.get("post", "") == "bath" and not is_away(m):
			v += StaffTraits.stat(m, "体力")
	return v


## 湯の質を上げられるか：温泉があって、お金が足りて、湯で働く人の体力の合計が足りている
func can_buy_bath() -> bool:
	return built.has("pool") and coins >= bath_cost() and bath_power() >= bath_need()


func buy_bath() -> bool:
	var cost := bath_cost()
	if not can_buy_bath():
		return false
	coins -= cost
	baths += 1
	tally_add("baths")
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- 従業員

## 雇える人数の上限：湯船3つごとに1人増える
func max_staff() -> int:
	return mini(1 + int(baths / 3.0) + int(skill_sum("staff_slots")) + int(annex_effect("staff_slots")), NAMES.size())


## 雇える人数が、登場する人の数で止まっているか（全員そろうところまで来た）
func staff_all_here() -> bool:
	return 1 + int(baths / 3.0) + int(skill_sum("staff_slots")) + int(annex_effect("staff_slots")) >= NAMES.size()


## 雇う値段のもと（何人目か）。入れ替えの値段もこれで決まる
func hire_base_cost() -> int:
	return int(50.0 * pow(1.6, staff.size()))


## レア度ごとの雇う値段の倍率（★1並〜★6幻）
const RARITY_HIRE_COST := [1.0, 1.5, 2.5, 4.0, 6.0, 9.0]
## レア度ごとの雇用条件（宿の★と、掘った源泉の数）。伝説の跡継ぎには条件なし
const RARITY_HIRE_NEED := [
	{}, {},
	{"stars": 2},
	{"stars": 3},
	{"stars": 4, "springs": 3},
	{"stars": 5, "springs": 5},
]


## 候補を雇う値段。index を省くと、いちばん安い候補の値段
func hire_cost(index: int = -1) -> int:
	if index < 0 or index >= candidates.size():
		var low := -1
		for i in candidates.size():
			var c := hire_cost(i)
			if low < 0 or c < low:
				low = c
		return hire_base_cost() if low < 0 else low
	var r := StaffTraits.rarity(candidates[index])
	return int(hire_base_cost() * float(RARITY_HIRE_COST[r - 1]))


## 雇用条件のうち、まだ足りないもの（空なら雇える）
func hire_missing(m: Dictionary) -> Array:
	if m.get("lineage", "") != "":
		return []
	var need: Dictionary = RARITY_HIRE_NEED[StaffTraits.rarity(m) - 1]
	var out: Array = []
	if stars() < int(need.get("stars", 0)):
		out.append("宿★%d" % int(need["stars"]))
	if springs.size() < int(need.get("springs", 0)):
		out.append("源泉%dつ" % int(need["springs"]))
	return out


## 雇用条件の文（条件なしなら空）
func hire_need_text(m: Dictionary) -> String:
	if m.get("lineage", "") != "":
		return ""
	var need: Dictionary = RARITY_HIRE_NEED[StaffTraits.rarity(m) - 1]
	var parts: Array = []
	if need.has("stars"):
		parts.append("宿★%d" % int(need["stars"]))
	if need.has("springs"):
		parts.append("源泉%dつ" % int(need["springs"]))
	return "・".join(parts)


func can_hire(index: int = 0) -> bool:
	return built.has("office") and staff.size() < max_staff() and index >= 0 and index < candidates.size() \
		and coins >= hire_cost(index) and hire_missing(candidates[index]).is_empty()


## 今すぐ雇える候補がいるか
func can_hire_any() -> bool:
	for i in candidates.size():
		if can_hire(i):
			return true
	return false


## 雇用所の候補から1人雇う
func hire(index: int = 0) -> bool:
	if not can_hire(index):
		return false
	var cost := hire_cost(index)
	coins -= cost
	var m: Dictionary = candidates[index]
	candidates.remove_at(index)
	if _name_taken(m["name"]):   # 同じ人は2人雇えない（古いセーブの候補など）
		coins += cost
		_purge_candidates()
		changed.emit()
		return false
	m["post"] = default_post(m)
	staff.append(m)
	_purge_candidates()
	add_feat("hires")
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- 雇用所
# ランクを上げると、並ぶ人数が増え、能力の高い人や特技を2つ持つ人が来やすくなり、
# 候補の入れ替わりも早くなる。

const OFFICE_MAX := 5
const OFFICE := [
	# ランク1〜5：並ぶ人数, 能力の上乗せ, 特技2つの確率, 入れ替わりの間隔（秒）
	{"slots": 2, "stat_bonus": 0, "two_talents": 0.15, "refresh": 900.0},
	{"slots": 3, "stat_bonus": 4, "two_talents": 0.25, "refresh": 720.0},
	{"slots": 3, "stat_bonus": 8, "two_talents": 0.35, "refresh": 600.0},
	{"slots": 4, "stat_bonus": 12, "two_talents": 0.45, "refresh": 480.0},
	{"slots": 4, "stat_bonus": 16, "two_talents": 0.6, "refresh": 360.0},
]


func office() -> Dictionary:
	return OFFICE[clampi(office_level, 1, OFFICE_MAX) - 1]


func office_upgrade_cost() -> int:
	return int(400.0 * pow(4.0, office_level - 1))


func can_upgrade_office() -> bool:
	return office_level < OFFICE_MAX and coins >= office_upgrade_cost()


func upgrade_office() -> bool:
	if not can_upgrade_office():
		return false
	coins -= office_upgrade_cost()
	office_level += 1
	while candidates.size() < int(office()["slots"]):
		var c := _make_candidate()
		if c.is_empty():
			break
		candidates.append(c)
	save_game()
	changed.emit()
	return true


## 今すぐ候補を入れ替える（雇う値段の2割）
func reroll_cost() -> int:
	return int(hire_base_cost() * 0.2)


func can_reroll() -> bool:
	return coins >= reroll_cost()


func reroll_candidates() -> bool:
	if not can_reroll():
		return false
	coins -= reroll_cost()
	_refill_candidates()
	save_game()
	return true


func _refill_candidates() -> void:
	candidates = []
	for _i in int(office()["slots"]):
		var c := _make_candidate()
		if c.is_empty():
			break   # もう雇っていない人がいない
		candidates.append(c)
	# 伝説の従業員の子や孫が、ときどき雇用所に来る
	if not candidates.is_empty() and not legends.is_empty() and _rng.randf() < LEGEND_CHILD_CHANCE:
		_put_descendant_first(legends[_rng.randi_range(0, legends.size() - 1)])
		jot("雇用所に%s（%s）が来ている" % [candidates[0]["lineage"], candidates[0]["name"]], true)
	office_refresh_left = float(office()["refresh"])
	changed.emit()


## 雇う前の候補を作る。能力に合わせて、いちばん向いている役割に就く。
## もう雇っている人と、いま並んでいる人は来ない。来られる人がいなければ {} を返す
func _make_candidate() -> Dictionary:
	var used := {}
	for c in candidates:
		used[c["name"]] = true
	for c in opening_choices:
		used[c["name"]] = true
	var name_ := _pick_name(used)
	if name_ == "":
		return {}
	var stats := StaffTraits.roll_stats(name_, _rng)
	for st in stats:
		stats[st] = mini(StaffTraits.STAT_MAX, int(stats[st]) + int(office()["stat_bonus"]))
	var m := {
		"name": name_,
		"role": "受付",
		"trait": _pick_trait(),
		"level": 1,
		"xp": 0.0,
		"item": "",
		"skills": [],
		"career": {},
		"licenses": [],
		"study": {},
		"study_apt": Licenses.roll_aptitude(_rng),
		"stats": stats,
		"talents": StaffTraits.roll_talents(_rng, float(office()["two_talents"])),
		"birthday": _roll_birthday(),
		"rarity": StaffTraits.roll_rarity(_rng, office_level),
	}
	StaffTraits.apply_birth(m)   # 性格とレア度で能力が変わる
	m["role"] = StaffTraits.best_role(m, unlocked_roles())
	# まれにレア役割の人が来る（雇用所のランクが高いほど来やすい）
	if _rng.randf() < Roles.RARE_CHANCE_PER_OFFICE * office_level:
		var rares := Roles.rare_roles()
		var r: String = rares[_rng.randi_range(0, rares.size() - 1)]
		m["role"] = r
		m["rare_role"] = r
	return m


## いま雇える・付け替えられる役割（雇用所のランクで増える）
func unlocked_roles() -> Array:
	return Roles.unlocked(office_level)


## 役割を付け替える。技は役割ごとなので覚え直し（ポイントは戻る）
func staff_set_role(index: int, role: String) -> bool:
	if index < 0 or index >= staff.size() or not can_take_role(staff[index], role):
		return false
	var m: Dictionary = staff[index]
	if m["role"] == role:
		return false
	m["role"] = role
	m["skills"] = []
	save_game()
	changed.emit()
	return true


## 役割の働きの強さ（レベル × 適性 × 装備 × 技・特技）
func work_level(member: Dictionary) -> float:
	if is_away(member):
		return 0.0
	var it: String = member.get("item", "")
	return member["level"] * StaffTraits.aptitude_multiplier(member) * (1.0 + Items.effect(it, "role")) * (1.0 + member_bonus(member, "power"))


## 1人の従業員の、技・特技・資格・職歴を合わせた効果
func member_bonus(member: Dictionary, key: String) -> float:
	var v := StaffSkills.member_sum(member, key) + StaffTraits.talent_sum(member, key, _hour) + Licenses.member_sum(member, key)
	if key == "power":
		v += float(Roles.CAREER_RANKS[career_rank(member, member["role"])]["power"])
	return v


# ---------------------------------------------------------------- 職歴・転職・資格
# 職歴：役割ごとに働いた時間がたまり、見習い → 一人前 → 熟練 → 達人 と上がる。
#       ランクが高いほど、その役割での働きが上がる。役割を変えても職歴は残る。
# 転職：上級職（女将・板長など）は、決まった役割の職歴と資格がそろうと付け替えられる。
# 資格：お金と時間をかけて勉強すると取れる。ずっと効くバフ。

func career_rank(member: Dictionary, role: String) -> int:
	return Roles.career_rank(float(member.get("career", {}).get(role, 0.0)))


func _work_time(member: Dictionary, seconds: float) -> void:
	var career: Dictionary = member["career"]
	var role: String = member["role"]
	var before := career_rank(member, role)
	career[role] = float(career.get(role, 0.0)) + seconds
	var after := career_rank(member, role)
	if after > before:
		career_up.emit(member, role, Roles.CAREER_RANKS[after]["name"])
	# 勉強
	var study: Dictionary = member["study"]
	if not study.is_empty():
		study["left"] = float(study["left"]) - seconds * (1.0 + annex_effect("study"))   # 寺子屋
		if study["left"] <= 0.0:   # 試験
			var id: String = study["id"]
			member["study"] = {}
			if _rng.randf() < Licenses.pass_chance(member, id):
				if not member["licenses"].has(id):
					member["licenses"].append(id)
				add_feat("licenses")
				license_got.emit(member, Licenses.get_def(id))
			else:
				license_failed.emit(member, Licenses.get_def(id))


## この人がその役割に就けるか（上級職は職歴と資格、ふつうの役割は雇用所のランク）
func can_take_role(member: Dictionary, role: String) -> bool:
	var def := Roles.get_def(role)
	if def.is_empty():
		return false
	if def.get("rare", false):
		return member.get("rare_role", "") == role   # レア役割はその人だけ
	if not def.get("advanced", false):
		return unlocked_roles().has(role)
	return missing_for_role(member, role).is_empty()


## 上級職に足りないもの（文字の一覧。そろっていれば空）
func missing_for_role(member: Dictionary, role: String) -> Array:
	var out := []
	var req: Dictionary = Roles.get_def(role).get("requires", {})
	var career_req: Dictionary = req.get("career", {})
	for r in career_req:
		if career_rank(member, r) < int(career_req[r]):
			out.append("%s%s" % [r, Roles.CAREER_RANKS[int(career_req[r])]["name"]])
	var lic: String = req.get("license", "")
	if lic != "" and not member.get("licenses", []).has(lic):
		out.append(Licenses.get_def(lic)["name"])
	return out


## 資格の勉強に要る資格（1つでも配列でもよい）
func _need_licenses(need: Dictionary) -> Array:
	var v = need.get("license", [])
	return v if typeof(v) == TYPE_ARRAY else [v]


## 資格の勉強を始められるか（理由の文字。始められれば空）
func study_block(index: int, id: String) -> String:
	if index < 0 or index >= staff.size():
		return "?"
	var m: Dictionary = staff[index]
	var def := Licenses.get_def(id)
	if def.is_empty():
		return "?"
	if m["licenses"].has(id):
		return "取得済み"
	if not m["study"].is_empty():
		return "ほかの資格を勉強中"
	var need: Dictionary = def["need"]
	for lic in _need_licenses(need):
		if not m["licenses"].has(lic):
			return "先に%s" % Licenses.get_def(lic)["name"]
	for k in need:
		if k == "license":
			continue
		if StaffTraits.stat(m, k) < int(need[k]):
			return "%s %d以上" % [k, int(need[k])]
	if coins < int(def["cost"]):
		return "お金が足りない"
	return ""


func start_study(index: int, id: String) -> bool:
	if study_block(index, id) != "":
		return false
	var m: Dictionary = staff[index]
	coins -= int(Licenses.get_def(id)["cost"])
	m["study"] = {"id": id, "left": Licenses.study_sec(m, id)}
	save_game()
	changed.emit()
	return true


func _update_hour() -> void:
	_hour = int(Time.get_datetime_dict_from_system()["hour"])


## 次のレベルまでに必要な経験値
func xp_to_next(level: int) -> float:
	return 30.0 * pow(level, 1.5)


func _gain_xp(member: Dictionary, seconds: float) -> int:
	var team := 0.0   # ほかの人の「世話焼き」
	for other in staff:
		if not is_same(other, member):
			team += member_bonus(other, "team_xp")
	team += kakun_sum("team_xp")
	member["xp"] += seconds * float(StaffTraits.personality(member)["xp"]) * StaffTraits.xp_multiplier(member) * (1.0 + Items.effect(member.get("item", ""), "xp") + member_bonus(member, "xp") + team + blend_effect("xp") + inn_effect("xp") + (Seasons.BIRTHDAY_XP if is_birthday(member) else 0.0)) * festival_multiplier("kagura", 2.0)
	var ups := 0
	var cap := level_cap(member)
	while member["xp"] >= xp_to_next(member["level"]):
		if int(member["level"]) >= cap:   # 持ち場のLvまで。経験は次のLvの手前でとめておく（上限が上がればすぐ上がる）
			member["xp"] = xp_to_next(member["level"])
			break
		member["xp"] -= xp_to_next(member["level"])
		member["level"] += 1
		StaffTraits.grow(member, _rng)
		ups += 1
		tally_add("levels")
		staff_leveled.emit(member)
	return ups


## もう雇っている人と同じ人を、雇用所の列から外す
func _purge_candidates() -> void:
	candidates = candidates.filter(func(c): return not _name_taken(c["name"]))


func _name_taken(name_: String) -> bool:
	for member in staff:
		if member["name"] == name_:
			return true
	return false


func _pick_name(used: Dictionary = {}) -> String:
	used = used.duplicate()
	for member in staff:
		used[member["name"]] = true
	var pool := NAMES.filter(func(n): return not used.has(n))
	if pool.is_empty():
		return ""   # 全員そろっている（同じ人は出さない）
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _pick_trait() -> String:
	return StaffTraits.roll_personality(_rng)


# ---------------------------------------------------------------- 温泉採掘

func spring_multiplier() -> float:
	var best := 1.0
	for sp in SPRINGS:
		if springs.has(sp["id"]):
			best = maxf(best, sp["mult"])
	return best


## いちばん良い源泉の名前（まだなければ空文字）
func best_spring_name() -> String:
	var name_ := ""
	for sp in SPRINGS:
		if springs.has(sp["id"]):
			name_ = sp["name"]
	return name_


## 次に目指す源泉（いま掘れる深さの中に残っていなければ空の辞書）
func next_spring() -> Dictionary:
	var sp := next_spring_any()
	if sp.is_empty() or float(sp["depth"]) > depth_cap():
		return {}
	return sp


## 深さの上限を気にしない、次の源泉（全部見つけたら空）
func next_spring_any() -> Dictionary:
	for sp in SPRINGS:
		if not springs.has(sp["id"]):
			return sp
	return {}


func drill_def() -> Dictionary:
	return DRILL_LV[clampi(drill_level, 1, DRILL_LV.size()) - 1]


## この時代に掘れる深さ
func era_depth() -> float:
	return ERA_DEPTH[clampi(generation - 1, 0, ERA_DEPTH.size() - 1)]


## いま掘れる深さ：時代の深さと採掘機の深さの浅いほう
func depth_cap() -> float:
	return minf(era_depth(), float(drill_def()["depth"]))


func drill_upgrade_cost() -> int:
	if drill_level >= DRILL_LV.size():
		return 0
	return int(DRILL_LV[drill_level]["cost"])


func can_upgrade_drill() -> bool:
	return built.has("pool") and drill_level < DRILL_LV.size() and coins >= drill_upgrade_cost()


func upgrade_drill() -> bool:
	if not can_upgrade_drill():
		return false
	coins -= drill_upgrade_cost()
	drill_level += 1
	jot("採掘機が Lv%d になった（%dmまで掘れる）" % [drill_level, int(drill_def()["depth"])], true)
	save_game()
	changed.emit()
	return true


## 採掘機の Lv3 から：手が空いたら、次の源泉を自動で掘り始める（オートでなくても）
func _drill_machine_auto() -> void:
	if opening == "" and bool(drill_def()["auto"]) and can_start_drill():
		start_drill()


## 初代のはじめは、2つ目の源泉までを早く掘れる（最初の15分のうちに「当たり」を1つ見せる）
const FIRST_DIG_BOOST := 2.5


func drill_speed() -> float:
	return (FIRST_DIG_BOOST if generation == 1 and springs.size() < 2 else 1.0) * DRILL_SPEED * float(drill_def()["speed"]) * (1.0 + 0.1 * staff.size()) * (1.0 + bonus("drill_speed") + blend_effect("drill_speed") + inn_effect("drill_speed"))


## 採掘の値段（家訓「源泉の地図」と採掘機の Lv で安くなる）
func spring_cost(sp: Dictionary) -> int:
	return int(float(sp.get("cost", 0)) * (1.0 - kakun_sum("spring_discount")) * (1.0 - float(drill_def()["discount"])))


func can_start_drill() -> bool:
	var target := next_spring()
	return built.has("pool") and not drilling and not target.is_empty() and coins >= spring_cost(target)


func start_drill() -> bool:
	if not can_start_drill():
		return false
	coins -= spring_cost(next_spring())
	drilling = true
	save_game()
	changed.emit()
	return true


## 掘り進める。源泉に届いたら見つけた源泉を返す（届かなければ空）
func _drill(seconds: float) -> Dictionary:
	if not drilling:
		return {}
	var target := next_spring()
	if target.is_empty():
		drilling = false
		return {}
	depth = minf(depth + drill_speed() * seconds, target["depth"])
	if depth >= target["depth"]:
		drilling = false
		springs.append(target["id"])
		spring_book[target["id"]] = int(spring_book.get(target["id"], 0)) + 1
		spring_found.emit(target)
		give_item("yudama" if target["id"] == "kinsen" else "")
		save_game()
		return target
	return {}


# ---------------------------------------------------------------- 湯の勢いと復活祭、湯のブレンド（決まりは blends.gd）

func spring_order() -> Array:
	return SPRINGS.map(func(sp): return sp["id"])


func spring_def(id: String) -> Dictionary:
	for sp in SPRINGS:
		if sp["id"] == id:
			return sp
	return {}


## 混ぜ湯の効果（使っていなければ 0）
func blend_effect(kind: String) -> float:
	if blend == "":
		return 0.0
	var def := Blends.get_def(blend)
	return float(def["value"]) if def["effect"] == kind else 0.0


## 復活祭の最中で、その種類なら mult、そうでなければ 1
func festival_multiplier(id: String, mult: float) -> float:
	return mult if festival.get("id", "") == id else 1.0


## 客が1組湯を使った：勢いが少し落ちる
func _use_vigor() -> void:
	vigor = maxf(Blends.VIGOR_MIN, vigor - Blends.VIGOR_USE * (1.0 - blend_effect("vigor_keep")) * (1.0 - annex_effect("vigor_keep")))
	_vigor_low = minf(_vigor_low, vigor)


func _tick_vigor(delta: float) -> void:
	if not festival.is_empty():
		festival["left"] = float(festival["left"]) - delta
		if festival["left"] <= 0.0:
			festival = {}
	var regen := Blends.REST_REGEN * (1.0 + annex_effect("vigor_rest")) if resting else Blends.VIGOR_REGEN
	vigor = minf(1.0, vigor + regen * delta)
	if vigor >= 1.0:
		_recovered()


## 勢いが全快した。落ちてからなら復活祭
func _recovered() -> void:
	resting = false
	if _vigor_low <= Blends.FESTIVAL_BELOW:
		_start_festival()
	_vigor_low = 1.0


func _start_festival() -> void:
	var def: Dictionary = Blends.FESTIVALS[_rng.randi_range(0, Blends.FESTIVALS.size() - 1)]
	if def["id"] == "mikoshi":
		earn(rate() * 120.0)
	else:
		festival = {"id": def["id"], "left": Blends.FESTIVAL_SEC}
		festival_book[def["id"]] = int(festival_book.get(def["id"], 0)) + 1
	jot("湯の勢いが戻った！ 復活祭「%s」：%s" % [def["name"], def["line"]], true)
	festival_started.emit(def)
	changed.emit()


## 湯を休ませる：勢いが戻るまで入浴料は入らない
func rest_spring() -> bool:
	if resting or vigor >= 1.0:
		return false
	resting = true
	changed.emit()
	return true


func redig_cost() -> int:
	return int(rate() * Blends.REDIG_SEC)


func can_redig() -> bool:
	return vigor < 1.0 and coins >= redig_cost()


## 掘り直す：お金を払って、すぐに勢いを全快にする
func redig_spring() -> bool:
	if not can_redig():
		return false
	coins -= redig_cost()
	vigor = 1.0
	_recovered()
	save_game()
	changed.emit()
	return true


func festival_def() -> Dictionary:
	return Blends.festival_def(str(festival.get("id", "")))


## 混ぜる値段（材料の源泉の採掘費の半分）
func blend_cost(ids: Array) -> int:
	var total := 0.0
	for id in ids:
		total += float(spring_def(str(id)).get("cost", 0))
	return int(total * Blends.COST_SHARE)


func can_blend(ids: Array) -> bool:
	if ids.size() < 2 or ids.size() > 3:
		return false
	for id in ids:
		if not springs.has(id):
			return false
	return Blends.key_of(ids, spring_order()) != blend and coins >= blend_cost(ids)


## 源泉を2つか3つ混ぜる。できた湯の中身を返す（混ぜられなければ空）
func make_blend(ids: Array) -> Dictionary:
	if not can_blend(ids):
		return {}
	coins -= blend_cost(ids)
	tally_add("blend")
	blend = Blends.key_of(ids, spring_order())
	var def := Blends.get_def(blend)
	var first := Blends.is_named(blend) and not blend_book.has(blend)
	blend_book[blend] = int(blend_book.get(blend, 0)) + 1
	var parts := []
	for id in blend.split("+"):
		parts.append(spring_def(id)["name"])
	if first:
		jot("%sを混ぜて「%s」ができた！ 図鑑に載った（%s）" % ["と".join(parts), def["name"], Blends.effect_text(def)], true)
	else:
		jot("%sを混ぜて「%s」にした" % ["と".join(parts), def["name"]])
	blend_made.emit(def, first)
	save_game()
	changed.emit()
	return def


## ブレンド図鑑に載っている数（名前つきのものだけ）
func blend_book_count() -> int:
	var n := 0
	for k in blend_book:
		if Blends.is_named(k):
			n += 1
	return n


# ---------------------------------------------------------------- 宿・温泉・料理の評価
# 3つの評価値と、その合計で決まる宿のランク（★1〜5）。
#   宿（快適さ）：改装の段階と受付のレベル → 客がよく来る（イベントの間隔が短くなる）
#   温泉（湯の質）：湯船の数・見つけた源泉・湯番のレベル → 収入アップ
#   料理（味）：台所の段階と料理人のレベル → 客の報酬アップ
#   ★ランク：収入 +5% ずつ

const STAR_STEPS := [60, 120, 200, 300]   # ★2, ★3, ★4, ★5 になる合計値


## 技・特技による評価の上乗せ（役割の rating が kind の人だけ）
func _role_rating(kind: String) -> int:
	var n := 0
	for m in staff:
		if Roles.get_def(m["role"]).get("rating", "") == kind:
			n += int(member_bonus(m, "rating"))
	return n


func param_inn() -> int:
	return 10 + inn_level * 12 + int(role_sum("rating_inn")) + _role_rating("inn") + garden_stage() * GARDEN_RATING


func param_onsen() -> int:
	return 10 + baths + springs.size() * 12 + (BATHS_RATING if ashiyu else 0) + (BATHS_RATING if uchiyu else 0) + int(role_sum("rating_onsen")) + _role_rating("onsen") + int(kakun_sum("rating_onsen")) + int(blend_effect("rating_onsen"))


func param_food() -> int:
	return 10 + kitchen_level * 12 + int(role_sum("rating_food")) + _role_rating("food") + ingredient_rating() + int(kakun_sum("rating_food")) + int(inn_effect("rating_food"))


# ---------------------------------------------------------------- 食材
# 農家・漁師・猟師・山菜採りが食材をとって倉庫にため、料理人が使う。
# 倉庫にある食材の種類が多いほど料理の評価が上がる。

func _tick_ingredients(seconds: float) -> void:
	var use := role_sum("cook") * Roles.COOK_USE * seconds
	for id in Roles.INGREDIENTS:
		var have := float(ingredients.get(id, 0.0)) + role_sum("produce_" + id) * seconds
		if annex_effect("grow_" + id) > 0.0:   # 畑・釣り堀：その役割の人がいなくても少しずつとれる
			have += Annexes.GROW_PER_SEC * seconds * (1.0 + (annex_effect("grow_" + id) if role_sum("produce_" + id) > 0.0 else 0.0))
		ingredients[id] = clampf(have - use, 0.0, Roles.INGREDIENT_CAP)


## 倉庫にある食材の種類 × 8（料理人がいるときだけ）
func ingredient_rating() -> int:
	if role_sum("cook") <= 0.0:
		return 0
	var n := 0
	for id in Roles.INGREDIENTS:
		if float(ingredients.get(id, 0.0)) >= 1.0:
			n += 1
	return n * Roles.INGREDIENT_RATING


func stars() -> int:
	var total := param_inn() + param_onsen() + param_food()
	var n := 1
	for step in STAR_STEPS:
		if total >= step:
			n += 1
	return n


## 次の★まで：{"next": 次の★（5なら0）, "from": 今の★の合計の下限, "to": 次の★の合計, "total": 今の合計, "order": 低い順の ["food", …]}
func star_progress() -> Dictionary:
	var total := param_inn() + param_onsen() + param_food()
	var st := stars()
	var lo := 0 if st <= 1 else int(STAR_STEPS[st - 2])
	var hi := int(STAR_STEPS[st - 1]) if st - 1 < STAR_STEPS.size() else lo
	var vals := {"inn": param_inn(), "onsen": param_onsen(), "food": param_food()}
	var order := vals.keys()
	order.sort_custom(func(a, b): return vals[a] < vals[b])
	return {"next": st + 1 if hi > lo else 0, "from": lo, "to": hi, "total": total, "order": order}


func onsen_multiplier() -> float:
	return 1.0 + param_onsen() / 400.0


func star_multiplier() -> float:
	return 1.0 + 0.05 * (stars() - 1)


## 客の報酬にかかる倍率（料理）
func food_multiplier() -> float:
	return 1.0 + param_food() / 100.0


## イベントの間隔にかかる倍率（宿）。1より小さいほどよく起きる
func inn_gap_multiplier() -> float:
	return 100.0 / (100.0 + param_inn())


func inn_upgrade_cost() -> int:
	return int(300.0 * pow(2.2, inn_level) * (1.0 - bonus("cost_discount")))


func kitchen_upgrade_cost() -> int:
	return int(300.0 * pow(2.2, kitchen_level) * (1.0 - bonus("cost_discount")))


func upgrade_inn() -> bool:
	var cost := inn_upgrade_cost()
	if coins < cost:
		return false
	coins -= cost
	inn_level += 1
	save_game()
	changed.emit()
	return true


func upgrade_kitchen() -> bool:
	var cost := kitchen_upgrade_cost()
	if coins < cost:
		return false
	coins -= cost
	kitchen_level += 1
	if kitchen_level == 1 and dish == "" and dish_choices.is_empty():
		_make_dish_choices()
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- お土産屋（装備の仕入れ）

func _tick_shop(delta: float) -> void:
	shop_restock_left -= delta
	if shop_restock_left <= 0.0 or shop_stock.is_empty():
		_restock_shop()


## 棚を選んだジャンルの品で並べ直す
func _restock_shop() -> void:
	shop_restock_left = Shop.RESTOCK_SEC
	var g := Shop.get_genre(shop_genre)
	var pool: Array = g.get("items", [])
	var total := 0
	for id in pool:
		total += Items.WEIGHTS[int(Items.get_def(id).get("rarity", 0))]
	shop_stock = []
	var r := rate()
	for _i in Shop.STOCK:
		var pick: String = pool[0]
		var x := _rng.randi_range(1, total)
		for id in pool:
			x -= Items.WEIGHTS[int(Items.get_def(id).get("rarity", 0))]
			if x <= 0:
				pick = id
				break
		var grade := Shop.roll_grade(_rng)
		shop_stock.append({"key": Items.make_key(pick, grade, 0), "price": Shop.price(Items.get_def(pick), grade, r), "sold": false})


## 仕入れるジャンルを選ぶ（次の仕入れから）
func set_shop_genre(id: String) -> void:
	if Shop.get_genre(id).is_empty():
		return
	shop_genre = id
	save_game()
	changed.emit()


func shop_restock_price() -> int:
	return Shop.restock_price(rate())


## 待たずに仕入れ直す（お金がかかる）
func restock_shop_now() -> bool:
	var cost := shop_restock_price()
	if coins < cost or not built.has("shop"):
		return false
	coins -= cost
	_restock_shop()
	save_game()
	changed.emit()
	return true


## 棚の i 番目を買う。持ち物に入る
func buy_shop(i: int) -> bool:
	if i < 0 or i >= shop_stock.size():
		return false
	var s: Dictionary = shop_stock[i]
	if s["sold"] or coins < int(s["price"]) or not built.has("shop"):
		return false
	coins -= int(s["price"])
	s["sold"] = true
	_add_item(str(s["key"]))
	tally_add("shop_buys")
	jot("お土産屋で%sを仕入れた（%s）" % [Items.display_name(str(s["key"])), Items.describe(str(s["key"]))])
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- アイテム

## アイテムを1つ手に入れる（id が空ならランダム）。ランクもランダム
func give_item(id: String = "") -> Dictionary:
	if id == "":
		id = Items.roll(_rng)
	var key := Items.make_key(id, Items.roll_grade(_rng), 0)
	_add_item(key)
	var def := Items.get_def(key).duplicate()
	def["key"] = key
	def["display"] = Items.display_name(key)
	item_found.emit(def)
	changed.emit()
	return def


func _add_item(key: String, n: int = 1) -> void:
	items[key] = int(items.get(key, 0)) + n
	if items[key] <= 0:
		items.erase(key)


## 従業員にアイテムを装備させる。key が空なら外す。前に付けていた物は持ち物に戻る
func equip(member_index: int, key: String) -> bool:
	if member_index < 0 or member_index >= staff.size():
		return false
	if key != "" and int(items.get(key, 0)) <= 0:
		return false
	var member: Dictionary = staff[member_index]
	var old: String = member.get("item", "")
	if old != "":
		_add_item(old)
	if key != "":
		_add_item(key, -1)
	member["item"] = key
	save_game()
	changed.emit()
	return true


## 強化の値段（鍛冶屋があると安い）
func enhance_cost(key: String) -> int:
	return int(Items.enhance_cost(key) * (1.0 - annex_effect("enhance_discount")))


## 強化：お金を払って +1。成功したら新しいキーを、失敗なら空を返す
## member_index >= 0 なら、その人が装備している物を強化する
func enhance(key: String, member_index: int = -1) -> String:
	var p := Items.parse(key)
	if p["plus"] >= Items.MAX_PLUS:
		return ""
	var cost := enhance_cost(key)
	if coins < cost:
		return ""
	if member_index < 0 and int(items.get(key, 0)) <= 0:
		return ""
	coins -= cost
	if _rng.randf() > float(Items.PLUS_SUCCESS[p["plus"]]):
		changed.emit()
		return ""
	var new_key := Items.make_key(p["id"], p["grade"], p["plus"] + 1)
	if member_index >= 0:
		staff[member_index]["item"] = new_key
	else:
		_add_item(key, -1)
		_add_item(new_key)
	save_game()
	changed.emit()
	return new_key


## 合成できる数（同じアイテム・同じランクの持ち物の合計。強化の度合いは問わない）
func combine_count(key: String) -> int:
	var p := Items.parse(key)
	var n := 0
	for k in items:
		var q := Items.parse(k)
		if q["id"] == p["id"] and q["grade"] == p["grade"]:
			n += int(items[k])
	return n


func can_combine(key: String) -> bool:
	var p := Items.parse(key)
	return p["grade"] < Items.GRADES.size() - 1 and combine_count(key) >= Items.COMBINE_COUNT


## 合成：同じアイテム・同じランクを3つ使って、1つ上のランクを作る（強化の低いものから使う）
func combine(key: String) -> String:
	if not can_combine(key):
		return ""
	var p := Items.parse(key)
	var need := Items.COMBINE_COUNT
	for plus in Items.MAX_PLUS + 1:
		var k := Items.make_key(p["id"], p["grade"], plus)
		while need > 0 and int(items.get(k, 0)) > 0:
			_add_item(k, -1)
			need -= 1
	var new_key := Items.make_key(p["id"], p["grade"] + 1, 0)
	_add_item(new_key)
	save_game()
	changed.emit()
	return new_key


# ---------------------------------------------------------------- お金の出入り

## お金が入るときは必ずここを通す（評判ポイントの計算に使う）
func earn(amount: float) -> void:
	coins += amount
	total_earned += amount


# ---------------------------------------------------------------- スキルツリー

func has_skill(id: String) -> bool:
	return skills.has(id)


## 覚えたスキルの効果を合計する
func skill_sum(key: String) -> float:
	var total := 0.0
	for id in skills:
		total += float(Skills.get_def(id).get("effect", {}).get(key, 0.0))
	return total


func reputation_total() -> int:
	return Skills.reputation_for(total_earned)


func reputation_spent() -> int:
	var n := 0
	for id in skills:
		n += int(Skills.get_def(id)["cost"])
	return n


func reputation_free() -> int:
	return reputation_total() - reputation_spent()


func can_learn(id: String) -> bool:
	var def := Skills.get_def(id)
	if def.is_empty() or has_skill(id):
		return false
	var pre := Skills.prerequisite(id)
	if pre != "" and not has_skill(pre):
		return false
	return reputation_free() >= int(def["cost"])


func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	skills.append(id)
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- 従業員のスキル

## 宿のスキルと従業員のスキルを足した効果（宿全体に効くもの）。上限つき
const BONUS_CAP := {"event_gap": 0.6, "feed_discount": 0.9, "cost_discount": 0.3, "item_luck": 0.5}

func bonus(key: String) -> float:
	var total := skill_sum(key) + role_sum(key) + kakun_sum(key)
	for m in staff:
		total += member_bonus(m, key)
	return minf(total, float(BONUS_CAP.get(key, 100.0)))


## 受付の愛想で、おもてなしの報酬が上がる（一番高い人。愛想 60 で +30%）
func charm_multiplier() -> float:
	var best := 0
	for m in staff:
		if m["role"] == "受付":
			best = maxi(best, StaffTraits.stat(m, "愛想"))
	return 1.0 + best / 200.0


## 一番度胸のある人の胆力（「怪力」は +30）
func best_nerve() -> int:
	var best := 0
	for m in staff:
		best = maxi(best, StaffTraits.stat(m, "胆力") + int(member_bonus(m, "nerve")))
	return best


## 胆力で、動物を追い払ったご褒美が上がる（胆力 60 で +30%）
func nerve_multiplier() -> float:
	return (1.0 + best_nerve() / 200.0) * (1.0 + inn_effect("nerve")) * (1.0 + post_bonus("guard"))


## 「怪力」の人がいれば1人でクマを追い払える
func can_face_bear() -> bool:
	return bonus("bear") > 0.0


## この動物を自動で追い払える従業員がいるか（技、または用心棒のレベル）
func is_guarded(animal: String) -> bool:
	for m in staff:
		if m["role"] == "用心棒" and int(m["level"]) >= int(Roles.GUARD_LEVELS.get(animal, 999)):
			return true
	for m in staff:
		if animal in Licenses.guards(m):
			return true
		for id in m.get("skills", []):
			if animal in StaffSkills.get_def(id).get("effect", {}).get("guard", []):
				return true
	return false


func staff_can_learn(index: int, id: String) -> bool:
	if index < 0 or index >= staff.size():
		return false
	var m: Dictionary = staff[index]
	var def := StaffSkills.get_def(id)
	if def.is_empty() or m["skills"].has(id) or not StaffSkills.tree(m["role"]).has(def):
		return false
	var pre := StaffSkills.prerequisite(m["role"], id)
	if pre != "" and not m["skills"].has(pre):
		return false
	return StaffSkills.points_free(m) >= int(def["cost"])


func staff_learn(index: int, id: String) -> bool:
	if not staff_can_learn(index, id):
		return false
	staff[index]["skills"].append(id)
	save_game()
	changed.emit()
	return true


func offline_cap_sec() -> float:
	return OFFLINE_CAP_SEC + bonus("offline_hours") * 3600.0


# ---------------------------------------------------------------- 代替わり
# 時代の目標（★・源泉・この代で稼いだ額）を満たすと、次の代に宿を譲れる。
# 譲るとき、この代の功績から家訓の候補が3つ出て、1つ選ぶと次の代からずっと効く（代々たまる）。
# 選んだ従業員は「伝説」になり、次の代から子や孫が雇用所に来る。

const LEGEND_CHILD_CHANCE := 0.25   # 候補が入れ替わるとき、伝説の子や孫が来る確率
const LEGEND_INHERIT := 0.5         # 子や孫が親から受け継ぐ能力の割合


func era() -> Dictionary:
	return Eras.era(generation)


## いまの時代を終えたときに選べる時代の遺産（3つ）
func heirloom_choices() -> Array:
	return Heirlooms.choices(generation - 1)


func is_last_era() -> bool:
	return generation >= Eras.ERAS.size()


func kakun_sum(key: String) -> float:
	return Eras.kakun_sum(house_rules, key) + Heirlooms.sum(heirlooms, key)   # 家訓と時代の遺産


## 功績を1つ数える（おもてなし・追い払い・遠征の成功など）
func add_feat(key: String, n: float = 1.0) -> void:
	feats[key] = float(feats.get(key, 0.0)) + n


## 譲るときの値で決まる功績も合わせた、この代の功績
func all_feats() -> Dictionary:
	var f := feats.duplicate()
	f["baths"] = float(baths)
	f["springs"] = float(springs.size())
	f["kitchen"] = float(kitchen_level)
	f["earned"] = total_earned / maxf(1.0, float(era()["goal"]["earned"]))
	f["earned_yen"] = total_earned
	var lv := 0
	for m in staff:
		lv += int(m["level"]) - 1
	f["levels"] = float(lv)
	return f


## 家訓の候補（3つ）。一度出したものは代を譲るまで変えない
func rule_choices() -> Array:
	if _rule_choices.is_empty():
		_rule_choices = Eras.choices(all_feats(), _rng)
	return _rule_choices


## その家訓をこれまでに何回選んだか
func rule_count(id: String) -> int:
	return house_rules.filter(func(r): return r.get("id", "") == id).size()


## この代の主な出来事（日誌の珍しい出来事から、手紙をのぞいて最大 n 個。1行は短く）
func gen_highlights(n: int) -> Array:
	var out := []
	for t in gen_log:
		var s := str(t)
		if s.begins_with("✉"):
			continue
		out.append(s.split("。")[0].left(48))
	# 多すぎるときは、はじめ・なか・おわりから均等に拾う
	if out.size() <= n:
		return out
	var pick := []
	for i in n:
		pick.append(out[int(round(float(i) * float(out.size() - 1) / float(n - 1)))])
	return pick


## 代を譲るときに見せる「この代の歴史」の行
func generation_story() -> Array:
	var f := all_feats()
	var lines := []
	var mins := int((Time.get_unix_time_from_system() - gen_started) / 60.0) if gen_started > 0.0 else 0
	lines.append("%s「%s」　%s" % [era()["name"], era()["title"], ("%d時間%d分つづいた" % [mins / 60, mins % 60]) if mins >= 60 else ("%d分つづいた" % mins) if mins > 0 else ""])
	lines.append("宿は★%d、源泉%dつ、湯の質Lv%d。この代で%s円を稼いだ" % [stars(), springs.size(), baths, _short_yen(total_earned)])
	lines.append("客を%d組もてなし、動物を%d回追い払い、%d人を雇った" % [int(f.get("welcomed", 0)), int(f.get("chased", 0)), int(f.get("hires", 0))])
	var met := []
	for id in gen_famous:
		var g := Famous.get_def(str(id))
		if not g.is_empty() and not met.has(g["name"]):
			met.append(g["name"])
	if not met.is_empty():
		lines.append("名物客：" + "、".join(met))
	var sh := []
	for d in Maboroshi.SHARDS:
		if int(shards.get(d["id"], 0)) == generation:
			sh.append(d["name"])
	if not sh.is_empty():
		lines.append("幻の湯のかけら：" + "、".join(sh))
	var hl := gen_highlights(6)
	if not hl.is_empty():
		lines.append("おもな出来事：")
		for t in hl:
			lines.append("　・" + t)
	return lines


## 時代の目標の進み具合 [{label, have, need, done}]
func era_progress() -> Array:
	var g: Dictionary = era()["goal"]
	return [
		{"label": "宿のランク ★", "have": float(stars()), "need": float(g["stars"]), "done": stars() >= int(g["stars"])},
		{"label": "源泉", "have": float(springs.size()), "need": float(g["springs"]), "done": springs.size() >= int(g["springs"])},
		{"label": "この代で稼いだ額", "have": total_earned, "need": float(g["earned"]), "done": total_earned >= float(g["earned"])},
	]


## 3段の目標（短期・中期・長期）。大きな画面の「目標」にいつも出す。
## [{tier, text, frac(0〜1), action}]。どれも放っておいても進むもの（押すと早く進むだけ）
func goals() -> Array:
	return [_goal_today(), _goal_next(), _goal_era(), _goal_maboroshi(), _goal_bout()]


## 短期：今日のおもてなし（頼みごと）。片づいた頼みがあればそれを、なければ一番進んでいる頼み
func _goal_today() -> Dictionary:
	var g := {"tier": "今日", "text": "頼みごとを待っています", "frac": 0.0, "action": "requests"}
	var done := 0
	var best := -1
	var best_f := -1.0
	for i in requests.size():
		if request_def(i).is_empty():
			continue
		if request_done(i):
			done += 1
			continue
		var f := request_progress(i) / maxf(1.0, float(requests[i]["need"]))
		if f > best_f:
			best_f = f
			best = i
	if done > 0:
		g["text"] = "頼みが%dつ片づきました。お礼を受け取れます" % done
		g["frac"] = 1.0
	elif best >= 0:
		var def := request_def(best)
		var have := request_progress(best)
		var need := float(requests[best]["need"])
		var nums := ("%s/%s" % [_short_yen(have), _short_yen(need)]) if def.get("scale", "") == "rate" else ("%d/%d" % [int(have), int(need)])
		g["text"] = "%s　%s" % [request_text(best), nums]
		g["frac"] = best_f
	return g


## 中期：次の★と、この時代の名物客
func _goal_next() -> Dictionary:
	var met := 0
	var famous := Famous.for_era(era()["name"])
	var waiting := ""   # 条件を満たして、来るのを待っている人
	var locked := ""    # まだ条件を満たしていない人
	for f in famous:
		if guestbook.has(f["id"]):
			met += 1
		elif famous_ready(f):
			if waiting == "":
				waiting = "「%s」がもうすぐ来る" % f["name"]
		elif locked == "":
			locked = "「%s」は%sで来る" % [f["name"], Famous.need_text(f)]
	var fam := "名物客 %d/%d" % [met, famous.size()]
	if waiting != "" or locked != "":
		fam += "　" + (waiting if waiting != "" else locked)
	var s := stars()
	if s >= 5:
		return {"tier": "次", "text": "★5の宿です。%s" % fam, "frac": float(met) / maxf(1.0, famous.size()), "action": "book"}
	var total := param_inn() + param_onsen() + param_food()
	var prev := 0 if s == 1 else int(STAR_STEPS[s - 2])
	var next := int(STAR_STEPS[s - 1])
	return {"tier": "次", "text": "★%dまで あと%d点　・　%s" % [s + 1, next - total, fam],
		"frac": clampf(float(total - prev) / float(next - prev), 0.0, 1.0), "action": "rating"}


## 長期：この時代の目標（満たすと代を譲れる）
func _goal_era() -> Dictionary:
	if era_goal_met():
		return {"tier": "この代", "text": "この時代の目標を果たしました。代を譲れます", "frac": 1.0, "action": "era"}
	var parts := []
	var sum := 0.0
	for p in era_progress():
		var f := clampf(float(p["have"]) / maxf(1.0, float(p["need"])), 0.0, 1.0)
		sum += f
		if p["done"]:
			continue
		match str(p["label"]):
			"源泉":
				parts.append("源泉 %d/%d" % [int(p["have"]), int(p["need"])])
			"この代で稼いだ額":
				parts.append("稼ぎ %d%%" % int(f * 100.0))
			_:
				parts.append("★%d" % int(p["need"]))
	return {"tier": "この代", "text": "代を譲るまで：%s" % "・".join(parts), "frac": sum / 3.0, "action": "era"}


func era_goal_met() -> bool:
	for p in era_progress():
		if not p["done"]:
			return false
	return true


## 代を譲る。rule_id は候補から選んだ家訓、legend_indices の従業員（最大 MAX_LEGENDS 人）が伝説になる
## heir_id は時代の遺産（その時代の3つから。空や違うものなら1つ目が残る）
func succeed(rule_id: String, legend_indices: Array = [], heir_id: String = "") -> bool:
	if not era_goal_met() or not rule_choices().has(rule_id):
		return false
	var chosen := []
	for i in legend_indices:
		if int(i) >= 0 and int(i) < staff.size() and chosen.size() < Eras.MAX_LEGENDS and not chosen.has(int(i)):
			chosen.append(int(i))
	var names := []
	for i in chosen:
		var m: Dictionary = staff[i]
		var legend := {
			"name": m["name"], "role": m["role"], "stats": m["stats"].duplicate(),
			"talents": m.get("talents", []).duplicate(), "generation": generation,
		}
		var sp := spouse_of(m)
		if not sp.is_empty():   # 夫婦なら、子に相手の能力と特技も受け継がせる
			legend["spouse"] = {"name": sp["name"], "stats": sp["stats"].duplicate(), "talents": sp.get("talents", []).duplicate()}
		legends.append(legend)
		names.append(m["name"])
	var rule := {"id": rule_id, "generation": generation, "era": era()["name"]}
	house_rules.append(rule)
	var heirs := heirloom_choices()
	if not heirs.any(func(h): return h["id"] == heir_id):
		heir_id = heirs[0]["id"]
	heirlooms.append({"id": heir_id, "generation": generation, "era": era()["name"]})
	history.append({
		"generation": generation, "era": era()["name"], "earned": total_earned,
		"stars": stars(), "springs": springs.size(), "legends": names, "rule": rule_id, "heir": heir_id,
		"events": gen_highlights(4),
	})
	var letters := _make_letters()
	generation = mini(generation + 1, Eras.ERAS.size())
	_reset_generation()
	opening = "spring"   # 新しい代は、その時代の最初の泉を掘るところから
	for text in letters:
		jot(text, true)
	succeeded.emit(generation, Eras.kakun_def(rule_id))
	save_game()
	changed.emit()
	return true


## 新しい代の始まり。代を越えて残るもの（家訓・伝説・記録）以外は最初から
func _reset_generation() -> void:
	bout_target = 0.0   # 代が替わったら、湯比べは新しいライバルと始め直す
	gen_log = []
	gen_started = Time.get_unix_time_from_system()
	coins = kakun_sum("start_coins")   # 千両箱など
	total_earned = 0.0
	_last_rep = 0
	baths = 1 + int(kakun_sum("start_baths"))
	staff = []
	fac_levels = {}
	office_level = clampi(1 + int(kakun_sum("start_office")), 1, OFFICE_MAX)
	depth = 0.0
	drilling = false
	springs = []
	blend = ""
	vigor = 1.0
	_vigor_low = 1.0
	resting = false
	festival = {}
	skills = []
	items = {}
	inn_level = 0
	kitchen_level = 0
	ingredients = {}
	expeditions = []
	feats = {}
	_rule_choices = []
	gen_famous = []
	bonds = {}
	spouses = {}
	stray_done = false
	_stray_wait = -1.0
	# 知名度は代を越えてそのまま残る（下がらない）
	policy = ""
	policy_changes = 0
	dish = ""
	dish_choices = []
	dish_dev = {}
	ashiyu = false
	uchiyu = false
	_payments = []
	Events.tame = {}
	_refill_candidates()
	# 新しい代の最初は、伝説の子や孫が必ず1人来る
	if not legends.is_empty():
		_put_descendant_first(legends[legends.size() - 1])


## 雇用所の列の先頭を、伝説の跡継ぎに入れ替える（来られる人がいなければそのまま）
func _put_descendant_first(legend: Dictionary) -> void:
	if candidates.is_empty():
		return
	var first: Dictionary = candidates.pop_front()
	var heir := _make_descendant(legend)
	candidates.push_front(first if heir.is_empty() else heir)


## 伝説の従業員の跡継ぎを作る。夫婦だった伝説は子（両親の能力の平均に寄り、特技を1つずつ受け継ぐ）、
## そうでなければ弟子（師匠の能力に寄り、特技を1つと、師匠の役割の職歴「一人前」を受け継ぐ）。
## 代が離れると 孫・子孫／孫弟子・一門 になる
func _make_descendant(legend: Dictionary) -> Dictionary:
	var m := _make_candidate()
	if m.is_empty():
		return {}
	var sp: Dictionary = legend.get("spouse", {})
	var used := {}
	for c in candidates:
		used[c["name"]] = true
	if m["name"] == legend.get("name", "") or m["name"] == sp.get("name", ""):
		used[legend.get("name", "")] = true
		used[sp.get("name", "")] = true
		m["name"] = _pick_name(used)
		if m["name"] == "":
			return {}
	var steps := maxi(1, generation - int(legend.get("generation", generation - 1)))
	var plus := int(kakun_sum("legend_bonus"))
	for st in StaffTraits.STATS:
		var mine := float(m["stats"].get(st, StaffTraits.DEFAULT_STAT))
		var theirs := float(legend.get("stats", {}).get(st, mine))
		if not sp.is_empty():
			theirs = (theirs + float(sp.get("stats", {}).get(st, mine))) / 2.0
		m["stats"][st] = clampi(int(lerpf(mine, theirs, LEGEND_INHERIT)) + plus, StaffTraits.STAT_MIN, StaffTraits.STAT_MAX)
	var inherit := []
	for parent in [legend, sp]:
		var tals: Array = parent.get("talents", [])
		if not tals.is_empty():
			var t: String = tals[_rng.randi_range(0, tals.size() - 1)]
			if not inherit.has(t):
				inherit.append(t)
	for t in m["talents"]:
		if inherit.size() >= 2:
			break
		if not inherit.has(t):
			inherit.append(t)
	if not inherit.is_empty():
		m["talents"] = inherit
	var parent_role: String = legend.get("role", "")
	if sp.is_empty():
		var kin := "弟子" if steps <= 1 else ("孫弟子" if steps == 2 else "一門")
		m["lineage"] = "%sの%s" % [legend.get("name", "?"), kin]
		m["heir"] = "apprentice"
		if not Roles.get_def(parent_role).is_empty():   # 師匠の役割を一人前まで仕込まれている
			m["career"][parent_role] = maxf(float(m["career"].get(parent_role, 0.0)), APPRENTICE_CAREER)
	else:
		var kin := "子" if steps <= 1 else ("孫" if steps == 2 else "子孫")
		m["lineage"] = "%sと%sの%s" % [legend.get("name", "?"), sp.get("name", "?"), kin]
		m["heir"] = "child"
	if m.get("rare_role", "") == "":
		m["role"] = parent_role if unlocked_roles().has(parent_role) else StaffTraits.best_role(m, unlocked_roles())
	m["rarity"] = maxi(int(m["rarity"]), 3)   # 伝説の子孫は★3以上
	return m


# ---------------------------------------------------------------- 宿の方針と名物料理（決まりは policies.gd）

## 方針と名物料理の効果の合計
func inn_effect(kind: String) -> float:
	var v := 0.0
	for def in [Policies.policy_def(policy), Policies.dish_def(dish)]:
		if def.get("effect", "") == kind:
			v += float(def["value"])
	if kind == "pay_food":
		v += recipe_bonus()
	v += garden_effect(kind)
	v += annex_effect(kind)
	return v + pet_effect(kind) + season_effect(kind) + regular_effect(kind)


func policy_unlocked() -> bool:
	return stars() >= Policies.UNLOCK_STARS


## 方針を選ぶ値段（1回目は無料）
func policy_cost() -> int:
	return 0 if policy_changes == 0 else int(rate() * Policies.CHANGE_SEC)


func set_policy(id: String) -> bool:
	var def := Policies.policy_def(id)
	if def.is_empty() or id == policy or not policy_unlocked() or coins < policy_cost():
		return false
	coins -= policy_cost()
	policy = id
	policy_changes += 1
	jot("宿の方針を「%s」にした" % def["name"])
	save_game()
	changed.emit()
	return true


func _make_dish_choices() -> void:
	var ids: Array = Policies.DISHES.map(func(d): return d["id"])
	ids.shuffle()
	dish_choices = ids.slice(0, 3)
	for id in recipe_book:   # 開発で見つけた料理は、いつも候補に入る
		if not dish_choices.has(id):
			dish_choices.append(id)


## 名物料理の開発：倉庫に食材がそろうと、料理人（か台所）が押さなくても新しい料理を工夫する
func _tick_dish_dev(delta: float) -> void:
	if opening != "" or (kitchen_level <= 0 and role_sum("cook") <= 0.0):
		return
	var era_i := mini(generation, Eras.ERAS.size()) - 1
	if dish_dev.is_empty():
		for d in Policies.DEV_DISHES:
			if recipe_book.has(d["id"]) or era_i < int(d["min_era"]):
				continue
			var ok := true
			for ing in d["need"]:
				if float(ingredients.get(ing, 0.0)) < Policies.DEV_NEED:
					ok = false
			if ok:
				dish_dev = {"id": d["id"], "left": Policies.DEV_SEC}
				jot("料理人が、%sで新しい料理の工夫を始めた" % "と".join(d["need"].map(func(i): return Roles.INGREDIENTS[i]["name"])))
				break
		return
	var cooks := maxf(1.0, role_sum("cook"))
	dish_dev["left"] = float(dish_dev["left"]) - delta * minf(3.0, cooks)
	if float(dish_dev["left"]) > 0.0:
		return
	var def := Policies.dish_def(str(dish_dev["id"]))
	dish_dev = {}
	if def.is_empty():
		return
	for ing in def["need"]:
		ingredients[ing] = maxf(0.0, float(ingredients.get(ing, 0.0)) - Policies.DEV_USE)
	recipe_book[def["id"]] = generation
	jot("新しい料理「%s」ができた！ %s（%s。名物料理の候補に入る）" % [def["name"], def["line"], def["desc"]], true)
	dish_found.emit(def)
	if dish != "":   # もう名物があれば、入れ替えるかどうか選べる（オートなら今のまま）
		dish_choices = [dish, def["id"]]
	elif dish_choices.is_empty() and kitchen_level > 0:
		_make_dish_choices()
	changed.emit()


# ---------------------------------------------------------------- 庭と、足湯・内湯

## 庭の段（花壇 → 石庭 → 池 → 松 → 紅葉の木）。手入れの時間（秒）でこの値をこえると、その段になる
const GARDEN := [
	{"name": "花壇", "at": 180.0}, {"name": "石庭", "at": 600.0}, {"name": "池", "at": 1200.0},
	{"name": "松", "at": 2400.0}, {"name": "紅葉の木", "at": 4000.0},
]
const GARDEN_BASE := 0.25          # 庭師がいなくても、ゆっくり育つ（1秒に0.25）
const GARDEN_PER := 0.75           # 庭師1人ぶん（宿にいる人）で足す
const GARDEN_RATING := 4           # 庭の段1つごとに、宿の評価 +4
const GARDEN_VISIT := 0.01         # 庭の段1つごとに、客 +1%
const ASHIYU_COST := 1500
const UCHIYU_COST := 6000
const BATHS_RATING := 6            # 足湯・内湯それぞれ、温泉の評価 +6


func garden_stage() -> int:
	var n := 0
	for g in GARDEN:
		if garden_work >= float(g["at"]):
			n += 1
	return n


func garden_name() -> String:
	var n := garden_stage()
	return "まだ何もない" if n == 0 else str(GARDEN[n - 1]["name"])


func gardeners() -> int:
	return staff.filter(func(m): return m["role"] == "庭師" and not is_away(m)).size()


func _tick_garden(delta: float) -> void:
	if opening != "" or garden_stage() >= GARDEN.size():
		return
	var before := garden_stage()
	garden_work += delta * (GARDEN_BASE + GARDEN_PER * gardeners())
	if garden_stage() > before:
		var g: Dictionary = GARDEN[garden_stage() - 1]
		jot("庭に%sができた（宿の評価 +%d・客 +%d%%）" % [g["name"], GARDEN_RATING, int(GARDEN_VISIT * 100.0)], true)
		changed.emit()


func ashiyu_cost() -> int:
	return int(ASHIYU_COST * (1.0 - bonus("cost_discount")))


func uchiyu_cost() -> int:
	return int(UCHIYU_COST * (1.0 - bonus("cost_discount")))


## 足湯か内湯をつくる（kind は "ashiyu" / "uchiyu"）
func build_bath(kind: String) -> bool:
	var cost := ashiyu_cost() if kind == "ashiyu" else uchiyu_cost()
	if coins < cost or (kind == "ashiyu" and ashiyu) or (kind == "uchiyu" and uchiyu):
		return false
	coins -= cost
	if kind == "ashiyu":
		ashiyu = true
		jot("宿の前に足湯をつくった。通りがかりの人が足をひたしていく", true)
	else:
		uchiyu = true
		jot("内湯をつくった。雨の日も湯に入れる", true)
	save_game()
	changed.emit()
	return true


## 庭と足湯・内湯の効き目
func garden_effect(kind: String) -> float:
	var v := 0.0
	var w: String = weather()["id"]
	match kind:
		"visit":
			v += GARDEN_VISIT * garden_stage()
			if ashiyu:
				v += 0.06 + (0.04 if w == "hare" else 0.0)
		"pay_bath":
			if uchiyu:
				v += 0.10 + (0.08 if w == "ame" else 0.0)
	return v


## 開発で見つけた料理の数ぶん、お食事がずっと上がる
func recipe_bonus() -> float:
	return Policies.DEV_BONUS * recipe_book.size()


## 名物料理を候補から選ぶ（i は dish_choices の番号）
func choose_dish(i: int) -> bool:
	if i < 0 or i >= dish_choices.size():
		return false
	dish = dish_choices[i]
	dish_choices = []
	dish_book[dish] = int(dish_book.get(dish, 0)) + 1
	var def := Policies.dish_def(dish)
	jot("名物料理を「%s」に決めた。%s" % [def["name"], def["line"]], true)
	save_game()
	changed.emit()
	return true


# ---------------------------------------------------------------- 縁（恋愛は控えめに：縁のゲージと一言の出来事）
# 宿で一緒に働いていると、ときどき2人の縁が深まる。一番縁の深い2人ほど深まりやすい。
# 縁が BOND_MAX になると夫婦になり、どちらかを伝説にすると、次の代に2人の子が来る。

const BOND_MAX := 100.0
const BOND_EVERY := 20.0           # 何秒ごとに縁が動くか
const BOND_FOCUS := 0.4            # 一番縁の深い2人が選ばれる確率
const APPRENTICE_CAREER := 1800.0  # 弟子が受け継ぐ職歴（一人前＝30分）
const BOND_LINES := {
	30: ["%sと%sが、休憩のたびに話しこんでいる", "%sが%sに湯上がりの牛乳をおごった", "%sと%sが、同じ歌を口ずさんでいた"],
	60: ["%sが%sのために、まかないを多めに作っていた", "%sと%sが、閉店後に並んで星を見ていた", "%sが%sの手ぬぐいを、こっそり繕っていた"],
}


static func bond_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func bond_between(a: Dictionary, b: Dictionary) -> float:
	return float(bonds.get(bond_key(a["name"], b["name"]), 0.0))


## 夫婦の相手（いなければ空）
func spouse_of(m: Dictionary) -> Dictionary:
	var name_: String = spouses.get(m["name"], "")
	for other in staff:
		if other["name"] == name_:
			return other
	return {}


## いちばん縁の深い相手 {member, bond}（いなければ空）
func best_bond(m: Dictionary) -> Dictionary:
	var out := {}
	for other in staff:
		if is_same(other, m):
			continue
		var b := bond_between(m, other)
		if b > 0.0 and (out.is_empty() or b > float(out["bond"])):
			out = {"member": other, "bond": b}
	return out


func _tick_bonds(delta: float) -> void:
	_bond_tick += delta
	if _bond_tick < BOND_EVERY:
		return
	_bond_tick = 0.0
	var free := staff.filter(func(m): return not spouses.has(m["name"]) and not is_away(m))
	if free.size() < 2:
		return
	var a: Dictionary
	var b: Dictionary
	var top := _top_free_pair(free)
	if not top.is_empty() and _rng.randf() < BOND_FOCUS:
		a = top[0]
		b = top[1]
	else:
		var i := _rng.randi_range(0, free.size() - 1)
		var j := _rng.randi_range(0, free.size() - 2)
		if j >= i:
			j += 1
		a = free[i]
		b = free[j]
	var key := bond_key(a["name"], b["name"])
	var before := float(bonds.get(key, 0.0))
	# 愛想の高い2人ほど縁が深まりやすい
	var gain := _rng.randf_range(2.0, 5.0) * (0.75 + (StaffTraits.stat(a, "愛想") + StaffTraits.stat(b, "愛想")) / 200.0)
	var after := minf(BOND_MAX, before + gain)
	bonds[key] = after
	for at in BOND_LINES:
		if before < float(at) and after >= float(at):
			var lines: Array = BOND_LINES[at]
			jot(lines[_rng.randi_range(0, lines.size() - 1)] % [a["name"], b["name"]])
	if after >= BOND_MAX:
		spouses[a["name"]] = b["name"]
		spouses[b["name"]] = a["name"]
		jot("%sと%sが夫婦になった！ 伝説にすると次の代に2人の子が来る" % [a["name"], b["name"]], true)
		married.emit(a, b)


## まだ夫婦でない2人のうち、いちばん縁の深い組 [a, b]（縁がなければ空）
func _top_free_pair(free: Array) -> Array:
	var best := []
	var best_v := 0.0
	for i in free.size():
		for j in range(i + 1, free.size()):
			var v := bond_between(free[i], free[j])
			if v > best_v:
				best_v = v
				best = [free[i], free[j]]
	return best


func _load_generations(data: Dictionary) -> void:
	generation = clampi(int(data.get("generation", 1)), 1, Eras.ERAS.size())
	if int(data.get("era_v", 1)) < 2 and generation >= 4:   # 「明治・大正」を「明治」と「大正・昭和」に分けた：古いセーブの現代より後は1つずらす
		generation = mini(generation + 1, Eras.ERAS.size())
	heirlooms = []
	for r in data.get("heirlooms", []):
		if typeof(r) == TYPE_DICTIONARY and not Heirlooms.get_def(str(r.get("id", ""))).is_empty():
			heirlooms.append({"id": str(r["id"]), "generation": int(r.get("generation", 1)), "era": str(r.get("era", ""))})
	house_rules = []
	for r in data.get("house_rules", []):
		if typeof(r) == TYPE_DICTIONARY and not Eras.kakun_def(str(r.get("id", ""))).is_empty():
			house_rules.append({"id": str(r["id"]), "generation": int(r.get("generation", 1)), "era": str(r.get("era", ""))})
	feats = {}
	var f = data.get("feats", {})
	if typeof(f) == TYPE_DICTIONARY:
		for k in f:
			feats[str(k)] = float(f[k])
	_rule_choices = []
	for id in data.get("rule_choices", []):
		if not Eras.kakun_def(str(id)).is_empty():
			_rule_choices.append(str(id))
	legends = []
	for l in data.get("legends", []):
		if typeof(l) == TYPE_DICTIONARY and l.has("name"):
			legends.append(l)
	bonds = {}
	var bd = data.get("bonds", {})
	if typeof(bd) == TYPE_DICTIONARY:
		for k in bd:
			bonds[str(k)] = clampf(float(bd[k]), 0.0, BOND_MAX)
	fame = clampf(float(data.get("fame", 0.0)), 0.0, Ads.MAX)
	ad_points = maxi(0, int(data.get("ad_points", 0)))
	annexes = []
	for a in data.get("annexes", []):
		if not Annexes.get_def(str(a)).is_empty() and not annexes.has(str(a)):
			annexes.append(str(a))
	annex_place = {}
	var ap = data.get("annex_place", {})
	if typeof(ap) == TYPE_DICTIONARY:
		for k in ap:
			var v = ap[k]
			if annexes.has(str(k)) and typeof(v) == TYPE_ARRAY and v.size() == 3:
				annex_place[str(k)] = [float(v[0]), float(v[1]), posmod(int(v[2]), 4)]
	pets = []
	for p in data.get("pets", []):
		if typeof(p) == TYPE_DICTIONARY and not Pets.get_def(str(p.get("species", ""))).is_empty() and pets.size() < Pets.MAX:
			pets.append({"species": str(p["species"]), "name": str(p.get("name", "")), "bond": clampf(float(p.get("bond", 0.0)), 0.0, Pets.BOND_MAX),
				"pet_wait": maxf(0.0, float(p.get("pet_wait", 0.0))), "feed_wait": maxf(0.0, float(p.get("feed_wait", 0.0)))})
	pet_book = _load_counts(data.get("pet_book", {}))
	dish_book = _load_counts(data.get("dish_book", {}))
	recipe_book = _load_counts(data.get("recipe_book", {}))
	ashiyu = bool(data.get("ashiyu", false))
	uchiyu = bool(data.get("uchiyu", false))
	garden_work = maxf(0.0, float(data.get("garden_work", 0.0)))
	dish_dev = {}
	var dd = data.get("dish_dev", {})
	if typeof(dd) == TYPE_DICTIONARY and not Policies.dish_def(str(dd.get("id", ""))).is_empty():
		dish_dev = {"id": str(dd["id"]), "left": float(dd.get("left", Policies.DEV_SEC))}
	festival_book = _load_counts(data.get("festival_book", {}))
	era_book = _load_counts(data.get("era_book", {}))
	book_level = int(data.get("book_level", 0))
	story_pages = _load_counts(data.get("story_pages", {}))
	last_day = str(data.get("last_day", ""))
	combo_book = _load_counts(data.get("combo_book", {}))
	banzuke_rank = int(data.get("banzuke_rank", 0))
	bout_wins = int(data.get("bout_wins", 0))
	bout_left = float(data.get("bout_left", Banzuke.BOUT_SEC))
	bout_base = float(data.get("bout_base", 0.0))
	bout_target = float(data.get("bout_target", 0.0))
	shards = _load_counts(data.get("shards", {}))
	maboroshi = bool(data.get("maboroshi", false))
	titles = _load_counts(data.get("titles", {}))
	title_now = str(data.get("title_now", ""))
	if not titles.has(title_now):
		title_now = ""
	regulars = {}
	var rg = data.get("regulars", {})
	if typeof(rg) == TYPE_DICTIONARY:
		for k in rg:
			if not Regulars.get_def(str(k)).is_empty() and typeof(rg[k]) == TYPE_DICTIONARY:
				regulars[str(k)] = {"friend": clampf(float(rg[k].get("friend", 0.0)), 0.0, Regulars.MAX), "gens": int(rg[k].get("gens", 1)), "last_gen": int(rg[k].get("last_gen", 0))}
	story_unread = int(data.get("story_unread", 0))
	tally = {}
	var td = data.get("tally", {})
	if typeof(td) == TYPE_DICTIONARY:
		for k in td:
			tally[str(k)] = float(td[k])
	requests = []
	for r in data.get("requests", []):
		if typeof(r) == TYPE_DICTIONARY and (r.has("wait") or not Requests.get_def(str(r.get("id", ""))).is_empty()):
			requests.append(r)
	requests_done = int(data.get("requests_done", 0))
	shop_genre = str(data.get("shop_genre", Shop.DEFAULT_GENRE))
	if Shop.get_genre(shop_genre).is_empty():
		shop_genre = Shop.DEFAULT_GENRE
	shop_stock = []
	for s in data.get("shop_stock", []):
		if typeof(s) == TYPE_DICTIONARY and not Items.get_def(str(s.get("key", ""))).is_empty():
			shop_stock.append({"key": Items.normalize(str(s["key"])), "price": int(s.get("price", 0)), "sold": bool(s.get("sold", false))})
	shop_restock_left = float(data.get("shop_restock_left", 0.0))
	_swap_wait = float(data.get("swap_wait", 0.0))
	stray = str(data.get("stray", ""))
	if Pets.get_def(stray).is_empty():
		stray = ""
	stray_done = bool(data.get("stray_done", false))
	_stray_wait = float(data.get("stray_wait", -1.0))
	policy = str(data.get("policy", ""))
	if Policies.policy_def(policy).is_empty():
		policy = ""
	policy_changes = int(data.get("policy_changes", 0))
	dish = str(data.get("dish", ""))
	if Policies.dish_def(dish).is_empty():
		dish = ""
	dish_choices = []
	for id in data.get("dish_choices", []):
		if not Policies.dish_def(str(id)).is_empty():
			dish_choices.append(str(id))
	spouses = {}
	var sd = data.get("spouses", {})
	if typeof(sd) == TYPE_DICTIONARY:
		for k in sd:
			spouses[str(k)] = str(sd[k])
	inn_name = str(data.get("inn_name", ""))
	opening = str(data.get("opening", ""))
	if not opening in ["", "name", "spring", "staff"]:
		opening = ""
	opening_choices = []
	for c in data.get("opening_choices", []):
		if typeof(c) == TYPE_DICTIONARY:
			opening_choices.append(_load_member(c))
	if opening == "staff" and opening_choices.is_empty():
		_make_opening_choices()
	spring_book = {}
	var sb = data.get("spring_book", {})
	if typeof(sb) == TYPE_DICTIONARY:
		for id in sb:
			spring_book[str(id)] = int(sb[id])
	blend_book = {}
	var bb = data.get("blend_book", {})
	if typeof(bb) == TYPE_DICTIONARY:
		for k in bb:
			blend_book[str(k)] = int(bb[k])
	blend = str(data.get("blend", ""))
	vigor = clampf(float(data.get("vigor", 1.0)), Blends.VIGOR_MIN, 1.0)
	_vigor_low = clampf(float(data.get("vigor_low", vigor)), Blends.VIGOR_MIN, 1.0)
	resting = bool(data.get("resting", false))
	festival = {}
	skins = Skins.defaults()
	var sk = data.get("skins", {})
	if typeof(sk) == TYPE_DICTIONARY:
		for slot in sk:
			if Skins.has_skin(str(slot), str(sk[slot])):
				skins[str(slot)] = str(sk[slot])
	guestbook = {}
	var gb = data.get("guestbook", {})
	if typeof(gb) == TYPE_DICTIONARY:
		for id in gb:
			if not Famous.get_def(str(id)).is_empty():
				guestbook[str(id)] = int(gb[id])
	keepsakes = []
	for k in data.get("keepsakes", []):
		if typeof(k) == TYPE_DICTIONARY and k.has("id"):
			keepsakes.append(k)
	gen_famous = []
	for id in data.get("gen_famous", []):
		gen_famous.append(str(id))
	gen_log = []
	for t in data.get("gen_log", []):
		gen_log.append(str(t))
	gen_started = float(data.get("gen_started", Time.get_unix_time_from_system()))
	revealed_more = bool(data.get("revealed_more", generation >= 2))
	era_previewed = bool(data.get("era_previewed", generation >= 2))
	history = []
	for h in data.get("history", []):
		if typeof(h) == TYPE_DICTIONARY:
			history.append(h)


# ---------------------------------------------------------------- 開業（宿の名前とのれん → 最初の泉 → 最初の従業員）
# はじめて遊ぶとき（と「最初から」）は名前から。代を譲ったあとは、最初の泉から。

const INN_NAMES := ["湯けむり荘", "月見の湯", "ほたる屋", "山の湯宿", "いろは旅館", "こもれび荘"]
const INN_NAME_MAX := 12
# 最初の泉：浅いところで当たる。たいてい単純泉、たまに炭酸泉、まれに硫黄泉
const FIRST_SPRING := [["simple", 0.70], ["soda", 0.25], ["sulfur", 0.05]]
const SPRING_FLAVOR := {
	"simple": "やわらかい湯。どんな客にも好かれる",
	"soda": "しゅわしゅわの湯。旅人や若い客が好む",
	"sulfur": "においの強い名湯。湯治客がわざわざ来る（めずらしい！）",
	"nigori": "白くにごった湯。肌がすべすべになると評判",
	"kinsen": "鉄分で金色に光る湯。伝説の名湯",
	"enso": "しょっぱい湯。湯冷めしにくい",
	"tetsu": "赤茶色の湯。体の芯からあたたまる",
	"sansei": "ぴりっと強い湯。肌がひきしまる",
	"ginsen": "透きとおった銀色の湯。めったに出ない",
	"radium": "ラジウムを含む湯。湯治客が遠くから来る",
	"shinen": "305mの地の底から湧く、世界一深い湯",
}


func random_inn_name() -> String:
	return INN_NAMES[_rng.randi_range(0, INN_NAMES.size() - 1)]


func display_inn_name() -> String:
	return inn_name if inn_name != "" else "名もなき湯宿"


## 開業1：名前とのれん
func opening_set_name(name_: String, noren: String) -> void:
	var n := name_.strip_edges().left(INN_NAME_MAX)
	inn_name = n if n != "" else random_inn_name()
	if gen_started <= 0.0:   # はじめての開業：この代の始まり（次の時代の予告などに使う）
		gen_started = Time.get_unix_time_from_system()
	if Skins.has_skin("noren", noren):
		skins["noren"] = noren
	if built.has("pool"):
		opening = "spring"
	elif generation == 1 and legends.is_empty():
		_hire_first_staff()   # 宿場だけで開業：温泉は100円たまってから作る
	else:
		opening = "staff"
		_make_opening_choices()
	save_game()
	changed.emit()


## 開業2：最初の泉を掘る。見つけた源泉を返す
func opening_dig() -> Dictionary:
	var sp := _first_spring()
	if not built.has("pool"):
		built.append("pool")
	if generation == 1 and legends.is_empty():
		_hire_first_staff()   # 初代のはじめは、決まった★1の1人が来る（選ばない）
	else:
		opening = "staff"
		_make_opening_choices()
	save_game()
	changed.emit()
	return sp


## 最初の源泉（開業か、温泉を作ったとき）：FIRST_SPRING の割合で1つ湧く
func _first_spring() -> Dictionary:
	var r := _rng.randf()
	var id := "simple"
	for pair in FIRST_SPRING:
		if r < float(pair[1]):
			id = pair[0]
			break
		r -= float(pair[1])
	var sp := {}
	for x in SPRINGS:
		if x["id"] == id:
			sp = x
	if not springs.has(id):
		springs.append(id)
	spring_book[id] = int(spring_book.get(id, 0)) + 1
	spring_found.emit(sp)
	return sp


# ---------------------------------------------------------------- 施設を建てる

func has_built(id: String) -> bool:
	return built.has(id)


func build_cost(id: String) -> int:
	return int(float(BUILDINGS[id]["cost"]) * (1.0 - bonus("cost_discount")))


## 建てられるか：まだ建っていなくて、お金が足りて、温泉の次から（雇用所・お土産屋は温泉のあと）
func can_build(id: String) -> bool:
	if built.has(id) or not BUILDINGS.has(id):
		return false
	if id != "pool" and not built.has("pool"):
		return false
	return coins >= build_cost(id)


## 次に建てる施設（なければ ""）
func next_building() -> String:
	for id in BUILD_ORDER:
		if not built.has(id):
			return id
	return ""


func build(id: String) -> bool:
	if not can_build(id):
		return false
	coins -= build_cost(id)
	built.append(id)
	if id == "pool" and springs.is_empty():
		_first_spring()   # 温泉を作ると、最初の源泉が湧く
	if id == "shop":
		_restock_shop()
	jot("%sを建てた" % BUILDINGS[id]["name"])
	save_game()
	changed.emit()
	return true


## 初代の最初の従業員：いつも同じ人、★1（FIRST_STAFF）
const FIRST_STAFF := "たろう"


func _hire_first_staff() -> void:
	var m := _make_candidate()
	m["name"] = FIRST_STAFF
	m["stats"] = StaffTraits.roll_stats(FIRST_STAFF, _rng)
	m["trait"] = "ふつう"
	m["rarity"] = 1
	m.erase("rare_role")
	StaffTraits.apply_birth(m)
	m["role"] = StaffTraits.best_role(m, unlocked_roles())
	m["post"] = default_post(m)
	staff.append(m)
	_purge_candidates()
	add_feat("hires")
	opening_choices = []
	opening = ""
	jot("%sが開業した。最初の従業員は%s（★1・%s）" % [display_inn_name(), m["name"], m["role"]])
	read_journal()


func _make_opening_choices() -> void:
	opening_choices = []
	var saved := candidates
	candidates = []
	for _i in 3:
		var m := _make_candidate()
		candidates.append(m)   # 名前がかぶらないように
		opening_choices.append(m)
	candidates = saved
	# 2代目からは、1人は伝説の子孫
	if not legends.is_empty():
		var first: Dictionary = opening_choices.pop_front()
		var heir := _make_descendant(legends[legends.size() - 1])
		opening_choices.push_front(first if heir.is_empty() else heir)


## 開業3：最初の従業員を選ぶ（無料）
func opening_hire(i: int) -> void:
	if i < 0 or i >= opening_choices.size():
		return
	var m: Dictionary = opening_choices[i]
	if _name_taken(m["name"]):
		m["name"] = _pick_name()
	m["post"] = default_post(m)
	staff.append(m)
	add_feat("hires")
	opening_choices = []
	opening = ""
	jot("%sが開業した。最初の従業員は%s（%s）" % [display_inn_name(), m["name"], m["role"]])
	read_journal()   # 開業のあいだのこと（最初の泉など）は画面で見たので、読んだことにする
	save_game()
	changed.emit()


# ---------------------------------------------------------------- 見た目・あいさつ・噂・次にやること

func skin(slot: String) -> String:
	return str(skins.get(slot, Skins.SLOTS[slot]["default"]))


func set_skin(slot: String, id: String) -> void:
	if not Skins.has_skin(slot, id):
		return
	skins[slot] = id
	save_game()
	changed.emit()


const GREET_SEC := 5.0   # 景色の客をクリックしてあいさつ：いまの収入のこの秒数ぶん（1人1回）


func greet() -> float:
	var amount := rate() * GREET_SEC
	earn(amount)
	tally_add("greet")
	return amount


# 噂：宿でいちばん目立つことが、客から客へ伝わる。★2から広まり、噂を聞いた遠方の客が来る
const RUMORS := {
	"onsen": "湯のいい宿", "food": "料理のうまい宿", "inn": "居心地のいい宿",
	"staff": "人のあたたかい宿", "dig": "掘り当てる宿", "guard": "用心棒のいる宿",
}


## いまの噂の id（まだ広まっていなければ ""）
func rumor() -> String:
	if stars() < 2:
		return ""
	var score := {
		"onsen": float(param_onsen()), "food": float(param_food()), "inn": float(param_inn()),
		"staff": 4.0 * float(staff.size()) + float(all_feats().get("welcomed", 0.0)),
		"dig": 15.0 * float(springs.size()) + 10.0 * float(feats.get("digs", 0.0)),
		"guard": 1.5 * float(feats.get("chased", 0.0)) + 10.0 * float(feats.get("hunts", 0.0)),
	}
	if score.has(policy):
		score[policy] *= Policies.RUMOR_BOOST   # 方針の噂は広まりやすい
	var best := ""
	var best_v := -1.0
	for k in score:
		if score[k] > best_v:
			best_v = score[k]
			best = k
	return best


func rumor_text() -> String:
	var r := rumor()
	return RUMORS.get(r, "")


## 女将の「次にやること」。{text, sub, action, button}。action は main.gd が受け取って動く
func next_step() -> Dictionary:
	if not raid.is_empty() and raid["phase"] == "warn":
		return {"text": "%sが来ます！" % raid["enemy"]["name"], "sub": "防衛に人を回しましょう（相手の強さ %d・こちら %d）" % [int(raid_strength(0)), int(defense_power())], "action": "posts", "button": "配置へ"}
	if era_goal_met():
		return {"text": "この代の目標を達成しました", "sub": "代を譲って、次の時代へ進めます", "action": "era", "button": "代々を見る"}
	# 施設を建てる：温泉はまっ先に。雇用所・お土産屋は、お金がたまったら勧める
	if not built.has("pool"):
		return {"text": "温泉を作りましょう", "sub": "いまは宿場だけ。%d円たまったら露天風呂を作れて、入浴料が入るようになります" % build_cost("pool"),
			"action": "build_pool", "button": "作る %d円" % build_cost("pool")}
	for id in ["office", "shop"]:
		if not built.has(id) and coins >= build_cost(id) and (id == "office" or built.has("office")):
			return {"text": "%sを建てましょう" % BUILDINGS[id]["name"], "sub": BUILDINGS[id]["desc"],
				"action": "build_" + id, "button": "建てる %d円" % build_cost(id)}
	var target := next_spring()
	if springs.is_empty() and not drilling and not target.is_empty():
		return {"text": "温泉を掘ってみましょう", "sub": "%sまで%dm・収入×%.2f" % [target["name"], int(target["depth"]), target["mult"]],
			"action": "drill", "button": "掘る %d円" % spring_cost(target)}
	var deeper := next_spring_any()
	if target.is_empty() and not drilling and not deeper.is_empty() and float(deeper["depth"]) <= era_depth() and can_upgrade_drill():
		return {"text": "採掘機を強化しましょう", "sub": "いまは%dmまで。Lv%dにすると%dmまで掘れて、%sに届きます" % [int(depth_cap()), drill_level + 1, int(DRILL_LV[drill_level]["depth"]), deeper["name"]],
			"action": "drill_up", "button": "強化 %d円" % drill_upgrade_cost()}
	if not built.has("office"):
		if staff.size() < max_staff() and coins >= hire_cost():
			return {"text": "雇用所を建てると人を雇えます", "sub": "%d円たまったら建てられます（いま%d円）" % [build_cost("office"), int(coins)], "action": "", "button": ""}
	elif (staff.is_empty() and not candidates.is_empty()) or can_hire_any():
		return {"text": "雇用所に人が来ています", "sub": "雇うと宿の仕事を手伝ってくれます", "action": "office", "button": "雇用所へ"}
	if not resting and vigor < 0.8:
		return {"text": "湯の勢いが落ちてきました", "sub": "入浴料 ×%.2f。休ませて全快すると、復活祭が起きます" % vigor, "action": "rest", "button": "湯を休ませる"}
	if journal_has_rare():
		return {"text": "日誌に珍しい出来事が書かれています", "sub": "名物客や源泉の話かも", "action": "journal", "button": "日誌を読む"}
	# 湯の質を勧めるのは、雇える枠が埋まっているときだけ（枠が空いているのに勧め続けないように）
	if staff.size() >= max_staff() and coins >= bath_cost() and bath_power() < bath_need():
		return {"text": "湯の人の体力が足りません（%d / %d）" % [bath_power(), bath_need()],
			"sub": "湯の質を上げるには、湯に体力のある人を置くか、湯殿のLvを上げて育てましょう", "action": "posts", "button": "配置を見る"}
	if staff.size() >= max_staff() and coins >= bath_cost():
		var more := 3 - baths % 3
		var why := "全員そろいました。湯の質を上げると客が増えます" if staff_all_here() else "あと%d上げると、雇える人が1人増えます" % more
		return {"text": "湯の質を上げましょう", "sub": why, "action": "bath", "button": "上げる %d円" % bath_cost()}
	if built.has("office") and staff.size() < max_staff() and candidates.is_empty():
		return {"text": "雇える枠が空いています（%d/%d）" % [staff.size(), max_staff()], "sub": "雇用所に次の人が来るまで あと%d分" % maxi(1, int(ceil(office_refresh_left / 60.0))),
			"action": "office", "button": "雇用所へ"}
	if not drilling and not target.is_empty() and coins >= spring_cost(target):
		return {"text": "次の源泉を掘りましょう", "sub": "%sまで%dm・収入×%.2f" % [target["name"], int(target["depth"]), target["mult"]],
			"action": "drill", "button": "掘る %d円" % spring_cost(target)}
	if stars() >= 2 and not ashiyu and coins >= ashiyu_cost() * 2:
		return {"text": "足湯をつくりましょう", "sub": "通りがかりの客が寄るようになります（客 +6%・晴れの日はもっと）", "action": "rating", "button": "★の画面へ"}
	if stars() >= 3 and ashiyu and not uchiyu and coins >= uchiyu_cost() * 2:
		return {"text": "内湯をつくりましょう", "sub": "入浴料 +10%（雨の日はもっと）", "action": "rating", "button": "★の画面へ"}
	var cheap := cheapest_annex()
	if cheap != "" and coins >= annex_cost(cheap) * 2:
		var ad: Dictionary = Annexes.get_def(cheap)
		return {"text": "%sを建てましょう" % ad["name"], "sub": str(ad["desc"]), "action": "annex", "button": "普請へ"}
	if policy == "" and policy_unlocked():
		return {"text": "宿の方針を決めましょう", "sub": "★%dになりました。方針の噂が広まりやすくなります" % Policies.UNLOCK_STARS, "action": "policy", "button": "方針を選ぶ"}
	if not dish_choices.is_empty() and dish != "":
		return {"text": "新しい料理ができました", "sub": "名物料理を入れ替えるか選べます", "action": "policy", "button": "名物を見る"}
	if not dish_choices.is_empty():
		return {"text": "名物料理を決めましょう", "sub": "台所が広がりました。看板メニューを1つ選べます", "action": "policy", "button": "名物を選ぶ"}
	if springs.size() >= 2 and blend == "" and coins >= blend_cost(springs.slice(0, 2)):
		return {"text": "湯を混ぜてみましょう", "sub": "源泉を2つか3つ混ぜると、名前のついた湯ができるかも", "action": "spring", "button": "湯の帳面へ"}
	for i in requests.size():
		if request_done(i):
			var rd := Requests.get_def(requests[i]["id"])
			return {"text": "頼みごとが片づきました", "sub": "%sの頼み：お礼をもらいましょう" % Requests.from_name(rd), "action": "requests", "button": "頼みごとへ"}
	if pets.is_empty() and not adoptable().is_empty():
		var sp := Pets.get_def(adoptable()[0])
		return {"text": "%sを飼ってみましょう" % sp["name"], "sub": "名前をつけてかわいがると、%sが上がります" % sp["text"], "action": "pets", "button": "ペットへ"}
	if fame < 5.0 and staff.size() >= 3 and coins >= ad_cost(ad_methods()[0]) * 4:
		return {"text": "宿を宣伝してみましょう", "sub": "%sで知名度を上げると、客がよく来ます" % ad_methods()[0]["name"], "action": "ads", "button": "宣伝へ"}
	if expeditions.is_empty() and staff.size() >= 2:
		for d in Quests.LIST:
			if quest_unlocked(d):
				return {"text": "遠征に出してみましょう", "sub": "採掘や討伐で、お金や道具が手に入ります", "action": "quest", "button": "遠征へ"}
	if drilling:
		return {"text": "源泉を掘っています", "sub": "あと%dm" % int(float(target.get("depth", depth)) - depth), "action": "", "button": ""}
	for p in era_progress():
		if not p["done"]:
			return {"text": "次の目標：%s" % p["label"], "sub": "お金がたまるまで、宿を見守りましょう", "action": "era", "button": "代々を見る"}
	return {"text": "宿を見守りましょう", "sub": "", "action": "", "button": ""}


# ---------------------------------------------------------------- 名物客・忘れ物・手紙・元従業員

## 後の代に客として来られる伝説の従業員（legends の番号）
func visiting_legends() -> Array:
	var out := []
	for i in legends.size():
		if int(legends[i].get("generation", generation)) < generation:
			out.append(i)
	return out


## この名物客が気づける、蔵の忘れ物の id（なければ ""）
func recognizable_keepsake(g: Dictionary) -> String:
	var r = g.get("recognize")
	if r == null:
		return ""
	for k in keepsakes:
		if k["id"] == r[0] and not k.get("found", false):
			return str(r[0])
	return ""


func _famous_welcomed(def: Dictionary) -> void:
	var id: String = def["famous"]
	var g := Famous.get_def(id)
	var first := not guestbook.has(id)
	guestbook[id] = int(guestbook.get(id, 0)) + 1
	if not gen_famous.has(id):
		gen_famous.append(id)
	var text := "名物客「%s」が泊まっていった：「%s」" % [g["name"], g["line"]]
	if first:
		text += "（宿帳に初めて名前が載った）"
	jot(text, true)
	# 蔵の忘れ物に気づく
	var rid := str(def.get("recognize", ""))
	if rid != "":
		for k in keepsakes:
			if k["id"] == rid and not k.get("found", false):
				k["found"] = true
				jot("%sが蔵の「%s」（%s・%sの客の忘れ物）に気づいた：「%s」" % [
					g["name"], k["name"], k.get("era", ""), k.get("from", ""), g["recognize"][1]], true)
	# 忘れ物をしていく（同じ物は蔵に1つまで）
	var ks = g.get("keepsake")
	if ks != null and _rng.randf() < Famous.KEEPSAKE_CHANCE:
		for k in keepsakes:
			if k["id"] == ks[0]:
				return
		keepsakes.append({"id": ks[0], "name": ks[1], "from": g["name"], "era": era()["name"], "generation": generation, "found": false})
		jot("%sが「%s」を忘れていった。蔵にしまっておこう" % [g["name"], ks[1]], true)


func _legend_visited(def: Dictionary) -> void:
	var l: Dictionary = legends[int(def["legend"])]
	var who := "いまの若い子"
	if not staff.is_empty():
		who = staff[_rng.randi_range(0, staff.size() - 1)]["name"]
	var line: String = Famous.LEGEND_LINES[_rng.randi_range(0, Famous.LEGEND_LINES.size() - 1)]
	if line.contains("%s"):
		line = line % who
	for m in staff:
		if not is_away(m):
			_gain_xp(m, Famous.LEGEND_XP_SEC)
	jot("元%sの%sさん（%sの伝説）が湯につかって昔話をした：「%s」　みんなの経験値が少し増えた" % [
		l.get("role", "従業員"), l.get("name", ""), _gen_name(int(l.get("generation", 1))), line], true)


func _gen_name(g: int) -> String:
	return "初代" if g <= 1 else "%d代目" % g


## 代を譲るときに、前の代の客から届く手紙（1〜2通）
func _make_letters() -> Array:
	var out := []
	var place: String = "「%s」" % inn_name if inn_name != "" else str(era()["title"])
	# いちばん目立った功績
	var best := ""
	var best_v := 0.0
	var all := all_feats()
	for d in Eras.KAKUN:
		var v := float(all.get(d["feat"], 0.0)) / float(d["norm"])
		if v > best_v and Famous.LETTER_FEAT.has(d["feat"]):
			best_v = v
			best = d["feat"]
	var from: String = Famous.LETTER_FROM[_rng.randi_range(0, Famous.LETTER_FROM.size() - 1)]
	if not gen_famous.is_empty():
		var g := Famous.get_def(gen_famous[_rng.randi_range(0, gen_famous.size() - 1)])
		out.append("✉ 手紙が届いた。%sに泊まった「%s」の%sより：「%s、家ではずっと%sの話をしていました。いつか必ず泊まりに行きます」" % [
			era()["name"], g["name"], from, Famous.LETTER_FEAT.get(best, "あの宿が忘れられず"), place])
	else:
		out.append("✉ 手紙が届いた。%sの湯治客の%sより：「%s、孫にもあの湯を勧めました」" % [
			era()["name"], from, Famous.LETTER_FEAT.get(best, "あの湯が忘れられず")])
	if not staff.is_empty():
		var m: Dictionary = staff[0]
		for x in staff:
			if int(x["level"]) > int(m["level"]):
				m = x
		out.append("✉ もう1通。「%sの%sさんは、もう引退されたと聞きました。あの晩のお礼を、どうかお伝えください」" % [m["role"], m["name"]])
	return out


# ---------------------------------------------------------------- 日誌
# 遠征の土産話・従業員の出来事・留守番日誌を、ポップアップにせず日誌にまとめる。
# 珍しい出来事（rare）だけ目立つ色で、画面にも小さく知らせる。

const JOURNAL_MAX := 80
const OFFLINE_JOURNAL_SEC := 300.0  # これより長く留守にしたら留守番日誌を書く
const FLAVOR_ONE := [
	"%sが湯船をぴかぴかに磨いていた", "%sが常連さんの肩をもんであげていた", "%sが新しいまかないを試していた",
	"%sが庭で猫と昼寝していた", "%sが帳場で居眠りしていた", "%sが窓から星を数えていた",
	"%sが迷子の子どもを家まで送っていった", "%sが湯の花を集めて小瓶に詰めていた",
]
const FLAVOR_TWO := [
	"%sと%sが縁側でお茶を飲んでいた", "%sと%sが将棋で勝負していた（%sの勝ち）",
	"%sが%sに包丁の研ぎ方を教わっていた", "%sと%sが新しい看板の文字でもめていた",
]


func _jot_item(it: Dictionary) -> void:
	if not _quiet_items:
		jot("%sを手に入れた（%s）" % [it["display"], Items.describe(it["key"])], Items.parse(it["key"])["grade"] >= 3)


func _jot_level(m: Dictionary) -> void:
	if int(m["level"]) % 5 == 0:
		jot("%s（%s）が Lv%d になった" % [m["name"], m["role"], m["level"]])


func jot(text: String, rare: bool = false, when: float = -1.0) -> void:
	var e := {"t": when if when > 0.0 else Time.get_unix_time_from_system(), "text": text, "rare": rare}
	journal.push_front(e)
	if rare:   # 珍しい出来事は、この代の歴史にもなる
		gen_log.append(text)
		if gen_log.size() > GEN_LOG_MAX:
			gen_log.pop_front()
	if journal.size() > JOURNAL_MAX:
		journal.resize(JOURNAL_MAX)
	journal_unread += 1
	journal_added.emit(e)


func read_journal() -> void:
	journal_unread = 0


## 日誌に珍しい出来事でまだ読んでいないものがあるか
func journal_has_rare() -> bool:
	for i in mini(journal_unread, journal.size()):
		if journal[i].get("rare", false):
			return true
	return false


func _jot_quest(r: Dictionary) -> void:
	var def := Quests.get_def(str(r.get("quest", "")))
	var who := "・".join(r.get("party", []))
	var rare: bool = (r.get("ok", false) and int(def.get("stars", 1)) >= 4) or int(r.get("grade", -1)) >= 3
	# くり返しの遠征で、ただ帰ってきただけのときは前の行にまとめる
	var key := "%s|%s" % [r.get("quest", ""), who]
	if not rare and str(r.get("item", "")) == "" and not journal.is_empty() and journal[0].get("quest_key", "") == key:
		var top: Dictionary = journal[0]
		top["n"] = int(top.get("n", 1)) + 1
		top["coins"] = float(top.get("coins", 0.0)) + float(r["coins"])
		top["t"] = float(r.get("t", top["t"]))
		top["text"] = "%sが%sから帰ってきた（%d回ぶん、合わせて%s円）" % [who, r["name"], top["n"], _fmt_yen(top["coins"])]
		return
	var text := ""
	if r.get("ok", false):
		text = "%sが%sから帰ってきた。うまくいった！ %s円" % [who, r["name"], _fmt_yen(float(r["coins"]))]
	else:
		text = "%sが%sから帰ってきた。今回はうまくいかなかった（%s円）" % [who, r["name"], _fmt_yen(float(r["coins"]))]
	if str(r.get("item", "")) != "":
		text += "。おみやげに%s" % r["item"]
	jot(text, rare, float(r.get("t", -1.0)))
	if str(r.get("item", "")) == "" and not rare:
		journal[0]["quest_key"] = key
		journal[0]["coins"] = float(r["coins"])


func _fmt_yen(v: float) -> String:
	var s := str(int(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


## 留守番日誌の見出しと、従業員のちょっとしたエピソード
func _jot_offline(away: float) -> void:
	var h := int(away / 3600.0)
	var m := int(fmod(away, 3600.0) / 60.0)
	var t := "%d時間%d分" % [h, m] if h > 0 else "%d分" % m
	var parts := ["売上 %s円" % _fmt_yen(offline_earned)]
	if int(offline_events.get("guests", 0)) > 0:
		parts.append("お客さん%d組をもてなした" % int(offline_events["guests"]))
	if int(offline_events.get("animals", 0)) > 0:
		parts.append("動物が%d回来た" % int(offline_events["animals"]))
	if offline_levelups > 0:
		parts.append("みんなのレベルが合わせて%d上がった" % offline_levelups)
	if not staff.is_empty():
		var names := staff.map(func(x): return x["name"])
		names.shuffle()
		if names.size() >= 2 and _rng.randf() < 0.5:
			var f: String = FLAVOR_TWO[_rng.randi_range(0, FLAVOR_TWO.size() - 1)]
			jot(f % ([names[0], names[1], names[0]].slice(0, f.count("%s"))))
		else:
			jot(FLAVOR_ONE[_rng.randi_range(0, FLAVOR_ONE.size() - 1)] % names[0])
	jot("【留守番日誌】%sの留守。%s" % [t, "、".join(parts)])


func _load_journal(data: Dictionary) -> void:
	journal = []
	for e in data.get("journal", []):
		if typeof(e) == TYPE_DICTIONARY and e.has("text"):
			journal.append({"t": float(e.get("t", 0)), "text": str(e["text"]), "rare": bool(e.get("rare", false))})
	journal_unread = clampi(int(data.get("journal_unread", 0)), 0, journal.size())


func _on_break_ended(_minutes: int, totonoi_min: int) -> void:
	if totonoi_min > 0:
		add_feat("totonoi")


## イベントの結果を功績として数える
func _on_event_ended(def: Dictionary, result: String) -> void:
	if def.get("kind", "") == "guest" and result in ["welcomed", "auto"]:
		add_feat("welcomed")
		if def.has("regular"):
			_regular_welcomed(def, result == "welcomed")
		if def.has("famous"):
			_famous_welcomed(def)
		elif def.has("legend"):
			_legend_visited(def)
	elif def.get("kind", "") == "animal" and result in ["chased", "guarded", "auto"]:
		add_feat("chased")
		tally_add("chased")
	elif result == "tamed":
		add_feat("chased", 3.0)
		jot("%sが懐いて、宿の名物になった" % def.get("name", "動物"), true)


# ---------------------------------------------------------------- オート（おまかせ）
# オンにすると、従業員がイベントを片づけ、お金の使い道も決めてくれる。
# 何を任せるかは1つずつ選べる。自分で押したほうが少し得（イベントの報酬は満額）。

const AUTO_KINDS := {
	"events": {"name": "客のおもてなし・動物の追い払い", "desc": "報酬は9割", "default": true},
	"build": {"name": "施設を建てる", "desc": "温泉・雇用所・お土産屋を、お金がたまったら", "default": true},
	"bath": {"name": "湯の質を上げる", "desc": "", "default": true},
	"facility": {"name": "持ち場のLvを上げる", "desc": "Lvが上限で止まっている人がいたら", "default": true},
	"hire": {"name": "雇用所で雇う", "desc": "空きがあれば一番向いている人", "default": true},
	"drill": {"name": "温泉を掘る", "desc": "", "default": true},
	"ads": {"name": "宣伝する", "desc": "知名度が30より下がったら、安い宣伝を", "default": false},
	"rest": {"name": "湯を休ませる", "desc": "勢いが7割5分まで落ちたら", "default": true},
	"upgrade": {"name": "宿の改装・台所を広げる", "desc": "", "default": false},
	"office": {"name": "雇用所のランクを上げる", "desc": "", "default": false},
	"skills": {"name": "宿スキルを覚える", "desc": "安いものから", "default": false},
	"quests": {"name": "空いている遠征に送り出す", "desc": "半分は宿に残す", "default": false},
}
const AUTO_BATH_SHARE := 0.25      # 湯船は手持ちの4分の1で買えるときだけ（ほかの大きな買い物のために貯める）


func auto_on(kind: String) -> bool:
	return auto_mode and bool(auto.get(kind, AUTO_KINDS.get(kind, {}).get("default", false)))


func set_auto(kind: String, on: bool) -> void:
	if kind == "":
		auto_mode = on
	else:
		auto[kind] = on
	save_game()
	changed.emit()


## 1秒ごとに、任されたことを1つずつ進める
func _run_auto() -> void:
	if not auto_mode:
		return
	if auto_on("build") and next_building() != "" and can_build(next_building()):
		build(next_building())
	if auto_on("hire") and can_hire_any():
		var best := 0
		var best_v := -1.0
		for i in candidates.size():
			if not can_hire(i):
				continue
			var c: Dictionary = candidates[i]
			var v := StaffTraits.aptitude(c, c["role"])
			if v > best_v:
				best_v = v
				best = i
		hire(best)
	if auto_on("drill") and can_upgrade_drill() and next_spring().is_empty() and not next_spring_any().is_empty() and float(next_spring_any()["depth"]) <= era_depth():
		upgrade_drill()   # 採掘機が浅くて、この時代の源泉に届かないとき
	if auto_on("drill") and can_start_drill():
		start_drill()
	if auto_on("ads") and fame < 30.0 and can_advertise(0) and ad_cost(ad_methods()[0]) <= coins * 0.25:
		advertise(0)
	if auto_on("rest") and not resting and vigor <= Blends.AUTO_REST_AT:
		rest_spring()
	if auto_on("upgrade"):
		if coins >= inn_upgrade_cost() and inn_upgrade_cost() <= kitchen_upgrade_cost():
			upgrade_inn()
		elif coins >= kitchen_upgrade_cost():
			upgrade_kitchen()
	if auto_on("upgrade") and stars() >= 2:
		if not ashiyu and coins >= ashiyu_cost() * 2:
			build_bath("ashiyu")
		elif ashiyu and not uchiyu and stars() >= 3 and coins >= uchiyu_cost() * 2:
			build_bath("uchiyu")
	if auto_on("upgrade"):
		var cheap := cheapest_annex()
		if cheap != "" and annex_cost(cheap) <= coins * Annexes.AUTO_SHARE:
			build_annex(cheap)
	if auto_on("upgrade") and not dish_choices.is_empty():
		choose_dish(0)
	if auto_on("office") and can_upgrade_office():
		upgrade_office()
	if auto_on("skills"):
		var cheapest := ""
		for d in Skills.TREE:
			if can_learn(d["id"]) and (cheapest == "" or int(d["cost"]) < int(Skills.get_def(cheapest)["cost"])):
				cheapest = d["id"]
		if cheapest != "":
			learn(cheapest)
	if auto_on("quests"):
		_auto_quests()
	if auto_on("bath") and bath_cost() <= coins * AUTO_BATH_SHARE:
		if built.has("pool") and bath_power() < bath_need():
			_auto_bath_helper()
		buy_bath()
	if auto_on("facility"):   # Lvが上限で止まっている人がいる持ち場を、安いほうから
		var cheap := ""
		for id in FACS:
			if fac_capped(id) > 0 and fac_level(id) < FAC_MAX and (cheap == "" or fac_cost(id) < fac_cost(cheap)):
				cheap = id
		if cheap != "" and fac_cost(cheap) <= coins * AUTO_BATH_SHARE:
			upgrade_fac(cheap)


## 行ける遠征のうち、まだ誰も行っていない所に、成功しそうな顔ぶれ（最大3人）を送る。
## 宿が空にならないように、出せるのは従業員の半分まで
func _auto_quests() -> void:
	var away := staff.filter(func(m): return is_away(m)).size()
	var room := int(staff.size() / 2.0) - away
	if room <= 0:
		return
	for d in Quests.LIST:
		if not quest_unlocked(d) or not quest_running(d["id"]).is_empty():
			continue
		var free := []
		for i in staff.size():
			if not is_away(staff[i]):
				free.append(i)
		if free.is_empty():
			return
		var key := "dig" if d["type"] == "dig" else "attack"
		free.sort_custom(func(a, b): return combat(staff[a])[key] > combat(staff[b])[key])
		var pick := free.slice(0, mini(Quests.PARTY_MAX, room))
		var est := quest_estimate(d["id"], pick.map(func(i): return staff[i]))
		if float(est["chance"]) >= 0.6:
			start_quest(d["id"], pick, true)
			return


# ---------------------------------------------------------------- 遠征（採掘・討伐）

const QUEST_LOG_MAX := 6


## 遠征の能力 {attack, defense, speed, dig, eye}
func combat(member: Dictionary) -> Dictionary:
	var lv := (1.0 + 0.04 * (int(member["level"]) - 1)) * (1.0 + kakun_sum("quest_power") + annex_effect("quest_power"))
	var it: String = member.get("item", "")
	var hunt := float(Quests.ROLE_HUNT.get(member["role"], 1.0))
	var dig := float(Quests.ROLE_DIG.get(member["role"], 1.0))
	var st := func(k): return float(StaffTraits.stat(member, k))
	return {
		"attack": (st.call("胆力") * 0.6 + st.call("体力") * 0.4) * lv * hunt * (1.0 + Items.effect(it, "attack")),
		"defense": (st.call("体力") * 0.7 + st.call("胆力") * 0.3) * lv * hunt * (1.0 + Items.effect(it, "defense")),
		"speed": (st.call("器用") * 0.5 + st.call("知恵") * 0.5) * lv,
		"dig": (st.call("体力") * 0.5 + st.call("器用") * 0.5) * lv * dig * (1.0 + Items.effect(it, "dig")),
		"eye": st.call("知恵") * lv,
	}


func is_away(member: Dictionary) -> bool:
	for e in expeditions:
		if e["party"].has(member["name"]):
			return true
	return false


func quest_unlocked(def: Dictionary) -> bool:
	return stars() >= int(def.get("stars", 1))


func quest_running(id: String) -> Dictionary:
	for e in expeditions:
		if e["quest"] == id:
			return e
	return {}


## この顔ぶれで行ったときの見込み {chance, sec, power: [主な能力, 相手], ...}
func quest_estimate(id: String, members: Array) -> Dictionary:
	var def := Quests.get_def(id)
	var sum := {"attack": 0.0, "defense": 0.0, "speed": 0.0, "dig": 0.0, "eye": 0.0}
	for m in members:
		var c := combat(m)
		for k in sum:
			sum[k] += c[k]
	var r := 0.0
	if def.get("type", "") == "hunt":
		r = (minf(sum["attack"] / float(def["hp"]), 2.0) + minf(sum["defense"] / float(def["atk"]), 2.0)) / 2.0
	else:
		r = minf(sum["dig"] / float(def["hard"]), 2.0)
	var n := maxi(1, members.size())
	var cut := minf(Quests.SPEED_CUT_MAX, sum["speed"] / n / 300.0)
	return {
		"chance": clampf(r * r * 0.8, 0.05, 0.97) if not members.is_empty() else 0.0,
		"sec": float(def.get("min", 10)) * 60.0 * (1.0 - cut) * (1.0 - annex_effect("quest_fast")),   # 馬小屋・駕籠屋
		"attack": sum["attack"], "defense": sum["defense"], "dig": sum["dig"], "eye": sum["eye"],
	}


func _members_by_name(names: Array) -> Array:
	var out := []
	for m in staff:
		if names.has(m["name"]):
			out.append(m)
	return out


func can_start_quest(id: String, indices: Array) -> bool:
	var def := Quests.get_def(id)
	if def.is_empty() or not quest_unlocked(def) or not quest_running(id).is_empty():
		return false
	if indices.is_empty() or indices.size() > Quests.PARTY_MAX:
		return false
	for i in indices:
		if int(i) < 0 or int(i) >= staff.size() or is_away(staff[int(i)]):
			return false
	return true


## 遠征に出す。repeat なら帰ってきたら同じ顔ぶれでまた出る
func start_quest(id: String, indices: Array, repeat: bool = false) -> bool:
	if not can_start_quest(id, indices):
		return false
	var party := []
	for i in indices:
		party.append(staff[int(i)]["name"])
	var est := quest_estimate(id, _members_by_name(party))
	expeditions.append({"quest": id, "party": party, "sec": est["sec"],
		"ends_at": Time.get_unix_time_from_system() + est["sec"], "repeat": repeat})
	save_game()
	changed.emit()
	return true


## 呼び戻す（ごほうびはなし）
func recall_quest(id: String) -> void:
	for e in expeditions:
		if e["quest"] == id:
			expeditions.erase(e)
			break
	save_game()
	changed.emit()


func set_quest_repeat(id: String, on: bool) -> void:
	var e := quest_running(id)
	if not e.is_empty():
		e["repeat"] = on


## 帰ってきた遠征を片づける（留守中のぶんも、くり返しを含めてまとめて）
func _tick_expeditions() -> void:
	if expeditions.is_empty():
		return
	var now := Time.get_unix_time_from_system()
	var done := false
	for e in expeditions.duplicate():
		var guard := 0
		while float(e["ends_at"]) <= now and guard < 50:
			guard += 1
			var party := _members_by_name(e["party"])
			if party.is_empty():
				expeditions.erase(e)
				break
			_quest_time = float(e["ends_at"])
			_finish_quest(e["quest"], party)
			done = true
			if not e["repeat"]:
				expeditions.erase(e)
				break
			e["party"] = party.map(func(m): return m["name"])
			e["sec"] = quest_estimate(e["quest"], party)["sec"]
			e["ends_at"] = float(e["ends_at"]) + float(e["sec"])
	if done:
		save_game()
		changed.emit()


func _finish_quest(id: String, party: Array) -> void:
	var def := Quests.get_def(id)
	var est := quest_estimate(id, party)
	var ok := _rng.randf() < float(est["chance"])
	if ok:
		add_feat("hunts" if def["type"] == "hunt" else "digs")
		tally_add("expedition")
	var share := 1.0 if ok else Quests.FAIL_REWARD
	var coins_got := float(def.get("coins", 0)) * share * (nerve_multiplier() if def["type"] == "hunt" else 1.0)
	earn(coins_got)
	var meat := float(def.get("meat", 0)) * share
	if meat > 0.0:
		ingredients["meat"] = minf(Roles.INGREDIENT_CAP, float(ingredients.get("meat", 0.0)) + meat)
	var item := {}
	var item_chance := float(def.get("item", 0.0)) * share + float(est["eye"]) / party.size() / 500.0
	if _rng.randf() < item_chance:
		_quiet_items = true
		item = give_item(Items.roll(_rng, _rng.randf() < 0.6))
		_quiet_items = false
	var xp := float(def.get("min", 10)) * Quests.XP_PER_MIN * share
	for m in party:
		m["xp"] += xp
		_gain_xp(m, 0.0)
	var result := {
		"quest": id, "name": def["name"], "ok": ok, "coins": coins_got,
		"item": item.get("display", ""), "party": party.map(func(m): return m["name"]),
		"grade": Items.parse(item["key"])["grade"] if item.has("key") else -1, "t": _quest_time,
	}
	quest_log.push_front(result)
	if quest_log.size() > QUEST_LOG_MAX:
		quest_log.resize(QUEST_LOG_MAX)
	quest_done.emit(result)


func _load_expeditions(data: Dictionary) -> void:
	expeditions = []
	for e in data.get("expeditions", []):
		if typeof(e) != TYPE_DICTIONARY or Quests.get_def(str(e.get("quest", ""))).is_empty():
			continue
		var party := []
		for n in e.get("party", []):
			party.append(str(n))
		expeditions.append({"quest": str(e["quest"]), "party": party, "sec": float(e.get("sec", 600.0)),
			"ends_at": float(e.get("ends_at", 0.0)), "repeat": bool(e.get("repeat", false))})
	quest_log = []
	for r in data.get("quest_log", []):
		if typeof(r) == TYPE_DICTIONARY:
			quest_log.append(r)


# ---------------------------------------------------------------- セーブ／ロード

func save_game() -> void:
	if no_save:
		return
	var data := {
		"coins": coins,
		"baths": baths,
		"seen_buttons": seen_buttons,
		"fac_levels": fac_levels,
		"staff": staff,
		"candidates": candidates,
		"office_level": office_level,
		"office_refresh_left": office_refresh_left,
		"tame": Events.tame,
		"depth": depth,
		"drilling": drilling,
		"springs": springs,
		"skills": skills,
		"items": items,
		"inn_level": inn_level,
		"built": built,
		"kitchen_level": kitchen_level,
		"ingredients": ingredients,
		"total_earned": total_earned,
		"generation": generation,
		"house_rules": house_rules,
		"era_v": 2,
		"drill_level": drill_level,
		"heirlooms": heirlooms,
		"feats": feats,
		"rule_choices": _rule_choices,
		"legends": legends,
		"bonds": bonds,
		"fame": fame,
		"ad_points": ad_points,
		"annexes": annexes,
		"annex_place": annex_place,
		"pets": pets,
		"tally": tally,
		"pet_book": pet_book,
		"dish_book": dish_book,
		"recipe_book": recipe_book,
		"ashiyu": ashiyu,
		"uchiyu": uchiyu,
		"garden_work": garden_work,
		"dish_dev": dish_dev,
		"festival_book": festival_book,
		"era_book": era_book,
		"book_level": book_level,
		"story_pages": story_pages,
		"last_day": last_day,
		"regulars": regulars,
		"combo_book": combo_book,
		"banzuke_rank": banzuke_rank,
		"bout_wins": bout_wins,
		"bout_left": bout_left,
		"bout_base": bout_base,
		"bout_target": bout_target,
		"shards": shards,
		"maboroshi": maboroshi,
		"titles": titles,
		"title_now": title_now,
		"story_unread": story_unread,
		"requests": requests,
		"shop_genre": shop_genre,
		"shop_stock": shop_stock,
		"shop_restock_left": shop_restock_left,
		"requests_done": requests_done,
		"swap_wait": _swap_wait,
		"stray": stray,
		"stray_done": stray_done,
		"stray_wait": _stray_wait,
		"policy": policy,
		"policy_changes": policy_changes,
		"dish": dish,
		"dish_choices": dish_choices,
		"spouses": spouses,
		"guestbook": guestbook,
		"skins": skins,
		"inn_name": inn_name,
		"opening": opening,
		"opening_choices": opening_choices,
		"spring_book": spring_book,
		"blend_book": blend_book,
		"blend": blend,
		"vigor": vigor,
		"vigor_low": _vigor_low,
		"resting": resting,
		"keepsakes": keepsakes,
		"gen_famous": gen_famous,
		"history": history,
		"gen_log": gen_log,
		"gen_started": gen_started,
		"revealed_more": revealed_more,
		"era_previewed": era_previewed,
		"expeditions": expeditions,
		"auto_mode": auto_mode,
		"auto": auto,
		"quest_log": quest_log,
		"journal": journal,
		"journal_unread": journal_unread,
		"saved_at": Time.get_unix_time_from_system(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("セーブできませんでした: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))
	last_saved = float(data["saved_at"])


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


## 最初から：代々のもの（家訓・伝説・宿帳・蔵・年表・日誌）も含めてすべて消す。
## 湯治の記録（Rhythm）はプレイヤー本人の記録なので消さない
func new_game() -> void:
	generation = 1
	drill_level = 1
	house_rules = []
	heirlooms = []
	legends = []
	history = []
	gen_log = []
	gen_started = Time.get_unix_time_from_system()
	guestbook = {}
	keepsakes = []
	skins = Skins.defaults()
	inn_name = ""
	opening = "name"
	opening_choices = []
	built = ["inn"]   # はじめは宿場だけ（温泉はお金をためて建てる）
	revealed_more = false
	era_previewed = false
	spring_book = {}
	blend_book = {}
	journal = []
	journal_unread = 0
	quest_log = []
	pet_book = {}
	dish_book = {}
	recipe_book = {}
	dish_dev = {}
	ashiyu = false
	uchiyu = false
	garden_work = 0.0
	festival_book = {}
	era_book = {}
	book_level = 0
	story_pages = {}
	story_unread = 0
	regulars = {}
	combo_book = {}
	banzuke_rank = 0
	bout_wins = 0
	bout_target = 0.0
	shards = {}
	maboroshi = false
	titles = {}
	title_now = ""
	combos_on = []
	tally = {}
	requests = []
	requests_done = 0
	shop_genre = Shop.DEFAULT_GENRE
	shop_stock = []
	shop_restock_left = 0.0
	pets = []
	stray = ""
	fame = 0.0
	ad_points = 0
	annexes = []
	annex_place = {}
	auto_mode = false
	auto = {}
	for k in AUTO_KINDS:
		auto[k] = bool(AUTO_KINDS[k]["default"])
	offline_earned = 0.0
	offline_levelups = 0
	offline_events = {}
	offline_spring = ""
	offline_away = 0.0
	Events.restart()
	_reset_generation()
	save_game()
	changed.emit()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = float(data.get("coins", 0.0))
	baths = int(data.get("baths", 1))
	seen_buttons = Array(data.get("seen_buttons", []))
	fac_levels = {}
	var fl = data.get("fac_levels", {})
	if typeof(fl) == TYPE_DICTIONARY:
		for k in FACS:
			if fl.has(k):
				fac_levels[k] = clampi(int(fl[k]), FAC_START, FAC_MAX)
	staff = []
	for m in data.get("staff", []):
		if typeof(m) != TYPE_DICTIONARY:
			continue
		staff.append(_load_member(m))
	office_level = clampi(int(data.get("office_level", 1)), 1, OFFICE_MAX)
	office_refresh_left = float(data.get("office_refresh_left", 0.0))
	candidates = []
	var cand = data.get("candidates", [])
	if typeof(cand) == TYPE_ARRAY:
		for c in cand:
			if typeof(c) == TYPE_DICTIONARY:
				candidates.append(_load_member(c))
	_purge_candidates()

	depth = float(data.get("depth", 0.0))
	drill_level = clampi(int(data.get("drill_level", 1)), 1, DRILL_LV.size())
	drilling = bool(data.get("drilling", false))
	springs = []
	for id in data.get("springs", []):
		springs.append(str(id))
	for id in blend.split("+", false):
		if not springs.has(id):
			blend = ""   # 混ぜた源泉がもうない（古いセーブなど）

	skills = []
	for id in data.get("skills", []):
		if not Skills.get_def(str(id)).is_empty():
			skills.append(str(id))
	total_earned = float(data.get("total_earned", coins))
	inn_level = int(data.get("inn_level", 0))
	built = ["inn"]
	for b in data.get("built", ["pool", "office", "shop"]):
		if BUILDINGS.has(str(b)) and not built.has(str(b)):
			built.append(str(b))
	kitchen_level = int(data.get("kitchen_level", 0))
	ingredients = {}
	var ing = data.get("ingredients", {})
	if typeof(ing) == TYPE_DICTIONARY:
		for id in ing:
			if Roles.INGREDIENTS.has(str(id)):
				ingredients[str(id)] = clampf(float(ing[id]), 0.0, Roles.INGREDIENT_CAP)
	items = {}
	var item_data = data.get("items", {})
	if typeof(item_data) == TYPE_DICTIONARY:
		for id in item_data:
			if not Items.get_def(str(id)).is_empty() and int(item_data[id]) > 0:
				var k := Items.normalize(str(id))   # 古いセーブの "happi" は「並・法被+0」に
				items[k] = int(items.get(k, 0)) + int(item_data[id])

	_load_generations(data)
	_load_expeditions(data)
	_load_journal(data)
	auto_mode = bool(data.get("auto_mode", false))
	auto = {}
	var auto_data = data.get("auto", {})
	for k in AUTO_KINDS:
		auto[k] = bool(auto_data.get(k, AUTO_KINDS[k]["default"])) if typeof(auto_data) == TYPE_DICTIONARY else bool(AUTO_KINDS[k]["default"])

	Events.tame = {}
	var tame_data = data.get("tame", {})
	if typeof(tame_data) == TYPE_DICTIONARY:
		for id in tame_data:
			Events.tame[str(id)] = int(tame_data[id])

	# 留守中の進行：お金、イベント、従業員の経験値
	var now := Time.get_unix_time_from_system()
	last_saved = float(data.get("saved_at", 0.0))
	var raw_away: float = maxf(0.0, now - float(data.get("saved_at", now)))   # 本当に留守にした長さ（放置ボーナス用）
	var away: float = minf(raw_away, offline_cap_sec())
	offline_earned = rate() * away
	offline_events = Events.simulate_offline(away, offline_earned)
	offline_earned += float(offline_events["bonus"]) - float(offline_events["loss"])
	earn(offline_earned)
	_last_rep = reputation_total()
	offline_levelups = 0
	for member in staff:
		offline_levelups += _gain_xp(member, away)
		_work_time(member, away)
	offline_spring = ""
	_tick_ingredients(away)
	_tick_expeditions()
	var found := _drill(away)
	if not found.is_empty():
		offline_spring = found["name"]
	offline_away = away
	_grow_fame(away)   # 留守の間も、評判は少しずつ広がる
	_tick_requests(away)
	for p in pets:
		p["pet_wait"] = maxf(0.0, float(p["pet_wait"]) - away)
		p["feed_wait"] = maxf(0.0, float(p["feed_wait"]) - away)
	if away >= 60.0:   # 留守の間に湯はひと休みする（損はしない。復活祭は起きない）
		vigor = 1.0
		_vigor_low = 1.0
		resting = false
	if away >= OFFLINE_JOURNAL_SEC:
		_jot_offline(away)
	_idle_bonus(raw_away)


## 放置ボーナス：長く留守にしていたら、特別な客がお礼を置いていってくれている
func _idle_bonus(raw_away: float) -> void:
	idle_gift = {}
	if opening != "" or staff.is_empty():
		return
	var d := IdleBonus.pick(raw_away, _rng)
	if d.is_empty():
		return
	var reward := rate() * float(d["sec"]) * (1.0 + annex_effect("idle_bonus"))
	earn(reward)
	fame = minf(Ads.MAX, fame + float(d["fame"]))
	var item := ""
	if bool(d["item"]):
		item = str(give_item().get("display", ""))
	idle_gift = {"name": d["name"], "line": d["line"], "reward": reward, "item": item}
	tally_add("idle_" + str(d["id"]))
	jot("【留守中の客】%s（お礼 %s円%s）" % [d["line"], _fmt_yen(reward), "・" + item if item != "" else ""], true)


## セーブから従業員を1人読み込む。能力値や特技がない古いセーブは、ここで作る
func _load_member(m: Dictionary) -> Dictionary:
	var out := {
		"name": str(m.get("name", "ゆず")),
		"birthday": str(m.get("birthday", _roll_birthday())),
		"role": str(m.get("role", "受付")),
		"trait": str(m.get("trait", "ふつう")),
		"level": int(m.get("level", 1)),
		"xp": float(m.get("xp", 0.0)),
		"item": str(m.get("item", "")),
		"skills": _load_staff_skills(m.get("skills", [])),
	}
	if out["item"] != "":
		out["item"] = Items.normalize(out["item"]) if not Items.get_def(out["item"]).is_empty() else ""
	out["rare_role"] = str(m.get("rare_role", ""))
	if m.has("lineage"):
		out["lineage"] = str(m["lineage"])
	if m.has("heir"):
		out["heir"] = str(m["heir"])
	out["post"] = str(m.get("post", ""))
	if not POSTS.has(out["post"]):
		out["post"] = default_post(out)
	if not Roles.is_rare(out["rare_role"]):
		out["rare_role"] = ""
	if Roles.get_def(out["role"]).is_empty():
		out["role"] = "受付"
	var stats = m.get("stats", null)
	if typeof(stats) == TYPE_DICTIONARY:
		out["stats"] = {}
		for s in StaffTraits.STATS:
			out["stats"][s] = clampi(int(stats.get(s, StaffTraits.DEFAULT_STAT)), StaffTraits.STAT_MIN, StaffTraits.STAT_MAX)
	else:
		out["stats"] = StaffTraits.roll_stats(out["name"], _rng)
		for _i in out["level"] - 1:
			StaffTraits.grow(out, _rng)
	if m.has("rarity"):
		out["rarity"] = clampi(int(m["rarity"]), 1, StaffTraits.RARITY_NAMES.size())
	out["career"] = {}
	var career = m.get("career", null)
	if typeof(career) == TYPE_DICTIONARY:
		for r in career:
			if not Roles.get_def(str(r)).is_empty():
				out["career"][str(r)] = float(career[r])
	else:
		out["career"][out["role"]] = maxf(0.0, (out["level"] - 1) * 300.0)   # 古いセーブ：レベルに合わせて少し
	out["licenses"] = []
	var lic = m.get("licenses", [])
	if typeof(lic) == TYPE_ARRAY:
		for id in lic:
			if not Licenses.get_def(str(id)).is_empty():
				out["licenses"].append(str(id))
	var sa = m.get("study_apt", {})
	if typeof(sa) == TYPE_DICTIONARY and Licenses.FAMILIES.has(str(sa.get("good", ""))):
		out["study_apt"] = {"good": str(sa["good"]), "bad": str(sa.get("bad", ""))}
	else:
		out["study_apt"] = Licenses.roll_aptitude(_rng)
	out["study"] = {}
	var study = m.get("study", {})
	if typeof(study) == TYPE_DICTIONARY and not Licenses.get_def(str(study.get("id", ""))).is_empty():
		out["study"] = {"id": str(study["id"]), "left": float(study.get("left", 0.0))}
	var talents = m.get("talents", null)
	if typeof(talents) == TYPE_ARRAY:
		out["talents"] = []
		for id in talents:
			if not StaffTraits.talent_def(str(id)).is_empty():
				out["talents"].append(str(id))
	else:
		out["talents"] = StaffTraits.roll_talents(_rng)
	return out


func _load_staff_skills(list) -> Array:
	var out := []
	if typeof(list) != TYPE_ARRAY:
		return out
	for id in list:
		if not StaffSkills.get_def(str(id)).is_empty():
			out.append(str(id))
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
