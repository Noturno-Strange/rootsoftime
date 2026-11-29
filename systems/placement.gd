extends RefCounted

const HOME_INDOOR := ["stove","table","tray","pan","mix","bed","diary"]
const HOME_ROOM_ORIGIN := Vector2(3600, 820)
const HOME_ENTRY := Vector2(3600, 778)
const HOME_PORCH := Vector2(353, 398)
const HOME_FLOOR_RECT := Rect2(3195, 612, 810, 188)
const SITES := {
	"well":[Vector2(867,616),"well",115,34], "warehouse":[Vector2(1300,800),"warehouse",187,95],
	"home":[Vector2(365,375),"home",315,170], "mill":[Vector2(765,330),"mill",205,104],
	"school":[Vector2(1245,311),"school",289,181], "stove":[Vector2(3335,668),"stove",104,48],
	"table":[Vector2(3742,756),"table",84,44],
	"tray":[Vector2(3882,766),"shared_table",78,46], "storage":[Vector2(548,442),"chest",56,30], "press":[Vector2(887,358),"press",88,28],
	"wash":[Vector2(591,381),"wash",65,29], "grater":[Vector2(683,397),"grater",66,28],
	"sieve":[Vector2(965,376),"sieve",58,25], "oven":[Vector2(214,461),"clay_oven",106,45],
	"pan":[Vector2(3290,742),"iron_griddle",78,38], "mix":[Vector2(3422,748),"kneading_bench",76,32],
	"bed":[Vector2(3832,678),"bed",110,54],
	"diary":[Vector2(3722,650),"home_diary",52,18],
	"hen":[Vector2(1024,522),"hen",34,8], "cow":[Vector2(1130,787),"cow",73,38],
	"orchard":[Vector2(1200,586),"mango",196,24],
	"compost":[Vector2(358,568),"compost_bin",46,18],
	"builder":[Vector2(936,1278),"board",63,22],
	"tackle":[Vector2(2044,1280),"fishing_rod",38,10]
}
const SPAWN := Vector2(457,674)
const CHILD_HOME := Vector2(353,395)
const CHILD_SCHOOL := Vector2(1245,336)
const WORLD_SIZE := Vector2(2560,2000)
const BOUNDS := Rect2(90,175,2390,1756)
const Farm = preload("res://systems/farm.gd")
var dropped: Dictionary = {}
var fruit_shadows: Dictionary = {}
var herbs_visuals: Dictionary = {}
var herb_shadows: Dictionary = {}
const BOOTHS := ["market","fruit_stall","grain_stall","dairy_stall"]
var residents: Dictionary = {}
var merchants: Dictionary = {}
var shoppers: Array[Node2D] = []
var last_purchase: Array[int] = []
var animals: Dictionary = {}
var animal_baskets: Dictionary = {}
var deed_label := Label.new()
var builder_label := Label.new()
var festival_nodes: Array[Node2D] = []
var teacher: Node2D
var hut_exteriors: Array[Sprite2D] = []
var roofs: Dictionary = {}
var scenery_reservations: Array[Rect2] = []
var road_corridors: Array[Rect2] = []
var doorways: Dictionary = {}
var interiors: Dictionary = {}
var anchors: Dictionary = {}
var visuals: Dictionary = {}
var seed_groups: Array[Node2D] = []
var plants: Array[Sprite2D] = []
var beds: Array[Sprite2D] = []
var plot_bases: Array[Node2D] = []
var plot_obstacles: Array[CollisionShape2D] = []
var soil_layer := Node2D.new()
var display: Node2D
var art: RefCounted

