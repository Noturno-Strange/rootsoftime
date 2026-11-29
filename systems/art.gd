extends RefCounted

var textures: Dictionary = {}

func _init() -> void:
	var defs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/atlas.json"))
	for key: String in defs:
		var d: Array = defs[key]
		var texture := AtlasTexture.new()
		texture.atlas = preload("res://assets/visitantes.png") if d[0] == "visitantes" else (preload("res://assets/well_warehouse.png") if d[0] == "well_warehouse" else (preload("res://assets/herbs.png") if d[0] == "herbs" else (preload("res://assets/bed.png") if d[0] == "bed" else (preload("res://assets/pond_pier.png") if d[0] == "pond_pier" else (preload("res://assets/livestock_extra.png") if d[0] == "livestock_extra" else (preload("res://assets/craft_extra.png") if d[0] == "craft_extra" else load("res://assets/%s.webp" % d[0])))))))
		texture.region = Rect2(d[1], d[2], d[3], d[4])
		texture.filter_clip = true
		textures[key] = texture

func sprite(key: String, height: float) -> Sprite2D:
	var s := Sprite2D.new()
	paint(s, key, height)
	return s

func paint(s: Sprite2D, key: String, height: float) -> void:
	var tex: Texture2D = textures[key]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	s.scale = Vector2.ONE * height / tex.get_height()

func ground_shadow(width: float, depth: float) -> Sprite2D:
	var shade := Sprite2D.new()
	shade.texture = preload("res://assets/shade.png")
	shade.scale = Vector2(width,depth)/shade.texture.get_size()
	shade.position = Vector2(width*0.07,-depth*0.14)
	return shade
