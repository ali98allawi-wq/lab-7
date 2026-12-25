extends Node
# التحديث المباشر: يسأل عن الجديد، ينزله، يتأكد منه، ويعيد تشغيل اللعبة

signal changed()
const REPO := "ali98allawi-wq/mazad-update"
const BRANCH := "city"
var game: Node = null
var cfg: Dictionary = {}
var n: int = 0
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


func name_v() -> String:
	return "5.0" if n == 0 else "5.0 تحديث %d" % n


# وصلنا للعبة: التحديث زين
func good() -> void:
	DirAccess.remove_absolute("user://live/try")
	if Engine.has_meta("live_back"):
		Engine.remove_meta("live_back")
		game.ui.toast("آخر تحديث بي مشكلة، رجعنا للي قبله", true)


func has() -> bool:
	return int(next.get("n", 0)) > n


func _process(dt: float) -> void:
	t -= dt
	if t < 0.0 and not busy and game.ready_ok:
		t = 150.0
		var was: bool = has()
		await look()
		if has() and not was:
			game.ui.toast("نزل تحديث جديد. اضغط زر التحديث")
			changed.emit()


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
	if not ok:
		busy = false
		game.ui.toast("ماكو اتصال. جرّب مرة ثانية", true)
		return
	if not has():
		busy = false
		game.ui.toast("نسختك هي الأحدث")
		return
	game.ui.toast("ننزل التحديث %d" % int(next["n"]))
	var z := PackedByteArray()
	for u in _urls(str(next["f"]), str(next.get("ref", BRANCH))):
		var b: PackedByteArray = await _pull(u[0], u[1], 90.0)
		if not b.is_empty():
			z = _open(b)
			if not z.is_empty():
				break
	busy = false
	if z.is_empty():
		game.ui.toast("التحديث ما نزل كامل. جرّب مرة ثانية", true)
		return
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
	game.save()
	game.rec.keep(false)
	game.ui.dark("نشغّل التحديث", restart)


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
