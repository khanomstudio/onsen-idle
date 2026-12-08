extends RefCounted
## 名物客・忘れ物・手紙・元従業員の来訪。Events と GameState から使うデータ置き場。
##
## 名物客：時代ごとに2〜3人。ふつうの客より少しまれで、もてなすと宿帳に名前が残る（代を越えて残る）。
## 忘れ物：名物客がたまに物を置いていく。宿の蔵に時代を越えて残り、
##         後の時代の名物客が気づくと特別な一幕になる（日誌に ✦ で残り、報酬も増える）。
## 手紙：代を譲った直後に、前の代の客から手紙が届く。文面は前の代の功績や来た名物客で変わる。
## 元従業員：伝説になった従業員が、後の代に客として来る。もてなすと昔話をして、従業員に経験値をくれる。

const CHANCE := 0.10              # イベントが名物客になる確率
const LEGEND_CHANCE := 0.06       # イベントが元従業員の来訪になる確率（後の代だけ）
const KEEPSAKE_CHANCE := 0.5      # もてなした名物客が忘れ物をしていく確率
const RECOGNIZE_BONUS := 2.0      # 忘れ物に気づいた名物客の報酬の倍率
const LEGEND_XP_SEC := 120.0      # 元従業員の昔話：いまの従業員全員に、働いたこの秒数ぶんの経験値
const DURATION := 45.0
const REWARD_SEC := 150.0

# era … 来る時代（Eras.ERAS の name）。「時空の果て」にはどの時代の名物客も来る
# need … 来てもらう条件（その代で満たすと来るようになる。GameState.famous_ready が見る）
#   stars ★の数 / springs 源泉の数 / spring その源泉がある / baths 湯船の数 / kitchen 台所の段 / blend 湯を混ぜている
# keepsake … 置いていく忘れ物 [id, 名前]。recognize … 気づく忘れ物の id と、そのときの台詞
const GUESTS := [
	{"id": "f_bushou", "need": {"stars": 2}, "era": "戦国", "name": "武将", "line": "ひと風呂浴びたら、また戦じゃ",
		"keepsake": ["sensu", "武将の扇子"]},
	{"id": "f_shinobi", "need": {"springs": 2}, "era": "戦国", "name": "忍び", "line": "……湯気は、身を隠すのに都合がいい",
		"keepsake": ["shuriken", "小さな手裏剣"]},
	{"id": "f_chajin", "need": {"kitchen": 1}, "era": "戦国", "name": "茶人", "line": "湯上がりの一服。これぞ侘びよ",
		"keepsake": ["chawan", "ひびの入った茶碗"]},
	{"id": "f_eshi", "need": {"stars": 3}, "era": "江戸", "name": "旅の絵師", "line": "この湯けむり、描かずにはおれん",
		"keepsake": ["ukiyoe", "描きかけの浮世絵"],
		"recognize": ["sensu", "この扇子……昔の武将のものだ！ 絵に描かせてもらおう"]},
	{"id": "f_hikyaku", "need": {"baths": 6}, "era": "江戸", "name": "飛脚", "line": "一刻だけ浸からせてくれ！",
		"keepsake": ["fumi", "届けそびれた文"],
		"recognize": ["shuriken", "この手裏剣、じいさまの話に出てきた忍びのものかもしれん"]},
	{"id": "f_yakusha", "need": {"spring": "sulfur"}, "era": "江戸", "name": "歌舞伎役者", "line": "湯のあとは声の伸びがちがうねぇ",
		"recognize": ["chawan", "この茶碗のひび、景色になってる。名のある茶人の品だね"]},
	{"id": "f_kisha", "need": {"stars": 3}, "era": "明治", "name": "外国人記者", "line": "ワンダフル！ 記事にしますよ",
		"keepsake": ["camera", "古い写真機"],
		"recognize": ["ukiyoe", "この浮世絵……本国に持ち帰ったら大騒ぎになります"]},
	{"id": "f_bungou", "need": {"blend": 1}, "era": "明治", "name": "文豪", "line": "この宿で一本、書き上げてみせよう",
		"keepsake": ["genkou", "書きかけの原稿"],
		"recognize": ["fumi", "百年届かなかった文か。……これは小説になるな"]},
	{"id": "f_eiga", "need": {"stars": 4}, "era": "大正・昭和", "name": "銀幕スター", "line": "撮影の合間に、ひと風呂いただくわ"},
	{"id": "f_radio", "need": {"springs": 5}, "era": "大正・昭和", "name": "ラジオの語り手", "line": "この湯の音、全国に聞かせたいなあ"},
	{"id": "f_tanken", "need": {"spring": "shinen"}, "era": "現代", "name": "地底探検家", "line": "305m！ 世界一深い湯につかれるなんて、夢みたいだ"},
	{"id": "f_haishin", "need": {"stars": 4}, "era": "現代", "name": "配信者", "line": "湯けむり、めっちゃ映えます！",
		"keepsake": ["jidori", "自撮り棒"],
		"recognize": ["camera", "うわ、本物の古い写真機だ！ 配信で紹介していいですか"]},
	{"id": "f_gakusha", "need": {"springs": 4}, "era": "現代", "name": "温泉学者", "line": "この泉質、論文が三本は書ける",
		"keepsake": ["memo", "泉質のメモ"],
		"recognize": ["genkou", "これはあの文豪の未発表原稿では……！"]},
	{"id": "f_android", "need": {"stars": 3}, "era": "近未来", "name": "アンドロイド", "line": "湯温42.0℃。……これが『気持ちいい』？",
		"keepsake": ["chip", "記憶チップ"],
		"recognize": ["jidori", "記録にある『映え』の道具ですね。保存しておきます"]},
	{"id": "f_hikoushi", "need": {"spring": "nigori"}, "era": "近未来", "name": "宇宙飛行士", "line": "出発前に、地球の湯を覚えておきたくて",
		"keepsake": ["helmet", "傷だらけのヘルメット"],
		"recognize": ["memo", "このメモの泉質、月面の湯づくりに使えそうだ"]},
	{"id": "f_uchujin", "need": {"stars": 4}, "era": "宇宙", "name": "宇宙人", "line": "チキュウノ オユ スキ",
		"keepsake": ["hoshi", "光る石"],
		"recognize": ["chip", "コノ チップ ナツカシイ キオク ハイッテル"]},
	{"id": "f_senchou", "need": {"baths": 9}, "era": "宇宙", "name": "宇宙船の船長", "line": "航路を曲げてでも寄る価値がある湯だ",
		"recognize": ["helmet", "このヘルメット……行方知れずだった先輩のだ"]},
	{"id": "f_tabibito", "need": {"stars": 5}, "era": "時空の果て", "name": "時の旅人", "line": "どの時代でも、この宿の湯は同じ匂いがする",
		"recognize": ["hoshi", "この石は、宇宙のはじまりの欠片だよ"]},
]

