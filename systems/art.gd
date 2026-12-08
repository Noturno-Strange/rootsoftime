extends RefCounted

var textures: Dictionary = {}
var _soft_dot_tex: ImageTexture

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
	"stations_thermal_props": preload("res://assets/stations_thermal_props.png"),
	"fauna_predators": preload("res://assets/fauna_predators.png"),
	"fauna_game_1": preload("res://assets/fauna_game_1.png"),
	"fauna_game_2": preload("res://assets/fauna_game_2.png"),
	"fauna_arboreal": preload("res://assets/fauna_arboreal.png"),
	"fauna_birds": preload("res://assets/fauna_birds.png"),
	"fauna_aquatic": preload("res://assets/fauna_aquatic.png"),
	"fauna_venomous": preload("res://assets/fauna_venomous.png"),
	"fauna_small": preload("res://assets/fauna_small.png"),
	"fauna_fish_extra": preload("res://assets/fauna_fish_extra.png"),
	"scenery_structures": preload("res://assets/scenery_structures.png"),
	"amazon_fixes": preload("res://assets/amazon_fixes.png")
}

func _init() -> void:
	for key in ["fish_pen", "hanging_vine", "cast_net"]:
		textures[key] = load("res://assets/%s.png" % key)
	# Sprites de fauna adicionados via FLUX.3 (cobra_coral, surucucu)
	textures["cobra_coral_0"] = load("res://flux-images/flux-20261208-023540.jpg")
	textures["cobra_coral_1"] = load("res://flux-images/flux-20261208-023548.jpg")
	textures["surucucu_0"] = load("res://flux-images/flux-20261208-023800.jpg")
	textures["surucucu_1"] = load("res://flux-images/flux-20261208-023814.jpg")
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

func soft_dot_texture() -> ImageTexture:
	if _soft_dot_tex:
		return _soft_dot_tex
	var sz := 16
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2((sz - 1) * 0.5, (sz - 1) * 0.5)
	var rad := sz * 0.48
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x, y).distance_to(center) / rad
			if d < 1.0:
				var a := pow(1.0 - d, 1.8)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_soft_dot_tex = ImageTexture.create_from_image(img)
	return _soft_dot_tex

func ground_shadow(width: float, depth: float) -> Sprite2D:
	var shade := Sprite2D.new()
	shade.texture = preload("res://assets/shade.png")
	shade.scale = Vector2(width * 1.38, depth * 0.88) / shade.texture.get_size()
	shade.position = Vector2(clampf(width * 0.34, 4.0, 22.0), depth * 0.06)
	return shade
