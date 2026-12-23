extends RefCounted
# نوافذ: الشخصية، الملابس، المطعم، السوبرماركت، الملف

const INK := Color("0b2f38")
const SEL := Color("ffc93c")
const SKINS := ["f0c9a0", "d99a68", "b97a4a", "8a5530"]
const CLOTHES := {
	"shirt": [
		{"id": "red", "n": "أحمر", "c": "e8432e", "p": 0}, {"id": "blue", "n": "أزرق", "c": "1f7fd1", "p": 15},
		{"id": "green", "n": "أخضر", "c": "1fa56b", "p": 15}, {"id": "white", "n": "أبيض", "c": "f4f1e8", "p": 20},
		{"id": "black", "n": "أسود", "c": "20292e", "p": 20}, {"id": "yellow", "n": "أصفر", "c": "ffb11f", "p": 25},
		{"id": "purple", "n": "بنفسجي", "c": "8a4fd0", "p": 25}, {"id": "navy", "n": "كحلي رسمي", "c": "1d2f5c", "p": 60},
	],
	"pants": [
		{"id": "dark", "n": "رصاصي", "c": "2c3a42", "p": 0}, {"id": "jeans", "n": "جينز", "c": "2f5d8a", "p": 20},
		{"id": "beige", "n": "بيج", "c": "c9b48a", "p": 20}, {"id": "black", "n": "أسود", "c": "15191c", "p": 25},
		{"id": "olive", "n": "زيتوني", "c": "5b6b3a", "p": 25}, {"id": "white", "n": "أبيض", "c": "e8e6df", "p": 30},
	],
	"head": [
		{"id": "short", "n": "شعر قصير", "s": "short", "c": "231815", "p": 0}, {"id": "long", "n": "شعر طويل", "s": "long", "c": "3a2218", "p": 0},
		{"id": "hijab", "n": "حجاب كحلي", "s": "hijab", "c": "1d2f5c", "p": 0}, {"id": "hijab2", "n": "حجاب وردي", "s": "hijab", "c": "c76b8f", "p": 15},
		{"id": "cap", "n": "قبعة", "s": "cap", "c": "ffb11f", "p": 25}, {"id": "shemagh", "n": "شماغ وعقال", "s": "shemagh", "c": "f4f1e8", "p": 35},
	],
}
const TABS := [["shirt", "القميص"], ["pants", "البنطلون"], ["head", "الراس"]]
# h جوع، t عطش، p السعر بالألف
const FOOD := [
	{"n": "كباب عراقي", "p": 12, "h": 60, "t": 0}, {"n": "سمك مسكوف", "p": 25, "h": 100, "t": 0},
	{"n": "دولمة", "p": 10, "h": 55, "t": 0}, {"n": "فلافل", "p": 3, "h": 30, "t": 0},
	{"n": "شاي عراقي", "p": 1, "h": 0, "t": 20}, {"n": "عصير رمان", "p": 4, "h": 5, "t": 55},
]
const MARKET := [
	{"id": "water", "n": "قنينة ماء", "p": 1, "h": 0, "t": 40}, {"id": "cola", "n": "مشروب غازي", "p": 1, "h": 3, "t": 30},
	{"id": "laban", "n": "لبن", "p": 2, "h": 10, "t": 40}, {"id": "chips", "n": "چبس", "p": 1, "h": 15, "t": -5},
	{"id": "samoon", "n": "صمون وجبن", "p": 2, "h": 30, "t": 0}, {"id": "dates", "n": "تمر", "p": 5, "h": 40, "t": 0},
]

var game: Variant = null
var tab: String = "shirt"


func item(cat: String, id: String) -> Dictionary:
	for q in CLOTHES[cat]:
		if q["id"] == id:
			return q
	return CLOTHES[cat][0]


# يحول اختيارات اللاعب إلى ألوان للمجسم
func look() -> Dictionary:
	var w: Dictionary = game.wear
	var hd: Dictionary = item("head", w["head"])
	return {"g": game.gender, "shirt": item("shirt", w["shirt"])["c"], "pants": item("pants", w["pants"])["c"], "skin": game.skin, "style": hd["s"], "hc": hd["c"]}


func _split(box: VBoxContainer) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.custom_minimum_size = Vector2(300, 0)
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(holder)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	holder.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffd58a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 0.6
	vp.add_child(sun)
	var who: Node3D = game.cars.person(look())
	who.rotation.y = 0.45
	vp.add_child(who)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.05, 3.6)
	cam.fov = 38.0
	vp.add_child(cam)
	cam.make_current()
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	return side


