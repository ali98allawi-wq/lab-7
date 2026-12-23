extends Node
# أول شي يشتغل: يركّب آخر تحديث منزّل، ويفحص بالنت إذا أكو أجدد.
# هذا الملف يتغير بس ويه APK جديد، فما نحمّل بيه أي ملف من ملفات اللعبة.

const APK := 3
# نجرّبها بالترتيب. إذا الشبكة تحجب واحد ننتقل للي بعده
const SOURCES := [
	["GitHub", "https://api.github.com/repos/ali98allawi-wq/mazad-update/contents/", "Accept: application/vnd.github.raw+json"],
	["Raw", "https://raw.githubusercontent.com/ali98allawi-wq/mazad-update/main/", "Accept: */*"],
	["CDN", "https://cdn.jsdelivr.net/gh/ali98allawi-wq/mazad-update@main/", "Accept: */*"],
]
const LOG := "user://update_status"
const PATCH := "user://patch.zip"
const TEMP := "user://patch.tmp"
const META := "user://patch.json"
const TRIES := "user://boot_try"

var font: Font
# شاشة splash.gd. فارغة إذا ما اشتغلت، وعدها نستخدم الشاشة البسيطة
var art: Control
var box: VBoxContainer
var status: Label
var http: HTTPRequest
var info: Dictionary = {}
var downloading: bool = false
var src: int = 0
var why: String = ""
var tried: int = 0
var started: bool = false


func _ready() -> void:
	# التشغيل من محرر Godot يستخدم ملفات المشروع مباشرة
	if not OS.has_feature("template"):
		_start.call_deferred()
		return
	TranslationServer.set_locale("en")
	font = load("res://font.ttf")
	# التحديث يتركب أول، حتى الصورة والكتابات تكون من آخر نسخة
	_apply_saved()
	_ui()
	if art != null:
		art.skip(_start)
	else:
		_btn("العب بدون تحديث", Color("12606c"), _start)
	_check()


# نقرا الشاشة كنص مستقل، حتى ما ينحفظ ملف قديم بالذاكرة إذا نزل تحديث أجدد
func _make_art() -> Control:
	var code: String = FileAccess.get_file_as_string("res://splash.gd")
	if code == "":
		return null
	var g := GDScript.new()
	g.source_code = code
	if g.reload() != OK:
		return null
	var c: Variant = g.new()
	if not (c is Control) or not c.has_method("offer"):
		return null
	return c


func _say(t: String) -> void:
	if art != null:
		art.waiting(t)
	else:
		status.text = t


func _headers() -> PackedStringArray:
	return PackedStringArray([SOURCES[src][2], "User-Agent: mazad-game"])


func _new_http(wait: float) -> void:
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.timeout = wait
	add_child(http)


func _check() -> void:
	_say("نفحص التحديثات..." if src == 0 else "نفحص التحديثات... (%s)" % SOURCES[src][0])
	_new_http(9.0)
	http.request_completed.connect(_on_manifest)
	var stamp: String = "" if src == 0 else "?t=" + str(int(Time.get_unix_time_from_system()))
	var e: int = http.request(SOURCES[src][1] + "latest.json" + stamp, _headers())
	if e != OK:
		_next_source.call_deferred("خطأ %d" % e)


func _next_source(reason: String) -> void:
	if started:
		return
	why += "%s: %s   " % [SOURCES[src][0], reason]
	src += 1
	if src < SOURCES.size():
		_check()
		return
	_write(LOG, "فشل الفحص. " + why)
	_say("ما كدرنا نفحص التحديث، ندخل اللعبة" if art != null else "ما كدرنا نفحص التحديث\n" + why)
	await get_tree().create_timer(4.0).timeout
	_start()


func _reason(result: int, code: int) -> String:
	match result:
		HTTPRequest.RESULT_SUCCESS:
			return "رد %d" % code
		HTTPRequest.RESULT_CANT_RESOLVE:
			return "ماكو نت أو الموقع محجوب"
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR:
			return "ما اتصل"
		HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "مشكلة شهادة"
		HTTPRequest.RESULT_TIMEOUT:
			return "النت بطيء"
	return "خطأ %d" % result


func _build_of_files() -> int:
	var t: String = FileAccess.get_file_as_string("res://version.gd")
	var i: int = t.find("BUILD := ")
	if i < 0:
		return 0
	return t.substr(i + 9, 8).get_slice("\n", 0).to_int()


