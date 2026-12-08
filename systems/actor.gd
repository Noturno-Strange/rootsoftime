extends CharacterBody2D

const Survival = preload("res://systems/survival.gd")
const SWIM_SHADER = preload("res://systems/swim_water.gdshader")

var art: RefCounted
var figure: Sprite2D
var swim_ripple: Line2D
var _swim_mat: ShaderMaterial
var cargo: Sprite2D
var tool_prop: Sprite2D
var shadow_sprite: Sprite2D
var step := 0.0
var last_dir := Vector2.DOWN
var appearance := 0
var life_stage := 0
var poisoned := false
var wounded := false
var ill := false
var activity := ""
var action_time := 0.0
var action_duration := 0.65
var shore_float := Vector2.ZERO
var wading := false
var fishing_active := false
var fishing_biting := false
var aim_angle := 0.0
var sleeping := false
var sleep_time := 0.0
var swimming := false
var swim_time := 0.0
var sunlit := false
var held := ""
var facing_key := ""
var idle_time := 0.0
var coyote_time := 0.0
var jump_buffer := 0.0
var was_on_floor := true
var airborne := false

func setup(atlas: RefCounted) -> void:
	art = atlas
	z_index = 2
	motion_mode = CharacterBody2D.MOTION_MODE_GROUNDED
	up_direction = Vector2.UP
	floor_snap_length = 8.0
	collision_layer = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22.0, 48.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -24.0)
	add_child(shape)
	shadow_sprite = atlas.ground_shadow(34, 11)
	shadow_sprite.modulate = Color(0.22, 0.20, 0.14, 0.82)
	add_child(shadow_sprite)
	swim_ripple = Line2D.new()
	swim_ripple.width = 2.0
	swim_ripple.default_color = Color(0.80, 0.96, 1.0, 0.72)
	for r_i in range(25):
		var a := TAU * float(r_i) / 24.0
		swim_ripple.add_point(Vector2(cos(a) * 21.0, sin(a) * 7.2))
	swim_ripple.visible = false
	add_child(swim_ripple)
	_swim_mat = ShaderMaterial.new()
	_swim_mat.shader = SWIM_SHADER
	figure = atlas.sprite("surv0_kid1", 70)
	add_child(figure)
	cargo = atlas.sprite("acai_bunch", 15)
	cargo.visible = false
	add_child(cargo)
	tool_prop = atlas.sprite("firewood", 24)
	tool_prop.visible = false
	add_child(tool_prop)

