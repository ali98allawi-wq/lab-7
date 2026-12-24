extends "res://account.gd"
# الحساب بالمدينة الجديدة: نافذته مرسومة بـ ui.gd، وحفظه منفصل عن النسخة 4.0

const GOOGLE_ID := ""
var got: float = 0.0
var last_err: String = ""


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
	game.get_tree().reload_current_scene()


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


func login(p: String) -> void:
	if p == "google" and Engine.has_singleton("MazadSign"):
		prov = p
		var raw: String = _hex(24)
		var g: Object = Engine.get_singleton("MazadSign")
		if not g.is_connected("signed", _signed):
			g.connect("signed", _signed)
			g.connect("failed", _failed)
		set_meta("raw", raw)
		g.call("sign", raw.sha256_text())
		return
	super.login(p)


func _signed(token: String) -> void:
	with_id.call_deferred(token, str(get_meta("raw", "")))


# إذا القائمة ما اشتغلت على الجهاز، نرجع لطريقة المتصفح
func _failed(why: String) -> void:
	last_err = why
	if why.contains("cancel"):
		return
	_web.call_deferred()


func _web() -> void:
	super.login("google")


func show(note: String = "", _first: bool = false) -> void:
	game.ui.account(note)
