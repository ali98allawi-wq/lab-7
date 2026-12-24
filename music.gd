extends Node
# موسيقى من ملفات الجهاز، والي وياك بالعالم يسمعونها من يمّك

const DIR := "user://music"
const NET := "user://music_net"
const LIST := "user://music.json"
const Store = preload("res://store.gd")
const Player = preload("res://droid_player.gd")
# صيغ يشغلها گودو، وصيغ يشغلها الأندرويد
const OWN := ["mp3", "ogg", "wav"]
const DROID := ["m4a", "aac", "flac", "opus", "webm", "amr"]
const MAX_FILE := 25000000
const MAX_SHARE := 16000000
const PART := 24000

var game: Variant = null
var songs: Array = []
var cur: int = -1
var on: bool = false
# الأغنية طالعة من سماعات دي جي الجامع مو من سيارتي
var dj: bool = false
const DJ_REACH := 75.0
var share: bool = true
var hear: bool = true
# مستوى مسجل السيارة، من عُشر إلى عشرة
var lvl: float = 0.7
var open_k: float = 1.0
var tell_soon: float = 0.0
# أبعد مسافة ينسمع بيها مسجل سيارة، إذا صوته للآخر
const REACH := 20.0
var me: Player
var note: String = ""
var tell_t: float = 0.0
# إرسال: [{to, id, data, i}]، استلام: id ← {from, size, parts, got}
var out: Array = []
var inbox: Dictionary = {}
var out_t: float = 0.0
var info_lbl: Label


func setup() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	DirAccess.make_dir_recursive_absolute(NET)
	_trim()
	var d: Dictionary = Store.read(LIST)
	for q in d.get("songs", []):
		if q is Dictionary and FileAccess.file_exists(path_of(str(q.get("id", "")), str(q.get("x", "")))):
			songs.append({"id": str(q["id"]), "x": str(q["x"]), "n": str(q.get("n", "أغنية")), "z": int(q.get("z", 0))})
	share = bool(d.get("share", true))
	hear = bool(d.get("hear", true))
	lvl = clampf(float(d.get("lvl", 0.7)), 0.1, 1.0)
	me = Player.new()
	me.finished.connect(func() -> void:
		if on:
			next(1))
	add_child(me)


func save() -> void:
	Store.write(LIST, {"songs": songs, "share": share, "hear": hear, "lvl": lvl})


func path_of(id: String, x: String) -> String:
	return "%s/%s.%s" % [DIR, id.validate_filename(), x.validate_filename()]


# أغاني الباقين مؤقتة: نخلي آخر 60 ميگا
func _trim() -> void:
	var total: int = 0
	for f in DirAccess.get_files_at(NET):
		var h := FileAccess.open(NET + "/" + f, FileAccess.READ)
		if h != null:
			total += h.get_length()
			h.close()
	if total > 60000000:
		for f in DirAccess.get_files_at(NET):
			DirAccess.remove_absolute(NET + "/" + f)


# ============ الملفات ============

static func kind(b: PackedByteArray) -> String:
	if b.size() < 64:
		return ""
	if b.slice(0, 3).get_string_from_ascii() == "ID3" or (b[0] == 0xFF and (b[1] & 0xE0) == 0xE0 and (b[1] & 0x06) != 0):
		return "mp3"
	var h: String = b.slice(0, 4).get_string_from_ascii()
	if h == "OggS":
		return "opus" if b.slice(28, 36).get_string_from_ascii() == "OpusHead" else "ogg"
	if h == "RIFF":
		return "wav"
	if b.slice(4, 8).get_string_from_ascii() == "ftyp":
		return "m4a"
	if h == "fLaC":
		return "flac"
	if h == "#!AM":
		return "amr"
	if b[0] == 0x1A and b[1] == 0x45 and b[2] == 0xDF and b[3] == 0xA3:
		return "webm"
	return "aac" if b[0] == 0xFF and (b[1] & 0xF6) == 0xF0 else ""


