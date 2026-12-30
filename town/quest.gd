extends Node
# المهمات: ست كل يوم، خمسة كل أسبوع، وثلاثة ويه الأصدقاء، وهدية دخول سبع أيام. جوائز زغيرة وهواي، حتى محد يصير غني بسرعة

# المفتاح، العدد، النص، الأيقونة، الفلوس (بالألف)، الخبرة
const DAY := [
	["job", 3, "خلّص 3 طلبات شغل", "jobs", 5, 30], ["job", 6, "خلّص 6 طلبات شغل", "jobs", 9, 45], ["tax", 3, "وصّل 3 ركاب بالتكسي", "car", 6, 30],
	["food", 3, "وصّل 3 طلبات أكل", "food", 6, 30], ["buy", 2, "اشتري غرضين من المحلات", "market", 3, 15], ["wash", 1, "اغسل سيارتك", "wash", 4, 15],
	["gas", 1, "عبّي بانزين", "fuel", 4, 15], ["fix", 1, "صلّح سيارتك", "fix", 4, 15], ["km", 8, "سوق 8 كيلومتر", "car", 6, 30],
	["km", 15, "سوق 15 كيلومتر", "car", 9, 45], ["walk", 2, "امشي أو اركض 2 كيلومتر", "walk", 5, 25], ["park", 1, "طلّع سيارة من موقف", "car", 3, 15],
	["use", 1, "اشرب أو كل شي", "water", 2, 10], ["wear", 1, "بدّل ملابسك", "clothes", 3, 15], ["swim", 1, "اسبح بالبحر أو النهر", "wash", 4, 20],
	["boat", 1, "اركب بلم وامشي بيه", "boat", 6, 25], ["safe", 3, "سوق 3 كيلومتر بدون دعمة", "car", 8, 35], ["radio", 1, "شغّل الراديو بالسيارة", "radio", 2, 10]]
const WEEK := [["job", 40, "خلّص 40 طلب شغل", "jobs", 35, 150, 1], ["km", 90, "سوق 90 كيلومتر", "car", 30, 120, 1], ["day6", 4, "خلّص كل مهمات اليوم 4 مرات", "task", 40, 150, 2], ["buy", 12, "اشتري 12 غرض من المحلات", "market", 15, 60, 0], ["login", 5, "ادخل للعبة 5 أيام", "home", 20, 80, 1]]
const PALS := [["f_ride", 3, "سوق أو اركب 3 كيلومتر ويه لاعب بنفس السيارة", "car", 15, 60, 0], ["f_shake", 3, "سلّم على 3 لاعبين", "friend", 8, 30, 0], ["f_dance", 1, "ارقص ويه لاعب ثاني", "party", 8, 30, 0]]
# هدية كل يوم من السبعة: فلوس، نادرة، وغرض
const GIFT := [[5, 0, "water", 2], [7, 0, "band", 1], [0, 1, "", 0], [10, 0, "can", 1], [12, 0, "tools", 1], [15, 1, "", 0], [25, 3, "", 0]]
var game: Node = null
var tab: int = 0
var tk: float = 0.0
var dn: int = 0
var acc: Dictionary = {}
var was: Vector3 = Vector3.INF


