extends RefCounted
# الدم: ينزل ويه الوقت والضربات، ويرجع بالأكل والعلاج. وإذا خلص يغمى عليه ويگعد بالعيادة

const FEE := 50

var game: Variant = null
var blood: float = 100.0
# احمرار الأطراف
var red: Panel
var rs: ShaderMaterial
var flash: float = 0.0
# الطيحة: ثواني باقية وهو بالگاع، والإغماء
var down: float = 0.0
var out: float = 0.0
var cover: ColorRect
var told: bool = false
var hurt_cd: float = 0.0


func setup() -> void:
	red = Panel.new()
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var s := Shader.new()
	# الأطراف المدورة بس، والنص يبقى صافي
	s.code = "shader_type canvas_item;
uniform float k = 0.0;
uniform vec2 asp = vec2(1.78, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * asp;
	vec2 q = abs(p) - (asp - vec2(0.55));
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	COLOR = vec4(0.75, 0.04, 0.03, smoothstep(0.12, 0.62, d) * k);
}"
	rs = ShaderMaterial.new()
	rs.shader = s
	red.material = rs
	var st := StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	red.add_theme_stylebox_override("panel", st)
	red.visible = false
	game.ui.add_child(red)
	game.ui.move_child(red, 0)
	cover = ColorRect.new()
	cover.color = Color(0, 0, 0, 0)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.visible = false
	game.ui.add_child(cover)


func heal(k: float) -> void:
	blood = clampf(blood + k, 0.0, 100.0)
	if blood > 25.0:
		told = false
	game.profile.queue_redraw()


# im قوة الضربة م/ث. walk: ضربته سيارة وهو يمشي
func hurt(im: float, walk: bool = false, dir: Vector2 = Vector2.ZERO) -> void:
	if out > 0.0 or game.mode != "play" or im < 4.0:
		return
	if hurt_cd > 0.0:
		return
	hurt_cd = 0.7
	var k: float = clampf((im - 3.0) * (1.5 if walk else 0.45), 1.0, 45.0 if walk else 14.0)
	blood = maxf(0.0, blood - k)
	flash = maxf(flash, clampf(0.25 + im / 28.0, 0.3, 0.95))
	game.profile.queue_redraw()
	if game.vibrate:
		Input.vibrate_handheld(int(clampf(im * 14.0, 60.0, 300.0)))
	if walk and im > 5.0 and down <= 0.0:
		fall(Vector3(dir.x, 0, dir.y) * clampf(im * 0.55, 2.4, 6.5))


# ضرر مباشر (وگعة من فوگ)
func blow(k: float) -> void:
	if out > 0.0 or game.mode != "play":
		return
	blood = maxf(0.0, blood - k)
	flash = maxf(flash, clampf(0.3 + k / 60.0, 0.3, 0.95))
	game.profile.queue_redraw()
	if game.vibrate:
		Input.vibrate_handheld(200)


# وگع بالبحر: يگعد بالعيادة
func drown() -> void:
	if out > 0.0 or game.mode != "play" or game.scene.on:
		return
	game.climb = {}
	_start_faint()
	game.toast("وگعت بالماي، نطلعك للعيادة...")


# يطيح على الگاع ويگوم وحده
func fall(push: Vector3 = Vector3.ZERO) -> void:
	if game.in_car or game.buddy.st != "" or game.rides.on_boat():
		return
	# چان ماشي لباب سيارته: الصعود ينلغي حتى ما يعلگ
	if game.ent.get("st", "") == "go":
		game.ent = {}
		game.me_after = Callable()
	elif not game.ent.is_empty():
		return
	down = 4.9
	game.climb = {}
	game.me_node.hang = 0.0
	game.me_node.push = push if push != Vector3.ZERO else Vector3(-sin(game.me_h), 0, -cos(game.me_h)) * 3.2
	game.stop_dance()
	game.me_path = []
	game.me_v = 0.0


func busy() -> bool:
	return down > 0.0 or out > 0.0


func update(dt: float) -> void:
	hurt_cd = maxf(0.0, hurt_cd - dt)
	flash = move_toward(flash, 0.0, dt * 0.75)
	var low: float = clampf((22.0 - blood) / 22.0, 0.0, 1.0) * (0.22 + 0.12 * sin(game.tm * 4.0))
	var k: float = maxf(flash, low) if game.red_on and game.mode == "play" else 0.0
	red.visible = k > 0.01
	if red.visible:
		rs.set_shader_parameter("k", k)
		rs.set_shader_parameter("asp", Vector2(game.ui.size.x / maxf(1.0, game.ui.size.y), 1.0))
	if game.mode != "play":
		return
	if down > 0.0:
		down -= dt
		if down <= 0.0 and out <= 0.0:
			game.me_node.state("idle")
	if out > 0.0:
		_faint(dt)
		return
	# ويه الوقت: من 100 إلى 50 بساعة، وما ينزل عن 50 وحده
	if blood > 50.0:
		blood = maxf(50.0, blood - dt * 50.0 / 3600.0)
	if blood < 25.0 and not told:
		told = true
		game.toast("دمك قليل! كُل شي أو روح لعيادة طالب الممرض")
	if blood <= 0.0 and game.ent.is_empty() and not game.scene.on:
		_start_faint()


func _start_faint() -> void:
	out = 5.2
	game.me_node.push = Vector3(cos(game.me_h), 0, -sin(game.me_h)) * 0.9
	game.close_now()
	if game.jobs.active():
		game.jobs.stop()
	game.wash.stop()
	game.v = 0.0
	game.gas_id = -1
	game._unlock()
	cover.visible = true
	cover.move_to_front()
	game.toast("أغمى عليك...")
	if game.buddy.st != "":
		game.buddy.clear()


# يعتم، ينتقل للعيادة نايم على السرير، ويگعد ودمه 60
func _faint(dt: float) -> void:
	var was: float = out
	out -= dt
	cover.color.a = smoothstep(5.0, 3.9, out) * smoothstep(0.0, 1.3, out)
	if was > 3.5 and out <= 3.5:
		var p: Dictionary = clinic()
		game.in_car = false
		game.me_node.drop_rag()
		game.me_node.state("idle")
		game.me_pose = ""
		game.me_path = []
		game.ent = {}
		game.seat_k = 0.0
		game.me_x = p["x"] + 6.5
		game.me_z = p["in"].position.y + 6.2
		game.me_h = PI
		game.cam_h = PI
		game.yaw = 0.0
		down = 0.0
		blood = 60.0
		game.cash = maxi(0, game.cash - FEE)
		game.tick = 0.0
		var s: Dictionary = game.nav.snap_road(p["x"], p["z"])
		game.me_g = 0.15
		game.me_y = 0.0
		var f0: Vector2 = s["f"]
		game.car_x = s["p"].x - f0.y * 3.6
		game.car_z = s["p"].y + f0.x * 3.6
		game.car_h = atan2(f0.x, f0.y)
		game.car_gy = 0.0
		game.buddy.clear()
	if out <= 0.0:
		out = 0.0
		cover.visible = false
		told = false
		game.toast("الحمد لله على السلامة! طالب الممرض عالجك بـ%s" % game.money(FEE))
		game._save()


func clinic() -> Dictionary:
	for p in game.city.places:
		if p["ty"] == "clinic":
			return p
	return game.city.places[0]


func reset() -> void:
	blood = 100.0
	down = 0.0
	out = 0.0
	flash = 0.0
	told = false
	cover.visible = false