const LEGEND_LINES := [
	"若いころは、この湯船を毎朝みがいたもんだ",
	"%sくん、肩の力を抜きなさい。湯がちゃんと見てくれてるから",
	"あのころは忙しくてねぇ。客として入る湯は格別だ",
	"この柱の傷、わたしがつけたんだよ。内緒にしておくれ",
	"%sくんの働きぶり、昔のわたしにそっくりだ",
]

# 手紙の書き出しと、前の代でいちばん目立った功績ごとの一文
const LETTER_FEAT := {
	"welcomed": "あのときのおもてなしが忘れられず",
	"springs": "あの湯がどうにも忘れられず",
	"digs": "あの宿の掘った湯の話をするたびに胸が熱くなり",
	"chased": "サルやイノシシを追い払うみなさんの姿が忘れられず",
	"hunts": "用心棒の方々に助けていただいた恩が忘れられず",
	"licenses": "物知りな従業員さんたちの話が忘れられず",
	"hires": "にぎやかな従業員さんたちの顔が忘れられず",
	"baths": "ずらりと並んだ湯船の景色が忘れられず",
	"earned": "大繁盛のにぎわいが忘れられず",
	"kitchen": "あの料理の味が忘れられず",
	"totonoi": "あの湯で『ととのった』心地が忘れられず",
	"levels": "腕の立つ従業員さんたちの仕事ぶりが忘れられず",
}
const LETTER_FROM := ["孫", "ひ孫", "子孫", "弟子"]


static func get_def(id: String) -> Dictionary:
	for g in GUESTS:
		if g["id"] == id:
			return g
	return {}


## その時代に来る名物客。「時空の果て」にはすべての名物客が来る
static func for_era(era_name: String) -> Array:
	var out := []
	for g in GUESTS:
		if g["era"] == era_name or era_name == "時空の果て":
			out.append(g)
	return out


const READY_BOOST := 2.5        # 条件を満たしていて、まだ宿帳にない名物客がいると、名物客の来やすさがこの倍に

const SPRING_NAMES := {"simple": "単純泉", "soda": "炭酸泉", "enso": "塩化物泉", "sulfur": "硫黄泉", "tetsu": "含鉄泉", "nigori": "にごり湯", "sansei": "酸性泉", "kinsen": "金泉", "ginsen": "銀泉", "radium": "ラジウム泉", "shinen": "世界一深い湯"}


## 来てもらう条件を短い言葉に（「★3」「源泉2つ」「硫黄泉」など）
static func need_text(g: Dictionary) -> String:
	var parts := []
	var n: Dictionary = g.get("need", {})
	if n.has("stars"):
		parts.append("★%d" % int(n["stars"]))
	if n.has("springs"):
		parts.append("源泉%dつ" % int(n["springs"]))
	if n.has("spring"):
		parts.append(str(SPRING_NAMES.get(n["spring"], n["spring"])))
	if n.has("baths"):
		parts.append("湯船%dつ" % int(n["baths"]))
	if n.has("kitchen"):
		parts.append("台所")
	if n.has("blend"):
		parts.append("混ぜ湯")
	return "・".join(parts)


## 忘れ物の id → 名前
static func keepsake_name(id: String) -> String:
	for g in GUESTS:
		var k = g.get("keepsake")
		if k != null and k[0] == id:
			return k[1]
	return id


## 名物客を Events のイベントの形にする
static func event_def(g: Dictionary) -> Dictionary:
	return {
		"title": "名物客「%s」が泊まりに来た" % g["name"], "kind": "guest", "famous": g["id"],
		"duration": DURATION, "reward_sec": REWARD_SEC, "line": g["line"], "pic": g["id"],
	}


## 元従業員の来訪をイベントの形にする
static func legend_event_def(legend: Dictionary, index: int) -> Dictionary:
	return {
		"title": "元%sの%sさんが客として来た" % [legend.get("role", "従業員"), legend.get("name", "")],
		"kind": "guest", "legend": index, "duration": DURATION, "reward_sec": REWARD_SEC * 0.6, "pic": "legend",
	}