static func pick(d: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = d * 7919 + 13
	var l: Array = range(DAY.size())
	var o: Array = []
	var ks: Array = []
	# أول وحدة شغل دايماً، والباقي متنوع بدون تكرار النوع
	o.append(d % 2)
	ks.append("job")
	while o.size() < 6:
		var i: int = l[r.randi() % l.size()]
		if not DAY[i][0] in ks:
			ks.append(DAY[i][0])
			o.append(i)
	return o


func day() -> int:
	return int((game.now_s() + 10800.0) / 86400.0)


func week() -> int:
	return int((day() + 5) / 7.0)


# يوم أو أسبوع جديد: العداد يبدي من جديد
func fresh() -> void:
	var q: Dictionary = game.S["q"]
	if int(q.get("d", -1)) != day():
		q["d"] = day()
		q["c"] = {}
		q["g"] = []
		q["in"] = true
		if int(q.get("w", -1)) == week():
			_add("w", "login", 1.0)
	if int(q.get("w", -1)) != week():
		q["w"] = week()
		q["wc"] = {"login": 1.0}
		q["wg"] = []
	for k in ["c", "wc"]:
		if not (q.get(k) is Dictionary):
			q[k] = {}
	for k in ["g", "wg"]:
		if not (q.get(k) is Array):
			q[k] = []


func _add(z: String, k: String, n: float) -> void:
	var c: Dictionary = game.S["q"]["wc" if z == "w" else "c"]
	c[k] = snappedf(float(c.get(k, 0.0)) + n, 0.001)


func count(k: String, n: float = 1.0) -> void:
	fresh()
	var b: int = gifts()
	_add("d", k, n)
	_add("w", k, n)
	if gifts() > b:
		game.ui.toast("خلصت مهمة. خذ هديتك من المهمات")
		game.pad.queue_redraw()


# كل لاعب ينحسب مرة وحدة بالأسبوع
func shook(pid: String) -> void:
	fresh()
	var q: Dictionary = game.S["q"]
	var l: Array = q["sh"] if q.get("sh") is Array and int(q.get("shw", -1)) == week() else []
	if pid in l:
		return
	l.append(pid)
	q["sh"] = l.slice(-40)
	q["shw"] = week()
	count("f_shake")


# [نوع، رقم، المهمة، وصل كم، ماخوذة]
func list(z: String) -> Array:
	fresh()
	var q: Dictionary = game.S["q"]
	var o: Array = []
	if z == "d":
		for i in pick(day()):
			o.append(["d", i, DAY[i], float(q["c"].get(DAY[i][0], 0.0)), float(i) in q["g"].map(func(x: Variant) -> float: return float(x))])
	else:
		var L: Array = WEEK if z == "w" else PALS
		for i in L.size():
			var id: String = z + str(i)
			o.append([z, i, L[i], float(q["wc"].get(L[i][0], 0.0)), id in q["wg"]])
	return o


func gifts() -> int:
	if not game.S.has("q"):
		return 0
	var n: int = 0
	for z in ["d", "w", "f"]:
		for t in list(z):
			n += int(not t[4] and t[3] >= float(t[2][1]) - 0.0005)
	return n + int(bool(game.S["q"].get("in", false)))


func take(t: Array) -> void:
	var q: Dictionary = game.S["q"]
	if t[4] or t[3] < float(t[2][1]) - 0.0005:
		return
	if t[0] == "d":
		q["g"].append(t[1])
		if q["g"].size() == 6:
			_add("w", "day6", 1.0)
			game.gems(1, "خلصت كل مهمات اليوم")
	else:
		q["wg"].append(str(t[0]) + str(t[1]))
		if t[2].size() > 6 and int(t[2][6]) > 0:
			game.gems(int(t[2][6]), "هدية الأسبوع")
	game.earn(int(t[2][4]), int(t[2][5]), "هدية المهمة")
	game.save()
	game.pad.queue_redraw()


# هدية الدخول: كل يوم وحدة، وإذا فات يوم يبدي من الأول
func step_n() -> int:
	var q: Dictionary = game.S["q"]
	return int(q.get("n", 0)) % 7 if day() - int(q.get("l", -9)) <= 1 else 0


func login() -> void:
	var q: Dictionary = game.S["q"]
	if not bool(q.get("in", false)):
		return
	var i: int = step_n()
	var g: Array = GIFT[i]
	q["in"] = false
	q["n"] = i + 1
	q["l"] = day()
	if g[2] != "":
		game.S["bag"][g[2]] = int(game.S["bag"].get(g[2], 0)) + int(g[3])
	if int(g[1]) > 0:
		game.gems(int(g[1]), "هدية الدخول")
	if int(g[0]) > 0:
		game.earn(int(g[0]), 20, "هدية الدخول")
	game.save()
	game.pad.queue_redraw()


# ============ العد وقت اللعب ============

func step(dt: float) -> void:
	tk += dt
	if tk < 1.0:
		return
	tk = 0.0
	# رقصة ويه لاعب ثاني قريب
	if game.mode == "walk" and game.me != null and str(game.me.act_on).begins_with("dn_"):
		for i in game.net.others:
			var h = game.net.others[i]["man"]
			if h != null and is_instance_valid(h) and str(h.act_on).begins_with("dn_") and h.global_position.distance_to(game.here()) < 6.0:
				dn += 1
				if dn == 5:
					count("f_dance")
				break
	else:
		dn = 0
	var p: Vector3 = game.here()
	var d: float = p.distance_to(was) / 1000.0 if was != Vector3.INF else 0.0
	was = p
	if d <= 0.0005 or d > 0.09 or game.tale.busy():
		return
	var add := func(k: String, v: float) -> void:
		acc[k] = float(acc.get(k, 0.0)) + v
		if acc[k] >= 0.05:
			var x: float = acc[k]
			acc[k] = 0.0
			count(k, x)
	if game.mode == "drive" or game.mode == "pass":
		if game.mode == "drive":
			add.call("km", d)
			add.call("safe", d)
		var i: String = game.ride.pas_i if game.mode == "pass" else game.net.id
		if game.ride.taken(i).size() > 1:
			add.call("f_ride", d)
	elif game.mode == "walk" and not game.swim_on:
		add.call("walk", d)
	elif game.swim_on:
		add.call("swim", 1.0)
	elif game.mode == "boat":
		add.call("boat", d * 5.0)


# دعمة: عداد السياقة النظيفة يرجع للصفر
func bang() -> void:
	acc["safe"] = 0.0
	if game.S["q"].has("c"):
		var c: Dictionary = game.S["q"]["c"]
		if float(c.get("safe", 0.0)) < 3.0:
			c["safe"] = 0.0


# ============ الشاشة ============

func menu() -> void:
	var ui: Control = game.ui
	fresh()
	var v: VBoxContainer = ui.open("tasks", "المهمات", "task", 700.0, ui.GOLD, ui.gate.lobby if game.mode == "menu" else Callable())
	var r: HBoxContainer = ui.row(v, 8)
	var N: Array = [["اليوم", "d"], ["الأسبوع", "w"], ["ويه الأصدقاء", "f"], ["هدية الدخول", "g"], ["القصة", "s"]]
	for i in 5:
		var hot: int = int(bool(game.S["q"].get("in", false))) if N[i][1] == "g" else int(game.saga.open_now() and game.mode != "menu") if N[i][1] == "s" else list(N[i][1]).filter(func(t: Array) -> bool: return not t[4] and t[3] >= float(t[2][1]) - 0.0005).size()
		ui.btn(r, N[i][0] + (" •" if hot > 0 else ""), func() -> void:
			tab = i
			menu(), ui.GOLD if i == tab else ui.BOX2, ui.INK if i == tab else (Color("7ee2a0") if hot > 0 else ui.TXT), "", 48.0, 18).name = "tab%d" % i
	if tab == 3:
		_gift(v)
		return
	if tab == 4:
		game.saga.page(v, menu)
		return
	var s: VBoxContainer = ui.scroll(v, 10)
	for t in list(N[tab][1]):
		_row(s, t)
	ui.lab(v, ["تتجدد كل يوم الساعة 12 بالليل. كلهن سوا: نادرة وحدة", "تتجدد كل أسبوع", "تتجدد كل أسبوع. تحتاج لاعب ثاني يمك"][tab], 17, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)


func _row(s: Node, t: Array) -> void:
	var ui: Control = game.ui
	var q: Array = t[2]
	var done: bool = t[3] >= float(q[1]) - 0.0005
	var bx := PanelContainer.new()
	bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX, 16, ui.GREEN if done and not t[4] else Color.TRANSPARENT, 11))
	bx.mouse_filter = Control.MOUSE_FILTER_PASS
	s.add_child(bx)
	var r: HBoxContainer = ui.row(bx, 12)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_child(ui.pic(q[3], 42, ui.SUB if t[4] else ui.GOLD))
	var c: VBoxContainer = ui.col(r, 5)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.lab(c, q[2], 20, ui.SUB if t[4] else ui.TXT)
	var b := Control.new()
	b.custom_minimum_size = Vector2(60, 9)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(b)
	for z in [[1.0, ui.BOX2], [clampf(t[3] / float(q[1]), 0.0, 1.0), ui.GREEN if done else ui.GOLD]]:
		if z[0] <= 0.0:
			continue
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", ui.sb(z[1], 5, Color.TRANSPARENT, 0))
		p.anchor_left = 1.0 - z[0]
		p.anchor_right = 1.0
		p.anchor_bottom = 1.0
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p)
	var gm: int = int(q[6]) if q.size() > 6 else 0
	var pz: String = "%dK" % int(q[4]) + (" و %d نادرة" % gm if gm > 0 else "")
	ui.lab(c, "%s من %d     الهدية %s" % [("%.1f" % t[3]).trim_suffix(".0") if t[3] < float(q[1]) else str(int(q[1])), int(q[1]), pz], 16, ui.SUB)
	var a: Button = ui.btn(r, "خلصت" if t[4] else "خذها", func() -> void:
		take(t)
		menu(), ui.GREEN, Color.WHITE, "", 48.0, 19)
	a.name = "%s%d" % [t[0], t[1]]
	a.disabled = t[4] or not done
	a.size_flags_horizontal = Control.SIZE_SHRINK_END
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.custom_minimum_size = Vector2(104, 48)


