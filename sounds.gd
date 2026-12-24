extends Node
# كل الأصوات. ثلاث قنوات: المؤثرات، الناس، الموسيقى

var vol: Dictionary = {"all": 1.0, "fx": 0.8, "eng": 0.8, "people": 0.7, "music": 0.6}
var loops: Dictionary = {}
var shots: Dictionary = {}
var now: Dictionary = {}


func setup() -> void:
	for b in ["fx", "eng", "people", "music"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	# مسجل سيارتي ومسجلات الباقين: كل واحد يمر على فلتر يكتم الصوت مثل العزل
	for b in ["car", "cars"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var bi: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(bi, b)
			AudioServer.set_bus_send(bi, "music")
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 20000.0 if b == "car" else 620.0
			lp.resonance = 0.4
			lp.db = AudioEffectFilter.FILTER_12DB
			AudioServer.add_bus_effect(bi, lp)
			AudioServer.set_bus_effect_enabled(bi, 0, b == "cars")
	for q in [["engine", "eng"], ["rain", "fx"], ["city", "people"], ["radio", "car"]]:
		var s: AudioStreamWAV = load("res://snd/%s.wav" % q[0])
		if q[0] == "engine":
			s = _engine()
		elif s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate) - 1
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = q[1]
		p.volume_db = -60.0
		add_child(p)
		loops[q[0]] = p
	for q in [["hit", "fx"], ["click", "fx"], ["door", "fx"], ["cash", "fx"], ["level", "fx"], ["horn", "eng"], ["eat", "fx"]]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://snd/%s.wav" % q[0])
		p.bus = q[1]
		p.max_polyphony = 3
		add_child(p)
		shots[q[0]] = p
	for k in ["spray", "foam"]:
		var p := AudioStreamPlayer.new()
		p.stream = _synth(k, 1.4, true)
		p.bus = "fx"
		p.volume_db = -60.0
		add_child(p)
		loops[k] = p
	for k in [["shutter", 1.7], ["slide", 0.5], ["weld", 0.7], ["paint", 2.5], ["pour", 1.0], ["snip", 0.24]]:
		var p := AudioStreamPlayer.new()
		p.stream = _synth(k[0], k[1], false)
		p.bus = "fx"
		p.max_polyphony = 2
		add_child(p)
		shots[k[0]] = p
	# الخطوات: تسجيلات حقيقية لثلاث أرضيات، رجل يسار ورجل يمين، ثلاثة لكل رجل
	var raw: PackedByteArray = FileAccess.get_file_as_bytes("res://steps.bin")
	var at: int = 72
	for k in ["road", "tile", "grass"]:
		for i in 6:
			var p := AudioStreamPlayer.new()
			if raw.size() > 72:
				var w := AudioStreamWAV.new()
				w.format = AudioStreamWAV.FORMAT_16_BITS
				w.mix_rate = 22050
				var z: int = raw.decode_u32((["road", "tile", "grass"].find(k) * 6 + i) * 4)
				w.data = raw.slice(at, at + z)
				at += z
				p.stream = w
			p.bus = "people"
			p.max_polyphony = 2
			add_child(p)
			shots["%s%d" % [k, i]] = p
	# همهمة الناس: ولد وبنت، ثلاث نغمات لكل واحد
	for k in 6:
		var p := AudioStreamPlayer.new()
		p.stream = _hum(k >= 3, k % 3)
		p.bus = "people"
		p.max_polyphony = 2
		add_child(p)
		shots["hum%d" % k] = p
	apply()


var step_i: int = 0


# a قوة الخطوة: مشي هادئ أو ركض
func step(kind: String, a: float) -> void:
	# يسار ويمين بالدور، وما نعيد نفس التسجيل مرتين ورا بعض
	step_i = (step_i + 1 + 2 * randi_range(0, 1)) % 6
	var p: AudioStreamPlayer = shots["%s%d" % [kind, step_i]]
	p.pitch_scale = randf_range(0.95, 1.05) * lerpf(0.95, 1.06, a)
	p.volume_db = linear_to_db(lerpf(0.26, 0.7, a)) + randf_range(-1.5, 0.8)
	p.play()


# "همم" بحلگ مسدود: نغمة أساسية مع رنّة خفيفة، تصعد وتنزل مثل الكلام
func _hum(fem: bool, v: int) -> AudioStreamWAV:
	const RATE := 11025
	var beats: Array = [[1.0, 1.12], [1.05, 0.92, 1.1], [0.95, 1.15, 1.0, 0.88]][v]
	var one: float = 0.2
	var n: int = int(RATE * one * beats.size() + 900)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph: float = 0.0
	var f: float = 0.0
	var base: float = 218.0 if fem else 118.0
	for i in n:
		var t: float = float(i) / RATE
		var b: int = mini(int(t / one), beats.size() - 1)
		var k: float = clampf((t - b * one) / one, 0.0, 1.0)
		var want: float = base * float(beats[b]) * (1.0 + 0.05 * sin(k * PI))
		f = want if i == 0 else f + (want - f) * 0.004
		ph += TAU * f / RATE
		var x: float = sin(ph) + 0.42 * sin(ph * 2.0 + 0.4) + 0.2 * sin(ph * 3.0) + 0.08 * sin(ph * 5.0)
		var a: float = pow(sin(PI * k), 0.6) * 0.85 + 0.1
		a *= minf(1.0, t * 30.0) * clampf((float(n) / RATE - t) * 14.0, 0.0, 1.0)
		data.encode_s16(i * 2, int(tanh(x * 0.7) * a * 12500.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	return s


# الكلام يطلع همهمة. d البعد، who يثبت نبرة كل شخص
func hum(fem: bool, d: float, t: String, who: String) -> void:
	if d > 16.0 or t == "":
		return
	var v: int = 0 if t.length() < 14 else (1 if t.length() < 30 else 2)
	var p: AudioStreamPlayer = shots["hum%d" % (v + (3 if fem else 0))]
	p.pitch_scale = 0.88 + (absi(who.hash()) % 100) / 100.0 * 0.26
	p.volume_db = linear_to_db(clampf(1.0 - d / 17.0, 0.03, 1.0))
	p.play()


# أصوات الورش والغسل محسوبة: هواء، ماي، حديد، مقص
func _synth(kind: String, sec: float, loop: bool) -> AudioStreamWAV:
	const RATE := 11025
	var n: int = int(sec * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n)
	var lo: float = 0.0
	var lo2: float = 0.0
	for i in n:
		var t: float = float(i) / RATE
		var k: float = float(i) / n
		var w: float = randf() * 2.0 - 1.0
		var x: float = 0.0
		match kind:
			"spray":
				lo += (w - lo) * 0.55
				x = (w - lo) * 0.5 + lo * 0.35
			"foam":
				lo += (w - lo) * 0.25
				x = lo * 0.7 * (0.8 + 0.2 * sin(t * 40.0))
			"paint":
				lo += (w - lo) * 0.4
				x = (w - lo) * 0.6 * minf(1.0, k * 8.0) * minf(1.0, (1.0 - k) * 6.0)
			"shutter":
				var c: float = fposmod(t * 15.0, 1.0)
				lo += (w - lo) * 0.3
				x = (lo * 1.1 + sin(t * 1400.0) * 0.2) * exp(-c * 6.0) + sin(t * 380.0) * 0.08
				x *= minf(1.0, (1.0 - k) * 7.0)
			"slide":
				lo += (w - lo) * 0.12
				x = lo * 1.1 * sin(PI * k)
			"weld":
				var on: float = 1.0 if randf() < 0.35 else 0.15
				lo += (w * on - lo) * 0.7
				x = lo * 0.8 * (1.0 - k * 0.6) + sin(t * 628.0) * 0.12
			"pour":
				lo += (w - lo) * 0.1
				x = lo * 0.7 + sin(TAU * (260.0 + k * 380.0) * t + sin(t * 60.0) * 1.5) * 0.2
				x *= sin(PI * k)
			"snip":
				lo2 = exp(-fposmod(k * 2.0, 1.0) * 9.0)
				x = (w * 0.5 + sin(t * 21000.0) * 0.3) * lo2
		raw[i] = x
	# نهاية المقطع المتكرر تذوب ببدايته
	if loop:
		var m: int = 900
		for i in m:
			var a: float = float(i) / m
			raw[i] = raw[i] * a + raw[n - m + i] * (1.0 - a)
		n -= m
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(raw[i], -1.0, 1.0) * 21000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
	return s


# صوت المحرك محسوب: كل الموجات تكمل دورات صحيحة، فما تنسمع لحظة الإعادة
func _engine() -> AudioStreamWAV:
	const RATE := 22050
	const N := 4410
	var data := PackedByteArray()
	data.resize((N + 16) * 2)
	var amp: Array = [1.0, 0.8, 0.55, 0.5, 0.2, 0.25, 0.1, 0.15]
	for i in N + 16:
		var t: float = TAU * 50.0 * float(i % N) / RATE
		var x: float = 0.0
		for k in 8:
			x += sin(t * (k + 1) + k * k * 1.7) * amp[k]
		x += sin(t * 0.5) * 0.35 + sin(t * 1.5 + 0.8) * 0.3
		x *= 1.0 + 0.22 * sin(t * 0.5 + 1.0)
		data.encode_s16(i * 2, int(tanh(x * 0.6) * 17000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = N
	return s


# open: 1 جوّه السيارة والصوت صافي، 0 برّه والعزل يكتمه
func muffle(open: float) -> void:
	var i: int = AudioServer.get_bus_index("car")
	AudioServer.set_bus_effect_enabled(i, 0, open < 0.98)
	var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(i, 0)
	lp.cutoff_hz = 620.0 * pow(20000.0 / 620.0, open)


func apply() -> void:
	for b in vol:
		var i: int = (0 if b == "all" else AudioServer.get_bus_index(b))
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vol[b], 0.0001)))
		AudioServer.set_bus_mute(i, vol[b] <= 0.01)


func hit(n: String, pitch: float = 1.0) -> void:
	if not shots.has(n):
		return
	var p: AudioStreamPlayer = shots[n]
	p.pitch_scale = pitch
	p.play()


# مستوى صوت مستمر من 0 إلى 1. يتغير بنعومة، والصفر يوقفه حتى ما يستهلك
func level(n: String, a: float, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = loops[n]
	var c: float = lerpf(float(now.get(n, 0.0)), a, 0.12)
	now[n] = c
	if c <= 0.01 and a <= 0.01:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.play()
	p.volume_db = linear_to_db(maxf(c, 0.001))
	p.pitch_scale = lerpf(p.pitch_scale, pitch, 0.2)
