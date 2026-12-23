extends Node
# كل الأصوات. ثلاث قنوات: المؤثرات، الناس، الموسيقى

var vol: Dictionary = {"fx": 0.8, "people": 0.7, "music": 0.6}
var loops: Dictionary = {}
var shots: Dictionary = {}
var now: Dictionary = {}


func setup() -> void:
	for b in ["fx", "people", "music"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for q in [["engine", "fx"], ["rain", "fx"], ["city", "people"], ["people", "people"], ["radio", "music"]]:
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
	for q in [["step1", "people"], ["step2", "people"], ["hit", "fx"], ["click", "fx"], ["door", "fx"], ["cash", "fx"], ["level", "fx"], ["horn", "fx"], ["eat", "fx"]]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://snd/%s.wav" % q[0])
		p.bus = q[1]
		p.max_polyphony = 3
		add_child(p)
		shots[q[0]] = p
	apply()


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


func apply() -> void:
	for b in vol:
		var i: int = AudioServer.get_bus_index(b)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(vol[b], 0.0001)))
		AudioServer.set_bus_mute(i, vol[b] <= 0.01)


func hit(n: String, pitch: float = 1.0) -> void:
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
