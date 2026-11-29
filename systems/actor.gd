extends CharacterBody2D

const MALE_RIM := [Vector2(10.86, -51.89), Vector2(2.80, -51.24), Vector2(6.17, -50.86), Vector2(10.10, -51.98)]
const FEMALE_RIM := [Vector2(12.28, -51.68), Vector2(4.30, -50.11), Vector2(6.73, -50.11), Vector2(9.16, -50.49)]
const Survival = preload("res://systems/survival.gd")

var art: RefCounted
var figure: Sprite2D
var cargo: Sprite2D
var tool_prop: Sprite2D
var shadow_sprite: Sprite2D
var basket_opening := Polygon2D.new()
var step := 0.0
var last_dir := Vector2.DOWN
var appearance := 0
var life_stage := 0
var poisoned := false
var wounded := false
var activity := ""
var action_time := 0.0
var action_duration := 0.68
var held := ""
var facing_key := ""

func setup(atlas: RefCounted) -> void:
	art = atlas
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 10
	shape.shape = circle
	add_child(shape)
	shadow_sprite = atlas.ground_shadow(34, 11)
	add_child(shadow_sprite)
	figure = atlas.sprite("kid01", 70)
	add_child(figure)
	cargo = atlas.sprite("basket", 20)
	cargo.visible = false
	cargo.position = Vector2(11, -15)
	basket_opening.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	add_child(basket_opening)
	basket_opening.add_child(cargo)
	tool_prop = atlas.sprite("hoe", 28)
	tool_prop.visible = false
	add_child(tool_prop)

