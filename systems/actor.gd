extends CharacterBody2D
const MALE_RIM := [Vector2(10.86,-51.89), Vector2(2.80,-51.24), Vector2(6.17,-50.86), Vector2(10.10,-51.98)]
const FEMALE_RIM := [Vector2(12.28,-51.68), Vector2(4.30,-50.11), Vector2(6.73,-50.11), Vector2(9.16,-50.49)]
var art: RefCounted
var figure: Sprite2D
var cargo: Sprite2D
var tool_prop: Sprite2D
var basket_opening := Polygon2D.new()
var step := 0.0
var last_dir := Vector2.DOWN
var child := false
var appearance := 0
var kid_index := 0
var eating := false
var activity := ""
var action_time := 0.0
var action_duration := 0.68
var held := ""
var facing_key := ""
var npc_sprite_key := ""

func set_villager_style(style_idx: int) -> void:
	var shifts := [0.22, 0.41, 0.62, 0.78, 0.33]
	var tints := [Color("#d9e6ff"), Color("#ffe0c8"), Color("#e2f0cb"), Color("#f2d8eb"), Color("#fff0c2")]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://systems/villager_tint.gdshader")
	mat.set_shader_parameter("hue_shift", shifts[posmod(style_idx, shifts.size())])
	var c: Color = tints[posmod(style_idx, tints.size())]
	mat.set_shader_parameter("tint_a", Vector3(c.r, c.g, c.b))
	figure.material = mat

func setup(atlas: RefCounted, little: bool = false) -> void:
	art = atlas
	child = little
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8 if little else 11
	shape.shape = circle
	add_child(shape)
	add_child(atlas.ground_shadow(27 if little else 38,9 if little else 13))
	figure = atlas.sprite("child" if little else "farmer", 66 if little else 92)
	add_child(figure)
	cargo = atlas.sprite("basket",22)
	cargo.visible = false
	cargo.position = Vector2(11,-15)
	basket_opening.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(basket_opening)
	basket_opening.add_child(cargo)
	tool_prop = atlas.sprite("hoe",28)
	tool_prop.visible = false
	add_child(tool_prop)

