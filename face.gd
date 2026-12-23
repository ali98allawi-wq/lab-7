extends Control
# وجه مرسوم للمنافسين والزباين

var look: Dictionary = {}
var lead: bool = false
var gone: bool = false


func _draw() -> void:
	if look.is_empty():
		return
	var r: float = minf(size.x, size.y) / 2.0
	var c := Vector2(size.x / 2.0, r)
	modulate.a = 0.4 if gone else 1.0
	draw_circle(c, r, Color("ffc93c") if lead else Color("9fdcd2"))
	var k: float = r / 30.0
	var hc := Color(look["hairc"])
	var st: String = look["cover"]
	var cc := Color(look["coverc"]) if str(look["coverc"]) != "" else hc
	draw_circle(c + Vector2(0, 26) * k, 13.0 * k, Color(look["shirt"]))
	if st == "hijab":
		draw_circle(c + Vector2(0, -1) * k, 19.0 * k, cc)
		draw_circle(c + Vector2(0, 12) * k, 13.0 * k, cc)
	elif st == "shemagh":
		draw_rect(Rect2(c + Vector2(-17, -4) * k, Vector2(34, 26) * k), cc)
	elif look["g"] == "f":
		draw_rect(Rect2(c + Vector2(-16, -4) * k, Vector2(32, 24) * k), hc)
	draw_circle(c, 14.0 * k, Color(look["skin"]))
	if str(look["beard"]) == "full" or str(look["beard"]) == "short":
		draw_arc(c, 11.5 * k, 0.35, PI - 0.35, 14, Color(look["beardc"]), 5.0 * k)
	if st == "hijab":
		draw_arc(c, 15.5 * k, PI * 0.95, PI * 2.05, 18, cc, 6.0 * k)
	elif st == "shemagh" or st == "cap":
		draw_arc(c + Vector2(0, -1) * k, 13.0 * k, PI * 1.02, PI * 1.98, 14, cc, 8.0 * k)
	elif str(look["hair"]) != "bald":
		draw_arc(c + Vector2(0, -1) * k, 13.0 * k, PI * 1.05, PI * 1.95, 14, hc, 8.0 * k)
	if st == "shemagh":
		draw_line(c + Vector2(-15, -9) * k, c + Vector2(15, -9) * k, Color("15191c"), 3.0 * k)
	if st == "cap":
		draw_line(c + Vector2(-4, -8) * k, c + Vector2(20, -7) * k, cc, 4.0 * k)
	draw_circle(c + Vector2(-5, 0) * k, 1.9 * k, Color("15191c"))
	draw_circle(c + Vector2(5, 0) * k, 1.9 * k, Color("15191c"))
	if str(look["mus"]) != "none":
		draw_line(c + Vector2(-4, 5) * k, c + Vector2(4, 5) * k, Color(look["musc"]), 2.4 * k)
	draw_arc(c + Vector2(0, 5) * k, 5.0 * k, 0.4, PI - 0.4, 8, Color("5a2a18"), 1.8 * k)
