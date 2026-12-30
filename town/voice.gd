extends Node
# زر التحدث (للي قريب) واللاسلكي (للفصيل أو العصابة). الصوت 8 كيلو هرتز مضغوط أربع مرات
# المايك يوصل لكل واحد بمسافة 10 أمتار. اللاسلكي يوصل لكل الفصيل أو العصابة وين ما چانوا
# false: الزر يبين بس وما يشتغل. الصلاحيات والمايك موجودين بالتطبيق، فالتشغيل يجي بتحديث بدون نسخة جديدة

const LIVE := {"talk": false, "walkie": false}
const FAR := 10.0

const RATE := 8000
const PART := 2000
const STEPS := [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const JUMP := [-1, -1, -1, -1, 2, 4, 6, 8]
var game: Node = null
var mic: AudioStreamPlayer = null
var cap: AudioEffectCapture = null
# أي زر ضاغط هسه: talk أو walkie أو فاضي
var on: String = ""
var said: float = 0.0
var left: PackedFloat32Array = PackedFloat32Array()
var pos: float = 0.0
var enc: Array = [0, 0]
# الي يحچون: {i: {p: مشغل, g: مولد, t: آخر وقت}}
var talk: Dictionary = {}


# الأصدقاء الي بالمدينة هسه
func pals() -> int:
	var n: int = 0
	for o in game.net.others.values():
		if game.ui.pals.has("friends", o["pid"]) and not o["no"]:
			n += 1
	return n


# بفصيل وظيفي أو عصابة؟ وقتها بس يبين اللاسلكي. S["team"]: {k: job أو gang, id, n}
func team() -> bool:
	var q: Variant = game.S.get("team", {})
	return q is Dictionary and str(q.get("k", "")) in ["job", "gang"] and str(q.get("id", "")) != ""


static func can() -> bool:
	return bool(ProjectSettings.get_setting("audio/driver/enable_input", false))


func press(k: String = "talk") -> void:
	if on != "":
		return
	if not LIVE[k]:
		game.snd.hit("click", 0.8)
		game.ui.toast("اللاسلكي يشتغل قريباً" if k == "walkie" else "التحدث بالصوت يشتغل قريباً")
		return
	if not can():
		game.ui.toast("اللاسلكي يحتاج نسخة التطبيق الجديدة. نزّلها مرة وحدة", true)
		return
	if OS.get_name() == "Android" and not "android.permission.RECORD_AUDIO" in OS.get_granted_permissions():
		OS.request_permission("android.permission.RECORD_AUDIO")
		game.ui.toast("اسمح للمايك، وبعدها اضغط مرة ثانية")
		return
	if k == "walkie" and not team():
		return
	if mic == null:
		var b: int = AudioServer.bus_count
		AudioServer.add_bus(b)
		AudioServer.set_bus_name(b, "mic")
		cap = AudioEffectCapture.new()
		cap.buffer_length = 0.6
		AudioServer.add_bus_effect(b, cap)
		AudioServer.set_bus_mute(b, true)
		mic = AudioStreamPlayer.new()
		mic.stream = AudioStreamMicrophone.new()
		mic.bus = "mic"
		add_child(mic)
	mic.play()
	cap.clear_buffer()
	left = PackedFloat32Array()
	pos = 0.0
	enc = [0, 0]
	said = 0.0
	on = k
	game.snd.beep(false, 0.5)


func release() -> void:
	if on == "":
		return
	_flush()
	on = ""
	mic.stop()
	game.snd.beep(true, 0.4)


func _process(dt: float) -> void:
	if on != "" and cap != null:
		said += dt
		_take()
		if said > 20.0:
			release()
	for i in talk.keys():
		var q: Dictionary = talk[i]
		q["t"] -= dt
		if q["t"] <= 0.0:
			q["p"].queue_free()
			talk.erase(i)
			game.pad.queue_redraw()


# من المايك: نجمع ونصغر لـ 8 كيلو
func _take() -> void:
	var n: int = cap.get_frames_available()
	if n <= 0:
		return
	var f: PackedVector2Array = cap.get_buffer(n)
	var step: float = AudioServer.get_mix_rate() / RATE
	while pos < n:
		var a: int = int(pos)
		var z: int = mini(n, int(pos + step))
		var s: float = 0.0
		for k in range(a, maxi(z, a + 1)):
			s += f[k].x
		left.append(s / maxf(1.0, z - a))
		pos += step
	pos -= n
	if left.size() >= PART:
		_flush()


func _flush() -> void:
	if left.size() < 400:
		return
	var h: Array = enc.duplicate()
	var b: PackedByteArray = pack(left, enc)
	left = PackedFloat32Array()
	var o: Dictionary = {"k": on, "d": Marshalls.raw_to_base64(b), "h": h}
	if on == "walkie":
		o["tm"] = str(game.S["team"]["id"])
	elif not game.flock.near_pal(game.here(), FAR + 4.0):
		# ماكو أحد قريب: ما نرسل صوته لأحد
		return
	game.net.cast("a", o)


# أربع بتات لكل عينة
static func pack(s: PackedFloat32Array, st: Array) -> PackedByteArray:
	var o := PackedByteArray()
	var v: int = st[0]
	var x: int = st[1]
	var lo: int = -1
	for f in s:
		var d: int = int(clampf(f * 1.6, -1.0, 1.0) * 32000.0) - v
		var c: int = 0
		if d < 0:
			c = 8
			d = -d
		var q: int = STEPS[x]
		var e: int = q >> 3
		for k in [4, 2, 1]:
			if d >= q:
				c |= k
				d -= q
				e += q
			q >>= 1
		v = clampi(v - e if c & 8 else v + e, -32768, 32767)
		x = clampi(x + JUMP[c & 7], 0, 88)
		if lo < 0:
			lo = c
		else:
			o.append(lo | (c << 4))
			lo = -1
	if lo >= 0:
		o.append(lo)
	st[0] = v
	st[1] = x
	return o


static func open(b: PackedByteArray, st: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	var v: int = clampi(int(st[0]), -32768, 32767)
	var x: int = clampi(int(st[1]), 0, 88)
	for y in b:
		for c in [y & 15, y >> 4]:
			var q: int = STEPS[x]
			var e: int = q >> 3
			if c & 4:
				e += q
			if c & 2:
				e += q >> 1
			if c & 1:
				e += q >> 2
			v = clampi(v - e if c & 8 else v + e, -32768, 32767)
			x = clampi(x + JUMP[c & 7], 0, 88)
			o.append(Vector2.ONE * (v / 32768.0))
	return o


# وصل كلام من صديق
func hear(i: String, d: Dictionary) -> void:
	var k: String = str(d.get("k", ""))
	var o: Dictionary = game.net.others.get(i, {})
	if not LIVE.get(k, false) or o.is_empty() or o["no"] or game.ui.pals.has("mutes", o["pid"]):
		return
	var gap: float = (o["at"] as Vector3).distance_to(game.here())
	if k == "talk" and gap > FAR or k == "walkie" and (not team() or str(d.get("tm", "")) != str(game.S["team"]["id"])):
		return
	var t: String = str(d.get("d", ""))
	var h: Variant = d.get("h")
	if t.length() > 3200 or not (h is Array) or h.size() != 2 or not (h[0] is float or h[0] is int) or not (h[1] is float or h[1] is int):
		return
	var b: PackedByteArray = Marshalls.base64_to_raw(t)
	if b.is_empty():
		return
	if not talk.has(i):
		var g := AudioStreamGenerator.new()
		g.mix_rate = RATE
		g.buffer_length = 2.0
		var p := AudioStreamPlayer.new()
		p.stream = g
		p.bus = "people"
		p.volume_db = 5.0
		add_child(p)
		p.play()
		# شوية سكوت بالبداية حتى الكلام ما يتقطع
		var z := PackedVector2Array()
		z.resize(1600)
		(p.get_stream_playback() as AudioStreamGeneratorPlayback).push_buffer(z)
		talk[i] = {"p": p, "t": 2.0}
		game.pad.queue_redraw()
	talk[i]["t"] = 2.0
	# الصوت القريب يخف ويه المسافة، واللاسلكي ثابت
	talk[i]["p"].volume_db = 5.0 if k == "walkie" else linear_to_db(lerpf(1.7, 0.35, clampf(gap / FAR, 0.0, 1.0)))
	var pb: AudioStreamGeneratorPlayback = talk[i]["p"].get_stream_playback()
	var f: PackedVector2Array = open(b, h)
	if pb.can_push_buffer(f.size()):
		pb.push_buffer(f)


func names() -> String:
	var l: Array = []
	for i in talk:
		if game.net.others.has(i):
			l.append(str(game.net.others[i]["n"]))
	return "، ".join(l)