func _gift(v: Node) -> void:
	var ui: Control = game.ui
	var on: bool = bool(game.S["q"].get("in", false))
	var now: int = step_n()
	if not on:
		now = int(game.S["q"].get("n", 1))
	var g: GridContainer = ui.grid(v, 4, 12)
	for i in 7:
		var q: Array = GIFT[i]
		var got: bool = i < now
		var today: bool = on and i == now
		var bx := PanelContainer.new()
		bx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bx.add_theme_stylebox_override("panel", ui.sb(ui.BOX if not today else Color("3a3420"), 16, ui.GOLD if today else Color.TRANSPARENT, 10))
		bx.custom_minimum_size.y = 152
		g.add_child(bx)
		var c: VBoxContainer = ui.col(bx, 9)
		ui.lab(c, "اليوم %d" % (i + 1), 17, ui.GOLD if today else ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
		var im: Control = ui.pg.gem(58) if int(q[1]) > 0 else ui.pic(game.Data.ITEMS[q[2]][1], 58, ui.SUB if got else Color("6fe0a0"))
		im.modulate.a = 0.35 if got and int(q[1]) > 0 else 1.0
		im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(im)
		var l: Array = []
		if int(q[0]) > 0:
			l.append("%dK" % int(q[0]))
		if int(q[1]) > 0:
			l.append("%d نادرة" % int(q[1]))
		if q[2] != "":
			l.append("%s ×%d" % [game.Data.ITEMS[q[2]][0], int(q[3])])
		ui.lab(c, " + ".join(l) if not got else "أخذتها", 16, ui.SUB if got else ui.TXT, HORIZONTAL_ALIGNMENT_CENTER)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var b: Button = ui.btn(v, "خذ هدية اليوم" if on else "ارجع باچر لهديتك الجاية", func() -> void:
		login()
		menu(), ui.GREEN, Color.WHITE, "", 58.0, 22)
	b.name = "login"
	b.disabled = not on
	ui.lab(v, "إذا فاتك يوم ترجع لليوم الأول", 16, ui.SUB, HORIZONTAL_ALIGNMENT_CENTER)
