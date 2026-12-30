extends "res://music.gd"
# موسيقى من جهاز اللاعب نفسه: يختار الملفات مرة، وتبقى محفوظة باللعبة. تنسمع بالسيارة بس


func setup() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var d: Dictionary = Store.read(LIST)
	for q in d.get("songs", []):
		if q is Dictionary and FileAccess.file_exists(path_of(str(q.get("id", "")), str(q.get("x", "")))):
			songs.append({"id": str(q["id"]), "x": str(q["x"]), "n": str(q.get("n", "أغنية")), "z": int(q.get("z", 0))})
	me = Player.new()
	me.set_dull(false, "car")
	me.finished.connect(func() -> void:
		if on:
			next(1))
	add_child(me)


func open() -> void:
	if note != "":
		game.ui.toast(note)
		note = ""
	if game.mode in ["drive", "pass"] or reach > 0.02:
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


# الراديو واحد: محطة أو أغنية، وصوته طالع من سيارة معينة
var src: Node3D = null
# شگد يوصلني الصوت: 1 جوّه السيارة، ويخف كل ما أبعد عنها
var reach: float = 0.0
const FAR := 32.0
var job: int = -1


# السيارة الي أنا بيها هسه
func _here() -> Node3D:
	if game.mode == "pass":
		return game.ride.model_of(game.ride.pas_i)
	return game.car if game.car != null else game.ride.own()


func from() -> void:
	src = _here()
	reach = 1.0


func play(i: int, at: float = 0.0) -> void:
	if i < 0 or i >= songs.size():
		return
	var q: Dictionary = songs[i]
	var p: String = path_of(q["id"], q["x"])
	game.set_fm(-1)
	cur = i
	on = true
	from()
	job += 1
	var my: int = job
	if DROID.has(q["x"]):
		if not me.open(p, null):
			_bad()
			return
	else:
		# قراية الأغنية وفكها بالخلف: ملف كبير كان يوگف اللعبة
		me.stop()
		var r: Array = [null]
		var x: String = q["x"]
		var id: int = WorkerThreadPool.add_task(func() -> void: r[0] = stream(FileAccess.get_file_as_bytes(p), x))
		while not WorkerThreadPool.is_task_completed(id):
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(id)
		if my != job or not on:
			return
		if r[0] == null or not me.open(p, r[0]):
			_bad()
			return
	me.volume_db = -60.0
	me.play(at)


func _bad() -> void:
	on = false
	game.ui.toast("ما انشغلت الأغنية", true)


func stop() -> void:
	on = false
	job += 1
	if me != null:
		me.stop()


# اطفي كلشي: المحطة والأغنية
func off() -> void:
	stop()
	game.set_fm(-1)


func tell(_to: int = 0) -> void:
	pass


func _process(dt: float) -> void:
	if game == null or me == null or not on and game.fm < 0:
		return
	if game.mode == "menu":
		off()
		return
	var h: Node3D = _here() if game.mode in ["drive", "pass"] else null
	if h != null:
		src = h
	if src == null or not is_instance_valid(src) or not src.is_inside_tree():
		off()
		return
	# ينزل من السيارة والأغنية باقية: تخفت كل ما يبعد، وترجع من يقرب
	var want: float = 1.0
	if h == null:
		var d: float = src.global_position.distance_to(game.here())
		want = 0.0 if game.mode == "room" else 0.75 * pow(clampf(1.0 - (d - 2.0) / FAR, 0.0, 1.0), 1.8)
	reach = move_toward(reach, want, dt * 2.0)
	me.set_dull(game.open_k < 0.5, "car")
	if on:
		_loud(me, 0.7 * reach, dt)