func pose(motion: Vector2, delta: float, item: String) -> void:
	var st_idx := clampi(life_stage, 0, Survival.LIFE_SCALES.size() - 1)
	var target_h: float = Survival.LIFE_SCALES[st_idx]
	var ratio := target_h / 92.0
	var char_idx := clampi(appearance, 0, 3)
	var age_band: String = ["kid", "kid", "adult", "elder"][st_idx]

	if sleeping:
		sleep_time += delta
		var sleep_key := "surv%d_%s1" % [char_idx, age_band]
		if facing_key != sleep_key or not is_equal_approx(figure.scale.y * figure.texture.get_height(), target_h * 0.80):
			art.paint(figure, sleep_key, target_h * 0.80)
			facing_key = sleep_key
		figure.centered = true
		figure.offset = Vector2.ZERO
		figure.flip_h = false
		figure.rotation = PI * 0.46 + sin(sleep_time * 2.2) * 0.035
		figure.position = Vector2(0.0, -30.0 + sin(sleep_time * 2.2) * 2.2)
		figure.modulate = Color(0.94, 0.90, 0.84)
		figure.material = null
		swim_ripple.visible = false
		shadow_sprite.visible = false
		cargo.visible = false
		tool_prop.visible = false
		return

	shadow_sprite.visible = not swimming and not airborne
	var horiz_speed := absf(motion.x)
	var speed_len := motion.length() if swimming else horiz_speed
	var moving := speed_len > 5.0
	var sprinting := horiz_speed > 215.0 and not swimming
	if swimming:
		swim_time += delta * (5.8 if moving else 2.2)
	if moving:
		idle_time = 0.0
		if absf(motion.x) > 4.0:
			last_dir = Vector2(signf(motion.x), 0.0)
		step += delta * speed_len * (0.048 if sprinting else 0.042)
	else:
		idle_time += delta

	if shadow_sprite and shadow_sprite.texture:
		var sx := 52.0 * ratio
		var sy := 15.5 * ratio
		shadow_sprite.scale = Vector2(sx, sy) / shadow_sprite.texture.get_size()
		shadow_sprite.position = Vector2(18.0 * ratio, 3.0) if sunlit else Vector2(14.0 * ratio, 2.0)
		shadow_sprite.modulate = Color(0.06, 0.05, 0.04, 1.0)

	var frame_idx := int(step) % 4 if moving else 1
	if swimming and moving:
		frame_idx = int(swim_time * 4.0 / TAU) % 4
	var run_key := "surv%d_%s_run%d" % [char_idx, age_band, frame_idx]
	var use_run: bool = sprinting and action_time <= 0.0 and art.textures.has(run_key)
	var key := "surv%d_%s%d" % [char_idx, age_band, frame_idx]
	if use_run:
		key = run_key
		var run_ref_key := "surv%d_%s_run0" % [char_idx, age_band]
		if art.textures.has(run_ref_key):
			var run_ref_h := float(art.textures[run_ref_key].get_height())
			target_h *= float(art.textures[key].get_height()) / maxf(1.0, run_ref_h)

	var acting := action_time > 0.0
	var act_t := 0.0
	var act_frame := 0
	var reach := 0.0
	var uses_native_action := false
	if acting:
		action_time = maxf(0.0, action_time - delta)
		var td := maxf(action_duration, 0.2)
		act_t = clampf((td - action_time) / td, 0.0, 1.0)
		reach = sin(PI * act_t)
		if activity == "build":
			reach *= sin(2.0 * TAU * act_t - 0.5)
		elif activity == "cook":
			reach *= sin(TAU * act_t)
		act_frame = clampi(int(act_t * 4.0), 0, 3)
		if activity in ["hunt", "fish"]:
			var act_suf := "bow" if activity == "hunt" else "fish"
			var nat_key := "surv%d_%s_%s%d" % [char_idx, age_band, act_suf, act_frame]
			if art.textures.has(nat_key):
				key = nat_key
				var idle_h := float(art.textures["surv%d_%s1" % [char_idx, age_band]].get_height())
				target_h *= float(art.textures[nat_key].get_height()) / maxf(1.0, idle_h)
				uses_native_action = true
		if not uses_native_action and activity in ["pick", "seed", "harvest", "fertilize", "build"]:
			key = "surv%d_%s%d" % [char_idx, age_band, 2 if act_t > 0.25 and act_t < 0.75 else 1]
	elif fishing_active and not moving:
		var f_frame := 3 if fishing_biting else 2
		var f_key := "surv%d_%s_fish%d" % [char_idx, age_band, f_frame]
		if art.textures.has(f_key):
			key = f_key
			var idle_h := float(art.textures["surv%d_%s1" % [char_idx, age_band]].get_height())
			target_h *= float(art.textures[f_key].get_height()) / maxf(1.0, idle_h)
			last_dir = Vector2.RIGHT
			uses_native_action = true

	if figure.centered or facing_key != key or not is_equal_approx(figure.scale.x * figure.texture.get_height(), target_h):
		art.paint(figure, key, target_h)
		facing_key = key

	var breath_mult := 1.0 + (0.014 * sin(idle_time * 2.1) if (not moving and not airborne and action_time <= 0.0 and not fishing_active) else 0.0)
	var base_scale_y := target_h / maxf(1.0, float(figure.texture.get_height()))
	var crouch := 1.0
	var stretch_x := 1.0
	if airborne and not swimming:
		var vy_norm := clampf(-motion.y / 520.0, -1.0, 1.0)
		crouch = 1.0 + vy_norm * 0.09
		stretch_x = 1.0 - vy_norm * 0.06
	elif acting and activity in ["pick", "seed", "harvest", "fertilize"]:
		crouch -= 0.19 * reach
	crouch = clamp(crouch, 0.0, 1.0)
	figure.scale = Vector2(base_scale_y * stretch_x, base_scale_y * breath_mult * crouch)

	var base_mod := Color.WHITE
	if sunlit:
		base_mod = base_mod.lerp(Color(1.22, 1.15, 0.96), 0.82)
	if poisoned:
		base_mod = base_mod.lerp(Color("#8be36b"), 0.38)
	elif ill:
		base_mod = base_mod.lerp(Color("#86c8ff"), 0.32)
	elif wounded:
		base_mod = base_mod.lerp(Color("#ff9b87"), 0.30)
	figure.modulate = base_mod

	figure.flip_h = last_dir.x < -0.12
	var dir_sign := -1.0 if figure.flip_h else 1.0
	var bounce := (3.6 if sprinting else 1.2) * ratio
	var fish_tug := sin(float(Time.get_ticks_msec()) * 0.014) * 1.2 if (fishing_active and fishing_biting and not moving) else 0.0
	if swimming:
		figure.position = Vector2(0.0, (14.0 if wading else 24.0) * ratio + sin(swim_time) * (2.6 if moving else 1.2))
		if acting and not uses_native_action:
			figure.rotation = dir_sign * sin(act_t * PI) * 0.07
		else:
			figure.rotation = dir_sign * (0.32 if moving else 0.04) + sin(swim_time) * (0.09 if moving else 0.025)
		figure.material = _swim_mat
		_swim_mat.set_shader_parameter("sprite_h", float(figure.texture.get_height()))
		_swim_mat.set_shader_parameter("submerge", (0.38 if wading else 0.50) + 0.025 * sin(swim_time))
		_swim_mat.set_shader_parameter("swim_phase", swim_time)
		swim_ripple.visible = true
		var wake_phase := fposmod(swim_time, TAU) / TAU
		swim_ripple.position = Vector2(0.0, (-12.0 if wading else -18.0) * ratio) - last_dir * (14.0 * ratio * wake_phase if moving else 0.0)
		var rp_scale := 0.84 + 0.62 * wake_phase
		swim_ripple.scale = Vector2(rp_scale * ratio, rp_scale * ratio)
		swim_ripple.default_color = Color(0.84, 0.96, 0.98, (0.68 if wading else 0.82) * sin(PI * wake_phase))
	else:
		figure.material = null
		swim_ripple.visible = false
		var idle_sway_x := 0.6 * ratio * sin(idle_time * 1.45) if (not moving and not airborne and action_time <= 0.0 and not fishing_active) else 0.0
		figure.position = Vector2(idle_sway_x, (-absf(sin(step * PI * 0.5)) * bounce if (moving and not airborne) else 0.0) + fish_tug)
		if acting and not uses_native_action:
			figure.rotation = dir_sign * reach * (0.21 if activity == "build" else 0.15)
		elif acting and activity == "hunt" and uses_native_action:
			figure.rotation = clampf(aim_angle, -0.32, 0.32) * 0.35
		elif fishing_active and fishing_biting and not moving:
			figure.rotation = -0.03 + 0.025 * sin(float(Time.get_ticks_msec()) * 0.018)
		elif airborne:
			figure.rotation = dir_sign * clampf(motion.y * 0.00024, -0.14, 0.14)
		else:
			figure.rotation = dir_sign * 0.08 if sprinting else 0.0

	if acting and not uses_native_action:
		var prop_key: String = {
			"build": "firewood",
			"seed": "seedling",
			"pour": "water_gourd",
			"fertilize": "soil",
			"harvest": "",
			"fish": "fishing_rod",
			"net": "cast_net",
			"cook": "tacaca_bowl",
			"pick": "",
			"hunt": "hunting_bow"
		}.get(activity, "")
		if prop_key.is_empty():
			tool_prop.visible = false
		else:
			var prop_h := (38.0 if prop_key in ["fishing_rod", "hunting_bow", "cast_net"] else 20.0) * ratio
			art.paint(tool_prop, prop_key, prop_h)
			tool_prop.centered = true
			tool_prop.offset = Vector2.ZERO
			tool_prop.flip_h = figure.flip_h
			var swing := lerpf(-0.22, 0.28, sin(act_t * PI)) * dir_sign
			var hand_off := Vector2(16.0 * ratio * dir_sign, -38.0 * ratio + 5.0 * sin(act_t * PI))
			if activity == "net":
				hand_off += Vector2(30 * dir_sign, 24) * reach * ratio
				tool_prop.scale *= 1.0 + reach
			elif activity == "cook":
				hand_off += Vector2(cos(TAU * act_t) * 5.0 * dir_sign, reach * 3.0) * ratio
			elif activity == "build":
				hand_off.y += reach * 14.0 * ratio
				swing = reach * dir_sign * 0.6
			elif activity == "pour":
				swing += reach * dir_sign * 0.95
			elif activity in ["seed", "harvest", "fertilize"]:
				hand_off.y += reach * 14.0 * ratio
			elif activity == "hunt":
				swing = -0.14 * dir_sign
				hand_off = Vector2(20.0 * ratio * dir_sign, -41.0 * ratio)
			tool_prop.position = hand_off + Vector2(0, figure.position.y)
			tool_prop.rotation = swing
			tool_prop.visible = true
	else:
		tool_prop.visible = false

	# Item carregado junto às mãos do sobrevivente
	var icon_key := Survival.item_icon(item, "")
	if held != item:
		held = item
		if art.textures.has(icon_key):
			art.paint(cargo, icon_key, 16.0 * maxf(0.82, ratio))
			cargo.centered = true
			cargo.offset = Vector2.ZERO
	cargo.visible = art.textures.has(icon_key) and not acting and not fishing_active and not swimming
	if cargo.visible:
		cargo.position = Vector2(13.0 * ratio * dir_sign, -35.0 * ratio + figure.position.y)

	queue_redraw()