func obstacle(parent: Node2D, half_width: float, depth: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(half_width * 2,depth)
	shape.shape = rect
	shape.position.y = -depth/2
	body.add_child(shape)
	parent.add_child(body)

func place(key: String, pos: Vector2, height: float, solid: float = 0) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	display.add_child(node)
	var tex: Texture2D = art.textures[key]
	var sprite_width := height*tex.get_width()/tex.get_height()
	if key == "home":
		var foundation := Sprite2D.new()
		foundation.texture = preload("res://assets/home_contact.png")
		foundation.centered = false
		foundation.offset = Vector2(-tex.get_width()*0.5-16,-tex.get_height()-16)
		foundation.scale = Vector2.ONE * height / tex.get_height()
		node.add_child(foundation)
	elif art.textures.has(key+"_contact"):
		var shade: Sprite2D = art.sprite(key+"_contact",height*0.5)
		shade.position = pos + Vector2(height*0.03,height*0.14)
		soil_layer.add_child(shade)
	elif key != "fishing_rod":
		node.add_child(art.ground_shadow(sprite_width*0.98,maxf(8,height*0.25)))
	var illustration: Sprite2D = art.sprite(key,height)
	node.add_child(illustration)
	if key == "village_hut":
		hut_exteriors.append(illustration)
	if solid > 0:
		var depth := 116.0 if key == "warehouse" else minf(65,height*0.25)
		obstacle(node,solid,depth)
	return node

func building(key: String, d: Array) -> Node2D:
	var center: Vector2 = d[0]
	var width := float(d[3])*2
	var inside := Node2D.new()
	inside.position = center-Vector2(0,135)
	display.add_child(inside)
	if key == "home":
		var skybox := Polygon2D.new()
		skybox.color = Color("#18130f")
		skybox.z_index = -2
		skybox.polygon = PackedVector2Array([Vector2(2800, 100), Vector2(4400, 100), Vector2(4400, 1300), Vector2(2800, 1300)])
		soil_layer.add_child(skybox)
		inside.position = HOME_ROOM_ORIGIN
		inside.z_index = -1
		var room: Sprite2D = art.sprite("house_room", 400)
		inside.add_child(room)
		var mat := Polygon2D.new()
		mat.color = Color("#8f4b32")
		mat.position = Vector2(0, -14)
		mat.polygon = PackedVector2Array([Vector2(-32, -8), Vector2(32, -8), Vector2(32, 8), Vector2(-32, 8)])
		inside.add_child(mat)
		for piece: Array in [
			[Vector2(3600, 618), 310.0, 24.0],   # Rodapé da parede do fundo
			[Vector2(3627, 636), 82.0, 18.0],    # Base do armário pintado
			[Vector2(3395, 810), 175.0, 12.0],
			[Vector2(3805, 810), 175.0, 12.0],
			[Vector2(3600, 824), 42.0, 10.0]]:
			var wall := Node2D.new()
			wall.position = piece[0]
			display.add_child(wall)
			obstacle(wall, piece[1], piece[2])
		for side_poly: PackedVector2Array in [
			PackedVector2Array([Vector2(3100, 580), Vector2(3304, 580), Vector2(3304, 612), Vector2(3192, 830), Vector2(3100, 830)]),
			PackedVector2Array([Vector2(3893, 580), Vector2(4100, 580), Vector2(4100, 830), Vector2(4007, 830), Vector2(3893, 612)])]:
			var sbody := StaticBody2D.new()
			var scol := CollisionPolygon2D.new()
			scol.polygon = side_poly
			sbody.add_child(scol)
			display.add_child(sbody)
		inside.visible = true
	else:
		var room: Sprite2D = art.sprite("school_room", width*0.66)
		room.position.y = 135
		inside.add_child(room)
	var extent := width/2-14
	var door := -width*0.14 if key == "school" else -width*0.035
	doorways[key] = door
	var opening := 27.0
	var left := door-opening+extent
	var right := extent-door-opening
	var walls := [[Vector2(0,-65),extent,14 if key == "school" else 68],[Vector2(-extent+5,0),5,66],[Vector2(extent-5,0),5,66],
		[Vector2(-extent+left/2,0),left/2,12],[Vector2(extent-right/2,0),right/2,12]]
	for piece: Array in walls:
		var wall := Node2D.new()
		wall.position = center + piece[0]
		display.add_child(wall)
		obstacle(wall,piece[1],piece[2])
	var front := place(key,center,d[2])
	roofs[key] = front
	interiors[key] = inside
	return front

func inside_building(key: String, viewer: Vector2) -> bool:
	if key == "home":
		return HOME_FLOOR_RECT.has_point(viewer)
	var relative: Vector2 = viewer - SITES[key][0]
	var doorway := absf(relative.x-float(doorways[key])) < 27 and relative.y <= 10
	return absf(relative.x) < float(SITES[key][3])-14 and relative.y >= -67 and (relative.y < -7 or doorway)

func reveal_rooms(viewer: Vector2, delta: float) -> void:
	for hut in hut_exteriors:
		var local_feet := viewer - hut.global_position
		var size := hut.texture.get_size()*hut.scale
		var covered := local_feet.y <= 0 and local_feet.y >= -size.y and absf(local_feet.x) < size.x*0.47
		hut.self_modulate.a = move_toward(hut.self_modulate.a,0.32 if covered else 1.0,delta*5)
	for key: String in roofs:
		var inside := inside_building(key,viewer)
		var relative: Vector2 = viewer - SITES[key][0]
		var texture: Texture2D = art.textures[key]
		var height: float = SITES[key][2]
		var half_width := height * texture.get_width() / texture.get_height() * 0.5
		var behind := relative.y <= 0 and relative.y >= -height and absf(relative.x) <= half_width+9
		var roof: Node2D = roofs[key]
		var opacity := 0.0 if (inside and key == "school") else (0.4 if behind else 1.0)
		roof.modulate.a = move_toward(roof.modulate.a,opacity,delta*5)
		if key == "school": interiors[key].visible = inside
		else: interiors[key].visible = inside
	teacher.visible = interiors.school.visible
	for key: String in HOME_INDOOR:
		if visuals.has(key): visuals[key].visible = true

func build(root: Node2D, atlas: RefCounted) -> void:
	art = atlas
	var ground := Sprite2D.new()
	ground.texture = preload("res://assets/ground.webp")
	ground.centered = false
	ground.scale = Vector2(1536,1024)/ground.texture.get_size()
	root.add_child(ground)
	var clearing := Sprite2D.new()
	clearing.texture = preload("res://assets/clearing.webp")
	clearing.centered = false
	clearing.position.x = 1408
	clearing.scale = Vector2(1152,1024)/clearing.texture.get_size()
	var clear_mat := ShaderMaterial.new()
	clear_mat.shader = preload("res://systems/terrain_blend.gdshader")
	clear_mat.set_shader_parameter("fade_left", 0.115)
	clearing.material = clear_mat
	root.add_child(clearing)
	var south := Sprite2D.new()
	south.texture = preload("res://assets/baixada.webp")
	south.centered = false
	south.position.y = 896
	south.scale = Vector2(2560,1104)/south.texture.get_size()
	var south_mat := ShaderMaterial.new()
	south_mat.shader = preload("res://systems/terrain_blend.gdshader")
	south_mat.set_shader_parameter("fade_top", 0.102)
	south_mat.set_shader_parameter("force_opaque_after_top", 0.113)
	south.material = south_mat
	root.add_child(south)
	var lane := Polygon2D.new()
	lane.position = Vector2(980,330)
	lane.polygon = PackedVector2Array([Vector2.ZERO,Vector2(740,0),Vector2(740,740),Vector2(0,740)])
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://systems/lane.gdshader")
	paint.set_shader_parameter("earth",ground.texture)
	lane.material = paint
	root.add_child(lane)
	root.add_child(soil_layer)
	var worked_ground := Sprite2D.new()
	worked_ground.texture = preload("res://assets/garden_ground.webp")
	worked_ground.centered = false
	worked_ground.position = Vector2(390,598)
	worked_ground.scale = Vector2.ONE*0.5
	soil_layer.add_child(worked_ground)
	display = Node2D.new()
	display.y_sort_enabled = true
	root.add_child(display)
	# Reservas de estradas, praça central, feira e áreas de trabalho para evitar árvores no caminho.
	road_corridors = [
		Rect2(140, 290, 960, 620),    # Praça central, cozinha, horta e moinho
		Rect2(960, 260, 440, 260),    # Trilha da escola
		Rect2(940, 740, 560, 560),    # Estrada sul até a feira
		Rect2(1040, 1140, 860, 230),  # Feira comunitária
		Rect2(160, 1460, 2240, 190),  # Estrada leste-oeste da baixada
		Rect2(300, 1270, 920, 270),   # Terra da família e expansão
		Rect2(300, 1680, 1620, 250),  # Vinhedo, jabuticabal e cafezal
		Rect2(1460, 320, 1020, 520),  # Pomar e aldeia
		Rect2(1940, 1080, 480, 340),  # Açude e píer de pesca
		Rect2(40, 760, 260, 180)      # Saída oeste
	]
	for key: String in SITES:
		var d: Array = SITES[key]
		if key in ["home","school"]:
			visuals[key] = building(key,d)
		else:
			visuals[key] = place(d[1],d[0],d[2],d[3])
		anchors[key] = d[0] + Vector2(doorways.get(key,0),12)
		var tex: Texture2D = art.textures[d[1]]
		var size := tex.get_size()*float(d[2])/tex.get_height()
		scenery_reservations.append(Rect2(d[0]-Vector2(size.x/2,size.y),size).grow(5))
	teacher = Node2D.new()
	teacher.position = SITES.school[0] + Vector2(77,-45)
	display.add_child(teacher)
	teacher.add_child(art.ground_shadow(32,10))
	teacher.add_child(art.sprite("teacher",88))
	obstacle(teacher,8,7)
	teacher.visible = false
	anchors["teacher"] = teacher.position + Vector2(0,13)
	for detail: Array in [
		["geranium",Vector2(185,442),34,11], ["geranium",Vector2(1310,323),29,9],
		["granite",Vector2(796,707),39,15], ["granite",Vector2(144,805),57,22],
		["geranium",Vector2(1060,726),32,10],
		["granite",Vector2(1318,564),48,19], ["geranium",Vector2(1380,804),38,12]]:
		place(detail[0],detail[1],detail[2],detail[3])
	fenceline(Vector2(423,783),3)
	fenceline(Vector2(1088,363),2)
	for i in range(Farm.PLOTS_TOTAL):
		var pos := Vector2(460 + (i%4)*90,646 + floori(i/4.0)*83)
		if i >= 8 and i < 12: pos = Vector2(420+(i-8)*90,1358)
		elif i >= 12 and i < 16: pos = Vector2(870+(i-12)*82,1362)
		elif i >= 16: pos = Vector2(870+(i-16)*82,1446)
		anchors["plot%d" % i] = pos
		var base := Node2D.new()
		base.position = pos
		display.add_child(base)
		plot_bases.append(base)
		var bed: Sprite2D = art.sprite("dry_bed",36)
		bed.position = pos + Vector2(0,5)
		soil_layer.add_child(bed)
		obstacle(base,32,24)
		var col_shape := base.get_child(base.get_child_count()-1).get_child(0) as CollisionShape2D
		plot_obstacles.append(col_shape)
		var seeds := Node2D.new()
		seeds.name = "Seeds"
		base.add_child(seeds)
		seed_groups.append(seeds)
		for j in 6:
			var grain := Polygon2D.new()
			grain.polygon = PackedVector2Array([Vector2(-2,0),Vector2(0,-1.5),Vector2(2,0),Vector2(0,1)])
			grain.color = Color("#edc378")
			grain.position = Vector2(-20+(j%3)*18,-9-(j/3)*9)
			seeds.add_child(grain)
		beds.append(bed)
		var plant: Sprite2D = art.sprite("seedling",16)
		plant.position.y = -9
		base.add_child(plant)
		plants.append(plant)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1942
	# Mata norte e bordas laterais organizadas fora das estradas e sulcos arados.
	for i in range(18):
		var pos := Vector2(110+i*92+rng.randf_range(-16,16),rng.randf_range(148,208))
		plant_tree("banana" if i%3==0 else "mango",pos,rng.randf_range(148,215),18)
	for i in range(4):
		plant_tree("mango" if i%2==0 else "banana",Vector2(74+rng.randf_range(-12,12),280+i*145),rng.randf_range(145,190),15)
	for i in range(7):
		plant_tree("mango" if i%2==0 else "banana",Vector2(2490+rng.randf_range(-14,14),280+i*125),rng.randf_range(140,195),15)
	# Bosques apenas nas margens gramadas ao leste, longe de descampados e sulcos arados.
	for pos in [Vector2(2040,940),Vector2(2180,1020),Vector2(2360,1090),Vector2(2310,1740),Vector2(2420,1830)]:
		plant_tree("banana" if int(pos.x)%2==0 else "mango",pos,rng.randf_range(130,168),14)

	build_orchard()
	build_fair()

func fenceline(start: Vector2, spans: int) -> void:
	var fence := preload("res://systems/fenceline.gd").new()
	fence.position = start
	fence.spans = spans
	fence.seed_value = int(start.x)
	display.add_child(fence)

func build_fair() -> void:
	for site: Array in [
		["market","food_booth",Vector2(1150,1245),3,["angu","bread","beiju"]],
		["fruit_stall","fruit_booth",Vector2(1345,1198),0,["pequi_fruit","lime_fruit","acerola_fruit"]],
		["grain_stall","grain_booth",Vector2(1542,1206),1,["ear","flour","roots"]],
		["dairy_stall","dairy_booth",Vector2(1735,1248),2,["milk","eggs","milk"]]]:
		var key: String = site[0]
		var stand := preload("res://systems/market_booth.gd").new()
		stand.position = site[2]
		display.add_child(stand)
		stand.setup(art,site[1],site[4])
		obstacle(stand,45,23)
		var seller := CharacterBody2D.new()
		seller.name = Farm.STALL_NAMES[key].get_slice(" · ",0)
		seller.position = stand.position+Vector2(72,4)
		display.add_child(seller)
		seller.add_child(art.ground_shadow(28,8))
		var figure: Sprite2D = art.sprite(key+"_seller",88)
		figure.name = "Figure"
		seller.add_child(figure)
		merchants[key] = seller
		visuals[key] = seller
		anchors[key] = seller.position+Vector2(0,9)
	visuals.homestead = place("board",Vector2(805,1314),63,22)
	anchors.homestead = visuals.homestead.position+Vector2(0,18)
	deed_label.position = Vector2(-27,-55)
	deed_label.size = Vector2(54,30)
	deed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	deed_label.add_theme_font_size_override("font_size",8)
	deed_label.add_theme_color_override("font_color",Color("#ffebbb"))
	visuals.homestead.add_child(deed_label)
	anchors.builder = visuals.builder.position + Vector2(0, 18)
	builder_label.position = Vector2(-27,-55)
	builder_label.size = Vector2(54,30)
	builder_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	builder_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	builder_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	builder_label.add_theme_font_size_override("font_size",8)
	builder_label.add_theme_color_override("font_color",Color("#ffebbb"))
	visuals.builder.add_child(builder_label)
	# Açude de pesca ao sudeste com píer acessível.
	var pond: Sprite2D = art.sprite("pond_pier", 225)
	pond.position = Vector2(2180, 1370)
	soil_layer.add_child(pond)
	var pond_water := Node2D.new()
	pond_water.position = Vector2(2265, 1285)
	display.add_child(pond_water)
	obstacle(pond_water, 64, 52)
	var pier_node := Node2D.new()
	pier_node.position = Vector2(2132, 1262)
	display.add_child(pier_node)
	visuals["pier"] = pier_node
	anchors["pier"] = pier_node.position
	# Bandeirinhas de festival enquadrando a praça e a feira sem obstruir caminhos.
	for fpos: Vector2 in [Vector2(495, 412), Vector2(915, 425), Vector2(1140, 1138), Vector2(1745, 1138)]:
		var flag := place("festival_bunting", fpos, 64, 8)
		flag.visible = false
		festival_nodes.append(flag)
	place("coop",Vector2(592,1472),92,38)
	for site: Array in [
		["farm_cat",Vector2(792,1465),30], ["farm_hen",Vector2(635,1508),34], ["farm_pig",Vector2(405,1502),44],
		["farm_duck",Vector2(512,1472),30], ["farm_goat",Vector2(482,1528),48], ["farm_sheep",Vector2(716,1522),46]]:
		var key: String = site[0]
		animals[key] = place(key,site[1],site[2])
		anchors[key] = site[1]+Vector2(0,12)
		animal_baskets[key] = place("basket",site[1]+Vector2(-24,0),18)
	fenceline(Vector2(335,1566),4)
	fenceline(Vector2(642,1566),5)
	# Bosques cultivados nas áreas gramadas fora da estrada central.
	for row: Array in [["vinhedo","vine",Vector2(360,1740),85,32],["jabuticabal","jabuti_tree",Vector2(855,1745),144,13],["cafezal","coffee_bush",Vector2(1465,1752),86,16]]:
		var origin: Vector2 = row[2]
		for i in 6:
			var foot := origin+Vector2((i%3)*132+(i/3)*26+10*sin(i*1.7),(i/3)*120+11*cos(i*2.3))
			var node := place(row[1],foot,row[3]*(0.94+0.09*sin(i*1.9+origin.x)),row[4])
			var spr := node.get_child(node.get_child_count()-1) as Sprite2D
			if spr and i % 2 == 1: spr.flip_h = true
			var key: String = row[0] if i == 0 else "%s/%d" % [row[0],i]
			anchors[key] = foot+Vector2(0,18)
	for x in [1030,1840]: place("geranium",Vector2(x,1260),38,10)
	for i in 5:
		var actor := preload("res://systems/actor.gd").new()
		display.add_child(actor)
		actor.setup(art)
		actor.appearance = i%4
		actor.set_villager_style(i)
		shoppers.append(actor)
		last_purchase.append(-1)

func update_fair(farm: RefCounted, dt: float, viewer: Vector2, sound: RefCounted) -> void:
	var m_idx := 0
	for key: String in merchants:
		var seller: Node2D = merchants[key]
		var figure := seller.get_node("Figure") as Sprite2D
		figure.position.y = sin(farm.state.time * 2.2 + m_idx * 1.4) * 1.1
		m_idx += 1
	var care_map: Dictionary = farm.state.get("animal_care", {})
	for key: String in animals:
		var animal: Node2D = animals[key]
		animal.visible = farm.state.stock.has(key)
		if animal_baskets.has(key): animal_baskets[key].visible = animal.visible
		if animal.visible:
			var elapsed: float = farm.state.time + float(Farm.ALL_STOCK_PRICE[key])
			var pace := sin(elapsed*0.5)
			var portrait := animal.get_child(1) as Sprite2D
			portrait.flip_h = cos(elapsed*0.5) < 0.0
			var is_sick := bool(care_map.get(key, {}).get("sick", false))
			portrait.modulate = Color("#9fb6cc") if is_sick else Color.WHITE
			animal.position = anchors[key]-Vector2(0,12) + Vector2((2.0 if is_sick else 8.0)*pace, 1.2*absf(sin(elapsed*3)))
	for i in shoppers.size():
		# Compartilhado pelo relógio da vila. Há tempo para chegar, comprar e sair pela frente.
		var clock: float = farm.state.time+i*9.7
		var leg := floori(clock/9.0)%6
		var sequence := [0,1,2,3,2,1]
		var start: Vector2 = anchors[BOOTHS[sequence[leg]]]
		var end: Vector2 = anchors[BOOTHS[sequence[(leg+1)%6]]]
		var phase := fmod(clock,9.0)
		var t := clampf((phase-2.5)/6.5,0,1)
		var offset := Vector2((i-2)*9,16+sin(t*PI)*(32+i*6))
		var shopper = shoppers[i]
		var pos := start.lerp(end,t)+offset
		var motion := (pos-Vector2(shopper.position))/maxf(dt,0.001)
		shopper.position = pos
		var purchase := floori(clock/9.0)
		if phase >= 1.1 and last_purchase[i] != purchase:
			if last_purchase[i] >= 0 and phase < 1.6 and pos.distance_to(viewer) < 290:
				sound.play(display,pos,"coin",-23)
			last_purchase[i] = purchase
		var items := ["Angu","Manga","Milho","Ovos"]
		shopper.pose(motion.limit_length(70),dt,items[sequence[leg]] if phase>1.1 else "")


func build_orchard() -> void:
	for site: Array in [
		["pequi_tree",Vector2(1572,467),204,20], ["lime_tree",Vector2(1785,400),157,17],
		["acerola_tree",Vector2(1822,668),134,14],
		["village_hut",Vector2(2115,350),173,78], ["village_hut",Vector2(2382,419),187,86],
		["village_hut",Vector2(2268,722),155,68]]:
		place(site[0],site[1],site[2],site[3])
	for site: Array in [
		["gardener",Vector2(1992,452)], ["weaver",Vector2(2104,559)],
		["cook",Vector2(2222,669)], ["healer",Vector2(2342,481)]]:
		var key: String = site[0]
		visuals[key] = place(key,site[1],88,10)
		for child: Node in visuals[key].get_children():
			if child is Sprite2D and child.texture == art.textures[key]: residents[key] = child
		anchors[key] = site[1]+Vector2(0,14)
	var spots := {"pequi_drop":Vector2(1614,489),"lime_drop":Vector2(1821,422),"acerola_drop":Vector2(1857,688)}
	for key: String in spots:
		var shade: Sprite2D = art.ground_shadow(18,7)
		shade.position = spots[key]-Vector2(0,2)
		soil_layer.add_child(shade)
		fruit_shadows[key] = shade
		var fruit: Sprite2D = art.sprite(key,12 if key == "acerola_drop" else 15)
		fruit.modulate = Color("#e5d5ba")
		display.add_child(fruit)
		dropped[key] = fruit
		anchors[key] = spots[key]
	var herb_spots := {"herb_cidreira":Vector2(2190,472),"herb_camomila":Vector2(2362,565),"herb_alecrim":Vector2(1940,632)}
	for key: String in herb_spots:
		var shade: Sprite2D = art.ground_shadow(16,6)
		shade.position = herb_spots[key] - Vector2(0,2)
		soil_layer.add_child(shade)
		herb_shadows[key] = shade
		var herb: Sprite2D = art.sprite(key, 30)
		herb.position = herb_spots[key]
		display.add_child(herb)
		herbs_visuals[key] = herb
		anchors[key] = herb_spots[key]
	for i in 10:
		plant_tree("mango" if i%2 else "banana",Vector2(1515+i*99,142+13*sin(i)),147+8*(i%4),15)

func update_fruits(farm: RefCounted) -> void:
	for key: String in dropped:
		var remaining: float = farm.state.fallen[key]-farm.state.time
		var fruit: Node2D = dropped[key]
		fruit.visible = remaining < 0.45
		fruit_shadows[key].visible = fruit.visible
		var t := clampf(remaining/0.45,0.0,1.0)
		fruit.position = anchors[key] - Vector2(21*t,62*t*(2.0-t))
	for key: String in herbs_visuals:
		var ready: bool = farm.state.time >= float(farm.state.herbs.get(key, 0.0))
		herbs_visuals[key].visible = ready
		herb_shadows[key].visible = ready

func plant_tree(key: String, pos: Vector2, height: float, trunk: float) -> void:
	var tex: Texture2D = art.textures[key]
	var size := tex.get_size()*height/tex.get_height()
	var canopy := Rect2(pos-Vector2(size.x/2,size.y),size)
	var foot := Rect2(pos-Vector2(trunk*1.6,trunk*1.4),Vector2(trunk*3.2,trunk*2.2))
	for reserved in scenery_reservations:
		if canopy.intersects(reserved): return
	for corridor in road_corridors:
		if foot.intersects(corridor): return
	place(key,pos,height,trunk)

func nearest(pos: Vector2) -> String:
	var best := 68.0
	var target := ""
	for key: String in anchors:
		if key == "teacher" and not inside_building("school",pos): continue
		if key in HOME_INDOOR and not inside_building("home",pos): continue
		var dist := pos.distance_to(anchors[key])
		if (dropped.has(key) or herbs_visuals.has(key)) and dist > 38: continue
		if dist < best:
			best = dist
			target = key
	return target

func refresh(farm: RefCounted) -> void:
	var tier := int(farm.state.land_tier)
	deed_label.text = ["TERRA À VENDA", "TERRA · NV. 1", "LAVOURA · NV. 2", "HORTA COMPLETA"][clampi(tier, 0, 3)]
	var binfo: Dictionary = farm.builder_target_info()
	builder_label.text = "OBRAS CONCLUÍDAS" if binfo.is_empty() else "OBRAS · %d M" % int(binfo.cost)
	var is_fest: bool = preload("res://systems/weather.gd").festival_name(farm.state.time) != ""
	for fnode: Node2D in festival_nodes:
		fnode.visible = is_fest
	for i in range(plants.size()):
		var unlocked: bool = farm.plot_unlocked(i)
		plot_bases[i].visible = unlocked
		beds[i].visible = unlocked
		plot_obstacles[i].disabled = not unlocked
		if not unlocked: continue
		var p: Dictionary = farm.state.plots[i]
		var stage := int(p.stage)
		plants[i].visible = stage >= 2
		var surface: String = ["dry_bed","tilled_bed","tilled_bed","wet_bed","tilled_bed"][stage]
		var variation := (i + i/4) % 4
		beds[i].texture = art.textures[surface + (str(variation) if variation > 0 else "")]
		seed_groups[i].visible = stage == 2
		if stage < 2: continue
		var key: String = ["corn","cassava","rice","bean"][int(p.crop)]
		var height := 51.0
		if stage == 2: height = 12
		if stage == 3: height = 29
		if p.crop != 0 and stage < 4: key = ["seedling","rootbud","ricebud","beanbud"][int(p.crop)]
		if p.crop == 0 and stage < 4: key = "young" if stage == 3 else "seedling"
		art.paint(plants[i],key,height)

func face_speaker(key: String, where: Vector2) -> void:
	if residents.has(key):
		var portrait: Sprite2D = residents[key]
		portrait.flip_h = where.x < portrait.global_position.x
	elif merchants.has(key):
		var seller: Node2D = merchants[key]
		var figure := seller.get_node("Figure") as Sprite2D
		figure.flip_h = where.x < seller.position.x
