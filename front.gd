extends RefCounted
# بداية اللعبة: الشاشة الرئيسية، اختيار المدينة، وشاشة التحميل

const Splash = preload("res://splash.gd")
const People = preload("res://people.gd")
const Store = preload("res://store.gd")
const Version = preload("res://version.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")

var game: Variant = null
var card: Texture2D
# ناس القائمة: ثلاثة يوگفون ويه اللاعب
var cast: Array = []
# شاشة التحميل: من وين لوين
var box: Splash
var t: float = 0.0
var goal: String = ""
var after: Callable = Callable()
const CAST := [["m4", "m", -1.25, 0.5, 9, 0.18], ["f3", "f", 1.2, 0.35, 8, -0.2], ["m10", "m", 2.35, 1.0, 6, -0.35], ["f1", "f", -2.4, 1.1, 13, 0.32]]


func busy() -> bool:
	return box != null


# ============ الشاشة الرئيسية ============

func menu() -> void:
	for q in game.menu_ui.get_children():
		q.queue_free()
	var s: Vector2 = game.ui.size
	game.menu_ui.size = s
	_people()
	var nm: Label = game._label(game.menu_ui, Version.GAME, 60, GOLD)
	nm.position = Vector2(0, 14)
	nm.size = Vector2(s.x, 80)
	nm.add_theme_color_override("font_outline_color", Color("0b2f38"))
	nm.add_theme_constant_override("outline_size", 14)
	# لوحة البدء بالنص جوّه
	var p := Panel.new()
	var ps: StyleBoxFlat = game._style(Color(game.PANEL, 0.93), 26, 2)
	ps.border_color = game.LINE
	p.add_theme_stylebox_override("panel", ps)
	game.menu_ui.add_child(p)
	p.size = Vector2(500, 186)
	p.position = Vector2((s.x - 500.0) / 2.0, s.y - 206.0)
	game.menu_panel = p
	var box1 := VBoxContainer.new()
	box1.layout_direction = Control.LAYOUT_DIRECTION_RTL
	box1.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	box1.add_theme_constant_override("separation", 10)
	p.add_child(box1)
	var b: Button = game._button(box1, "ابدء", RED, enter)
	b.custom_minimum_size.y = 88
	b.add_theme_font_size_override("font_size", 42)
	var w: Button = game._button(box1, Store.CITY_N, Color.WHITE, worlds)
	w.custom_minimum_size.y = 50
	w.add_theme_font_size_override("font_size", 23)
	# الإعدادات فوگ اليمين
	var g: Button = game._button(game.menu_ui, "", game.CARD, game.open_settings)
	g.name = "gear"
	g.size = Vector2(70, 70)
	g.position = Vector2(s.x - 92.0, 20)
	var ic: Control = game.IconPad.new()
	ic.kind = "gear"
	ic.bare = true
	ic.tone = game.CARD
	ic.size = Vector2(70, 70)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(ic)
	# الحساب بصف الإعدادات
	var a: Button = game._button(game.menu_ui, "", game.CARD, func() -> void:
		game.account.show())
	a.name = "account"
	a.size = Vector2(70, 70)
	a.position = Vector2(s.x - 174.0, 20)
	var ai: Control = game.IconPad.new()
	ai.kind = "face"
	ai.bare = true
	ai.lit = game.account.on()
	ai.tone = game.CARD
	ai.size = Vector2(70, 70)
	ai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.add_child(ai)
	var v: Label = game._label(game.menu_ui, "النسخة %s" % Version.NAME, 18, TXT)
	v.position = Vector2(22, s.y - 38.0)
	v.add_theme_color_override("font_outline_color", Color("0b2f38"))
	v.add_theme_constant_override("outline_size", 7)


func _people() -> void:
	if not cast.is_empty():
		return
	for q in CAST:
		var l: Dictionary = People.look(q[1], "cf9a72", {}, {})
		l["av"] = q[0]
		var n: Node3D = game.cars.person(l)
		game.add_child(n)
		n.position = Vector3(game.SHOW.x - float(q[2]), 0.12, game.SHOW.y + float(q[3]))
		n.rotation.y = PI + float(q[5])
		n.dance_on(int(q[4]))
		cast.append(n)


func clear() -> void:
	for n in cast:
		if is_instance_valid(n):
			n.queue_free()
	cast = []


