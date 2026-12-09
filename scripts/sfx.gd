extends Node
## 効果音。音の素材ファイルはまだないので、起動時に小さな音をその場で作って鳴らす（あとで本番の音に差し替える）。
## art/sfx/<名前>.wav / .ogg があれば、そちらを使う。
## 設定「効果音を鳴らす」でオフにできる。作業の横に置くゲームなので、音は小さめ。

const Settings := preload("res://scripts/settings.gd")
const RATE := 22050
const VOLUME_DB := -14.0
const MIN_GAP := {"coin": 0.25}   # 同じ音を続けて鳴らす間隔の下限（秒）

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _last: Dictionary = {}
var enabled := true

# 環境音とBGM（ずっと小さく流れる）
const AMBIENT_DB := -24.0
const BGM_DB := -18.0
const LOOP_SEC := 8.0
var _water: AudioStreamPlayer
var _mushi: AudioStreamPlayer
var _bgm: AudioStreamPlayer
var _night := false


func _ready() -> void:
	enabled = Settings.get_value("sound")
	_streams["coin"] = _load_or("coin", func(): return _tones([[2093.0, 0.0, 0.18], [2637.0, 0.05, 0.25]], 0.35))
	_streams["chime"] = _load_or("chime", func(): return _tones([[1047.0, 0.0, 0.6], [1319.0, 0.09, 0.6], [1568.0, 0.18, 0.7], [2093.0, 0.27, 0.9]], 0.3))
	_streams["taiko"] = _load_or("taiko", func(): return _drum(0.5))
	_streams["pop"] = _load_or("pop", func(): return _tones([[880.0, 0.0, 0.08], [1320.0, 0.03, 0.1]], 0.3))
	_streams["tick"] = _load_or("tick", func(): return _tones([[2400.0, 0.0, 0.012]], 0.25))
	_streams["jackpot"] = _load_or("jackpot", func(): return _tones([[784.0, 0.0, 0.25], [988.0, 0.08, 0.25], [1175.0, 0.16, 0.25], [1568.0, 0.24, 0.5], [1976.0, 0.24, 0.5], [2349.0, 0.4, 0.9], [3136.0, 0.4, 0.9]], 0.35))
	_streams["furin"] = _load_or("furin", func(): return _tones([[2637.0, 0.0, 0.9], [3951.0, 0.0, 0.5], [2793.0, 0.35, 0.8]], 0.2))
	_streams["hyoshigi"] = _load_or("hyoshigi", func(): return _clack([0.0, 0.18], 0.4))
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)
	_water = _loop_player(_load_or("ambient_water", _make_water), AMBIENT_DB)
	_mushi = _loop_player(_load_or("ambient_night", _make_mushi), AMBIENT_DB - 4.0)
	if ResourceLoader.exists("res://art/bgm/main.ogg"):
		_bgm = _loop_player(load("res://art/bgm/main.ogg"), BGM_DB)
	refresh_loops()


## 名前の音を鳴らす（"coin" / "chime" / "taiko" / "pop" / "tick" / "jackpot" / "furin" / "hyoshigi"）
func play(name_: String, volume_offset := 0.0) -> void:
	if not enabled or not _streams.has(name_):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name_, -10.0)) < float(MIN_GAP.get(name_, 0.05)):
		return
	_last[name_] = now
	for p in _players:
		if not p.playing:
			p.stream = _streams[name_]
			p.volume_db = VOLUME_DB + volume_offset
			p.pitch_scale = randf_range(0.97, 1.03)
			p.play()
			return


func set_enabled(on: bool) -> void:
	enabled = on


func _load_or(name_: String, make: Callable) -> AudioStream:
	for ext in ["ogg", "wav"]:
		var path := "res://art/sfx/%s.%s" % [name_, ext]
		if ResourceLoader.exists(path):
			return load(path)
	return make.call()


