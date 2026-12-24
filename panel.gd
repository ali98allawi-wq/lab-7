extends RefCounted
# اللوحات على اليمين: القائمة، الحركات، الجنطة، المهمات، الإشعارات، الدليل، والملف

const People = preload("res://people.gd")
const Pics = preload("res://pics.gd")
const Kit = preload("res://kit.gd")
const BagDrag = preload("res://bagdrag.gd")
const Tasks = preload("res://tasks.gd")
const TXT := Color("f3f7f7")
const SUB := Color("9fc3c7")
const GOLD := Color("ffc93c")
const RED := Color("e8432e")
const TEAL := Color("12908f")
# القوائم ما تلف الكاميرا، تبقى مثل ما هي
const ME := {}
const GUIDE := [
	["البداية", "عندك سيارة ورصيد. اشتغل، بيع واشتري سيارات، وكبّر كراجك."],
	["السياقة", "الأسهم على اليسار، والبانزين والبريك والهندبريك على اليمين. الستيرن موجود بالإعدادات."],
	["الدم", "ينزل من الضربات ومن الوقت. الأكل والشرب واللفافة يرجّعوه. وإذا خلص تگعد بعيادة طالب الممرض وتدفع 50 ألف."],
	["الجنطة", "من محل الملابس بـ50 ألف، تشيل 20 غرض. اختار الغرض واضغط استخدام، أو اسحبه عليك أو على سيارتك."],
	["البانزين", "الخزان يكفي 75 كم. اشتري دبات من المحطة تبقى وياك، تنسكب من الجنطة وأنت يم سيارتك، أو من أيقونة البانزين يم العداد."],
	["المشي", "المس يسار الشاشة تطلع العصا. اسحبها لفوگ تركض، ووصّلها للأيقونة يصير الركض وحده."],
	["التسلق", "اركض على حايط أو حاوية ونط: يمسك الحافة ويصعد. الطابق الواحد عادي، والأعلى يأذيك أو توصل للعيادة."],
	["الخريطة", "قرّب بإصبعين. الدبوس يدليك على أقرب واحد، وضغطة ثانية تلغيه. العين تخفي الرموز. الي مكتوب عليه «قريباً» بعده ما اشتغل."],
	["البلم", "أربع محطات: الشاطئ الغربي، الميناء، الكورنيش، والميناء الشمالي. تفتر حول المدينة، أو تضغط تخطي."],
	["السفن", "سفينتين توگفن بالميناء. اصعد من الدرج وشوف القمرة والعنبر. من تضرب هورن مرتين راح تتحرك، وإذا بقيت تسافر وياها."],
	["دائرة السيارة", "النقاط وأنت بالسيارة: المفتاح يطفي المحرك، واللايت، والراديو بسبع إذاعات."],
	["المهمات", "ثلاث كل يوم. الرقم على الأيقونة يعني هدايا ما استلمتها."],
	["الشغل", "تكسي أو توصيل طلبات، من القائمة أو من لوحاتهن البنفسجية بالمدينة. الأجرة حسب المسافة، والإكرامية حسب سياقتك ووقتك."],
	["الحساب", "زر الشخص يم الإعدادات: ادخل بـ Google أو Discord، وتقدمك يرجع على أي جهاز."],
	["المزاد والمعارض", "افحص السيارة قبل ما تشتري، وصلّحها واغسلها قبل ما تبيع."],
	["ويه الأصدقاء", "نفس الواي فاي أو الهوتسبوت وتدخلون المدينة، تتشاوفون وحدكم. لحد 6 لاعبين."],
	["تحويل الفلوس", "الدائرة أم النقاط، بعدين الشخصية. صاحبك لازم يكون لحد 10 متر، والسقف 500 ألف كل 10 ساعات باللعبة."],
	["بيع سيارة للاعب", "بمعارض الحبيبية بس. اضغط اعرض سيارتي وحدد السعر، والمشتري يوگف گدامك ويتعامل وياك."],
	["البارك", "اوگف على علامة P، تطلع سياراتك: استدعاء بـ50 ألف لأقرب بارك، أو إحداثيات تدليك على سيارتك."],
	["العطل", "إذا خلص البانزين ينطفي المحرك، وإذا خلصت صحة السيارة تمشي على كيف. الدبة والعدة تستعملهم من عداد السرعة."],
	["السباق", "اثنينكم بالسيارات وقريبين. اختار المكان والرهان، والأول ياخذ الفلوس."],
	["العيادة", "علاج، لفافات، وشخصية جديدة بـ250 ألف. اسمك وفلوسك وسياراتك تبقى."],
]

