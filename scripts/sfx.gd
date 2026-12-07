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


func _ready() -> void:
	enabled = Settings.get_value("sound")
	_streams["coin"] = _load_or("coin", func(): return _tones([[2093.0, 0.0, 0.18], [2637.0, 0.05, 0.25]], 0.35))
	_streams["chime"] = _load_or("chime", func(): return _tones([[1047.0, 0.0, 0.6], [1319.0, 0.09, 0.6], [1568.0, 0.18, 0.7], [2093.0, 0.27, 0.9]], 0.3))
	_streams["taiko"] = _load_or("taiko", func(): return _drum(0.5))
	_streams["pop"] = _load_or("pop", func(): return _tones([[880.0, 0.0, 0.08], [1320.0, 0.03, 0.1]], 0.3))
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)


## 名前の音を鳴らす（"coin" / "chime" / "taiko" / "pop"）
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