static func stream(b: PackedByteArray, x: String) -> AudioStream:
	match x:
		"mp3":
			var m := AudioStreamMP3.new()
			m.data = b
			return m
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(b)
		"wav":
			return AudioStreamWAV.load_from_buffer(b)
	return null


static func _tag(b: PackedByteArray) -> String:
	if b.size() < 20 or b.slice(0, 3).get_string_from_ascii() != "ID3":
		return ""
	var v: int = b[3]
	var end: int = mini(b.size() - 11, 10 + (b[6] << 21) + (b[7] << 14) + (b[8] << 7) + b[9])
	var p: int = 10
	var title: String = ""
	var who: String = ""
	while v >= 3 and p < end and b[p] != 0:
		var id: String = b.slice(p, p + 4).get_string_from_ascii()
		var z: int = (b[p + 4] << 24) + (b[p + 5] << 16) + (b[p + 6] << 8) + b[p + 7]
		if v == 4:
			z = (b[p + 4] << 21) + (b[p + 5] << 14) + (b[p + 6] << 7) + b[p + 7]
		if z <= 0 or p + 10 + z > b.size():
			break
		if id == "TIT2" or id == "TPE1":
			var raw: PackedByteArray = b.slice(p + 11, p + 10 + z)
			var t: String = ""
			match b[p + 10]:
				1, 2:
					t = raw.get_string_from_utf16()
				3:
					t = raw.get_string_from_utf8()
				_:
					# ملفات عربية قديمة مكتوبة بترميز ويندوز وما تنقري صح
					t = raw.get_string_from_ascii()
			if id == "TIT2":
				title = t.strip_edges()
			else:
				who = t.strip_edges()
		p += 10 + z
	return title if who == "" or title == "" else title + "، " + who


func add_file(src: String) -> bool:
	var f := FileAccess.open(src, FileAccess.READ)
	if f == null:
		note = "ما انفتح الملف"
		return false
	if f.get_length() > MAX_FILE:
		note = "الملف كبير، الحد 25 ميگا"
		return false
	var b: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	var x: String = kind(b)
	if x == "" or (OWN.has(x) and stream(b, x) == null) or (DROID.has(x) and not Player.ok()):
		note = "هذا النوع ما ينشغل. الأنواع: mp3 و m4a و ogg و wav"
		return false
	var id: String = _sha(b)
	for q in songs:
		if q["id"] == id:
			note = "موجودة بالقائمة"
			return true
	var w := FileAccess.open(path_of(id, x), FileAccess.WRITE)
	if w == null:
		note = "ما اكو مكان بالجهاز"
		return false
	w.store_buffer(b)
	w.close()
	var nm: String = _tag(b)
	if DROID.has(x):
		# نجربه بمشغل الجهاز قبل ما ينضاف
		var m: Variant = Player.make(path_of(id, x))
		if m == null:
			DirAccess.remove_absolute(path_of(id, x))
			note = "جهازك ما يكدر يشغل هذا الملف"
			return false
		m.release()
		nm = Player.tag(path_of(id, x))
	if nm == "":
		nm = src.uri_decode().get_file().get_basename()
		if nm.contains(":") or nm.is_valid_int() or nm == "":
			nm = "أغنية %d" % (songs.size() + 1)
	songs.append({"id": id, "x": x, "n": nm.substr(0, 40), "z": b.size()})
	note = "انضافت"
	return true


