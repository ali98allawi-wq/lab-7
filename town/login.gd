extends "res://account.gd"
# الحساب بالمدينة الجديدة: نافذته مرسومة بـ ui.gd، وحفظه منفصل عن النسخة 4.0

var got: float = 0.0
var last_err: String = ""
# اسم الي سجل بيه قبل ما تنفتح اللعبة من جديد، حتى نبين إنه دخل
static var just: String = ""
# سجل خروج هسه: نبين طرق الدخول
static var left: bool = false


func setup() -> void:
	super.setup()


func bundle() -> Dictionary:
	return {"v": 5, "city": game.S}


func _rpc(fn: String, body: Dictionary) -> Array:
	# نفس الحساب، بس صف ثاني للمدينة
	return await super._rpc({"save_get": "city_get", "save_put": "city_put"}.get(fn, fn), body)


func push(take: bool = false) -> void:
	if st != "in":
		return
	if game.mode != "menu":
		game.save()
	var b: Dictionary = bundle()
	var h: String = JSON.stringify(b).md5_text()
	busy = true
	var r: Array = await _rpc("save_put", {"dev": dev, "d": null if h == last else b, "take": take})
	busy = false
	if r[0] == 200:
		if str(r[1]) == "other":
			_kicked()
		else:
			last = h
	elif r[0] == 401:
		tok = {}
		st = "guest"
		_keep()
		game.ui.toast("انتهى تسجيل الدخول. سجّل مرة ثانية حتى ينحفظ تقدمك", true)


func _process(dt: float) -> void:
	if game == null or not game.ready_ok:
		return
	if st == "wait":
		super._process(dt)
	elif st == "in" and game.mode != "menu":
		beat -= dt
		if beat <= 0.0 and not busy:
			beat = EVERY
			push()


func _kicked() -> void:
	st = "out"
	show()


func _restore(d: Dictionary) -> void:
	busy = true
	await _rpc("save_put", {"dev": dev, "d": null, "take": true})
	busy = false
	var c: Variant = d.get("city", {})
	if c is Dictionary and c.has("cars"):
		game.take_state(c)
		game.S["made"] = true
		game.save()
	again()


func again() -> void:
	if st == "in" and just == "" and not wiping:
		just = "Google" if str(tok.get("prov", "")) == "google" else "Discord"
	game.get_tree().reload_current_scene()


var wiping: bool = false


# بداية جديدة: التقدم ينمسح من الجهاز ومن الحساب، والدخول يبقى
func start_over() -> void:
	wiping = true
	var keep: Dictionary = game.S["set"]
	game.S = game.fresh()
	game.S["set"] = keep
	if st == "in":
		game.mode = "menu"
		last = ""
		await push(true)
	_blank()


func _blank() -> void:
	game.S = game.fresh()
	for x in ["", ".bak"]:
		if FileAccess.file_exists(game.SAVE + x):
			DirAccess.remove_absolute(game.SAVE + x)
	again()


# الدخول ببريد Google من قائمة الجهاز: يرجع رمز يتأكد منه الخادم
func with_id(token: String, nonce: String) -> void:
	busy = true
	tok = {"prov": "google"}
	var t: Array = await _req("/auth/v1/token?grant_type=id_token", {"provider": "google", "id_token": token, "nonce": nonce})
	busy = false
	if t[0] != 200 or not _take_tokens(t[1]):
		tok = {}
		st = "guest"
		show("ما كمل الدخول. جرّب مرة ثانية")
		return
	asked = true
	_keep()
	_enter()


# رقم التطبيق عند Google (مو سر): نقراه من رابط الدخول نفسه الي يستعمله المتصفح
func _google_id() -> String:
	if has_meta("gid"):
		return str(get_meta("gid"))
	var h := HTTPRequest.new()
	h.max_redirects = 0
	h.timeout = 8.0
	add_child(h)
	if h.request(URL + "/auth/v1/authorize?provider=google") != OK:
		h.queue_free()
		return ""
	var r: Array = await h.request_completed
	h.queue_free()
	for l in r[2]:
		if str(l).to_lower().begins_with("location:"):
			var id: String = str(l).get_slice("client_id=", 1).get_slice("&", 0).uri_decode()
			if id.ends_with(".apps.googleusercontent.com"):
				set_meta("gid", id)
				return id
	return ""


func login(p: String) -> void:
	if p == "google" and Engine.has_singleton("MazadSign") and not busy:
		prov = p
		busy = true
		var gid: String = await _google_id()
		busy = false
		if gid == "":
			_web()
			return
		var raw: String = _hex(24)
		var g: Object = Engine.get_singleton("MazadSign")
		if not g.is_connected("signed", _signed):
			g.connect("signed", _signed)
			g.connect("failed", _failed)
		set_meta("raw", raw)
		g.call("sign", gid, raw.sha256_text())
		return
	super.login(p)


func _signed(token: String) -> void:
	with_id.call_deferred(token, str(get_meta("raw", "")))


# إذا القائمة ما اشتغلت على الجهاز، نرجع لطريقة المتصفح
func _failed(why: String) -> void:
	last_err = why
	if why.contains("cancel"):
		show.call_deferred("ما اخترت حساب. جرّب مرة ثانية أو ادخل من المتصفح")
		return
	_web.call_deferred()


func _web() -> void:
	super.login("google")


func show(note: String = "", _first: bool = false) -> void:
	game.ui.account(note)
