extends Node
# التحديث المباشر: يسأل عن الجديد، ينزله، يتأكد منه، ويعيد تشغيل اللعبة

signal changed()
const REPO := "ali98allawi-wq/mazad-update"
const BRANCH := "city"
var game: Node = null
var cfg: Dictionary = {}
var n: int = 0
# الرقم الي يشوفه اللاعب: التصليحات تبقى بنفس رقم التحديث
var ver: int = 0
var next: Dictionary = {}
var busy: bool = false
var t: float = 6.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://live")
	var tx: String = FileAccess.get_file_as_string("res://data/link.bin").strip_edges()
	var d: Variant = JSON.parse_string(tx) if tx != "" else null
	if d is Dictionary:
		cfg = d
	if FileAccess.file_exists("res://live.json"):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://live.json"))
		if v is Dictionary:
			n = int(v["n"])
			ver = int(v.get("v", n))


func name_v() -> String:
	return "5.0" if n == 0 else "5.0 تحديث %d" % ver


# طلع من اللعبة وهي بعدها تحمّل: إذا الجهاز سدها، هذا مو خلل بالتحديث
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_RESUMED:
		t = minf(t, 0.5)
	if w == NOTIFICATION_APPLICATION_PAUSED and game != null and not game.ready_ok and FileAccess.file_exists("user://live/try"):
		var f := FileAccess.open("user://live/try", FileAccess.WRITE)
		if f != null:
			f.store_string("0")


# وصلنا للعبة: التحديث زين
func good() -> void:
	DirAccess.remove_absolute("user://live/try")
	if Engine.has_meta("live_back"):
		Engine.remove_meta("live_back")
		game.ui.toast("آخر تحديث بي مشكلة، رجعنا للي قبله", true)


func has() -> bool:
	return int(next.get("n", 0)) > n


# نسخة وحدة تشتغل: القديمة ما تدخل ولا تكمل لعب
var must_on: bool = false
var hint_t: float = -60.0


func _process(dt: float) -> void:
	t -= dt
	if t < 0.0 and not busy and not must_on and game.ready_ok:
		t = 150.0
		await look()
		if has():
			must()


# أول ما تفتح اللعبة وقبل التحميل الطويل. صح = النسخة قديمة وطلعت الشاشة
func first() -> bool:
	if not cfg.has("aes"):
		return false
	var done: Array = []
	var ask := func() -> void:
		done.append(await look())
	ask.call()
	var t0: int = Time.get_ticks_msec()
	while done.is_empty() and Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	# بدون نت: إذا كنا ندري أكو أجدد منها، تبقى مسدودة
	if not has() and FileAccess.file_exists("user://live/need"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://live/need"))
		if d is Dictionary and int(d.get("n", 0)) > n and d.has("f"):
			next = d
		else:
			DirAccess.remove_absolute("user://live/need")
	if has():
		must()
	return must_on


# نوگف اللعبة، نحفظ، ونطلع شاشة التحديث. ما بيها رجوع
func must() -> void:
	if must_on or not cfg.has("aes"):
		return
	must_on = true
	game.rec.ev("update", "must %d" % int(next["n"]))
	var f := FileAccess.open("user://live/need", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(next))
		f.close()
	# النسخة اشتغلت ووصلت للشاشة، فهي مو خربانة
	DirAccess.remove_absolute("user://live/try")
	if game.ready_ok and game.mode != "menu":
		game.save()
	if game.net != null:
		game.net.cast("x", {})
		game.net.lan.stop()
		game.net._drop()
	process_mode = Node.PROCESS_MODE_ALWAYS
	game.ui.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	game.ui.gate.must_page(int(next.get("v", next["n"])), str(next.get("t", "")), _pull_all)


# السيرفر يگول نزل تحديث: ما نصدگه، نسأل بنفسنا
func hint(k: int) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if k > n and now - hint_t > 20.0 and not must_on:
		hint_t = now
		t = randf_range(0.2, 3.0)
		await get_tree().create_timer(75.0).timeout
		t = minf(t, 0.0)


# إشعارات الجهاز: التطبيق يسأل وحده حتى واللعبة مسدودة
func bell() -> void:
	if not Engine.has_singleton("MazadNews") or not cfg.has("aes"):
		return
	var l: PackedStringArray = []
	for u in _urls("news.json", BRANCH):
		l.append(u[0])
	Engine.get_singleton("MazadNews").call("watch", n, "\n".join(l))


func _pull(u: String, hd: PackedStringArray, sec: float) -> PackedByteArray:
	var h := HTTPRequest.new()
	h.timeout = sec
	h.use_threads = true
	add_child(h)
	if h.request(u, hd) != OK:
		h.queue_free()
		return PackedByteArray()
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] == HTTPRequest.RESULT_SUCCESS:
		game.server_time(r[2])
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()