func _sha(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode().substr(0, 24)


func pick() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		note = "جهازك ما يدعم اختيار الملفات من اللعبة"
		open()
		return
	var e: int = DisplayServer.file_dialog_show("اختار أغاني", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, PackedStringArray(["*.mp3,*.m4a,*.aac,*.flac,*.opus,*.ogg,*.wav;الموسيقى;audio/*"]), func(ok: bool, list: PackedStringArray, _i: int) -> void:
		_picked.call_deferred(ok, list))
	if e != OK:
		note = "ما انفتحت نافذة الملفات"
		open()


func _picked(ok: bool, list: PackedStringArray) -> void:
	if not ok or list.is_empty():
		return
	var n: int = 0
	for p in list:
		if add_file(p):
			n += 1
		await get_tree().process_frame
	save()
	if n > 0:
		note = "انضافت %d" % n
	if game.mode == "play":
		open()


# ============ التشغيل ============

func play(i: int, at: float = 0.0) -> void:
	if i < 0 or i >= songs.size():
		return
	var q: Dictionary = songs[i]
	if not _load(me, path_of(q["id"], q["x"]), q["x"]):
		game.toast("ما انشغلت الأغنية")
		return
	cur = i
	on = true
	dj = game.feast != null and (not game.feast.near().is_empty() or (dj and not game.in_car))
	game.radio_on = false
	me.volume_db = -60.0
	me.play(at)
	tell()


func _load(p: Player, path: String, x: String) -> bool:
	if DROID.has(x):
		return p.open(path, null)
	var s: AudioStream = stream(FileAccess.get_file_as_bytes(path), x)
	return s != null and p.open(path, s)


func stop() -> void:
	on = false
	dj = false
	me.stop()
	tell()


func next(d: int) -> void:
	if not songs.is_empty():
		play(posmod(cur + d, songs.size()))


func drop(i: int) -> void:
	var q: Dictionary = songs[i]
	if i == cur:
		stop()
		cur = -1
	elif i < cur:
		cur -= 1
	songs.remove_at(i)
	DirAccess.remove_absolute(path_of(q["id"], q["x"]))
	save()


func title() -> String:
	return songs[cur]["n"] if cur >= 0 and cur < songs.size() else ""


func has() -> bool:
	return on or game.radio_on


# يختار إذاعة، ونفس الإذاعة مرة ثانية تطفيها
func station(i: int) -> void:
	if on:
		stop()
	game.radio_on = not (game.radio_on and game.radio_st == i)
	game.radio_st = i
	if game.radio_on:
		game.sounds.tune(i)
	tell()


# يعلي أو ينصي مسجل سيارتي
func louder(d: float) -> void:
	lvl = clampf(snappedf(lvl + d, 0.1), 0.1, 1.0)
	tell_soon = 0.3
	save()
	game.toast("صوت المسجل %d%%" % roundi(lvl * 100.0))


# مسجل سيارة من برّه: كل ما يعلى يوصل أبعد، وأقصى شي 20 متر. وعزل السيارة ينصّيه
func _vol(at: Vector2, v: float) -> float:
	var r: float = REACH * v
	var d: float = at.distance_to(game.pos2())
	if d >= r:
		return 0.0
	var a: float = clampf(1.0 - (d - 2.0) / maxf(r - 2.0, 0.5), 0.0, 1.0)
	return pow(a, 1.4) * v * 0.55 * (0.5 if game.in_car or game.shops.inside else 1.0)


# سماعات الجامع: تنسمع من بعيد
func _dj_vol() -> float:
	var d: float = game.feast.dj_at().distance_to(game.pos2())
	return pow(clampf(1.0 - (d - 6.0) / DJ_REACH, 0.0, 1.0), 1.5) * 0.9 * (0.5 if game.in_car or game.shops.inside else 1.0)


# أحد مشغل أغنية بالدي جي؟
func dj_on() -> bool:
	if on and dj:
		return true
	for id in game.net.players:
		if bool(game.net.players[id].get("song", {}).get("dj", false)):
			return true
	return false


# صوت سيارتي: جوّه كامل، برّه مكتوم ومن مكانها، والبايسكل ما بيه مسجل
func from_car() -> float:
	if str(game.my_car()["k"]) == "bike":
		return 0.0
	return lvl if game.in_car else _vol(Vector2(game.car_x, game.car_z), lvl)


func _loud(p: Player, a: float, dt: float) -> void:
	p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(a, 0.001)), minf(1.0, dt * 6.0))


