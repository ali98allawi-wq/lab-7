extends Node
# زر "فحص التحديث" بالإعدادات: يبقى يحاول ويبدل المصادر لما يلگى جواب أو توقفه

const Version = preload("res://version.gd")
const SOURCES := [
	["GitHub", "https://api.github.com/repos/ali98allawi-wq/mazad-update/contents/", "Accept: application/vnd.github.raw+json"],
	["Raw", "https://raw.githubusercontent.com/ali98allawi-wq/mazad-update/main/", "Accept: */*"],
	["CDN", "https://cdn.jsdelivr.net/gh/ali98allawi-wq/mazad-update@main/", "Accept: */*"],
]
const TEMP := "user://patch_new.tmp"

signal changed

# idle, search, found, load, ready, latest
var state: String = "idle"
var text: String = ""
var info: Dictionary = {}
var http: HTTPRequest
var src: int = 0
var tries: int = 0
var wait: float = 0.0


func _set_state(s: String, t: String) -> void:
	state = s
	text = t
	changed.emit()


func start() -> void:
	if state == "search" or state == "load":
		return
	src = 0
	tries = 0
	_search()


func stop() -> void:
	_kill()
	_set_state("idle", "وقف الفحص")


func _kill() -> void:
	if http != null:
		http.queue_free()
		http = null


func _open(sec: float) -> void:
	_kill()
	http = HTTPRequest.new()
	http.timeout = sec
	add_child(http)


func _headers() -> PackedStringArray:
	return PackedStringArray([SOURCES[src][2], "User-Agent: mazad-game"])


func _search() -> void:
	tries += 1
	wait = 0.0
	_set_state("search", "ندوّر على تحديث... محاولة %d من %s" % [tries, SOURCES[src][0]])
	_open(12.0)
	http.request_completed.connect(_on_info)
	var stamp: String = "" if src == 0 else "?t=" + str(int(Time.get_unix_time_from_system()))
	if http.request(SOURCES[src][1] + "latest.json" + stamp, _headers()) != OK:
		_again("ما بدأ الاتصال")


func _again(why: String) -> void:
	src = (src + 1) % SOURCES.size()
	wait = 3.0
	_set_state("search", "محاولة %d: %s. نجرب غير مصدر..." % [tries, why])


func _why(result: int, code: int) -> String:
	if result == HTTPRequest.RESULT_SUCCESS:
		return "رد الموقع %d" % code
	if result == HTTPRequest.RESULT_CANT_RESOLVE:
		return "ماكو نت أو الموقع محجوب"
	if result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
		return "مشكلة شهادة"
	if result == HTTPRequest.RESULT_TIMEOUT:
		return "النت بطيء"
	return "ما اتصل (%d)" % result


func _process(delta: float) -> void:
	if state == "search" and wait > 0.0:
		wait -= delta
		if wait <= 0.0:
			_search()
	elif state == "load" and http != null:
		var total: float = maxf(1.0, float(info.get("size", 1)))
		text = "ينزل التحديث... %d%%" % mini(100, int(http.get_downloaded_bytes() * 100.0 / total))
		changed.emit()


func _on_info(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
	if state != "search":
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_again(_why(result, code))
		return
	var m: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (m is Dictionary):
		_again("رد مو مفهوم")
		return
	if int(m.get("build", 0)) <= Version.BUILD:
		_set_state("latest", "عندك آخر نسخة %s" % Version.NAME)
		return
	info = m
	var t: String = "أكو تحديث جديد %s" % str(m.get("name", ""))
	for n in m.get("notes", []):
		t += "\n• " + str(n)
	_set_state("found", t)


func download() -> void:
	_set_state("load", "ينزل التحديث...")
	_open(120.0)
	http.download_file = TEMP
	http.request_completed.connect(_on_file)
	if http.request(SOURCES[src][1] + str(info.get("file", "")).get_file(), _headers()) != OK:
		src = (src + 1) % SOURCES.size()
		_set_state("found", "ما بدأ التنزيل، جرّب مرة ثانية")


func _on_file(result: int, code: int, _hd: PackedStringArray, _body: PackedByteArray) -> void:
	if state != "load":
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or FileAccess.get_sha256(TEMP) != str(info.get("sha256", "")):
		src = (src + 1) % SOURCES.size()
		_set_state("found", "ما كمل التنزيل (%s)، جرّب مرة ثانية" % _why(result, code))
		return
	for f in ["user://patch.zip", "user://patch.json", "user://boot_try"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if DirAccess.rename_absolute(TEMP, "user://patch.zip") != OK:
		_set_state("found", "ما انحفظ التحديث، تأكد من المساحة")
		return
	var w := FileAccess.open("user://patch.json", FileAccess.WRITE)
	w.store_string(JSON.stringify(info))
	w.close()
	_set_state("ready", "نزل التحديث. سد اللعبة وافتحها حتى يتركب.")
