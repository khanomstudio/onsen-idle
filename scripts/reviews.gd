extends RefCounted
## 口コミ：遊んでいると、ときどき客の感想が1つ流れてくる。見て楽しむだけ（効き目はない）。
## 時代ごとに呼び名が変わる（戦国は「旅人の声」、現代は「口コミ」…）。悪い口コミはない（★3〜5）。

const NAMES := {
	"戦国": "旅人の声", "江戸": "宿帳の落書き", "明治": "新聞の投書", "大正・昭和": "ラジオのお便り", "現代": "口コミ",
	"近未来": "ホロ口コミ", "宇宙": "銀河レビュー", "時空の果て": "時のささやき",
}
const GAP := [60.0, 120.0]   # 次の口コミまでの秒数（遊んでいる時間）

## 施設ごとの感想。{spring} {dish} {staff} {season_view} が入る
const BY_FACILITY := {
	"bath": ["{spring}がやわらかくて、肌がつるつるになった", "露天から見る{season_view}が最高でした", "湯船が広くて、手足を思いきりのばせた", "湯上がりの風が気持ちいい"],
	"food": ["{dish}がおいしかった。また食べに来たい", "夕食の品数が多くて、おなかいっぱい", "朝ごはんの味噌汁がしみた"],
	"stay": ["部屋が静かで、ぐっすり眠れた", "{staff}さんの心づかいがうれしかった", "布団がふかふかでした"],
	"shop": ["お土産を買いすぎました", "温泉まんじゅうを配ったら、みんな喜んだ", "お土産屋の{staff}さんがおすすめ上手"],
}
## 客のタイプごとの感想
const BY_TYPE := {
	"family": ["子どもが大はしゃぎ。家族の思い出になりました", "子連れでも気がねなく過ごせました"],
	"couple": ["二人の記念日に来ました。また来年も", "夕暮れの湯がロマンチックでした"],
	"solo": ["一人でも気がねなく過ごせた", "本を一冊読み終えるくらい、のんびりできた"],
	"foreign": ["Onsen, very good! また友だちを連れてきたい", "日本の湯の作法を、{staff}さんが教えてくれた"],
	"toji": ["腰の痛みがだいぶ楽になった", "毎年ここで湯治するのが楽しみです"],
}
## 天気・年中行事の感想
const BY_WEATHER := {"yuki": "雪見風呂なんて初めて！", "ame": "雨音を聞きながらの湯がよかった", "hare": "青空の下の露天は格別"}
const SEASON_VIEW := {"spring": "桜", "summer": "青葉", "autumn": "紅葉", "winter": "雪景色"}
const WHO := {"family": "家族連れ", "couple": "カップル", "solo": "一人旅", "foreign": "外国からの客", "toji": "湯治客"}


static func board_name(era_name: String) -> String:
	return str(NAMES.get(era_name, "口コミ"))


## 1つ作る。ctx: {type, uses, spring, dish, staff, season, weather, event, rating(0〜100)}
static func make(ctx: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var pool := []
	for f in ctx.get("uses", []):
		pool.append_array(BY_FACILITY.get(f, []))
	pool.append_array(BY_TYPE.get(ctx.get("type", ""), []))
	if BY_WEATHER.has(ctx.get("weather", "")):
		pool.append(BY_WEATHER[ctx["weather"]])
	if str(ctx.get("event", "")) != "":
		pool.append("%sの時期に来られてよかった" % ctx["event"])
	if pool.is_empty():
		pool = ["いいお湯でした"]
	var text: String = pool[rng.randi_range(0, pool.size() - 1)]
	text = text.replace("{spring}", str(ctx.get("spring", "")) if str(ctx.get("spring", "")) != "" else "お湯")
	text = text.replace("{dish}", str(ctx.get("dish", "")) if str(ctx.get("dish", "")) != "" else "山の幸")
	text = text.replace("{staff}", str(ctx.get("staff", "")) if str(ctx.get("staff", "")) != "" else "宿の人")
	text = text.replace("{season_view}", str(SEASON_VIEW.get(ctx.get("season", ""), "景色")))
	var r := float(ctx.get("rating", 50.0))
	var stars := 3 + (1 if r >= 45.0 else 0) + (1 if r >= 75.0 else 0)
	if stars < 5 and rng.randf() < 0.25:
		stars += 1   # たまに★がひとつ多い（悪くなることはない）
	return {"text": text, "stars": stars, "who": str(WHO.get(ctx.get("type", ""), "お客さん"))}