func _process(dt: float) -> void:
	if game == null or me == null or not game.ready_ok:
		return
	var play_on: bool = game.mode == "play"
	# الماطور ما بيه عزل، والباب المفتوح يطلّع الصوت
	var two: bool = game.Cars.TWO.has(str(game.my_car()["k"]))
	open_k = move_toward(open_k, 1.0 if game.in_car or two else (0.45 if game.door_k > 0.0 else 0.0), dt * 3.0)
	game.sounds.muffle(open_k)
	me.set_dull(open_k < 0.5 and not dj, "music" if dj else "car")
	if on:
		# الموسيقى من السيارة نفسها: نازل منها يسمعها تخفت كل ما يبعد
		_loud(me, (_dj_vol() if dj else from_car()) if play_on else 0.0, dt)
	for id in game.net.players:
		var q: Dictionary = game.net.players[id]
		if q.has("song") and is_instance_valid(q.get("mp")):
			# راكب وياه بسيارته يسمعها صافية
			var with: bool = game.buddy.st == "sit" and game.buddy.drv == id
			var fv: float = float(q["song"].get("v", 0.7))
			var kd: String = str(q.get("kind", ""))
			if bool(q["song"].get("dj", false)):
				q["mp"].set_dull(false, "music")
				_loud(q["mp"], _dj_vol() if hear and play_on else 0.0, dt)
				continue
			q["mp"].set_dull(not with and not game.Cars.TWO.has(kd), "cars" if not with and not game.Cars.TWO.has(kd) else "music")
			_loud(q["mp"], (fv if with else _vol(game.net.car_at(id), fv)) if hear and play_on and kd != "bike" else 0.0, dt)
	if not game.net.online():
		out = []
		return
	tell_t -= dt
	if tell_t <= 0.0:
		tell_t = 6.0
		if has():
			tell()
	if tell_soon > 0.0:
		tell_soon -= dt
		if tell_soon <= 0.0:
			tell()
	out_t -= dt
	if out_t <= 0.0 and not out.is_empty():
		out_t = 0.03
		_send()


# ============ الباقين يسمعون ============

func tell(to: int = 0) -> void:
	if not game.net.online() or game.net.players.is_empty():
		return
	var d: Dictionary = {"on": false}
	if on and share and cur >= 0 and int(songs[cur]["z"]) <= MAX_SHARE:
		d = {"on": true, "id": songs[cur]["id"], "x": songs[cur]["x"], "n": songs[cur]["n"], "z": songs[cur]["z"], "at": me.get_playback_position(), "v": lvl, "dj": dj}
	elif share and game.radio_on:
		d = {"on": true, "id": "radio", "v": lvl, "st": game.radio_st}
	if to > 0:
		_song.rpc_id(to, d)
	else:
		_song.rpc(d)


