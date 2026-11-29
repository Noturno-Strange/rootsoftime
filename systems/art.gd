extends RefCounted

var textures: Dictionary = {}

const PNG_SHEETS := {
	"visitantes": preload("res://assets/visitantes.png"),
	"visitantes_walk": preload("res://assets/visitantes_walk.png"),
	"home_furniture": preload("res://assets/home_furniture.png"),
	"actions_rosa": preload("res://assets/actions_rosa.png"),
	"actions_clara": preload("res://assets/actions_clara.png"),
	"actions_bento": preload("res://assets/actions_bento.png"),
	"actions_davi": preload("res://assets/actions_davi.png"),
	"well_warehouse": preload("res://assets/well_warehouse.png"),
	"herbs": preload("res://assets/herbs.png"),
	"bed": preload("res://assets/bed.png"),
	"pond_pier": preload("res://assets/pond_feather.png"),
	"livestock_extra": preload("res://assets/livestock_extra.png"),
	"craft_extra": preload("res://assets/craft_extra.png"),
	"amazon_props": preload("res://assets/amazon_props.png"),
	"amazon_foods": preload("res://assets/amazon_foods.png"),
	"amazon_shelter": preload("res://assets/amazon_shelter.png")
}

func _init() -> void:
	var defs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/atlas.json"))
	for key: String in defs:
		var d: Array = defs[key]
		var texture := AtlasTexture.new()
		var sheet: String = d[0]
		texture.atlas = PNG_SHEETS[sheet] if PNG_SHEETS.has(sheet) else load("res://assets/%s.webp" % sheet)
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
