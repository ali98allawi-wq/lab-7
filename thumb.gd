extends Node
# صور صغيرة للشخصيات والملابس: نصوّر الشخص نفسه بغرفة صغيرة مخفية، صورة وحدة كل مرة، ونحفظها

const Z := Vector2i(200, 230)

var game: Variant = null
var sv: SubViewport
var cam: Camera3D
var done: Dictionary = {}
var todo: Array = []
var man: Node3D
var now: Dictionary = {}
var left: int = 0
var idle: float = 0.0


# يحط الصورة بالمكان لما تجهز. cut: face وجه، top قميص، legs بنطلون، full كامل
func put(to: TextureRect, look: Dictionary, cut: String) -> void:
	var key: String = JSON.stringify(look) + cut
	if done.has(key):
		to.texture = done[key]
		return
	todo.append({"key": key, "to": to, "look": look, "cut": cut})


func _room() -> void:
	sv = SubViewport.new()
	sv.size = Z
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("eef4ff")
	e.environment.ambient_light_energy = 0.62
	sv.add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.6, 0.55, 0)
	s.light_energy = 0.75
	sv.add_child(s)
	cam = Camera3D.new()
	cam.fov = 26.0
	sv.add_child(cam)
	cam.make_current()


func _drop() -> void:
	if is_instance_valid(man):
		man.queue_free()
	man = null


func _process(dt: float) -> void:
	if not now.is_empty():
		left -= 1
		if left > 0:
			return
		var im: Image = sv.get_texture().get_image()
		if im != null and not im.is_empty():
			var t: ImageTexture = ImageTexture.create_from_image(im)
			done[now["key"]] = t
			if is_instance_valid(now["to"]):
				now["to"].texture = t
			if done.size() > 90:
				done.erase(done.keys()[0])
		now = {}
		_drop()
		return
	while not todo.is_empty() and not is_instance_valid(todo[0]["to"]):
		todo.pop_front()
	if todo.is_empty():
		# الغرفة تنشال إذا ما احتجناها
		idle += dt
		if sv != null and idle > 4.0:
			sv.queue_free()
			sv = null
		return
	idle = 0.0
	var q: Dictionary = todo.pop_front()
	if done.has(q["key"]):
		q["to"].texture = done[q["key"]]
		return
	if DisplayServer.get_name() == "headless":
		return
	if sv == null:
		_room()
	now = q
	left = 3
	if q["cut"] == "car":
		# سيارة كاملة من الجنب والگدام
		var cc: Dictionary = q["look"]["car"]
		sv.size = Vector2i(330, 200)
		man = game.cars.make_player(cc, game.menus.look(), 1)
		man.get_meta("driver").visible = false
		sv.add_child(man)
		var l: float = float(game.Cars.DATA[cc["k"]]["l"])
		cam.position = Vector3(sin(0.75), 0.33, cos(0.75)) * (1.9 + l * 2.95)
		cam.look_at(Vector3(0, 0.55 + maxf(0.0, l - 3.0) * 0.4, 0))
		return
	sv.size = Z
	man = game.cars.person(q["look"])
	man.fixed_lod = 1
	man._set_lod(1)
	sv.add_child(man)
	var f: bool = q["look"]["g"] == "f"
	# وين تباوع الكاميرا ومن شكد
	var c: Array = {"face": [1.56, 1.35, 0.35], "top": [1.09, 2.2, 0.3], "legs": [0.5, 2.6, 0.3], "full": [0.92, 4.5, 0.3]}[q["cut"]]
	var y: float = float(c[0]) * (0.965 if f else 1.0)
	cam.position = Vector3(sin(c[2]) * c[1], y + 0.05, cos(c[2]) * c[1])
	cam.look_at(Vector3(0, y, 0))
