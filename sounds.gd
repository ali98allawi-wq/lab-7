extends Node
# كل الأصوات. ثلاث قنوات: المؤثرات، الناس، الموسيقى

const M3d = preload("res://m3d.gd")
# إذاعات الراديو: الملف، رقمها، ورمزها
const FM := [["mus_oud", "88.5", "fm_oud", "Silk Road", "عود وهدوء"], ["mus_dabke", "91.0", "fm_drum", "Drum Street", "إيقاع ودبكة"], ["mus_drive", "95.5", "fm_car", "Highway One", "للطريق الطويل"], ["mus_night", "99.0", "fm_moon", "Moonlight", "ليل المدينة"], ["mus_sad", "103", "fm_drop", "Blue Rain", "حزين وهادئ"], ["mus_east", "105", "fm_arch", "East Gate", "شرقي"], ["mus_old", "107", "fm_palm", "Golden Days", "زمن قديم"]]
# الأصوات المسجلة: فهرس وبعده كل صوت ogg
var pack: Dictionary = {}
var songs: Dictionary = {}
var fm: int = -1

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
	for b in ["car", "cars", "hood"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var bi: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(bi, b)
			AudioServer.set_bus_send(bi, "eng" if b == "hood" else "music")
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 620.0 if b == "cars" else 20000.0
			lp.resonance = 0.4
			lp.db = AudioEffectFilter.FILTER_12DB
			AudioServer.add_bus_effect(bi, lp)
			AudioServer.set_bus_effect_enabled(bi, 0, b == "cars")
	_read_pack()
	for q in [["engine", "hood"], ["idle", "hood"], ["truck", "eng"], ["rain", "fx"], ["river", "fx"], ["city", "people"], ["night", "people"], ["radio", "car"], ["menu", "music"]]:
		var s: AudioStream = pack.get(q[0])
		if q[0] == "engine":
			s = _engine()
		elif q[0] == "menu":
			s = song("mus_menu")
		elif q[0] == "radio":
			s = null
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = q[1]
		p.volume_db = -60.0
		add_child(p)
		loops[q[0]] = p
	for q in [["level", "fx"], ["eat", "fx"], ["click", "fx"], ["cash", "fx"], ["horn", "eng"], ["crash", "fx"], ["bump", "fx"], ["door_open", "fx"], ["door_close", "fx"], ["door_truck", "fx"], ["start1", "eng"], ["start2", "eng"], ["stop", "eng"], ["skid1", "eng"], ["skid2", "eng"], ["jump", "fx"], ["land", "fx"], ["switch", "fx"], ["thunder1", "fx"], ["thunder2", "fx"], ["thunder3", "fx"]]:
		var p := AudioStreamPlayer.new()
		p.stream = pack[q[0]] if pack.has(q[0]) else (load("res://snd/%s.wav" % q[0]) if q[0] in ["level", "eat", "click", "cash", "horn"] else null)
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
	for k in [["shutter", 1.7], ["slide", 0.5], ["weld", 0.7], ["paint", 2.5], ["pour", 1.0], ["snip", 0.24], ["whoosh", 0.22], ["punch", 0.2], ["stone", 0.16], ["take", 0.17]]:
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
	# خطوات الشارع: ست للمشي وست للركض
	for k in ["walk", "run"]:
		for i in 6:
			if not pack.has("%s%d" % [k, i + 1]):
				continue
			var p := AudioStreamPlayer.new()
			p.stream = pack["%s%d" % [k, i + 1]]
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


func _read_pack() -> void:
	var b: PackedByteArray = FileAccess.get_file_as_bytes(M3d.path("snd"))
	if b.size() < 12 or b.slice(0, 4).get_string_from_ascii() != "SND1":
		return
	var n: int = b.decode_u32(4)
	var d: Dictionary = JSON.parse_string(b.slice(8, 8 + n).get_string_from_utf8())
	for k in d:
		var at: int = 8 + n + int(d[k][0])
		var s: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(b.slice(at, at + int(d[k][1])))
		s.loop = int(d[k][2]) == 1
		pack[k] = s


# أغنية كاملة من ملفها. نقراها لما تنطلب بس
func song(id: String) -> AudioStream:
	if not songs.has(id):
		var f: String = M3d.path(id)
		if f == "":
			return null
		var s: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(f))
		s.loop = true
		songs[id] = s
	return songs[id]


# وين وصلت الإذاعة هسه: الكل يسمع نفس المقطع لأنها تمشي ويه الساعة
func fm_at(s: AudioStream) -> float:
	return fposmod(Time.get_unix_time_from_system(), maxf(1.0, s.get_length())) if s != null else 0.0


func tune(i: int) -> void:
	if i == fm:
		return
	fm = clampi(i, 0, FM.size() - 1)
	loops["radio"].stop()
	loops["radio"].stream = song(FM[fm][0])
	now["radio"] = 0.0


var step_i: int = 0