func pose(motion: Vector2, delta: float, item: String) -> void:
	var female := appearance == 1 or appearance == 3
	var moving := motion.length() > 5
	if moving:
		last_dir = motion.normalized()
		step += delta * motion.length() * 0.055
	if not npc_sprite_key.is_empty():
		var npc_h := 90.0
		if facing_key != npc_sprite_key:
			art.paint(figure, npc_sprite_key, npc_h)
			facing_key = npc_sprite_key
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://systems/walk_gait.gdshader")
			var atex := figure.texture as AtlasTexture
			if atex and atex.atlas:
				var asz := atex.atlas.get_size()
				var reg := atex.region
				mat.set_shader_parameter("region_uv", Vector4(reg.position.x / asz.x, reg.position.y / asz.y, reg.size.x / asz.x, reg.size.y / asz.y))
			figure.material = mat
		var smat := figure.material as ShaderMaterial
		if smat:
			smat.set_shader_parameter("walk_phase", step * 2.2)
			smat.set_shader_parameter("walk_amp", 1.0 if moving else 0.0)
		figure.flip_h = last_dir.x < -0.12
		figure.position.y = -absf(sin(step * 1.1)) * 2.2 if moving else 0.0
		figure.rotation = sin(step * 1.1) * 0.025 if moving else 0.0
		tool_prop.visible = false
		cargo.visible = false
		return
	var key := "child" if child else "farmer"
	if child and moving: key = "lia"+str(int(step)%4)
	if child and eating: key = "eat"+str(int(Time.get_ticks_msec()/280.0)%4)
	if not child and (moving or last_dir.y < -0.35):
		key = ("back" if last_dir.y < -0.35 else "step") + str(int(step)%4 if moving else 1)
	var height := 66.0 if child else 92.0
	if female: key = "woman"+str(int(step)%4 if moving else 1)
	var acting := action_time > 0 and not child
	var act_t := 0.0
	var act_frame := 0
	var uses_native_action_sheet := false
	if acting:
		action_time = maxf(0,action_time-delta)
		var total_dur := maxf(action_duration, 0.2)
		act_t = clampf((total_dur-action_time)/total_dur,0.0,1.0)
		act_frame = clampi(int(act_t*4.0),0,3)
		if appearance == 0 and activity in ["hoe","fish","pour","pick","harvest","seed","fertilize"]:
			if activity == "hoe":
				key = "bento_hoe" + str(act_frame)
				height = 96.0
				uses_native_action_sheet = true
			elif activity == "fish":
				key = "bento_fish" + str(act_frame)
				height = 98.0
				uses_native_action_sheet = true
			else:
				var sheet_act := "pour" if activity == "pour" else "pick"
				key = sheet_act + str(act_frame)
				uses_native_action_sheet = activity in ["pour","pick"]
		elif appearance == 3 and activity in ["hoe","fish"]:
			key = ("rosa_hoe" if activity == "hoe" else "rosa_fish") + str(act_frame)
			height = 96.0 if activity == "hoe" else 98.0
			uses_native_action_sheet = true
		if not uses_native_action_sheet:
			if activity in ["pick","seed","harvest","fertilize"]:
				height *= [1.0,0.88,0.78,0.95][act_frame]
			elif activity == "hoe":
				height *= [1.0,0.96,0.90,0.97][act_frame]
			elif activity == "fish":
				height *= [1.0,1.02,0.98,1.0][act_frame]
			elif activity == "cook":
				height *= [1.0,0.97,0.99,0.96][act_frame]
	if child:
		key = "kid%d%d" % [kid_index,int(step)%4 if moving else 1]
		if eating and kid_index == 0: key = "eat"+str(int(Time.get_ticks_msec()/280.0)%4)
		if eating and kid_index == 0: height = 51
	elif item != "" and not acting:
		key = ("load_f" if female else "load_m")+str(int(step)%4 if moving else 1)
	if not child and appearance >= 2 and not uses_native_action_sheet:
		var prefix := "rosa" if appearance == 3 else "davi"
		if item != "" and not acting: prefix += "_load"
		key = prefix + str(int(step)%4 if moving else 0)
	if facing_key != key or not is_equal_approx(figure.scale.y * figure.texture.get_height(),height):
		art.paint(figure,key,height)
		facing_key = key
	figure.flip_h = last_dir.x < -0.12
	var dir_sign := -1.0 if figure.flip_h else 1.0
	figure.position.y = -absf(sin(step))*1.4 if moving else 0.0
	if acting and not uses_native_action_sheet:
		var lean_amp := 0.14 if activity == "hoe" else (0.08 if activity in ["pour","fertilize","fish"] else (0.05 if activity == "cook" else 0.07))
		var lean := sin(act_t * PI) * lean_amp
		if activity == "fish": lean = lerpf(-0.08, 0.08, act_t)
		elif activity == "cook": lean = sin(act_t * TAU * 1.5) * 0.05
		figure.rotation = dir_sign * lean
	else:
		figure.rotation = 0.0
	var show_prop := acting and not uses_native_action_sheet
	if show_prop:
		var prop_key: String = {
			"hoe":"hoe", "seed":"seedling", "pour":"can", "fertilize":"soil",
			"harvest":"basket", "fish":"fishing_rod", "cook":"meal", "pick":"basket"
		}.get(activity, "basket")
		var prop_h := 44.0 if prop_key == "fishing_rod" else (34.0 if prop_key == "hoe" else (24.0 if prop_key == "can" else (18.0 if prop_key in ["seedling","soil"] else 22.0)))
		art.paint(tool_prop, prop_key, prop_h)
		tool_prop.centered = true
		tool_prop.offset = Vector2.ZERO
		tool_prop.flip_h = figure.flip_h
		var swing := 0.0
		var hand_off := Vector2(18.0 * dir_sign, -40.0)
		match activity:
			"hoe":
				swing = lerpf(-0.65, 0.55, sin(act_t * PI)) * dir_sign
				hand_off = Vector2(22.0 * dir_sign, -46.0 + 18.0 * sin(act_t * PI))
			"pour":
				swing = lerpf(0.05, 0.48, sin(act_t * PI)) * dir_sign
				hand_off = Vector2(20.0 * dir_sign, -42.0 + 4.0 * sin(act_t * PI))
			"seed":
				swing = lerpf(-0.35, 0.45, act_t) * dir_sign
				hand_off = Vector2((16.0 + 10.0 * act_t) * dir_sign, -38.0 + 10.0 * sin(act_t * PI))
			"fertilize":
				swing = lerpf(-0.35, 0.35, sin(act_t * TAU)) * dir_sign
				hand_off = Vector2((18.0 + 6.0 * sin(act_t * PI)) * dir_sign, -38.0 + 8.0 * act_t)
			"fish":
				swing = lerpf(-0.45, -0.15, act_t) * dir_sign
				hand_off = Vector2(26.0 * dir_sign, -50.0 + 4.0 * sin(act_t * PI))
			"cook":
				swing = sin(act_t * TAU * 2.0) * 0.25 * dir_sign
				hand_off = Vector2((18.0 + 4.0 * cos(act_t * TAU * 2.0)) * dir_sign, -40.0 + 3.0 * sin(act_t * TAU * 2.0))
			"harvest":
				swing = lerpf(0.2, -0.3, sin(act_t * PI)) * dir_sign
				hand_off = Vector2(17.0 * dir_sign, -32.0 - 8.0 * sin(act_t * PI))
			_:
				swing = lerpf(-0.2, 0.25, sin(act_t * PI)) * dir_sign
				hand_off = Vector2(16.0 * dir_sign, -36.0 + 6.0 * sin(act_t * PI))
		tool_prop.position = hand_off + Vector2(0, figure.position.y)
		tool_prop.rotation = swing
		tool_prop.visible = true
	else:
		tool_prop.visible = false
	var compact := appearance >= 2
	if held != item or compact != basket_opening.has_meta("compact"):
		if compact: basket_opening.set_meta("compact",true)
		elif basket_opening.has_meta("compact"): basket_opening.remove_meta("compact")
		held = item
		cargo.visible = held != ""
		if cargo.visible:
			var icon: String = preload("res://systems/farm.gd").ICON[item]
			var tex: Texture2D = art.textures[icon]
			var width := 13.0 if appearance >= 2 else 21.0
			art.paint(cargo,icon,minf(15.0,width*tex.get_height()/tex.get_width()))
	cargo.visible = item != "" and action_time <= 0
	var frame_index := int(step)%4 if moving else 1
	var rim: Vector2 = FEMALE_RIM[frame_index] if female else MALE_RIM[frame_index]
	if appearance >= 2:
		var basket_x := [5.6,5.5,10.8,9.6]
		rim = Vector2(basket_x[frame_index if moving else 0],-55 if appearance == 2 else -54)
	basket_opening.position = Vector2(-rim.x if figure.flip_h else rim.x,rim.y+figure.position.y)
	if basket_opening.polygon.is_empty():
		basket_opening.polygon = PackedVector2Array([Vector2(-1,-20),Vector2(1,-20),Vector2(1,-0.4),Vector2(0.8,0.7),Vector2(0.4,1.35),Vector2(0,1.5),Vector2(-0.4,1.35),Vector2(-0.8,0.7),Vector2(-1,-0.4)])
	var opening_width := 7.0 if compact else 12.0
	basket_opening.scale.x = opening_width
	cargo.scale.x = cargo.scale.y/opening_width
	cargo.position = Vector2(0,clampf(cargo.scale.y*cargo.texture.get_height()*0.48,3,7))