func pose(motion: Vector2, delta: float, item: String) -> void:
	var female := appearance == 1 or appearance == 3
	var moving := motion.length() > 5.0
	if moving:
		last_dir = motion.normalized()
		step += delta * motion.length() * 0.058

	var target_h: float = Survival.LIFE_SCALES[clampi(life_stage, 0, Survival.LIFE_SCALES.size() - 1)]
	var ratio := target_h / 92.0
	if shadow_sprite and shadow_sprite.texture:
		shadow_sprite.scale = Vector2(38.0 * ratio, 13.0 * ratio) / shadow_sprite.texture.get_size()

	var acting := action_time > 0.0
	var act_t := 0.0
	var act_frame := 0
	var uses_native_action_sheet := false
	var key := "farmer"

	if life_stage == 0:
		# Fase Criança: cada um dos 4 protagonistas usa seu conjunto próprio infantil (kid0..kid3)
		var kid_idx := clampi(appearance, 0, 3)
		key = "kid%d%d" % [kid_idx, int(step) % 4 if moving else 1]
		if acting:
			action_time = maxf(0.0, action_time - delta)
			var td := maxf(action_duration, 0.2)
			act_t = clampf((td - action_time) / td, 0.0, 1.0)
			act_frame = clampi(int(act_t * 4.0), 0, 3)
			if activity in ["pick", "seed", "harvest", "fertilize"]:
				target_h *= [1.0, 0.90, 0.82, 0.96][act_frame]
	else:
		# Fases Jovem (82px), Adulto (92px) e Ancião (88px)
		if moving or last_dir.y < -0.35:
			key = ("back" if last_dir.y < -0.35 else "step") + str(int(step) % 4 if moving else 1)
		if female:
			key = "woman" + str(int(step) % 4 if moving else 1)
		if acting:
			action_time = maxf(0.0, action_time - delta)
			var total_dur := maxf(action_duration, 0.2)
			act_t = clampf((total_dur - action_time) / total_dur, 0.0, 1.0)
			act_frame = clampi(int(act_t * 4.0), 0, 3)
			if activity in ["hoe", "fish"]:
				var char_prefix: String = ["bento", "clara", "davi", "rosa"][clampi(appearance, 0, 3)]
				key = "%s_%s%d" % [char_prefix, activity, act_frame]
				target_h = (96.0 if activity == "hoe" else 98.0) * ratio
				uses_native_action_sheet = true
			elif appearance == 0 and activity in ["pour", "pick", "harvest", "seed", "fertilize"]:
				var sheet_act := "pour" if activity == "pour" else "pick"
				key = sheet_act + str(act_frame)
				uses_native_action_sheet = activity in ["pour", "pick"]
			if not uses_native_action_sheet and activity in ["pick", "seed", "harvest", "fertilize"]:
				target_h *= [1.0, 0.88, 0.78, 0.95][act_frame]
		if item != "" and not acting:
			key = ("load_f" if female else "load_m") + str(int(step) % 4 if moving else 1)
		if appearance >= 2 and not uses_native_action_sheet:
			var prefix := "rosa" if appearance == 3 else "davi"
			if item != "" and not acting:
				prefix += "_load"
			key = prefix + str(int(step) % 4 if moving else 0)

	if facing_key != key or not is_equal_approx(figure.scale.y * figure.texture.get_height(), target_h):
		art.paint(figure, key, target_h)
		facing_key = key

	# Visual tint for Elder stage, Poison, or Wound
	var base_mod := Color.WHITE
	if life_stage == 3:
		base_mod = Color(0.95, 0.94, 0.90) # Tom maduro sereno de Ancião
	if poisoned:
		base_mod = base_mod.lerp(Color("#8be36b"), 0.38)
	elif wounded:
		base_mod = base_mod.lerp(Color("#ff9b87"), 0.30)
	figure.modulate = base_mod

	figure.flip_h = last_dir.x < -0.12
	var dir_sign := -1.0 if figure.flip_h else 1.0
	figure.position.y = -absf(sin(step)) * 1.4 if moving else 0.0

	if acting and not uses_native_action_sheet:
		var lean_amp := 0.13 if activity in ["hoe", "build"] else (0.08 if activity in ["pour", "fertilize", "fish", "hunt"] else 0.06)
		figure.rotation = dir_sign * sin(act_t * PI) * lean_amp
	else:
		figure.rotation = 0.0

	var show_prop := acting and not uses_native_action_sheet
	if show_prop:
		var prop_key: String = {
			"hoe": "hoe", "build": "hoe", "seed": "seedling", "pour": "can", "fertilize": "soil",
			"harvest": "basket", "fish": "fishing_rod", "cook": "tacaca_bowl", "pick": "basket", "hunt": "hunting_bow"
		}.get(activity, "basket")
		var prop_h := (38.0 if prop_key in ["fishing_rod", "hunting_bow"] else (30.0 if prop_key == "hoe" else 21.0)) * ratio
		art.paint(tool_prop, prop_key, prop_h)
		tool_prop.centered = true
		tool_prop.offset = Vector2.ZERO
		tool_prop.flip_h = figure.flip_h
		var swing := lerpf(-0.3, 0.35, sin(act_t * PI)) * dir_sign
		var hand_off := Vector2(18.0 * ratio * dir_sign, -38.0 * ratio + 6.0 * sin(act_t * PI))
		if activity == "hunt":
			swing = -0.15 * dir_sign
			hand_off = Vector2(22.0 * ratio * dir_sign, -40.0 * ratio)
		tool_prop.position = hand_off + Vector2(0, figure.position.y)
		tool_prop.rotation = swing
		tool_prop.visible = true
	else:
		tool_prop.visible = false

	# Carried item display
	if life_stage == 0:
		# Criança carrega o item visível junto às mãos/cesto frontal
		basket_opening.position = Vector2(10.0 * dir_sign, -32.0 + figure.position.y)
		if basket_opening.polygon.is_empty():
			basket_opening.polygon = PackedVector2Array([Vector2(-1, -20), Vector2(1, -20), Vector2(1, 2), Vector2(-1, 2)])
		basket_opening.scale.x = 10.0
		if held != item:
			held = item
			if held != "" and Survival.ICON.has(item):
				var icon_k: String = Survival.ICON[item]
				art.paint(cargo, icon_k, 14.0)
		cargo.visible = item != "" and action_time <= 0.0
		if cargo.visible:
			cargo.scale.x = cargo.scale.y / 10.0
			cargo.position = Vector2(0, 4)
		return

	var compact := appearance >= 2
	if held != item or compact != basket_opening.has_meta("compact"):
		if compact: basket_opening.set_meta("compact", true)
		elif basket_opening.has_meta("compact"): basket_opening.remove_meta("compact")
		held = item
		cargo.visible = held != ""
		if cargo.visible and Survival.ICON.has(item):
			var icon: String = Survival.ICON[item]
			var tex: Texture2D = art.textures[icon]
			var width := (13.0 if appearance >= 2 else 21.0) * ratio
			art.paint(cargo, icon, minf(15.0 * ratio, width * tex.get_height() / tex.get_width()))
	cargo.visible = item != "" and action_time <= 0.0
	var frame_index := int(step) % 4 if moving else 1
	var rim: Vector2 = (FEMALE_RIM[frame_index] if female else MALE_RIM[frame_index]) * ratio
	if appearance >= 2:
		var basket_x := [5.6, 5.5, 10.8, 9.6]
		rim = Vector2(basket_x[frame_index if moving else 0], -55 if appearance == 2 else -54) * ratio
	basket_opening.position = Vector2(-rim.x if figure.flip_h else rim.x, rim.y + figure.position.y)
	if basket_opening.polygon.is_empty():
		basket_opening.polygon = PackedVector2Array([Vector2(-1, -20), Vector2(1, -20), Vector2(1, -0.4), Vector2(0.8, 0.7), Vector2(0.4, 1.35), Vector2(0, 1.5), Vector2(-0.4, 1.35), Vector2(-0.8, 0.7), Vector2(-1, -0.4)])
	var opening_width := (7.0 if compact else 12.0) * ratio
	basket_opening.scale.x = opening_width
	if cargo.texture:
		cargo.scale.x = cargo.scale.y / maxf(opening_width, 0.1)
		cargo.position = Vector2(0, clampf(cargo.scale.y * cargo.texture.get_height() * 0.48, 3, 7))
