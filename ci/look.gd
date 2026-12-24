extends SceneTree
# صور المدينة من فوگ ومن الشارع

var g: Node
var n: int = 0


func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	_run()


func sec(t: float) -> void:
	await create_timer(t).timeout


func shot(t: String) -> void:
	await process_frame
	await process_frame
	n += 1
	root.get_texture().get_image().save_jpg("shots/l%02d_%s.jpg" % [n, t], 0.88)


func air(x: float, y: float, z: float, tx: float, tz: float, t: String) -> void:
	var c := Camera3D.new()
	c.far = 900.0
	c.fov = 50.0
	g.sv.add_child(c)
	c.position = Vector3(x, y, z)
	c.look_at(Vector3(tx, 0, tz), Vector3.UP)
	c.make_current()
	g.env.fog_enabled = false
	for q in g.city.detail_nodes + g.city.cell_nodes:
		q.visibility_range_end = 0.0
	for q in g.hud:
		q.modulate.a = 0.0
	await sec(0.4)
	await shot(t)
	g.env.fog_enabled = true
	for q in g.hud:
		q.modulate.a = 1.0
	c.queue_free()
	g.cam.make_current()
	g.set_quality(g.quality)


func stand(x: float, z: float, h: float, t: String) -> void:
	g.in_car = false
	g.me_x = x
	g.me_z = z
	g.me_h = h
	g.cam_h = h
	await sec(1.2)
	await shot(t)


func _run() -> void:
	await sec(0.2)
	g = current_scene
	while not g.ready_ok:
		await process_frame
	g.made = true
	g._begin()
	g.scene.mute = true
	g.auto_q = false
	g.set_quality(2)
	g.hour = 10.0
	await air(960.0, 150.0, 1000.0, 1040.0, 760.0, "air_river")
	await air(1500.0, 90.0, 1200.0, 1580.0, 1000.0, "air_blocks")
	var p: int = g.city.parks[0]
	var px: float = (p / 100) * 140.0
	var pz: float = (p % 100) * 140.0
	await air(px + 70.0, 70.0, pz + 190.0, px + 70.0, pz + 60.0, "air_park")
	await stand(px + 70.0, pz + 118.0, PI, "park")
	await stand(1300.0, 849.0, PI / 2.0, "street")
	await stand(560.0, 700.0 + 9.0, -PI / 2.0, "street2")
	await stand(7 * 140.0 - 6.0, 5.4 * 140.0, 0.0, "bank")
	await stand(1300.0, 1135.0, PI, "blocks")
	print("LOOK DONE ", n)
	quit()