func _drop_patch() -> void:
	for f in [PATCH, META, TRIES]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _apply_saved() -> void:
	if not FileAccess.file_exists(PATCH) or not FileAccess.file_exists(META):
		return
	var m: Variant = JSON.parse_string(FileAccess.get_file_as_string(META))
	var good: bool = m is Dictionary
	# APK أجدد من التحديث المحفوظ: نرميه
	if good:
		good = int(m.get("build", 0)) > _build_of_files() and int(m.get("min_apk", 0)) <= APK
	# التحديث خلى اللعبة تطيح مرتين: نرجع للنسخة الأصلية
	var tries: int = 0
	if FileAccess.file_exists(TRIES):
		tries = FileAccess.get_file_as_string(TRIES).to_int()
	if not good or tries >= 2:
		_drop_patch()
		return
	_write(TRIES, str(tries + 1))
	ProjectSettings.load_resource_pack(PATCH, true)


func _write(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()


func _on_manifest(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
	if started:
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_next_source(_reason(result, code))
		return
	var m: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (m is Dictionary):
		_next_source("رد مو مفهوم")
		return
	_write(LOG, "نجح الفحص من %s. آخر نسخة %s" % [SOURCES[src][0], str(m.get("name", "؟"))])
	if int(m.get("build", 0)) <= _build_of_files():
		_start()
		return
	info = m
	_offer()
	# للفحص التلقائي على GitHub
	if OS.get_cmdline_user_args().has("--auto-update"):
		_download.call_deferred()


func _offer() -> void:
	if art != null:
		art.no_skip()
		art.offer(str(info.get("name", "")), info.get("notes", []), maxi(1, int(info.get("size", 0)) / 1024), int(info.get("min_apk", 0)) > APK, _download, _start)
		return
	_clear()
	_text("وصل تحديث جديد %s" % str(info.get("name", "")), 44, Color("ffc93c"))
	for n in info.get("notes", []):
		_text("• " + str(n), 26, Color.WHITE)
	if int(info.get("min_apk", 0)) > APK:
		_text("هذا التحديث يحتاج تثبيت APK جديد", 28, Color("ff9a7a"))
		_btn("كمّل اللعب", Color("0c8f92"), _start)
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	_btn("حدّث الآن (%d KB)" % maxi(1, int(info.get("size", 0)) / 1024), Color("e8432e"), _download, row)
	_btn("بعدين", Color("0c8f92"), _start, row)


func _download() -> void:
	if art != null:
		art.no_skip()
		art.waiting("ينزل التحديث...")
		art.progress(0.0)
	else:
		_clear()
		status = _text("ينزل التحديث...", 36, Color.WHITE)
	_new_http(120.0)
	http.download_file = TEMP
	http.request_completed.connect(_on_patch)
	downloading = http.request(SOURCES[src][1] + str(info.get("file", "")).get_file(), _headers()) == OK
	if not downloading:
		_fail()


func _process(_delta: float) -> void:
	if downloading:
		var total: float = maxf(1.0, float(info.get("size", 1)))
		var k: float = minf(1.0, http.get_downloaded_bytes() / total)
		if art != null:
			art.progress(k)
		else:
			status.text = "ينزل التحديث... %d%%" % int(k * 100.0)


func _on_patch(result: int, code: int, _hd: PackedStringArray, _body: PackedByteArray) -> void:
	downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or FileAccess.get_sha256(TEMP) != str(info.get("sha256", "")):
		# نجرب نفس الملف من المصدر الي بعده
		if tried < SOURCES.size() - 1:
			tried += 1
			src = (src + 1) % SOURCES.size()
			_download.call_deferred()
		else:
			tried = 0
			_fail()
		return
	_drop_patch()
	if DirAccess.rename_absolute(TEMP, PATCH) != OK:
		_fail()
		return
	_write(META, JSON.stringify(info))
	_write(TRIES, "1")
	ProjectSettings.load_resource_pack(PATCH, true)
	_start()


func _fail() -> void:
	downloading = false
	if FileAccess.file_exists(TEMP):
		DirAccess.remove_absolute(TEMP)
	if art != null:
		art.trouble("ما كمل التحديث، تأكد من النت", _download, _start)
		return
	_clear()
	_text("ما كمل التحديث، تأكد من النت", 34, Color("ff9a7a"))
	_btn("جرّب مرة ثانية", Color("e8432e"), _download)
	_btn("كمّل اللعب", Color("0c8f92"), _start)


func _start() -> void:
	if started:
		return
	started = true
	get_tree().change_scene_to_file("res://main.tscn")


# ============ شاشة بسيطة ============

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	art = _make_art()
	if art != null:
		layer.add_child(art)
		art.setup(font)
		return
	var back := ColorRect.new()
	back.color = Color("083f4a")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(box)
	_text("مزاد السيارات", 64, Color("ffc93c"))
	_text("نسخة الملفات %d، التطبيق %d" % [_build_of_files(), APK], 20, Color("9fd3cb"))
	status = _text("", 26, Color.WHITE)


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()


func _text(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func _btn(t: String, col: Color, cb: Callable, parent: Control = null) -> void:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(340, 78)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 30)
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(16)
	for n in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(n, s)
	b.pressed.connect(cb)
	if parent == null:
		box.add_child(b)
	else:
		parent.add_child(b)