func _urls(f: String, ref: String) -> Array:
	if cfg.has("url"):
		return [[str(cfg["url"]) + f, PackedStringArray()]]
	var ua := PackedStringArray(["User-Agent: mazad", "Accept: application/vnd.github.raw+json"])
	return [["https://api.github.com/repos/%s/contents/%s?ref=%s" % [REPO, f, ref], ua], ["https://raw.githubusercontent.com/%s/%s/%s" % [REPO, ref, f], PackedStringArray()]]


# يرجع صح إذا وصلنا للسيرفر
func look() -> bool:
	for u in _urls("news.json", BRANCH):
		var b: PackedByteArray = await _pull(u[0], u[1], 10.0)
		if b.is_empty():
			continue
		var d: Variant = JSON.parse_string(b.get_string_from_utf8())
		if d is Dictionary and d.has("n"):
			if int(d["n"]) >= int(next.get("n", 0)):
				next = d
			return true
	return false


func press() -> void:
	if busy:
		return
	busy = true
	game.rec.ev("update", "press")
	game.ui.toast("ندور على تحديث")
	var ok: bool = await look()
	busy = false
	if not ok:
		game.ui.toast("ماكو اتصال. جرّب مرة ثانية", true)
	elif not has():
		game.ui.toast("نسختك هي الأحدث")
	else:
		must()


# شاشة كاملة: صورة، رقم التحديث، وشريط يمشي ويه التنزيل
func _pull_all() -> void:
	busy = true
	var num: int = int(next.get("v", next["n"]))
	var all: float = float(next.get("z", 0.0))
	var g: RefCounted = game.ui.gate
	g.update_page(num, str(next.get("t", "")))
	var z := PackedByteArray()
	for u in _urls(str(next["f"]), str(next.get("ref", BRANCH))):
		var h := HTTPRequest.new()
		h.timeout = 0.0
		h.use_threads = true
		add_child(h)
		var got: Array = []
		h.request_completed.connect(func(r: int, c: int, _hd: PackedStringArray, b: PackedByteArray) -> void: got.append([r, c, b]))
		if h.request(u[0], u[1]) == OK:
			var was: int = 0
			var idle: float = 0.0
			while got.is_empty():
				await get_tree().process_frame
				var n0: int = h.get_downloaded_bytes()
				idle = 0.0 if n0 > was else idle + get_process_delta_time()
				was = n0
				var full: float = float(h.get_body_size()) if h.get_body_size() > 0 else all
				g.update_bar(clampf(float(n0) / maxf(full, 1.0), 0.0, 1.0) * 0.96, "%.1f من %.1f ميگا" % [n0 / 1048576.0, full / 1048576.0] if full > 0.0 else "%.1f ميگا" % (n0 / 1048576.0))
				# نص دقيقة بدون ولا بايت: النت واگف
				if idle > 30.0:
					h.cancel_request()
					break
		h.queue_free()
		if not got.is_empty() and got[0][0] == HTTPRequest.RESULT_SUCCESS and got[0][1] == 200:
			g.update_bar(0.97, "نتأكد من الملف")
			await get_tree().process_frame
			await get_tree().process_frame
			z = _open(got[0][2])
			if not z.is_empty():
				break
	busy = false
	if z.is_empty():
		g.update_fail(_pull_all)
		return
	g.update_bar(0.99, "نركّب التحديث")
	await get_tree().process_frame
	var f := FileAccess.open("user://live/new.zip", FileAccess.WRITE)
	f.store_buffer(z)
	f.close()
	if FileAccess.file_exists("user://live/now.zip"):
		DirAccess.rename_absolute("user://live/now.zip", "user://live/old.zip")
	DirAccess.rename_absolute("user://live/new.zip", "user://live/now.zip")
	DirAccess.remove_absolute("user://live/try")
	f = FileAccess.open("user://live/app", FileAccess.WRITE)
	f.store_string(str(ProjectSettings.get_setting("application/config/version", "")))
	f.close()
	DirAccess.remove_absolute("user://live/need")
	if game.ready_ok and game.mode != "menu":
		game.save()
	game.rec.keep(false)
	g.update_bar(1.0, "خلص. ندخل للعبة")
	await get_tree().create_timer(0.9).timeout
	restart()


# الملف: 32 توقيع + 16 بداية + المشفر
func _open(b: PackedByteArray) -> PackedByteArray:
	if b.size() < 64 or not cfg.has("aes"):
		return PackedByteArray()
	var c := Crypto.new()
	var body: PackedByteArray = b.slice(32)
	if not c.constant_time_compare(c.hmac_digest(HashingContext.HASH_SHA256, str(cfg["mac"]).hex_decode(), body), b.slice(0, 32)):
		return PackedByteArray()
	var a := AESContext.new()
	if a.start(AESContext.MODE_CBC_DECRYPT, str(cfg["aes"]).hex_decode(), body.slice(0, 16)) != OK:
		return PackedByteArray()
	var o: PackedByteArray = a.update(body.slice(16))
	a.finish()
	return o.slice(0, o.size() - int(o[o.size() - 1]))


func restart() -> void:
	if Engine.has_singleton("MazadSign"):
		Engine.get_singleton("MazadSign").call("restart")
		return
	OS.set_restart_on_exit(true)
	get_tree().quit()