## 鈴のような音：[周波数, 始まり(秒), 減衰の長さ(秒)] を重ねる
func _tones(parts: Array, gain: float) -> AudioStreamWAV:
	var length := 0.0
	for p in parts:
		length = maxf(length, float(p[1]) + float(p[2]) * 4.0)
	var n := int(length * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for p in parts:
		var f := float(p[0])
		var start := int(float(p[1]) * RATE)
		var decay := float(p[2])
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env := exp(-t / decay) * minf(1.0, t * 400.0)
			buf[i] += sin(TAU * f * t) * env + 0.3 * sin(TAU * f * 2.01 * t) * env * exp(-t / (decay * 0.5))
	return _to_wav(buf, gain)


## 拍子木：かたい木を打ち合わせる「カン、カン」。times は打つ時刻（秒）
func _clack(times: Array, gain: float) -> AudioStreamWAV:
	var n := int((float(times[-1]) + 0.25) * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for t0 in times:
		var s := int(float(t0) * RATE)
		for j in range(0, mini(int(0.2 * RATE), n - s)):
			var t := float(j) / RATE
			var env := exp(-t / 0.025)
			buf[s + j] += (sin(TAU * 1250.0 * t) + 0.6 * sin(TAU * 2730.0 * t) + 0.4 * (randf() * 2.0 - 1.0) * exp(-t / 0.004)) * env
	return _to_wav(buf, gain)


## 太鼓：低い音が下がりながら消える
func _drum(gain: float) -> AudioStreamWAV:
	var n := int(0.6 * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := 55.0 + 70.0 * exp(-t / 0.05)
		phase += TAU * f / RATE
		buf[i] = sin(phase) * exp(-t / 0.18) + (randf() * 2.0 - 1.0) * 0.15 * exp(-t / 0.02)
	return _to_wav(buf, gain)


func _to_wav(buf: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i] / peak * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


# ---------------------------------------------------------------- 環境音・BGM

func _loop_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p


## 夜は虫の声も混ぜる（main.gd が時刻に合わせて呼ぶ）
func set_night(on: bool) -> void:
	if _night == on:
		return
	_night = on
	refresh_loops()
	if on:
		play("hyoshigi", -4.0)   # 夜回りの拍子木（火の用心）


## 設定に合わせて、環境音とBGMを流す・止める
func refresh_loops() -> void:
	var amb := Settings.get_value("ambient")
	_set_playing(_water, amb)
	_set_playing(_mushi, amb and _night)
	_set_playing(_bgm, Settings.get_value("bgm"))


func _set_playing(p: AudioStreamPlayer, on: bool) -> void:
	if p == null:
		return
	if on and not p.playing:
		p.play()
	elif not on and p.playing:
		p.stop()


## 湯の流れる音：やわらかくしたノイズに、ときどき小さな泡の音。つなぎ目が目立たないよう端を重ねる
func _make_water() -> AudioStreamWAV:
	var n := int(LOOP_SEC * RATE)
	var fade := int(0.5 * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n + fade)
	var lp := 0.0
	var lp2 := 0.0
	for i in buf.size():
		var t := float(i) / RATE
		lp += (randf() * 2.0 - 1.0 - lp) * 0.08
		lp2 += (lp - lp2) * 0.3
		var swell := 0.75 + 0.25 * sin(TAU * t / LOOP_SEC * 2.0) * sin(TAU * t / LOOP_SEC * 3.0)
		buf[i] = lp2 * swell
	# 泡：小さく上がっていく音
	for k in 14:
		var start := randi_range(0, n - int(0.08 * RATE))
		var f0 := randf_range(500.0, 900.0)
		for j in int(0.06 * RATE):
			var t := float(j) / RATE
			buf[start + j] += 0.15 * sin(TAU * (f0 + 4000.0 * t) * t) * exp(-t / 0.02)
	for i in fade:   # 終わりを始まりに重ねて、つなぎ目をなくす
		var a := float(i) / fade
		buf[i] = buf[i] * a + buf[n + i] * (1.0 - a)
	buf.resize(n)
	return _to_wav(buf, 0.5)


## 夜の虫の声：高い音が「りりり」と鳴っては休む
func _make_mushi() -> AudioStreamWAV:
	var n := int(LOOP_SEC * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var t0 := 0.2
	while t0 < LOOP_SEC - 1.0:
		var f := randf_range(3800.0, 4600.0)
		var pulses := randi_range(4, 9)
		for p in pulses:
			var s := int((t0 + p * 0.05) * RATE)
			for j in int(0.03 * RATE):
				if s + j >= n:
					break
				var t := float(j) / RATE
				buf[s + j] += sin(TAU * f * t) * sin(PI * t / 0.03)
		t0 += pulses * 0.05 + randf_range(0.4, 1.2)
	return _to_wav(buf, 0.35)