@rpc("any_peer", "call_remote", "reliable")
func _song(d: Dictionary) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not game.net.players.has(id):
		return
	var q: Dictionary = game.net.players[id]
	if not bool(d.get("on", false)) or not hear:
		_quiet(q)
		return
	var sid: String = str(d.get("id", ""))
	var v: float = clampf(float(d.get("v", 0.7)), 0.1, 1.0)
	if sid == "radio":
		# الإذاعات موجودة عند الكل، فما ينرسل ملف
		var st: int = clampi(int(d.get("st", 0)), 0, game.sounds.FM.size() - 1)
		if q.get("song", {}).get("id", "") != "radio" or int(q["song"].get("st", -1)) != st or not is_instance_valid(q.get("mp")):
			_quiet(q)
			var fs: AudioStream = game.sounds.song(game.sounds.FM[st][0])
			if fs == null:
				return
			q["song"] = {"id": "radio", "st": st}
			q["mp"] = Player.new()
			add_child(q["mp"])
			q["mp"].open("", fs)
			q["mp"].play(game.sounds.fm_at(fs))
		q["song"]["v"] = v
		return
	var x: String = str(d.get("x", ""))
	var z: int = int(d.get("z", 0))
	if sid.length() != 24 or not sid.is_valid_hex_number() or not (OWN.has(x) or (DROID.has(x) and Player.ok())) or z <= 0 or z > MAX_SHARE:
		return
	var at: float = maxf(0.0, float(d.get("at", 0.0)))
	var was: Dictionary = q.get("song", {})
	if was.get("id", "") == sid:
		was["v"] = v
		was["dj"] = bool(d.get("dj", false))
	if was.get("id", "") == sid and is_instance_valid(q.get("mp")) and q["mp"].playing:
		if absf(q["mp"].get_playback_position() - at) > 1.5:
			q["mp"].seek(at)
		return
	q["song"] = {"id": sid, "x": x, "n": str(d.get("n", "")).substr(0, 40), "at": at, "ms": Time.get_ticks_msec(), "v": v, "dj": bool(d.get("dj", false))}
	if FileAccess.file_exists("%s/%s.%s" % [NET, sid, x]):
		_hear(q)
	elif not inbox.has(sid):
		inbox[sid] = {"from": id, "z": z, "x": x, "got": 0, "parts": []}
		_want.rpc_id(id, sid)


func _quiet(q: Dictionary) -> void:
	q.erase("song")
	if is_instance_valid(q.get("mp")):
		q["mp"].queue_free()
	q["mp"] = null


func _hear(q: Dictionary) -> void:
	var g: Dictionary = q["song"]
	if not is_instance_valid(q.get("mp")):
		q["mp"] = Player.new()
		add_child(q["mp"])
	if not _load(q["mp"], "%s/%s.%s" % [NET, g["id"], g["x"]], g["x"]):
		return
	q["mp"].volume_db = -60.0
	var at: float = float(g["at"]) + (Time.get_ticks_msec() - int(g["ms"])) / 1000.0
	if at < q["mp"].length():
		q["mp"].play(at)


@rpc("any_peer", "call_remote", "reliable")
func _want(sid: String) -> void:
	var to: int = multiplayer.get_remote_sender_id()
	if not share or out.size() > 8:
		return
	for q in songs:
		if q["id"] == sid and int(q["z"]) <= MAX_SHARE:
			out.append({"to": to, "id": sid, "data": FileAccess.get_file_as_bytes(path_of(sid, q["x"])), "i": 0})


# جزء صغير كل مرة حتى ما يتقطع اللعب
func _send() -> void:
	var j: Dictionary = out.pop_front()
	if not game.net.players.has(j["to"]):
		return
	var a: int = int(j["i"]) * PART
	var d: PackedByteArray = j["data"]
	_part.rpc_id(j["to"], j["id"], j["i"], d.slice(a, mini(a + PART, d.size())))
	j["i"] = int(j["i"]) + 1
	if int(j["i"]) * PART < d.size():
		out.append(j)