func _draw() -> void:
	if shore_float == Vector2.ZERO or not fishing_active: return
	var tip := to_local(get_rod_tip_world())
	var bob := to_local(shore_float) + Vector2.DOWN * sin(idle_time * (12 if fishing_biting else 3)) * 1.6
	draw_polyline(PackedVector2Array([tip, tip.lerp(bob, 0.5) + Vector2.DOWN * 5, bob]), Color("#ddd3ae"), 1.2, true)
	draw_circle(bob, 2.8, Color("#ffe079") if fishing_biting else Color("#bd6840"), true, -1, true)
	if fishing_biting:
		var pulse := fposmod(idle_time * 2.0, 1.0)
		draw_set_transform(bob, 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 3.0 + 10.0 * pulse, 0.0, TAU, 24, Color(0.88, 0.93, 0.81, 1.0 - pulse), 1.3, true)
		draw_set_transform(Vector2.ZERO)

func get_rod_tip_world() -> Vector2:
	if figure and figure.texture:
		var draw_w := float(figure.texture.get_width()) * absf(figure.scale.x)
		var draw_h := float(figure.texture.get_height()) * absf(figure.scale.y)
		var dir_sign := -1.0 if figure.flip_h else 1.0
		var y_frac := -0.84 if (action_time > 0.0 and activity == "fish") else (-0.78 if fishing_biting else -0.97)
		var x_frac := 0.44 if (action_time > 0.0 and activity == "fish") else (0.46 if fishing_biting else 0.47)
		var tip_local := Vector2(x_frac * draw_w * dir_sign, y_frac * draw_h)
		return position + figure.position + tip_local
	var st_idx := clampi(life_stage, 0, Survival.LIFE_SCALES.size() - 1)
	var ratio: float = Survival.LIFE_SCALES[st_idx] / 92.0
	var tip := Vector2(54.0, -76.0) if fishing_biting else Vector2(58.0, -78.0)
	return position + tip * ratio + figure.position
