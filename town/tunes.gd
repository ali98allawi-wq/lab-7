extends "res://music.gd"
# موسيقى من جهاز اللاعب نفسه: يختار الملفات مرة، وتبقى محفوظة باللعبة. تنسمع بالسيارة بس


func setup() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d: Dictionary = Store.read(LIST)
	for q in d.get("songs", []):
		if q is Dictionary and FileAccess.file_exists(path_of(str(q.get("id", "")), str(q.get("x", "")))):
			songs.append({"id": str(q["id"]), "x": str(q["x"]), "n": str(q.get("n", "أغنية")), "z": int(q.get("z", 0))})
	me = Player.new()
	me.set_dull(false, "music")
	me.finished.connect(func() -> void:
		if on:
			next(1))
	add_child(me)


func open() -> void:
	if note != "":
		game.ui.toast(note)
		note = ""
	if game.mode in ["drive", "pass"]:
		game.ui.radio()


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
	open()


func play(i: int, at: float = 0.0) -> void:
	if i < 0 or i >= songs.size():
		return
	var q: Dictionary = songs[i]
	if not _load(me, path_of(q["id"], q["x"]), q["x"]):
		game.ui.toast("ما انشغلت الأغنية", true)
		return
	cur = i
	on = true
	me.volume_db = -60.0
	me.play(at)


func stop() -> void:
	on = false
	if me != null:
		me.stop()


func tell(_to: int = 0) -> void:
	pass


func _process(dt: float) -> void:
	if game == null or me == null or not on:
		return
	# نزل من السيارة: يخفت ويوگف
	var a: float = 0.7 if game.mode in ["drive", "pass"] else 0.0
	_loud(me, a, dt)
	if a <= 0.0 and me.volume_db < -45.0:
		stop()