@rpc("any_peer", "call_remote", "reliable", 3)
func _part(sid: String, i: int, b: PackedByteArray) -> void:
	var from: int = multiplayer.get_remote_sender_id()
	if not inbox.has(sid) or inbox[sid]["from"] != from or i != inbox[sid]["parts"].size() or b.size() > PART:
		return
	var q: Dictionary = inbox[sid]
	q["parts"].append(b)
	q["got"] += b.size()
	if q["got"] < q["z"]:
		return
	inbox.erase(sid)
	var all := PackedByteArray()
	for p in q["parts"]:
		all.append_array(p)
	# نتأكد وصل كامل ونفسه الي انطلب
	if all.size() != q["z"] or _sha(all) != sid or kind(all) != q["x"]:
		return
	var f := FileAccess.open("%s/%s.%s" % [NET, sid, q["x"]], FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(all)
	f.close()
	for id in game.net.players:
		if game.net.players[id].get("song", {}).get("id", "") == sid:
			_hear(game.net.players[id])


func gone(id: int, q: Dictionary) -> void:
	_quiet(q)
	for k in inbox.keys():
		if inbox[k]["from"] == id:
			inbox.erase(k)


# ============ النافذة ============

func open() -> void:
	# يم دي جي الجامع: نفس قائمة أغاني الموبايل بس الصوت من السماعات
	var stage: bool = game.feast != null and not game.feast.near().is_empty()
	var box: VBoxContainer = game._open("دي جي الجامع" if stage else "الموسيقى", true, game.close_now)
	var pg: VBoxContainer = game._scroll(box)
	if note != "":
		game._label(pg, note, 21, game.GOLD)
		note = ""
	if on:
		game._label(pg, "شغالة: " + title(), 24, game.TXT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var r: HBoxContainer = game._hbox(pg)
		game._button(r, "السابقة", Color.WHITE, func() -> void:
			next(-1)
			open())
		game._button(r, "وقّف", game.RED, func() -> void:
			stop()
			open())
		game._button(r, "التالية", Color.WHITE, func() -> void:
			next(1)
			open())
	if has() and not stage:
		var vr: HBoxContainer = game._hbox(pg)
		game._button(vr, "أنصي", Color.WHITE, func() -> void:
			louder(-0.1)
			open())
		game._label(vr, "%d%%" % roundi(lvl * 100.0), 26, game.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		game._button(vr, "أعلي", Color.WHITE, func() -> void:
			louder(0.1)
			open())
	var fr: GridContainer = game._grid(pg, 7)
	for i in (0 if stage else game.sounds.FM.size()):
		var k: int = i
		var lit: bool = game.radio_on and not on and game.radio_st == i
		var b: Button = game._button(fr, "", Color.WHITE, func() -> void:
			station(k)
			open())
		b.name = "fm_%d" % i
		b.custom_minimum_size = Vector2(0, 92)
		b.add_theme_stylebox_override("normal", game._style(Color("245563") if lit else Color("16404d"), 14))
		var ic: Control = game.IconPad.new()
		ic.kind = game.sounds.FM[i][2]
		ic.bare = true
		ic.lit = lit
		ic.tone = Color("16404d")
		ic.size = Vector2(56, 56)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		b.resized.connect(func() -> void:
			ic.position = Vector2((b.size.x - 56.0) / 2.0, 6.0))
		var nl: Label = game._label(b, game.sounds.FM[i][1], 16, game.GOLD if lit else game.SUB)
		nl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		nl.offset_top = -30.0
		nl.offset_bottom = -4.0
	game._line(pg)
	for i in songs.size():
		var n: int = i
		var row: HBoxContainer = game._hbox(pg)
		var b: Button = game._button(row, songs[i]["n"], game.GOLD if on and i == cur else Color.WHITE, func() -> void:
			play(n)
			open())
		b.clip_text = true
		var x: Button = game._button(row, "شيل", game.LINE, func() -> void:
			drop(n)
			open())
		x.size_flags_horizontal = Control.SIZE_SHRINK_END
		x.custom_minimum_size = Vector2(84, 62)
	if songs.is_empty():
		game._label(pg, "ماكو أغاني بعد. ضيف من الي محفوظة بجهازك.", 21, game.SUB)
	game._button(pg, "ضيف أغاني من الجهاز", game.TEAL, pick)
	game._line(pg)
	for q in [["share", "الباقين يسمعون موسيقاي"], ["hear", "أسمع موسيقى الباقين"]]:
		var k: String = q[0]
		game._button(pg, "%s: %s" % [q[1], "اي" if get(k) else "لا"], game.TEAL if get(k) else Color.WHITE, func() -> void:
			set(k, not get(k))
			save()
			if k == "hear" and not hear:
				for id in game.net.players:
					_quiet(game.net.players[id])
			tell()
			open())
