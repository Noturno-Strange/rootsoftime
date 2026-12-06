extends RefCounted

var textures: Dictionary = {}

const PNG_SHEETS := {
	"home_furniture": preload("res://assets/home_furniture.png"),
	"herbs": preload("res://assets/herbs.png"),
	"pond_pier": preload("res://assets/pond_feather.png"),
	"craft_extra": preload("res://assets/craft_extra.png"),
	"amazon_props": preload("res://assets/amazon_props.png"),
	"amazon_foods": preload("res://assets/amazon_foods.png"),
	"amazon_shelter": preload("res://assets/amazon_shelter.png"),
	"amazon_fauna_anim": preload("res://assets/amazon_fauna_anim.png"),
	"amazon_survivors": preload("res://assets/amazon_survivors.png"),
	"amazon_survivors_run": preload("res://assets/amazon_survivors_run.png"),
	"amazon_actions": preload("res://assets/amazon_actions.png"),
	"campfire_painted": preload("res://assets/campfire_painted.png"),
	"campfire_clean": preload("res://assets/campfire_clean.png"),
	"npc_portraits": preload("res://assets/npc_portraits.png"),
	"cuia_agua": preload("res://assets/cuia_agua.png"),
	"amazon_scenery": preload("res://assets/amazon_scenery.png"),
	"cabin_stages": preload("res://assets/cabin_stages.png"),
	"brazilian_culinary": preload("res://assets/brazilian_culinary.png"),
	"amazon_flora_stations": preload("res://assets/amazon_flora_stations.png"),
	"amazon_herbs_icons": preload("res://assets/amazon_herbs_icons.png"),
	"costa_props": preload("res://assets/costa_props.png"),
	"garden_spices_icons": preload("res://assets/garden_spices_icons.png"),
	"utensils_icons": preload("res://assets/utensils_icons.png"),
	"brazilian_ingredients_icons": preload("res://assets/brazilian_ingredients_icons.png"),
	"stations_artisan_props": preload("res://assets/stations_artisan_props.png"),
	"stations_thermal_props": preload("res://assets/stations_thermal_props.png")
}

func _init() -> void:
	for key in ["fish_pen", "hanging_vine", "cast_net"]:
		textures[key] = load("res://assets/%s.png" % key)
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
	shade.scale = Vector2(width * 1.38, depth * 0.88) / shade.texture.get_size()
	shade.position = Vector2(maxf(18.0, width * 0.44), depth * 0.06)
	return shade