# a قوة الخطوة: مشي هادئ أو ركض
func step(kind: String, a: float) -> void:
	# يسار ويمين بالدور، وما نعيد نفس التسجيل مرتين ورا بعض
	step_i = (step_i + 1 + 2 * randi_range(0, 1)) % 6
	var fast: bool = a > 0.6
	if kind == "road" and shots.has("run5" if fast else "walk5"):
		kind = "run" if fast else "walk"
	var p: AudioStreamPlayer = shots["%s%d" % [kind, step_i]]
	p.pitch_scale = randf_range(0.95, 1.05) * (1.0 if kind == "run" or kind == "walk" else lerpf(0.95, 1.06, a))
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
			"take":
				# أخذ غرض: حفّة قماش قصيرة وبعدها لمسة ناعمة، بدون طقطقة
				lo += (w - lo) * 0.30
				lo2 += (lo - lo2) * 0.16
				var t2: float = maxf(0.0, t - 0.055)
				x = (lo - lo2) * 1.1 * smoothstep(0.0, 0.025, t) * exp(-t * 26.0) + (0.55 * sin(TAU * lerpf(300.0, 190.0, minf(1.0, t2 * 14.0)) * t2) * smoothstep(0.0, 0.006, t2) * exp(-t2 * 48.0) if t > 0.055 else 0.0)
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
			"whoosh":
				lo += (w - lo) * (0.10 + 0.35 * sin(PI * k))
				x = lo * 0.8 * pow(sin(PI * k), 2.0)
			"punch":
				lo += (w - lo) * 0.22
				x = (sin(TAU * (120.0 - 260.0 * t) * t) * 0.9 + lo * 1.2 * exp(-t * 60.0)) * exp(-t * 22.0)
			"stone":
				lo += (w - lo) * 0.6
				x = (sin(TAU * 1450.0 * t) * 0.35 + sin(TAU * 2310.0 * t) * 0.2 + lo * 0.7) * exp(-t * 55.0)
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
	for b in ["car", "hood"]:
		var i: int = AudioServer.get_bus_index(b)
		AudioServer.set_bus_effect_enabled(i, 0, open < 0.98)
		var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(i, 0)
		lp.cutoff_hz = 620.0 * pow(20000.0 / 620.0, open)


func apply() -> void:
	for b in vol:
		var i: int = (0 if b == "all" else AudioServer.get_bus_index(b))
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vol[b], 0.0001)))
		AudioServer.set_bus_mute(i, vol[b] <= 0.01)


func hit(n: String, pitch: float = 1.0, loud: float = 1.0) -> void:
	# الباب صوتين: فتح وغلق، والدعمة قوية أو خفيفة
	if n == "door":
		n = "door_open" if pitch > 1.1 else "door_close"
		pitch = 1.0
	elif n == "hit":
		n = "crash" if pitch < 1.08 else "bump"
		pitch = clampf(pitch, 0.85, 1.15)
	if not shots.has(n) or shots[n].stream == null:
		return
	var p: AudioStreamPlayer = shots[n]
	if not p.has_meta("db"):
		p.set_meta("db", p.volume_db)
	p.volume_db = float(p.get_meta("db")) + linear_to_db(clampf(loud, 0.02, 1.8))
	p.pitch_scale = pitch
	p.play()


# صوت الريموت: دگتين للفتح، ودگة وحدة طويلة للقفل
func beep(shut: bool, loud: float = 1.0) -> void:
	var k: String = "beep_1" if shut else "beep_2"
	if not shots.has(k):
		const RATE := 22050
		var d := PackedByteArray()
		for z in ([0.13] if shut else [0.065, 0.065]):
			var n: int = int(RATE * z)
			for i in n:
				var e: float = minf(1.0, minf(i, n - i) / 180.0)
				var x: float = sin(TAU * (2350.0 if shut else 2750.0) * i / RATE) + 0.4 * sin(TAU * (3525.0 if shut else 4125.0) * i / RATE)
				var v: int = int(clampf(x * 0.34 * e, -1.0, 1.0) * 32000.0)
				d.append(v & 0xFF)
				d.append((v >> 8) & 0xFF)
			for i in int(RATE * 0.055) * 2:
				d.append(0)
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = RATE
		w.data = d
		var p := AudioStreamPlayer.new()
		p.stream = w
		p.bus = "eng"
		p.volume_db = -7.0
		add_child(p)
		shots[k] = p
	hit(k, 1.0, loud)


# مستوى صوت مستمر من 0 إلى 1. يتغير بنعومة، والصفر يوقفه حتى ما يستهلك
func level(n: String, a: float, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = loops[n]
	if p.stream == null:
		return
	var c: float = lerpf(float(now.get(n, 0.0)), a, 0.12)
	now[n] = c
	if c <= 0.01 and a <= 0.01:
		if p.playing:
			p.stop()
		return
	if not p.playing:
		p.play(fm_at(p.stream) if n == "radio" else 0.0)
	p.volume_db = linear_to_db(maxf(c, 0.001))
	p.pitch_scale = lerpf(p.pitch_scale, pitch, 0.2)
