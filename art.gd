extends Control
# المجسمات الجديدة تنزل مرة وحدة بس (مو ويه كل تحديث): ملف ملف، ويكمّل من مكانه إذا انقطع النت

const List = preload("res://art_list.gd")
const M3d = preload("res://m3d.gd")
const Splash = preload("res://splash.gd")
const DIR := "user://art/"
const SOURCES := [
	["https://raw.githubusercontent.com/ali98allawi-wq/mazad-update/art/", "Accept: */*"],
	["https://cdn.jsdelivr.net/gh/ali98allawi-wq/mazad-update@art/", "Accept: */*"],
	["https://api.github.com/repos/ali98allawi-wq/mazad-update/contents/", "Accept: application/vnd.github.raw+json"],
]

signal finished

var font: Font
var todo: Array = []
var total: float = 0.0
var got: float = 0.0
var src: int = 0
var fails: int = 0
var wait: float = 0.0
var http: HTTPRequest
var wall: Splash
var note: String = ""
const FIRST := "ننزّل ملفات اللعبة، مرة وحدة بس"


# الملفات الناقصة أو القديمة. الي جوّه التطبيق نفسه ما ينزل
static func missing() -> Array:
	var out: Array = []
	for n in List.FILES:
		var want: String = List.FILES[n][0]
		if FileAccess.file_exists("res://art/" + n + ".m3d") and FileAccess.get_sha256("res://art/" + n + ".m3d") == want:
			continue
		if FileAccess.file_exists(DIR + n + ".m3d") and FileAccess.get_sha256(DIR + n + ".m3d") == want:
			continue
		out.append(n)
	return out


func start(l: Array) -> void:
	todo = l
	DirAccess.make_dir_recursive_absolute(DIR)
	for n in todo:
		total += float(List.FILES[n][1])
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	wall = Splash.new()
	add_child(wall)
	wall.setup(font)
	wall.progress(0.0)
	_note(FIRST)
	_next()


func _note(t: String) -> void:
	note = t


func _next() -> void:
	if http != null:
		http.queue_free()
		http = null
	if todo.is_empty():
		finished.emit()
		queue_free()
		return
	http = HTTPRequest.new()
	http.timeout = 60.0
	http.download_file = DIR + "part.tmp"
	add_child(http)
	http.request_completed.connect(_done)
	var n: String = todo[0]
	var u: String = SOURCES[src][0] + n + "-" + str(List.FILES[n][0]).substr(0, 8) + ".m3d"
	if http.request(u, PackedStringArray([SOURCES[src][1], "User-Agent: mazad-game"])) != OK:
		_retry()


func _done(result: int, code: int, _hd: PackedStringArray, _body: PackedByteArray) -> void:
	var n: String = todo[0]
	var tmp: String = DIR + "part.tmp"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or FileAccess.get_sha256(tmp) != List.FILES[n][0]:
		_retry()
		return
	var to: String = DIR + n + ".m3d"
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(to)
	if DirAccess.rename_absolute(tmp, to) != OK:
		_note("ما انحفظ الملف، تأكد أكو مساحة بالجهاز (12 ميگا)")
		wait = 4.0
		return
	got += float(List.FILES[n][1])
	fails = 0
	_note(FIRST)
	todo.remove_at(0)
	_next.call_deferred()


func _retry() -> void:
	fails += 1
	src = (src + 1) % SOURCES.size()
	wait = minf(8.0, 1.0 + fails * 0.7)
	if fails >= 3:
		_note("النت ضعيف أو مقطوع. نبقى نحاول، والي نزل محفوظ وما ينعاد")


func _process(dt: float) -> void:
	if wait > 0.0:
		wait -= dt
		if wait <= 0.0:
			_next()
	var now: float = got
	if http != null and wait <= 0.0:
		now += float(http.get_downloaded_bytes())
	if wall != null:
		wall.progress(now / maxf(1.0, total))
		wall.say("%s   %.1f من %.1f ميگا" % [note, now / 1048576.0, total / 1048576.0])