func open_character() -> void:
	var side: VBoxContainer = _split(game._open("شخصيتك"))
	game._label(side, "الاسم", 24, INK)
	var e := LineEdit.new()
	e.text = game.pname
	e.max_length = 14
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 62)
	e.add_theme_font_override("font", game.font)
	e.add_theme_font_size_override("font_size", 28)
	e.text_changed.connect(func(t: String) -> void:
		game.pname = t.strip_edges() if t.strip_edges() != "" else "لاعب")
	side.add_child(e)
	var r := HBoxContainer.new()
	side.add_child(r)
	for q in [["m", "ذكر"], ["f", "أنثى"]]:
		var g: String = q[0]
		game._button(r, q[1], SEL if game.gender == g else Color.WHITE, func() -> void:
			if game.gender != g:
				game.gender = g
				game.wear["head"] = "short" if g == "m" else "hijab"
			game._make_me()
			open_character())
	game._label(side, "لون البشرة", 24, INK)
	var r2 := HBoxContainer.new()
	side.add_child(r2)
	for c in SKINS:
		var hex: String = c
		game._button(r2, "✓" if game.skin == hex else "", Color(hex), func() -> void:
			game.skin = hex
			game._make_me()
			open_character())
	game._label(side, "الملابس الجديدة من محل الملابس", 22, INK)
	game._button(side, "تمام", Color("0c8f92"), func() -> void:
		game.close_dialog())


func open_clothes(shop: bool) -> void:
	var side: VBoxContainer = _split(game._open("محل الملابس" if shop else "خزانتي"))
	var r := HBoxContainer.new()
	side.add_child(r)
	for q in TABS:
		var id: String = q[0]
		game._button(r, q[1], SEL if tab == id else Color.WHITE, func() -> void:
			tab = id
			open_clothes(shop))
	var grid := GridContainer.new()
	grid.columns = 2
	side.add_child(grid)
	for q in CLOTHES[tab]:
		var it: Dictionary = q
		var key: String = tab + ":" + it["id"]
		var own: bool = it["p"] == 0 or game.owned.has(key)
		if not shop and not own:
			continue
		var on: bool = game.wear[tab] == it["id"]
		var txt: String = it["n"] + ("  ✓" if on else ("" if own else "  " + game.money(it["p"])))
		game._button(grid, txt, SEL if on else Color.WHITE, func() -> void:
			if not own:
				if not game.pay(it["p"]):
					return
				game.owned.append(key)
				game.add_xp(8.0)
			game.wear[tab] = it["id"]
			game._make_me()
			open_clothes(shop))
	if shop:
		game._label(side, "رصيدك " + game.money(game.cash), 24, INK)


func open_food() -> void:
	var box: VBoxContainer = game._open(game.near_place["n"])
	_status(box)
	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for q in FOOD:
		var it: Dictionary = q
		game._button(grid, "%s\n%s" % [it["n"], game.money(it["p"])], Color.WHITE, func() -> void:
			if game.pay(it["p"]):
				game.eat(it)
				open_food())


func open_market() -> void:
	var box: VBoxContainer = game._open(game.near_place["n"])
	game._label(box, "الي تشتريه يروح للحقيبة. رصيدك " + game.money(game.cash), 24, INK)
	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for q in MARKET:
		var it: Dictionary = q
		var id: String = it["id"]
		var have: int = int(game.bag.get(id, 0))
		game._button(grid, "%s (%d)\n%s" % [it["n"], have, game.money(it["p"])], Color.WHITE, func() -> void:
			if have >= 10:
				game.toast("الحقيبة مليانة من هذا")
			elif game.pay(it["p"]):
				game.bag[id] = have + 1
				open_market())


func _status(box: VBoxContainer) -> void:
	game._label(box, "الشبع %d%%   الارتواء %d%%   رصيدك %s" % [int(game.hunger), int(game.thirst), game.money(game.cash)], 24, INK)


func open_profile() -> void:
	var side: VBoxContainer = _split(game._open(game.pname))
	game._label(side, "المستوى %d،  الخبرة %d من %d" % [game.level, int(game.xp), int(game.xp_need())], 24, INK)
	_status(side)
	game._label(side, "الحقيبة (اضغط حتى تستخدم)", 24, INK)
	var grid := GridContainer.new()
	grid.columns = 2
	side.add_child(grid)
	var any: bool = false
	for q in MARKET:
		var it: Dictionary = q
		var id: String = it["id"]
		var have: int = int(game.bag.get(id, 0))
		if have <= 0:
			continue
		any = true
		game._button(grid, "%s × %d" % [it["n"], have], Color.WHITE, func() -> void:
			game.bag[id] = have - 1
			game.eat(it)
			open_profile())
	if not any:
		game._label(side, "فارغة. اشتري من السوبرماركت.", 22, INK)
	var r := HBoxContainer.new()
	side.add_child(r)
	game._button(r, "الاسم والشخصية", Color("0c8f92"), open_character)
	game._button(r, "خزانتي", Color("0c8f92"), func() -> void:
		open_clothes(false))