var game: Variant = null
# آخر الإشعارات
var notes: Array = []
var fresh_n: int = 0
# الجنطة: القسم والغرض المختار، ومكان القائمة
var bag_tab: int = 0
var bag_id: String = ""
var bag_y: int = 0
const TABS := [["الكل", ""], ["أكل وشرب", "eat"], ["علاج", "heal"], ["عدة السيارة", "car"]]


func note(t: String, go: String = "") -> void:
	notes.push_front({"t": t, "go": go, "at": "%02d:%02d" % [int(game.hour), int(fmod(game.hour, 1.0) * 60.0)]})
	if notes.size() > 20:
		notes.pop_back()
	fresh_n += 1
	game.toast(t)


# ============ المربعات ============

func _tile(gr: GridContainer, ic: String, txt: String, pic: Texture2D, h: float, cb: Callable, badge: int = 0, lit: bool = false) -> Button:
	var b: Button = game._button(gr, "", Color.WHITE, cb)
	b.custom_minimum_size = Vector2(0, h)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = game._style(Color("16404d"), 14, 3 if lit else 2)
		sb.border_color = GOLD if lit else Color("2f6675")
		b.add_theme_stylebox_override(st, sb)
	b.name = "tile_" + ic
	if pic != null:
		var hold := Panel.new()
		hold.add_theme_stylebox_override("panel", game._style(Color("16404d"), 12))
		hold.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		b.add_child(hold)
		var p := TextureRect.new()
		p.texture = pic
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p.modulate = Color(0.62, 0.66, 0.68)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hold.add_child(p)
	var k: Control = game.IconPad.new()
	k.kind = ic
	k.bare = true
	k.tone = Color("16404d")
	k.size = Vector2(74, 74)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(k)
	b.resized.connect(func() -> void:
		k.position = Vector2((b.size.x - 74.0) / 2.0, (b.size.y - 36.0 - 74.0) / 2.0 + 4.0))
	var l: Label = game._label(b, txt, 20, Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color("0b2229"))
	l.add_theme_constant_override("outline_size", 8)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -38.0
	l.offset_bottom = -5.0
	if badge > 0:
		var d: Label = game._label(b, str(badge), 19, Color("08281c"))
		d.add_theme_stylebox_override("normal", game._style(Color("5fe3a1"), 15))
		d.size = Vector2(30, 30)
		d.position = Vector2(6, 6)
	return b


# القائمة الرئيسية داخل اللعب: تسع مربعات
func menu() -> void:
	game.menu_sub = false
	var box: VBoxContainer = game._open("القائمة", true, game.close_now, ME)
	var head: HBoxContainer = box.get_child(0)
	var gb: Button = game._button(head, "", game.LINE, func() -> void:
		game.menu_sub = true
		game.open_settings())
	gb.name = "gear"
	gb.size_flags_horizontal = Control.SIZE_SHRINK_END
	gb.custom_minimum_size = Vector2(62, 50)
	var ic: Control = game.IconPad.new()
	ic.kind = "gear"
	ic.bare = true
	ic.tone = game.LINE
	ic.size = Vector2(62, 50)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gb.add_child(ic)
	head.move_child(gb, 1)
	var r: HBoxContainer = game._hbox(box)
	var a: Label = game._label(r, game.clock_text(), 21, TXT)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n: int = game.net.players.size() + 1
	var c: Label = game._label(r, "بالمدينة: %s" % ("أنت وحدك" if n == 1 else "%d لاعبين" % n), 21, SUB)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gr: GridContainer = game._grid(box, 3)
	gr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for q in [
		["me", "face", "الملف الشخصي", profile, 0], ["garage", "car", "كراجي", garage, 0], ["bag", "pack", "الجنطة", bag, 0],
		["tasks", "list", "المهمات", tasks, game.tasks.ready()], ["work", "job", "الشغل", game.jobs.open, 0], ["auction", "gavel", "المزاد", _auction, 0],
		["trade", "deal", "المعارض", _shows, 0], ["race", "flag", "سباق", game.deal.open_race, 0], ["map", "map", "الخريطة", game.open_map, 0]]:
		var go: Callable = q[3]
		var t: Button = _tile(gr, q[1], q[2], Pics.tex(q[0]), 142.0, func() -> void:
			game.menu_sub = true
			go.call(), q[4])
		t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game._button(box, "العودة إلى القائمة الرئيسية", game.LINE, func() -> void:
		game.close_now()
		game.to_menu()).custom_minimum_size.y = 58


func _shows() -> void:
	game._go_place("show1")
	game.close_now()
	game.toast("اتبع الأسهم الصفرة للمعارض. هناك تشتري وتبيع، وويه اللاعبين هم")


func _auction() -> void:
	game._go_place("auction")
	game.close_now()
	game.toast("اتبع الأسهم الصفرة للمزاد")