func show_cast(on: bool) -> void:
	for n in cast:
		if is_instance_valid(n):
			n.visible = on


# ============ اختيار المدينة ============

func _card_tex() -> Texture2D:
	if card == null:
		var im := Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://city.img")) == OK:
			card = ImageTexture.create_from_image(im)
	return card


# بطاقة وحدة: صورة المدينة واسمها
func worlds() -> void:
	var box1: VBoxContainer = game._open("اختار المدينة", false, game.close_now)
	var mid := CenterContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box1.add_child(mid)
	var b := Button.new()
	b.name = "city"
	b.custom_minimum_size = Vector2(372, 500)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = game._style(Color("0b2229"), 24, 4)
		sb.border_color = GOLD
		b.add_theme_stylebox_override(st, sb)
	mid.add_child(b)
	var hold := Panel.new()
	hold.position = Vector2(4, 4)
	hold.size = Vector2(364, 492)
	hold.add_theme_stylebox_override("panel", game._style(Color("0b2229"), 21))
	hold.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hold)
	var pic := TextureRect.new()
	pic.texture = _card_tex()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size = hold.size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(pic)
	var bar := ColorRect.new()
	bar.color = Color(0.03, 0.14, 0.18, 0.88)
	bar.position = Vector2(0, 412)
	bar.size = Vector2(364, 80)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(bar)
	var l: Label = game._label(hold, Store.CITY_N, 34, GOLD)
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -80.0
	b.pressed.connect(func() -> void:
		game.sounds.hit("click")
		enter())


# ============ الدخول ============

func enter() -> void:
	if busy():
		return
	if game.account.ask_first():
		return
	if game.account.st == "out":
		game.account.show()
		return
	game.close_now()
	if game.made:
		_go()
	else:
		_load("make", "نجهّز شخصيتك...")


# دخول المدينة: إذا أحد على نفس الشبكة فاتحها نلتحق بيه، وإلا نفتحها إحنا
func _go() -> void:
	_load("play", "ندخل %s..." % Store.CITY_N)
	game.world = Store.city()
	game.net.enter(Store.CITY, Store.CITY_N)


func _load(to: String, txt: String) -> void:
	goal = to
	t = 0.0
	if box != null:
		box.queue_free()
	box = Splash.new()
	game.ui.add_child(box)
	box.setup(game.font, "load")
	box.tag("النسخة %s" % Version.NAME)
	box.say(txt)
	box.progress(0.0)


func step(dt: float) -> void:
	if box == null:
		return
	t += dt
	box.move_to_front()
	match goal:
		"make":
			box.progress(t / 1.8)
			if t > 2.0:
				_shut()
				game.maker.open("first", func() -> void:
					game.made = true
					game._save_settings()
					_go())
		"play":
			var ok: bool = game.mode == "play"
			box.progress(minf(0.92, t / 4.2) if not ok else 1.0)
			if not ok and (t > 16.0 or game.net.state == "off"):
				# الشبكة ما جاوبت أو نسخة صاحبنا تختلف: نلعب وحدنا
				game.net.wid = Store.CITY
				game.net.wname = Store.CITY_N
				if game.world.is_empty():
					game.world = Store.city()
				game.net.host()
			elif ok and t > 2.4 and (box.bar.value > 97.0 or t > 5.0):
				_shut()
				_news()


func _shut() -> void:
	var b: Splash = box
	box = null
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game._hud()
	var tw: Tween = b.create_tween()
	tw.tween_property(b, "modulate:a", 0.0, 0.35)
	tw.tween_callback(b.queue_free)


# مرة وحدة للي چان عنده تقدم بالنسخ القديمة
func _news() -> void:
	var d: Dictionary = Store.read(Store.SET)
	if not d.get("fresh", false):
		return
	d.erase("fresh")
	Store.write(Store.SET, d)
	game.fresh = false
	game.toast_lbl.visible = false
	var b: VBoxContainer = game._open("بداية جديدة للكل", false, game.close_now)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(sp)
	game._label(b, "اللعبة تغيّرت هواي، فكل اللاعبين بدوا من الصفر سوا", 32, TXT)
	game._label(b, "شخصية جديدة، سيارة، ورصيد البداية. بالتوفيق!", 25, SUB)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.add_child(sp2)
	game._button(b, "يلا نبدي", RED, game.close_now)
