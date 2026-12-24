extends Node
# على أندرويد حقيقي (محاكي): m4a مغيّر اسمه إلى mp3 لازم ينضاف ويشتغل

var g: Node


func _ready() -> void:
	_run()


func sec(t: float) -> void:
	await get_tree().create_timer(t).timeout


func check(ok: bool, t: String) -> void:
	print("DROID ", "PASS " if ok else "FAIL ", t)


func _run() -> void:
	print("DROID START")
	await sec(1.0)
	while g == null or g.get("ready_ok") != true:
		g = get_tree().current_scene
		await sec(0.3)
	print("DROID OS ", OS.get_name(), " ", Engine.has_singleton("JavaClassWrapper"))
	var f := FileAccess.open("user://song.mp3", FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes("res://tone.bin"))
	f.close()
	g.solo = true
	g._begin()
	await sec(1.0)
	var m: Node = g.music
	check(m.add_file("user://song.mp3"), "add " + m.note)
	check(m.songs.size() == 1 and m.songs[0]["x"] == "m4a" and m.songs[0]["n"].contains("اغنية الفحص"), "name " + str(m.songs))
	m.play(0)
	await sec(2.0)
	var a: float = m.me.get_playback_position()
	check(m.me.playing and a > 0.5 and m.me.length() > 5.0, "plays at %.2f of %.2f" % [a, m.me.length()])
	m.me.set_dull(true, "car")
	check(m.me.eq != null and not m.me.eq_bad, "phone equalizer muffles m4a")
	m.me.seek(4.0)
	await sec(0.6)
	var w: float = 0.0
	while m.me.get_playback_position() < 3.9 and w < 6.0:
		await sec(0.2)
		w += 0.2
	check(m.me.get_playback_position() > 3.9, "seek")
	w = 0.0
	while m.me.get_playback_position() >= 3.5 and w < 12.0:
		await sec(0.2)
		w += 0.2
	check(m.me.playing and m.on and m.me.get_playback_position() < 3.5, "loops to the next song at %.2f" % m.me.get_playback_position())
	m.stop()
	check(not m.me.playing and m.me.j == null, "stop")
	# ملف خربان ما ينضاف وما يطيّح اللعبة
	var b: PackedByteArray = FileAccess.get_file_as_bytes("res://tone.bin").slice(0, 200)
	f = FileAccess.open("user://bad.m4a", FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	check(not m.add_file("user://bad.m4a") and m.songs.size() == 1, "bad file " + m.note)
	# المجسمات الجديدة نزلت واللعبة ترسمها على أندرويد
	check(DirAccess.get_files_at("user://art").size() >= 17, "art files %d" % DirAccess.get_files_at("user://art").size())
	# النهر والبلم: ماي بشادر جديد، لازم ينرسم على أندرويد
	g.set_quality(0)
	g.in_car = false
	g.me_x = g.city.docks[0]["e"].x + 1.0
	g.me_z = g.city.docks[0]["z"]
	g.me_h = PI / 2.0
	g.cam_h = PI / 2.0
	await sec(3.0)
	g.rides._board(false)
	await sec(24.0)
	check(g.rides.on_boat(), "boat")
	print("DROID SHOT 5")
	await sec(8.0)
	g.rides.reset()
	for q in [0, 2]:
		g.set_quality(q)
		g.in_car = true
		g.car_x = 2330.0
		g.car_z = 1407.4
		g.car_h = PI / 2.0
		g.cam_h = g.car_h
		g.yaw = 0.6
		await sec(6.0)
		print("DROID SHOT ", 1 + q / 2, " fps ", Engine.get_frames_per_second())
		await sec(8.0)
	g._toggle_car()
	await sec(6.0)
	check(not g.in_car, "get out")
	print("DROID SHOT 3")
	await sec(8.0)
	g.hotel.pick = 1
	g.hotel._pay(false)
	g.hotel.go_up()
	await sec(5.0)
	check(g.hotel.up == 201, "suite")
	print("DROID SHOT 4")
	await sec(8.0)
	# جديد 3.8 على أندرويد: الوگعة، القفزة، البارك وصور السيارات
	g.hotel.reset() if g.hotel.has_method("reset") else null
	g.me_x = 2482.0
	g.me_z = 1413.8
	g.cam_h = 1.5
	await sec(3.0)
	g._hop()
	check(g.me_node.hop_t >= 0.0, "jump")
	await sec(3.0)
	g.life.hurt(9.0, true, Vector2(1, 0))
	await sec(2.0)
	check(g.me_node.rag != null and g.me_node.rag.bad() < 0.06, "fall")
	await sec(8.0)
	check(g.me_node.rag == null and not g.life.busy(), "stands up")
	g.garage.append(g.trade.new_car("sport", 0.9, 0.9))
	g.park.open()
	await sec(5.0)
	print("DROID SHOT 5B")
	await sec(8.0)
	g.close_now()
	g.maker.open("shop")
	await sec(8.0)
	print("DROID SHOT 6B")
	await sec(8.0)
	g.maker.close()
	print("DROID DONE")
