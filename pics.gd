extends RefCounted
# صور القوائم: لقطات من اللعبة نفسها بملف واحد، كل صورة 240×150

const L := ["me", "garage", "bag", "tasks", "work", "auction", "trade", "race", "map", "q0", "q1", "q2"]
static var all: Texture2D


static func tex(n: String) -> Texture2D:
	var i: int = L.find(n)
	if i < 0:
		return null
	if all == null:
		var b: PackedByteArray = FileAccess.get_file_as_bytes("res://tiles.img")
		var im := Image.new()
		if b.size() < 100 or im.load_webp_from_buffer(b) != OK:
			return null
		all = ImageTexture.create_from_image(im)
	var a := AtlasTexture.new()
	a.atlas = all
	a.region = Rect2((i % 4) * 240, floorf(i / 4.0) * 150, 240, 150)
	return a
