extends RefCounted
# ملفات الحفظ: إعدادات الجهاز، اللعب الفردي، والعوالم

const SET := "user://settings.json"
const SOLO := "user://solo.json"
const OLD := "user://save.json"
const DIR := "user://worlds"
# كل ما نبدأ اللعبة من الصفر للكل نزيد هذا الرقم
const ERA := "4"
const ERA_FILE := "user://era"
const KEEP := "user://old_save_4"
# عالم واحد عند الكل، فكل الي على نفس الشبكة يتشاوفون
const CITY := "ba9dad0000000001"
const CITY_N := "مدينة بغداد"


# مرة وحدة: ننقل الحفظ القديم لمجلد احتياط ونبدأ من جديد. إعدادات الجهاز تبقى مثل ما هي
static func fresh_start() -> void:
	if FileAccess.file_exists(ERA_FILE) and FileAccess.get_file_as_string(ERA_FILE).strip_edges() == ERA:
		return
	var old: Dictionary = read(SET)
	DirAccess.make_dir_recursive_absolute(KEEP + "/worlds")
	for p in [SET, SOLO, OLD]:
		for x in ["", ".bak"]:
			if FileAccess.file_exists(p + x):
				DirAccess.rename_absolute(p + x, KEEP + "/" + str(p + x).get_file())
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.rename_absolute(DIR + "/" + f, KEEP + "/worlds/" + f)
	var now: Dictionary = {}
	for k in ["q", "aq", "gfx2", "pall", "jf", "js", "fps", "vol"]:
		if old.has(k):
			now[k] = old[k]
	if not now.is_empty():
		# نگول للاعب مرة وحدة إن الكل بدوا من جديد
		now["fresh"] = true
		write(SET, now)
	var w := FileAccess.open(ERA_FILE, FileAccess.WRITE)
	if w != null:
		w.store_string(ERA)


static func read(path: String) -> Dictionary:
	for f in [path, path + ".bak"]:
		if FileAccess.file_exists(f):
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
			if d is Dictionary:
				return d
	return {}


# نكتب بملف ثاني وبعدين نبدّل، حتى لو انسدت اللعبة ما يخرب الحفظ
static func write(path: String, d: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func drop(path: String) -> void:
	for f in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


static func new_id() -> String:
	return "%08x%08x" % [randi(), randi()]


static func ok_id(s: String) -> bool:
	return s.length() == 16 and s.is_valid_hex_number()


static func world_path(id: String) -> String:
	return DIR + "/" + id + ".json"


static func worlds() -> Array:
	var out: Array = []
	DirAccess.make_dir_recursive_absolute(DIR)
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json"):
			var w: Dictionary = read(DIR + "/" + f)
			if ok_id(str(w.get("id", ""))):
				out.append(_fill(w))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("last", 0)) > float(b.get("last", 0)))
	return out


static func world(id: String) -> Dictionary:
	var w: Dictionary = read(world_path(id)) if ok_id(id) else {}
	return {} if w.is_empty() else _fill(w)


# يكمّل الناقص حتى ملف قديم أو مخرب ما يوقف اللعبة
static func _fill(w: Dictionary) -> Dictionary:
	var d: Dictionary = new_world("عالم", "", str(w.get("id", "")))
	for k in d:
		if not w.has(k) or (d[k] is Dictionary and not (w[k] is Dictionary)) or (d[k] is Array and not (w[k] is Array)):
			w[k] = d[k]
	return w


static func new_world(nm: String, by: String, id: String = "") -> Dictionary:
	var t: float = Time.get_unix_time_from_system()
	return {"id": id if ok_id(id) else new_id(), "name": nm.strip_edges().substr(0, 18), "by": by, "made": t, "last": t, "members": {}, "state": {}, "hour": 8.0, "weather": 0, "lot": randi() % 100000, "sold": []}


static func city() -> Dictionary:
	var w: Dictionary = world(CITY)
	if w.is_empty():
		w = new_world(CITY_N, "", CITY)
	w["name"] = CITY_N
	return w


static func save_world(w: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	w["last"] = Time.get_unix_time_from_system()
	write(world_path(w["id"]), w)