# الثلاث نقاط: رقص وحركات حزينة
func moves() -> void:
	var box: VBoxContainer = game._open("الحركات", true, game.close_now)
	var pg: VBoxContainer = game._scroll(box)
	for s in [["رقص", 0, 4], ["حزين", 4, 6]]:
		game._label(pg, s[0], 22, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var gr: GridContainer = game._grid(pg, 3)
		for i in range(s[1], s[2]):
			var di: int = i
			_tile(gr, game.DANCES[i][1], game.DANCES[i][0], null, 146.0, func() -> void:
				if game.me_pose == "d%d" % di:
					game.stop_dance()
					game.close_now()
				else:
					game.close_now()
					game.start_dance(di), 0, game.me_pose == "d%d" % i)
	if game.me_pose.begins_with("d"):
		game._button(box, "وقّف", RED, func() -> void:
			game.stop_dance()
			game.close_now())


# ============ القوائم ============

func _wrap(pg: Node, t: String, fs: int, col: Color) -> Label:
	var l: Label = game._label(pg, t, fs, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _row(pg: Node) -> HBoxContainer:
	var p := PanelContainer.new()
	var st: StyleBoxFlat = game._style(Color("16404d"), 12)
	st.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	pg.add_child(p)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	p.add_child(r)
	return r


func tasks() -> void:
	game.tasks.check_day()
	var pg: VBoxContainer = game._scroll(game._open("مهمات اليوم", true, game.close_now, ME))
	for q in game.tasks.l:
		var t: Dictionary = q
		var a: Dictionary = Tasks.ALL[q["i"]]
		var r: HBoxContainer = _row(pg)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(v)
		_wrap(v, game.tasks.title(q), 25, TXT)
		_wrap(v, "الهدية %s   %s" % [game.money(int(a["gift"])), "%.1f من %d" % [minf(q["c"], a["need"]), a["need"]] if a["k"] == "km" else "%d من %d" % [mini(int(q["c"]), a["need"]), a["need"]]], 20, GOLD)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 12)
		bar.show_percentage = false
		bar.max_value = float(a["need"])
		bar.value = float(q["c"])
		bar.add_theme_stylebox_override("background", game._style(Color(1, 1, 1, 0.14), 6))
		bar.add_theme_stylebox_override("fill", game._style(Color("5fe3a1"), 6))
		v.add_child(bar)
		var ok: bool = game.tasks.full(q) and not q["got"]
		var b: Button = game._button(r, "استلمتها" if q["got"] else "استلم", RED if ok else Color("245563"), func() -> void:
			game.tasks.claim(t)
			tasks())
		b.disabled = not ok
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size = Vector2(130, 60)
	_wrap(pg, "كل يوم تتجدد ثلاث مهمات.", 20, SUB)


func inbox() -> void:
	fresh_n = 0
	var pg: VBoxContainer = game._scroll(game._open("الإشعارات", true, game.close_now, ME))
	if notes.is_empty():
		game._label(pg, "ماكو إشعارات", 24, SUB)
	for q in notes:
		var to: String = q["go"]
		var r: HBoxContainer = _row(pg)
		var l: Label = _wrap(r, q["t"], 22, TXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if to == "tasks":
			var b: Button = game._button(r, "افتح", TEAL, tasks)
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.custom_minimum_size = Vector2(100, 50)
		game._label(r, q["at"], 19, SUB)


func guide() -> void:
	var pg: VBoxContainer = game._scroll(game._open("دليل اللعبة", true, game.close_now, ME))
	for q in GUIDE:
		_wrap(pg, q[0], 25, GOLD)
		_wrap(pg, q[1], 21, TXT)
		game._line(pg)


# الجنطة: كل شي حصلته، والمربع الفارغ يبين
func bag() -> void:
	var box: VBoxContainer = game._open("الجنطة", true, game.close_now)
	var top: String = "%d من %d" % [game.kit.count(), Kit.BIG] if game.kit.has else "بدون جنطة: ماي وغرض واحد"
	game._label(box, "%s   الدم %d%%" % [top, roundi(game.life.blood)], 19, SUB)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for i in TABS.size():
		var n: int = i
		var b: Button = game._button(tabs, TABS[i][0], GOLD if bag_tab == i else Color.WHITE, func() -> void:
			bag_tab = n
			bag_y = 0
			bag())
		b.name = "tab_%d" % i
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 18)
		b.size_flags_stretch_ratio = [0.7, 1.15, 0.8, 1.35][i]
	var pg: VBoxContainer = game._scroll(box)
	var gr: GridContainer = game._grid(pg, 3)
	var dr: Control = BagDrag.new()
	dr.game = game
	dr.size = game.ui.size
	dr.zone = pg.get_parent()
	dr.done = bag
	game.dialog.add_child(dr)
	dr.setup()
	var list: Array = []
	for q in Kit.ITEMS:
		if game.kit.have(q["id"]) > 0:
			list.append([q["id"], q["ic"], q["n"], game.kit.have(q["id"]), Kit.group(q["id"])])
	if game.kit.cans > 0:
		list.append(["can", "can", "دبة بانزين", game.kit.cans, "car"])
	var shown: int = 0
	var name: String = ""
	for q in list:
		if TABS[bag_tab][1] != "" and TABS[bag_tab][1] != q[4]:
			continue
		shown += 1
		var id: String = q[0]
		if id == bag_id:
			name = q[2]
		var b: Button = _tile(gr, q[1], q[2], null, 112.0, func() -> void:
			bag_id = id
			bag_y = dr.zone.scroll_vertical
			bag(), 0, id == bag_id)
		b.name = "item_" + id
		# العدد بالزاوية
		var c: Label = game._label(b, str(q[3]), 19, Color.WHITE)
		c.add_theme_color_override("font_outline_color", Color("0b2229"))
		c.add_theme_constant_override("outline_size", 8)
		b.layout_direction = Control.LAYOUT_DIRECTION_LTR
		c.position = Vector2(8, 2)
		c.size = Vector2(34, 28)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dr.tiles.append([b, id, q[1]])
	while shown < 9:
		shown += 1
		var e := Panel.new()
		var st: StyleBoxFlat = game._style(Color(1, 1, 1, 0.04), 14, 2)
		st.border_color = Color("2f6675")
		e.add_theme_stylebox_override("panel", st)
		e.custom_minimum_size = Vector2(0, 112)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		e.mouse_filter = Control.MOUSE_FILTER_PASS
		gr.add_child(e)
	if bag_y > 0:
		dr.zone.set_deferred("scroll_vertical", bag_y)
	if name != "":
		var u: Button = game._button(box, "استخدام: " + name, TEAL, func() -> void:
			game.kit.put(bag_id)
			bag_y = dr.zone.scroll_vertical
			bag())
		u.name = "bag_use"
	elif not list.is_empty():
		game._label(box, "اختار غرض، أو اسحبه عليك أو على سيارتك", 19, SUB)
	if not game.kit.has:
		game._button(box, "وين أشتري جنطة؟", TEAL if name == "" else game.LINE, func() -> void:
			game._go_place("clothes")
			game.close_now()
			game.toast("محل الملابس، اتبع الأسهم الصفرة"))


func profile() -> void:
	var box: VBoxContainer = game._open("الملف الشخصي", true, game.close_now)
	var pg: VBoxContainer = game._scroll(box)
	for q in [["الاسم", game.pname], ["العمر", str(game.age)], ["المستوى", str(game.level)], ["الخبرة", "%d من %d" % [int(game.xp), int(game.xp_need())]], ["الدم", "%d%%" % roundi(game.life.blood)], ["الفلوس", game.money(game.cash)], ["السيارات", str(game.garage.size())], ["ثروتك كلها", game.money(game.trade.wealth())], ["مشاوير وطلبات", str(int(game.jobs.stat["taxi"]) + int(game.jobs.stat["food"]))]]:
		var r: HBoxContainer = _row(pg)
		var a: Label = game._label(r, q[0], 22, SUB)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		game._label(r, q[1], 25, GOLD)
	game._label(pg, "حركة الوگوف", 22, SUB)
	var g2: GridContainer = game._grid(pg, 4)
	for i in People.MOVES.size():
		var n: int = i
		_tile(g2, People.MOVES[i][1], People.MOVES[i][0], null, 124.0, func() -> void:
			game.idle_i = n
			game._save_settings()
			profile()
			game.me_node.beat = 0.0
			game.idle_show = 7.0, 0, game.idle_i == i)


# سياراتي: معلومات بس، والتبديل من كراج حويدر
func garage() -> void:
	var box: VBoxContainer = game._open("كراجي", true, game.close_now)
	var pg: VBoxContainer = game._scroll(box)
	for i in game.garage.size():
		var c: Dictionary = game.garage[i]
		var r: HBoxContainer = _row(pg)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(v)
		_wrap(v, game.trade.title(c) + ("   (وياك)" if i == game.cur else ""), 25, GOLD if i == game.cur else TXT)
		_wrap(v, "قيمتها %s   البانزين %d%%   البدي %d%%" % [game.money(game.trade.value(c)), roundi(c["f"] * 100.0), roundi(c["b"] * 100.0)], 20, SUB)
	game._button(box, "روح لكراج حويدر حتى تبدّل", TEAL, func() -> void:
		game._go_place("home")
		game.close_now()
		game.toast("اتبع الأسهم الصفرة"))
	if game.in_car:
		game._button(box, "رجّع السيارة للشارع", game.LINE, game._rescue)
