extends Node2D

const Survival = preload("res://systems/survival.gd")
const Layout = preload("res://systems/placement.gd")
const Actor = preload("res://systems/actor.gd")
const Save = preload("res://systems/save.gd")
const Journal = preload("res://ui/journal.gd")
const Weather = preload("res://systems/weather.gd")
const Wildlife = preload("res://systems/wildlife.gd")

const PORT := 31842
const MAX_PLAYERS := 4
const ARROW_OFFSET := Vector2(0, -28)

var farm := Survival.new()
var land := Layout.new()
var wildlife := Wildlife.new()
var art := preload("res://systems/art.gd").new()
var sound := preload("res://systems/sound.gd").new()
var hud := Journal.new()
var weather := preload("res://systems/weather.gd").new()
var ambience := preload("res://systems/ambience.gd").new()
var paths := preload("res://systems/paths.gd").new()

var actors: Dictionary = {}
var directions: Dictionary = {}
var sprint_exhausted: Dictionary = {}
var destinations: Dictionary = {}
var chat_times: Dictionary = {}
var chat_history := PackedStringArray()
var last_actions: Dictionary = {}
var last_hunt_actions: Dictionary = {}

var camera := Camera2D.new()
var tint := CanvasModulate.new()
var goal_pin := Label.new()
var highlight := Line2D.new()
var indicators: Dictionary = {}

var target := ""
var interact_key := KEY_E
var rebinding := false
var last_sunlight_step := -1
var room_secret := ""
var state_timer := 0.0
var dirty := true
var net_timer := 0.0
var save_timer := 0.0
var foot_distance := 0.0
var last_foot := Vector2.ZERO
var birds := 2.0
var crackle_timer := 1.2
var rain_warned_day := -1
var sleeping_busy := false
var door_busy := false
var placement_active := false
var placement_kind := "campfire"
var placement_pos := Vector2.ZERO
var placement_spot_key := ""
var placement_flip := false
var placement_dragging := false
var placement_drag_origin := Vector2.ZERO
var placement_rig: Node2D
var placement_ring: Line2D
var placement_arrow: Polygon2D
var placement_hint_lbl: Label
var placement_ghost: Sprite2D
var current_zone_id := "mata"
var zone_transition_cooldown := 0.0
var _last_float_msg := ""
var _last_float_ms := 0
var connected := false
var joining := false
var online := false
var settings := ConfigFile.new()
var test_mode := false
var cam_trauma := 0.0
var cam_noise := FastNoiseLite.new()
var cam_noise_t := 0.0
var breu_torch_halo: Sprite2D
var _client_synced := false
var _fishing_bite_prev := false
var _announced_event_day := -1
var sunbeams_layer: CanvasLayer
var sunbeams_rect: ColorRect
var sunbeams_mat: ShaderMaterial
var _last_beam_step := -1
var _last_beam_twilight := -1
var _last_flood_season := -1

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	if not test_mode:
		farm.state = Save.recover(farm.state)
		farm.sync_hand_from_slot(1)
	var session := multiplayer as SceneMultiplayer
	session.server_relay = false
	session.auth_callback = authenticate
	session.peer_authenticating.connect(begin_auth)
	session.peer_authentication_failed.connect(auth_failed)

	land.build(self, art)
	wildlife.build(land.display, art)
	paths.build(land)

	add_child(tint)

	placement_rig = Node2D.new()
	placement_rig.visible = false
	placement_rig.z_index = 60
	land.display.add_child(placement_rig)

	placement_ring = Line2D.new()
	placement_ring.width = 2.2
	placement_ring.default_color = Color("#5ce67a", 0.85)
	for ri in range(33):
		var ra := TAU * float(ri) / 32.0
		placement_ring.add_point(Vector2(cos(ra) * 28.0, sin(ra) * 11.0))
	placement_rig.add_child(placement_ring)

	placement_arrow = Polygon2D.new()
	placement_arrow.polygon = PackedVector2Array([Vector2(30, -5), Vector2(44, 0), Vector2(30, 5)])
	placement_arrow.color = Color("#ffe580", 0.92)
	placement_rig.add_child(placement_arrow)

	placement_ghost = Sprite2D.new()
	placement_rig.add_child(placement_ghost)

	placement_hint_lbl = Label.new()
	placement_hint_lbl.text = "↻ [R / Roda do mouse / Arrastar]"
	placement_hint_lbl.custom_minimum_size.x = 240
	placement_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placement_hint_lbl.add_theme_font_size_override("font_size", 12)
	placement_hint_lbl.add_theme_color_override("font_color", Color("#fff3c4"))
	placement_hint_lbl.add_theme_color_override("font_outline_color", Color("#1a120a"))
	placement_hint_lbl.add_theme_constant_override("outline_size", 2)
	var ph_sb := StyleBoxFlat.new()
	ph_sb.bg_color = Color(0.11, 0.08, 0.05, 0.90)
	ph_sb.border_color = Color("#8e6c3f")
	ph_sb.set_border_width_all(1)
	ph_sb.set_corner_radius_all(5)
	ph_sb.content_margin_left = 8
	ph_sb.content_margin_right = 8
	ph_sb.content_margin_top = 3
	ph_sb.content_margin_bottom = 3
	placement_hint_lbl.add_theme_stylebox_override("normal", ph_sb)
	placement_rig.add_child(placement_hint_lbl)

	add_child(camera)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(Layout.WORLD_SIZE.x)
	camera.limit_bottom = int(Layout.WORLD_SIZE.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8
	camera.zoom = Vector2.ONE * 1.32

	var ear := AudioListener2D.new()
	camera.add_child(ear)
	ear.make_current()

	hud.base.add_child(goal_pin)
	goal_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_pin.add_theme_font_size_override("font_size", 18)
	goal_pin.add_theme_color_override("font_color", Color("#ffe588"))
	goal_pin.add_theme_color_override("font_outline_color", Color("#16100a"))
	goal_pin.add_theme_constant_override("outline_size", 4)
	var pin_sb := StyleBoxFlat.new()
	pin_sb.bg_color = Color(0.09, 0.07, 0.05, 0.80)
	pin_sb.border_color = Color(0.83, 0.67, 0.38, 0.85)
	pin_sb.set_border_width_all(1)
	pin_sb.set_corner_radius_all(6)
	pin_sb.content_margin_left = 7
	pin_sb.content_margin_right = 7
	pin_sb.content_margin_top = 2
	pin_sb.content_margin_bottom = 2
	goal_pin.add_theme_stylebox_override("normal", pin_sb)

	land.soil_layer.add_child(highlight)
	highlight.width = 2.5
	highlight.default_color = Color("#fff0b2", 0.9)
	for i in range(33):
		var a := TAU * i / 32.0
		highlight.add_point(Vector2(cos(a) * 25.0, sin(a) * 8.0))

	add_child(ambience)
	add_child(weather)

	cam_noise.seed = 42
	cam_noise.frequency = 0.08
	breu_torch_halo = Sprite2D.new()
	var grad := GradientTexture2D.new()
	grad.width = 256
	grad.height = 256
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color("#ffcf6e", 0.42), Color("#ff9838", 0.16), Color("#ff7020", 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.gradient = gr
	breu_torch_halo.texture = grad
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	breu_torch_halo.material = add_mat
	breu_torch_halo.z_index = 25
	breu_torch_halo.visible = false
	add_child(breu_torch_halo)
	sunbeams_layer = CanvasLayer.new()
	sunbeams_layer.layer = 1
	sunbeams_rect = ColorRect.new()
	sunbeams_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sunbeams_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sunbeams_mat = ShaderMaterial.new()
	sunbeams_mat.shader = preload("res://systems/sunbeams.gdshader")
	sunbeams_rect.material = sunbeams_mat
	sunbeams_rect.visible = false
	sunbeams_layer.add_child(sunbeams_rect)
	add_child(sunbeams_layer)
	hud.layer = 2
	add_child(hud)

	hud.manual_save_requested.connect(func() -> void:
		if connected:
			hud.status("No modo cooperativo, o anfitrião grava o estado da floresta.")
			return
		if test_mode or Save.write(farm):
			hud.status("Livro da Floresta · progresso salvo!")
			sound.play(self, camera.position, "confirm", -10)
		else:
			report_blocked("Falha ao salvar o progresso."))
	hud.on_station_recipe = func(st_key: String, rec_id: String) -> void:
		if connected:
			request_station_recipe.rpc_id(1, st_key, rec_id)
		else:
			perform_station_recipe(1, st_key, rec_id)
	hud.on_craft_utensil = func(uid: String) -> void:
		if connected:
			request_craft_utensil.rpc_id(1, uid)
		else:
			perform_craft_utensil(1, uid)
	hud.on_enter_placement = func(kind: String) -> void:
		enter_placement_mode(kind)
	hud.on_toggle_workshop = func() -> void:
		if placement_active:
			cancel_placement_mode()
		var picker_open := hud.avatar_picker != null and hud.avatar_picker.visible
		var modal_other := hud.page.visible or hud.dialogue.visible or hud.storage_page.visible or hud.inventory_page.visible or hud.station_page.visible or picker_open
		if hud.workshop_page.visible:
			hud.close_workshop()
			sound.play(self, camera.position, "tool", -16)
		elif not modal_other:
			hud.open_workshop(farm, multiplayer.get_unique_id(), "stations")
			sound.play(self, camera.position, "tool", -16)
	hud.on_build_station_at_spot = func(sid: String, spot_key: String) -> void:
		hud.close_workshop()
		if connected:
			request_place_station_at_spot.rpc_id(1, sid, spot_key)
		else:
			perform_place_station_at_spot(1, sid, spot_key)
	hud.on_shelter_apply = func(mat_name: String) -> void:
		if connected:
			request_shelter_apply.rpc_id(1, mat_name)
		else:
			perform_shelter_apply(1, mat_name)
	hud.chat_requested.connect(chat_submit)
	hud.host_requested.connect(host_game)
	hud.join_requested.connect(join_game)
	hud.leave_requested.connect(leave_game)
	hud.remap_requested.connect(func() -> void:
		rebinding = true
		hud.key_button.text = "Pressione uma tecla · Esc para cancelar")
	hud.new_game_requested.connect(start_new_game)
	hud.continue_game_requested.connect(continue_game)
	hud.title_screen_requested.connect(return_to_title)
	hud.slot_load_requested.connect(load_save_slot)
	hud.slot_new_requested.connect(start_new_slot)
	hud.slot_delete_requested.connect(delete_save_slot)
	hud.storage_take_requested.connect(func(item_name: String) -> void:
		if connected:
			request_storage_action.rpc_id(1, item_name)
		else:
			perform_storage_take(1, item_name)
			hud.refresh_storage(farm, 1))
	hud.inventory_open_requested.connect(func() -> void:
		if hud.inventory_page.visible:
			hud.close_inventory()
		else:
			hud.open_inventory(farm, multiplayer.get_unique_id()))
	hud.inventory_select_requested.connect(func(slot_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if slot_idx >= 0:
			hud.equip_tool(0)
		if connected:
			request_select_inventory_slot.rpc_id(1, slot_idx)
		else:
			farm.select_inventory_slot(me_id, slot_idx)
			dirty = true
		if hud.inventory_page.visible:
			hud.refresh_inventory(farm, me_id))
	hud.inventory_swap_requested.connect(func(a: int, b: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if connected:
			request_inventory_swap.rpc_id(1, a, b)
		else:
			farm.swap_inventory_slots(me_id, a, b)
			dirty = true
		sound.play(self, camera.position, "tool", -16)
		if hud.inventory_page.visible:
			hud.refresh_inventory(farm, me_id))
	hud.inventory_consume_requested.connect(func(slot_idx: int) -> void:
		hud.close_inventory()
		if connected: request_consume.rpc_id(1, slot_idx)
		else: perform_consume(multiplayer.get_unique_id(), slot_idx))
	hud.inventory_drop_requested.connect(func(slot_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if connected:
			request_inventory_drop.rpc_id(1, slot_idx)
		else:
			var msg := farm.drop_inventory_slot(me_id, slot_idx)
			if not msg.is_empty():
				dirty = true
				hud.status(msg)
				sound.play(self, camera.position, "wood", -16)
		if hud.inventory_page.visible:
			hud.refresh_inventory(farm, me_id))
	hud.inventory_sort_requested.connect(func() -> void:
		var me_id := multiplayer.get_unique_id()
		if connected:
			request_inventory_sort.rpc_id(1)
		else:
			farm.sort_inventory(me_id)
			dirty = true
		sound.play(self, camera.position, "confirm", -15)
		if hud.inventory_page.visible:
			hud.refresh_inventory(farm, me_id))
	hud.inventory_tool_requested.connect(func(tool_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if farm.has_tool(tool_idx):
			hud.equip_tool(tool_idx)
			if connected:
				request_select_inventory_slot.rpc_id(1, -1)
			else:
				farm.select_inventory_slot(me_id, -1)
			sound.play(self, camera.position, "tool", -16))
	hud.usable_assign_requested.connect(func(usable_idx: int, inv_slot_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		var target_u := usable_idx
		if target_u < 0:
			var ubar: Array = farm.ensure_usable_bar(me_id)
			var inv: Array = farm.ensure_inventory(me_id)
			var nm := str(inv[inv_slot_idx].get("item", "")) if (inv_slot_idx >= 0 and inv_slot_idx < inv.size()) else ""
			for ui in range(ubar.size()):
				if str(ubar[ui].get("item", "")) == nm and nm != "":
					target_u = ui
					break
			if target_u < 0:
				for ui in range(ubar.size()):
					if str(ubar[ui].get("item", "")) == "":
						target_u = ui
						break
			if target_u < 0:
				target_u = maxi(0, farm.active_usable_of(me_id))
		hud.equip_tool(0)
		if connected:
			request_usable_assign.rpc_id(1, target_u, inv_slot_idx)
		else:
			perform_usable_assign(me_id, target_u, inv_slot_idx)
		sound.play(self, camera.position, "tool", -16)
		if hud.inventory_page.visible:
			hud.refresh_inventory(farm, me_id))
	hud.usable_swap_requested.connect(func(ua: int, ub: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if connected:
			request_usable_swap.rpc_id(1, ua, ub)
		else:
			perform_usable_swap(me_id, ua, ub)
		sound.play(self, camera.position, "tool", -16))
	hud.usable_clear_requested.connect(func(u_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		if connected:
			request_usable_clear.rpc_id(1, u_idx)
		else:
			perform_usable_clear(me_id, u_idx)
		sound.play(self, camera.position, "wood", -16))
	hud.usable_select_requested.connect(func(u_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		hud.equip_tool(0)
		if connected:
			request_usable_select.rpc_id(1, u_idx)
		else:
			perform_usable_select(me_id, u_idx))
	hud.usable_activate_requested.connect(func(u_idx: int) -> void:
		var me_id := multiplayer.get_unique_id()
		var ubar: Array = farm.ensure_usable_bar(me_id)
		if u_idx < 0 or u_idx >= ubar.size():
			return
		var nm := str(ubar[u_idx].get("item", ""))
		if nm.is_empty() or farm.inventory_count(me_id, nm) <= 0:
			var slot_num := hud.slot_order.find(5 + u_idx) + 1
			hud.status("Espaço [%d] vazio · arraste um item da Mochila [I] para a barra de atalhos." % slot_num)
			return
		var already := (hud.tool_id == 0 and farm.active_usable_of(me_id) == u_idx)
		var is_edible := Survival.REMEDIES.has(nm) or Survival.MEAL_VALUES.has(nm) or Survival.RAW_FOODS.has(nm) or not farm.culinary_dish_stats(nm).is_empty()
		if not already:
			hud.equip_tool(0)
			if connected:
				request_usable_select.rpc_id(1, u_idx)
			else:
				perform_usable_select(me_id, u_idx)
			hud.status(("Item escolhido: %s · clique novamente ou pressione [R] para usar" if is_edible else "Item escolhido: %s") % nm)
			sound.play(self, camera.position, "tool", -16)
		elif is_edible:
			use_consume()
		else:
			hud.status("Item em mãos: %s" % nm))
	hud.quest_pin_requested.connect(func(qid: String) -> void:
		farm.set_active_quest(qid)
		dirty = true
		sound.play(self, camera.position, "confirm", -15))
	hud.settings_changed.connect(apply_settings)

	settings.load("user://opcoes.cfg")
	var saved_order: Variant = settings.get_value("input", "bar_order", hud.slot_order.duplicate())
	if saved_order is Array and saved_order.size() == hud.slot_order.size() and hud.slot_order.all(func(n: int) -> bool: return n in saved_order):
		for i in range(saved_order.size()): hud.swap_bar_positions(hud.slot_order[i], saved_order[i])
	hud.bar_reordered.connect(func() -> void:
		settings.set_value("input", "bar_order", hud.slot_order)
		if not test_mode: settings.save("user://opcoes.cfg"))
	interact_key = int(settings.get_value("input", "interact", KEY_E))
	hud.quiet.set_pressed_no_signal(settings.get_value("audio", "mute", false))
	hud.steady.set_pressed_no_signal(settings.get_value("camera", "steady", false))
	for bus: String in hud.levels:
		hud.levels[bus].set_value_no_signal(settings.get_value("mix", bus, 0.8))
	hud.show_avatar(int(settings.get_value("avatar", "index", 0)))
	hud.fullscreen.set_pressed_no_signal(settings.get_value("display", "fullscreen", false))
	hud.resolution.select(clampi(int(settings.get_value("display", "resolution", 1)), 0, hud.SIZES.size() - 1))
	hud.display_changed.connect(apply_display)
	apply_display()
	apply_settings()

	multiplayer.peer_connected.connect(peer_in)
	multiplayer.peer_disconnected.connect(peer_out)
	multiplayer.connected_to_server.connect(joined)
	multiplayer.connection_failed.connect(failed)
	multiplayer.server_disconnected.connect(failed)

	spawn(1)
	camera.position = Layout.SPAWN
	camera.reset_smoothing()
	hud.net_status("Individual · sala cooperativa para até %d sobreviventes" % MAX_PLAYERS, false)
	if not bool(farm.state.get("book_found", false)):
		hud.status("Você está sozinho na floresta. Explore a casa abandonada ao norte para achar o Livro.")
	else:
		hud.status("Floresta Amazônica · construa suas ferramentas, acenda a fogueira e sobreviva.")
	land.refresh(farm)
	_update_env()
	_refresh_title_slots()

func _update_env() -> void:
	land.update_environment(farm)
	wildlife.sync_drops(farm, land.display)

func apply_display() -> void:
	var full: bool = hud.fullscreen.button_pressed
	hud.resolution.disabled = full
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		window.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
		if not full:
			var area := DisplayServer.screen_get_usable_rect(window.current_screen)
			var size_wanted: Vector2i = hud.SIZES[hud.resolution.selected]
			var room := Vector2(area.size - Vector2i(20, 52))
			var scale_factor := minf(1.0, minf(room.x / size_wanted.x, room.y / size_wanted.y))
			window.size = Vector2i(Vector2(size_wanted) * scale_factor)
			window.position = area.position + (area.size - window.size) / 2
	settings.set_value("display", "fullscreen", full)
	settings.set_value("display", "resolution", hud.resolution.selected)
	if not test_mode:
		settings.save("user://opcoes.cfg")

func apply_settings() -> void:
	camera.position_smoothing_enabled = not hud.steady.button_pressed
	AudioServer.set_bus_mute(0, hud.quiet.button_pressed)
	for bus: String in hud.levels:
		var level: float = hud.levels[bus].value
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(level, 0.0001)))
		settings.set_value("mix", bus, level)
	settings.set_value("avatar", "index", hud.avatar)
	hud.key_button.text = "Tecla de interação · " + OS.get_keycode_string(interact_key)
	if connected:
		choose_survivor.rpc_id(1, hud.avatar)
	elif actors.has(1):
		actors[1].appearance = hud.avatar
		actors[1].facing_key = ""
		farm.state.avatar = hud.avatar
	settings.set_value("camera", "steady", hud.steady.button_pressed)
	settings.set_value("audio", "mute", hud.quiet.button_pressed)
	settings.set_value("input", "interact", interact_key)
	if not test_mode:
		settings.save("user://opcoes.cfg")

func spawn(id: int) -> void:
	if actors.has(id): return
	var actor := Actor.new()
	land.display.add_child(actor)
	actor.setup(art)
	actor.position = Layout.SPAWN + Vector2(actors.size() * 16, 0)
	actor.appearance = hud.avatar if id == 1 and not connected else 0
	actors[id] = actor
	directions[id] = Vector2.ZERO
	farm.ensure_peer(id)

func remove_actor(id: int) -> void:
	if actors.has(id):
		actors[id].queue_free()
		actors.erase(id)
	directions.erase(id)
	sprint_exhausted.erase(id)
	destinations.erase(id)
	last_actions.erase(id)

func begin_auth(id: int) -> void:
	if not multiplayer.is_server():
		(multiplayer as SceneMultiplayer).send_auth(id, room_secret.to_utf8_buffer())

func authenticate(id: int, payload: PackedByteArray) -> void:
	var session := multiplayer as SceneMultiplayer
	if multiplayer.is_server():
		if payload != room_secret.to_utf8_buffer():
			session.send_auth(id, PackedByteArray([0]))
			return
		session.send_auth(id, PackedByteArray([1]))
	elif payload != PackedByteArray([1]):
		call_deferred("failed")
		return
	session.complete_auth(id)

func auth_failed(_id: int) -> void:
	if joining:
		call_deferred("failed")

func host_game() -> void:
	if online or joining: return
	room_secret = "RootsOfTime:3:" + hud.pin.text
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		hud.net_status("Não foi possível abrir a porta UDP %d da sala." % PORT, false)
		return
	multiplayer.multiplayer_peer = peer
	online = true
	hud.net_status("Sala cooperativa ativa · UDP %d" % PORT, true)

func join_game(address: String) -> void:
	if online or joining or address.is_empty(): return
	room_secret = "RootsOfTime:3:" + hud.pin.text
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		hud.net_status("Endereço da sala inválido.", false)
		return
	if not test_mode and not Save.write(farm):
		hud.net_status("Falha ao guardar sua floresta local.", false)
		return
	multiplayer.multiplayer_peer = peer
	joining = true
	hud.net_status("Conectando à sala cooperativa…", true)

func joined() -> void:
	joining = false
	connected = true
	online = true
	choose_survivor.rpc_id(1, hud.avatar)
	hud.net_status("Conectado à floresta compartilhada", true)

func leave_game() -> void:
	var restore := connected or joining
	if online and not restore:
		for id: int in actors.keys():
			if id != 1:
				farm.release(id)
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id: int in actors.keys():
		remove_actor(id)
	online = false
	chat_history.clear()
	chat_times.clear()
	joining = false
	connected = false
	if restore:
		farm = Survival.new()
		if not test_mode:
			farm.state = Save.recover(farm.state)
	spawn(1)
	land.refresh(farm)
	hud.net_status("Individual · você está na sua floresta.", false)

func failed() -> void:
	leave_game()
	hud.net_status("Conexão cooperativa encerrada.", false)

func peer_in(id: int) -> void:
	if multiplayer.is_server():
		spawn(id)
		dirty = true
		farm.participants = actors.size()

func peer_out(id: int) -> void:
	if multiplayer.is_server():
		farm.release(id)
		remove_actor(id)
		dirty = true
		farm.participants = actors.size()

func _refresh_title_slots() -> void:
	var defaults := Survival.new().state
	var list: Array = []
	for i in range(Save.SLOT_COUNT):
		list.append(Save.slot_summary(i, defaults))
	hud.refresh_save_slots(list)

func load_save_slot(slot_idx: int) -> void:
	if connected or online or joining:
		leave_game()
	Save.active_slot = clampi(slot_idx, 0, Save.SLOT_COUNT - 1)
	farm = Survival.new()
	if not test_mode:
		farm.state = Save.recover(farm.state, Save.active_slot)
		farm.sync_hand_from_slot(1)
	var av := clampi(int(farm.state.get("avatar", 0)), 0, hud.NAMES.size() - 1)
	hud.show_avatar(av)
	if actors.has(1):
		actors[1].appearance = av
		actors[1].position = Layout.SPAWN
	camera.position = Layout.SPAWN
	camera.reset_smoothing()
	hud.equip_tool(0)
	hud.page.hide()
	hud.close_inventory()
	land.refresh(farm)
	_update_env()
	hud.status("Jornada carregada (Slot %d · %s)." % [Save.active_slot + 1, hud.NAMES[av]])

func start_new_slot(slot_idx: int, avatar_idx: int) -> void:
	Save.active_slot = clampi(slot_idx, 0, Save.SLOT_COUNT - 1)
	hud.show_avatar(avatar_idx)
	start_new_game()
	farm.state.avatar = clampi(avatar_idx, 0, hud.NAMES.size() - 1)
	if actors.has(1):
		actors[1].appearance = int(farm.state.avatar)
	if not test_mode:
		Save.write(farm, Save.active_slot)
	_refresh_title_slots()

func delete_save_slot(slot_idx: int) -> void:
	if not test_mode:
		Save.erase_save(slot_idx)
	_refresh_title_slots()

func start_new_game() -> void:
	if connected or online or joining:
		leave_game()
	if not test_mode:
		Save.erase_save()
	farm = Survival.new()
	wildlife.build(land.display, art)
	if actors.has(1):
		actors[1].position = Layout.SPAWN
		actors[1].appearance = hud.avatar
		farm.state.avatar = hud.avatar
	camera.position = Layout.SPAWN
	camera.reset_smoothing()
	hud.equip_tool(0)
	placement_active = false
	_announced_event_day = -1
	rain_warned_day = -1
	hud.page.hide()
	hud.storage_page.hide()
	hud.close_inventory()
	if hud.station_page: hud.close_station_panel()
	if hud.workshop_page: hud.close_workshop()
	if hud.avatar_picker: hud.avatar_picker.hide()
	hud.dialogue.hide()
	land.refresh(farm)
	_update_env()
	hud.status("Nova jornada na Amazônia · entre na casa abandonada para achar o Livro!")

func continue_game() -> void:
	if not test_mode and not connected and Save.has_save():
		farm = Survival.new()
		farm.state = Save.recover(farm.state)
		farm.sync_hand_from_slot(1)
		land.refresh(farm)
		_update_env()
	hud.page.hide()

func return_to_title() -> void:
	if not connected and not joining and not test_mode:
		Save.write(farm)
	if connected or online or joining:
		leave_game()
	_refresh_title_slots()
	hud.show_title_screen(Save.has_save())

func _close_all_modals() -> void:
	if hud.station_page and hud.station_page.visible: hud.close_station_panel()
	if hud.workshop_page and hud.workshop_page.visible: hud.close_workshop()
	if hud.avatar_picker and hud.avatar_picker.visible: hud.close_avatar_picker()
	if hud.inventory_page and hud.inventory_page.visible: hud.close_inventory()
	if hud.storage_page and hud.storage_page.visible: hud.close_storage()
	if hud.page and hud.page.visible: hud.toggle()

func _input(event: InputEvent) -> void:
	if not is_node_ready() or sleeping_busy: return
	if rebinding and event is InputEventKey and event.pressed and not event.echo:
		rebinding = false
		if event.keycode not in [KEY_ESCAPE, KEY_SHIFT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_R, KEY_C, KEY_J]:
			interact_key = event.keycode
			apply_settings()
		hud.key_button.text = "Tecla de interação · " + OS.get_keycode_string(interact_key)
		get_viewport().set_input_as_handled()
		return
	if hud.cover.visible:
		if event.is_action_pressed("ui_cancel"):
			hud.close_title_submenu()
			get_viewport().set_input_as_handled()
		return
	if hud.is_intro_open():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode in [KEY_SPACE, KEY_ENTER] and not get_viewport().gui_get_focus_owner() is Button:
				hud.advance_intro()
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_ESCAPE:
				hud.close_intro()
				get_viewport().set_input_as_handled()
		return
	if hud.dialogue.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [interact_key, KEY_F, KEY_ESCAPE, KEY_ENTER, KEY_SPACE]:
		hud.close_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var picker_open := hud.avatar_picker != null and hud.avatar_picker.visible
		var panel_open := hud.station_page.visible or hud.workshop_page.visible
		var modal_open := hud.page.visible or hud.dialogue.visible or hud.storage_page.visible or hud.inventory_page.visible or picker_open or panel_open
		if placement_active:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_B:
				cancel_placement_mode()
			elif event.keycode in [KEY_R, KEY_Q]:
				toggle_placement_flip()
			elif event.keycode in [interact_key, KEY_F, KEY_ENTER, KEY_SPACE]:
				confirm_placement_mode()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_B:
			if hud.workshop_page.visible:
				hud.close_workshop()
			else:
				_close_all_modals()
				hud.open_workshop(farm, multiplayer.get_unique_id(), "stations")
			sound.play(self, camera.position, "tool", -16)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C and not get_viewport().gui_get_focus_owner() is LineEdit:
			if picker_open:
				hud.close_avatar_picker()
			else:
				_close_all_modals()
				hud.toggle_avatar_picker()
			sound.play(self, camera.position, "tool", -16)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_I, KEY_TAB] and not get_viewport().gui_get_focus_owner() is LineEdit:
			if hud.inventory_page.visible:
				hud.close_inventory()
			else:
				_close_all_modals()
				hud.open_inventory(farm, multiplayer.get_unique_id())
			sound.play(self, camera.position, "tool", -16)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_J and not get_viewport().gui_get_focus_owner() is LineEdit:
			if hud.page.visible:
				hud.toggle()
			elif bool(farm.state.book_found):
				_close_all_modals()
				hud.enter_village(0)
			else:
				hud.status("Procure o Livro da Floresta na casa abandonada.")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R and not modal_open:
			use_consume()
			get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode < KEY_1 + hud.slot_order.size() and not modal_open:
			var logical := int(hud.slot_order[int(event.keycode) - KEY_1])
			if logical >= 5: hud.usable_activate_requested.emit(logical - 5)
			elif farm.has_tool(logical): hud.inventory_tool_requested.emit(logical)
			else: report_blocked("Fabrique %s no tronco de criação" % Survival.TOOL_NAMES[logical])
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if hud.station_page.visible: hud.close_station_panel()
			elif hud.workshop_page.visible: hud.close_workshop()
			elif hud.avatar_picker and hud.avatar_picker.visible: hud.close_avatar_picker()
			elif hud.inventory_page.visible: hud.close_inventory()
			elif hud.storage_page.visible: hud.close_storage()
			elif hud.page.visible: hud.toggle()
			else: hud.enter_village(5)
			get_viewport().set_input_as_handled()
		elif not modal_open and event.keycode in [interact_key, KEY_F]:
			use_target()
			get_viewport().set_input_as_handled()
	if placement_active and event is InputEventMouseMotion and placement_dragging:
		var world_m := get_global_mouse_position()
		var dx := world_m.x - placement_drag_origin.x
		if absf(dx) > 14.0:
			var want_flip := dx < 0.0
			if want_flip != placement_flip:
				placement_flip = want_flip
				sound.play(self, placement_drag_origin, "tool", -15)
				hud.status(_placement_status_text())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and not hud.page.visible and not hud.storage_page.visible and not hud.inventory_page.visible and not hud.station_page.visible and not hud.workshop_page.visible and not (hud.avatar_picker and hud.avatar_picker.visible):
		if placement_active:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					placement_dragging = true
					placement_drag_origin = placement_pos
				elif placement_dragging:
					placement_dragging = false
					confirm_placement_mode()
				get_viewport().set_input_as_handled()
				return
			elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_placement_mode()
				get_viewport().set_input_as_handled()
				return
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				toggle_placement_flip()
				get_viewport().set_input_as_handled()
				return
		if not event.pressed:
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if event.ctrl_pressed:
				var z := clampf(camera.zoom.x - step * 0.1, 0.86, 1.75)
				camera.zoom = Vector2.ONE * z
			elif not hud.dialogue.visible and actors.has(multiplayer.get_unique_id()):
				var me_w := multiplayer.get_unique_id()
				hud.cycle_tool(step, actors[me_w], farm, me_w)
				sound.play(self, actors[me_w].position, "tool", -17)
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if placement_active or sleeping_busy or hud.is_intro_open() or hud.cover.visible or hud.dialogue.visible or hud.storage_page.visible or hud.page.visible or hud.inventory_page.visible or hud.station_page.visible or hud.workshop_page.visible or (hud.avatar_picker and hud.avatar_picker.visible):
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var me := multiplayer.get_unique_id()
		if not actors.has(me): return
		var world_mouse := get_global_mouse_position()
		var actor_pos: Vector2 = (actors[me] as Node2D).position
		var drop := wildlife.nearest_drop(farm, world_mouse, 34.0)
		if not drop.is_empty() and actor_pos.distance_to(farm.state.hunting_drops[drop].pos) <= Wildlife.DROP_REACH:
			target = drop
			use_target()
			return
		var selected := land.nearest(world_mouse, true)
		if hud.tool_id == 4 and farm.has_tool(4) and not land.inside_building("home", actor_pos):
			if selected in ["healer", "elder", "hunter_npc", "craftsman"] and actor_pos.distance_to(land.anchors[selected]) <= 74.0:
				target = selected
				use_target()
				return
			var aim: Vector2 = world_mouse - (actor_pos + ARROW_OFFSET)
			if connected:
				request_hunt.rpc_id(1, aim)
			else:
				perform_hunt(1, aim)
			return
		if land.in_water(world_mouse) and actor_pos.distance_to(world_mouse) < 240 and not shore_method(me, hud.tool_id).is_empty():
			if connected: request_shore_fishing.rpc_id(1, hud.tool_id)
			else: fish_from_shore(me, hud.tool_id)
			return
		if selected == "": return
		var reach := 44.0 if (Survival.HERB_SPOTS.has(selected) or Survival.WOOD_SPOTS.has(selected)) else (74.0 if land.residents.has(selected) else 68.0)
		if land.inside_building("home", land.anchors[selected]) != land.inside_building("home", actor_pos): return
		if actor_pos.distance_to(land.anchors[selected]) <= reach:
			target = selected
			use_target()

func use_consume() -> void:
	var me := multiplayer.get_unique_id()
	if hud.tool_id == 1 and farm.has_tool(1):
		if connected:
			request_drink.rpc_id(1)
		else:
			perform_drink(me)
		return
	if connected:
		request_consume.rpc_id(1)
	else:
		perform_consume(me)

@rpc("any_peer", "call_remote", "reliable")
func request_drink() -> void:
	if not multiplayer.is_server(): return
	perform_drink(multiplayer.get_remote_sender_id())

func perform_drink(id: int) -> bool:
	var msg := farm.drink_from_gourd(id)
	if msg.is_empty():
		var reason := "Cuia vazia · encha no igarapé ou lago para beber"
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	dirty = true
	if actors.has(id):
		feedback(id, "", msg, "water")
		if online: feedback.rpc(id, "", msg, "water")
		if multiplayer.get_unique_id() == id:
			spawn_float_text(actors[id].position - Vector2(0, 52), "Água fresca!", Color("#7ecce8"))
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_consume(slot_idx: int = -1) -> void:
	if not multiplayer.is_server(): return
	perform_consume(multiplayer.get_remote_sender_id(), slot_idx)

func perform_consume(id: int, slot_idx: int = -1) -> bool:
	var msg := farm.consume_hand(id) if slot_idx == -1 else farm.consume_slot(id, slot_idx)
	if msg.is_empty():
		if id == multiplayer.get_unique_id():
			report_blocked("Selecione um alimento ou remédio na Barra de Itens Usáveis para usar.")
		elif online:
			report_blocked.rpc_id(id, "Selecione um alimento ou remédio na Barra de Itens Usáveis para usar.")
		return false
	dirty = true
	if actors.has(id):
		feedback(id, "", msg, "heal")
		if online: feedback.rpc(id, "", msg, "heal")
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_select_inventory_slot(slot_idx: int) -> void:
	if not multiplayer.is_server(): return
	farm.select_inventory_slot(multiplayer.get_remote_sender_id(), slot_idx)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_inventory_swap(a: int, b: int) -> void:
	if not multiplayer.is_server(): return
	farm.swap_inventory_slots(multiplayer.get_remote_sender_id(), a, b)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_inventory_drop(slot_idx: int) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	var msg := farm.drop_inventory_slot(id, slot_idx)
	if not msg.is_empty():
		dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_inventory_sort() -> void:
	if not multiplayer.is_server(): return
	farm.sort_inventory(multiplayer.get_remote_sender_id())
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_usable_assign(usable_idx: int, inv_slot_idx: int) -> void:
	if not multiplayer.is_server(): return
	perform_usable_assign(multiplayer.get_remote_sender_id(), usable_idx, inv_slot_idx)

func perform_usable_assign(id: int, usable_idx: int, inv_slot_idx: int) -> void:
	farm.assign_usable_slot(id, usable_idx, inv_slot_idx)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_usable_swap(a: int, b: int) -> void:
	if not multiplayer.is_server(): return
	perform_usable_swap(multiplayer.get_remote_sender_id(), a, b)

func perform_usable_swap(id: int, a: int, b: int) -> void:
	farm.swap_usable_slots(id, a, b)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_usable_clear(usable_idx: int) -> void:
	if not multiplayer.is_server(): return
	perform_usable_clear(multiplayer.get_remote_sender_id(), usable_idx)

func perform_usable_clear(id: int, usable_idx: int) -> void:
	farm.clear_usable_slot(id, usable_idx)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_usable_select(usable_idx: int) -> void:
	if not multiplayer.is_server(): return
	perform_usable_select(multiplayer.get_remote_sender_id(), usable_idx)

func perform_usable_select(id: int, usable_idx: int) -> void:
	farm.select_usable_slot(id, usable_idx)
	dirty = true

@rpc("any_peer", "call_remote", "reliable")
func request_hunt(aim: Vector2) -> void:
	if not multiplayer.is_server(): return
	perform_hunt(multiplayer.get_remote_sender_id(), aim)

func perform_hunt(id: int, aim: Vector2) -> bool:
	if not actors.has(id) or not farm.has_tool(4): return false
	var position: Vector2 = actors[id].position
	if land.inside_building("home", position) or land.in_water(position): return false
	if Time.get_ticks_msec() - int(last_hunt_actions.get(id, -1000)) < 480: return false
	var origin := position + ARROW_OFFSET
	var res: Dictionary = wildlife.shoot_arrow(id, origin, aim, farm)
	if not res.get("fired", false):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.message))
		elif online: report_blocked.rpc_id(id, str(res.message))
		return false
	last_hunt_actions[id] = Time.get_ticks_msec()
	dirty = true
	wildlife.sync_drops(farm, land.display)
	show_arrow_shot(id, origin, res.end, bool(res.get("hit", false)), str(res.message))
	if online:
		show_arrow_shot.rpc(id, origin, res.end, bool(res.get("hit", false)), str(res.message))
	return true

func perform_collect_drop(id: int, key: String) -> bool:
	var actor: Node2D = actors[id]
	if land.inside_building("home", actor.position): return false
	var drop: Dictionary = farm.state.hunting_drops.get(key, {})
	if drop.is_empty(): return false
	var pos: Vector2 = drop.pos
	var message := wildlife.collect_drop(farm, id, key, actor.position)
	if message.is_empty(): return false
	dirty = true
	wildlife.sync_drops(farm, land.display)
	feedback(id, key, message, "harvest", pos)
	if online: feedback.rpc(id, key, message, "harvest", pos)
	return true

@rpc("authority", "call_remote", "reliable")
func show_arrow_shot(id: int, from_pt: Vector2, to_pt: Vector2, hit: bool, msg: String) -> void:
	var dir := (to_pt - from_pt).normalized()
	if actors.has(id):
		var w: Actor = actors[id]
		w.last_dir = dir
		w.aim_angle = dir.angle() if dir.x >= 0.0 else (PI - dir.angle())
		w.activity = "hunt"
		w.action_duration = 0.50
		w.action_time = 0.50
	sound.play(self, from_pt, "discover" if hit else "bow", -9)
	if multiplayer.get_unique_id() == id:
		hud.status(msg)
		if hit:
			add_trauma(0.14)
			spawn_float_text(to_pt - Vector2(0, 32), "Acertou!", Color("#ffdf73"))
	if DisplayServer.get_name() != "headless":
		var streak := Line2D.new()
		streak.width = 2.0
		streak.default_color = Color("#f5e3a4", 0.72)
		streak.points = PackedVector2Array([from_pt, from_pt.lerp(to_pt, 0.15)])
		add_child(streak)
		var arrow_spr := Sprite2D.new()
		if art.textures.has("arrow"):
			arrow_spr.texture = art.textures["arrow"]
			arrow_spr.scale = Vector2.ONE * (28.0 / maxf(1.0, float(arrow_spr.texture.get_width())))
		arrow_spr.rotation = dir.angle()
		arrow_spr.position = from_pt
		arrow_spr.z_index = 40
		add_child(arrow_spr)
		var tw := arrow_spr.create_tween().set_parallel(true)
		tw.tween_method(func(t: float) -> void:
			var a := from_pt.lerp(to_pt, maxf(0.0, t - 0.18))
			var b := from_pt.lerp(to_pt, t)
			streak.points = PackedVector2Array([a, b])
			arrow_spr.position = b, 0.08, 1.0, 0.18)
		tw.chain().tween_callback(func() -> void:
			streak.queue_free()
			arrow_spr.queue_free())

func _placement_status_text() -> String:
	var orient := "Esquerda" if placement_flip else "Direita"
	var label_name := "a Fogueira" if placement_kind == "campfire" else str(farm.station_def(placement_kind).name)
	return "Posicione %s em solo seco · [R / Q / Roda do mouse / Arrastar] Girar · Direção: %s · [Clique / E] Construir · [Esc / Botão Direito] Cancelar" % [label_name, orient]

func enter_placement_mode(kind: String) -> void:
	var me := multiplayer.get_unique_id()
	if kind == "campfire" and farm.inventory_total(me, "Lenha") < 2:
		report_blocked("Você precisa de 2× Lenha para posicionar uma fogueira.")
		return
	if kind != "campfire":
		var sdef := farm.station_def(kind)
		if sdef.is_empty(): return
		if not farm.has_ingredients(me, sdef.get("cost", {})):
			report_blocked("Faltam materiais na mochila para construir %s." % str(sdef.name))
			return
	hud.close_workshop()
	hud.close_station_panel()
	placement_active = true
	placement_kind = kind
	placement_spot_key = ""
	placement_flip = false
	placement_dragging = false
	hud.status(_placement_status_text())

func toggle_placement_flip() -> void:
	if not placement_active:
		return
	placement_flip = not placement_flip
	sound.play(self, placement_pos if placement_pos != Vector2.ZERO else camera.position, "tool", -15)
	hud.status(_placement_status_text())

func cancel_placement_mode() -> void:
	placement_active = false
	placement_spot_key = ""
	placement_flip = false
	placement_dragging = false
	if placement_rig:
		placement_rig.visible = false
	hud.status("Posicionamento cancelado.")

func confirm_placement_mode() -> void:
	if not placement_active: return
	var pos := placement_pos
	var kind := placement_kind
	var flip_v := placement_flip
	if not land.can_place_world_object(pos, 56.0, kind != "campfire"):
		report_blocked("Local obstruído ou perto demais de trilhas/água/estruturas!")
		return
	placement_active = false
	placement_spot_key = ""
	placement_flip = false
	placement_dragging = false
	if placement_rig:
		placement_rig.visible = false
	if kind == "campfire":
		if connected: request_place_campfire.rpc_id(1, pos, flip_v)
		else: perform_place_campfire(1, pos, flip_v)
	else:
		if connected: request_place_station.rpc_id(1, kind, pos, flip_v)
		else: perform_place_station(1, kind, pos, flip_v)

@rpc("any_peer", "call_remote", "reliable")
func request_place_station_at_spot(station_type: String, spot_key: String) -> void:
	if not multiplayer.is_server(): return
	perform_place_station_at_spot(multiplayer.get_remote_sender_id(), station_type, spot_key)

func perform_place_station_at_spot(id: int, station_type: String, spot_key: String) -> bool:
	if not Layout.STATION_BUILD_SPOTS.has(spot_key):
		if id == multiplayer.get_unique_id(): report_blocked("Marco de construção inválido.")
		return false
	var pos: Vector2 = Layout.STATION_BUILD_SPOTS[spot_key]
	var res := farm.place_station(id, station_type, pos, spot_key)
	if not bool(res.get("ok", false)):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.msg))
		elif online: report_blocked.rpc_id(id, str(res.msg))
		return false
	dirty = true
	land.refresh(farm)
	feedback(id, str(res.key), str(res.msg), "unlock")
	if online: feedback.rpc(id, str(res.key), str(res.msg), "unlock")
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_place_campfire(pos: Vector2, flip_h: bool = false) -> void:
	if not multiplayer.is_server(): return
	perform_place_campfire(multiplayer.get_remote_sender_id(), pos, flip_h)

func perform_place_campfire(id: int, pos: Vector2, flip_h: bool = false) -> bool:
	if not land.can_place_world_object(pos):
		if id == multiplayer.get_unique_id(): report_blocked("Local inválido para fogueira.")
		return false
	var res := farm.place_campfire(id, pos, flip_h)
	if not bool(res.get("ok", false)):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.msg))
		elif online: report_blocked.rpc_id(id, str(res.msg))
		return false
	dirty = true
	land.refresh(farm)
	feedback(id, str(res.key), str(res.msg), "unlock")
	if online: feedback.rpc(id, str(res.key), str(res.msg), "unlock")
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_place_station(station_type: String, pos: Vector2, flip_h: bool = false) -> void:
	if not multiplayer.is_server(): return
	perform_place_station(multiplayer.get_remote_sender_id(), station_type, pos, flip_h)

func perform_place_station(id: int, station_type: String, pos: Vector2, flip_h: bool = false) -> bool:
	if not land.can_place_world_object(pos, 56.0, true):
		if id == multiplayer.get_unique_id(): report_blocked("Local inválido para instalar equipamento.")
		return false
	var res := farm.place_station(id, station_type, pos, "", flip_h)
	if not bool(res.get("ok", false)):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.msg))
		elif online: report_blocked.rpc_id(id, str(res.msg))
		return false
	dirty = true
	land.refresh(farm)
	feedback(id, str(res.key), str(res.msg), "unlock")
	if online: feedback.rpc(id, str(res.key), str(res.msg), "unlock")
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_station_recipe(station_key: String, recipe_id: String) -> void:
	if not multiplayer.is_server(): return
	perform_station_recipe(multiplayer.get_remote_sender_id(), station_key, recipe_id)

func perform_station_recipe(id: int, station_key: String, recipe_id: String) -> bool:
	if not actors.has(id) or not land.anchors.has(station_key): return false
	var pos: Vector2 = actors[id].position
	var station: Vector2 = land.anchors[station_key]
	if pos.distance_to(station) > 68.0 or land.zone_for_point(pos) != land.zone_for_point(station):
		var reason := "Aproxime-se da estação para iniciar o preparo."
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	var res := farm.start_station_recipe(id, station_key, recipe_id)
	if not bool(res.get("ok", false)):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.msg))
		elif online: report_blocked.rpc_id(id, str(res.msg))
		return false
	dirty = true
	land.refresh(farm)
	feedback(id, station_key, str(res.msg), "sizzle")
	if online: feedback.rpc(id, station_key, str(res.msg), "sizzle")
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_craft_utensil(utensil_id: String) -> void:
	if not multiplayer.is_server(): return
	perform_craft_utensil(multiplayer.get_remote_sender_id(), utensil_id)

func perform_craft_utensil(id: int, utensil_id: String) -> bool:
	var res := farm.craft_utensil(id, utensil_id)
	if not bool(res.get("ok", false)):
		if id == multiplayer.get_unique_id(): report_blocked(str(res.msg))
		elif online: report_blocked.rpc_id(id, str(res.msg))
		return false
	dirty = true
	feedback(id, "", str(res.msg), "unlock")
	if online: feedback.rpc(id, "", str(res.msg), "unlock")
	if hud.workshop_page.visible and id == multiplayer.get_unique_id():
		hud.refresh_workshop(farm, id)
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_shelter_apply(mat_name: String) -> void:
	if not multiplayer.is_server(): return
	perform_shelter_apply(multiplayer.get_remote_sender_id(), mat_name)

func perform_shelter_apply(id: int, mat_name: String) -> bool:
	var msg := farm.apply_shelter_from_inventory(id, mat_name)
	if "Falta " in msg or "totalmente" in msg:
		if id == multiplayer.get_unique_id(): report_blocked(msg)
		elif online: report_blocked.rpc_id(id, msg)
		return false
	dirty = true
	land.refresh(farm)
	feedback(id, "shelter_work", msg, "unlock" if "evoluída" in msg else "chop")
	if online: feedback.rpc(id, "shelter_work", msg, "unlock" if "evoluída" in msg else "chop")
	if hud.workshop_page.visible and id == multiplayer.get_unique_id():
		hud.refresh_workshop(farm, id)
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_zone_travel(exit_key: String) -> void:
	if not multiplayer.is_server(): return
	perform_zone_travel(multiplayer.get_remote_sender_id(), exit_key)

func perform_zone_travel(id: int, exit_key: String) -> void:
	if not Layout.ZONE_EXITS.has(exit_key) or not actors.has(id): return
	var ecfg: Dictionary = Layout.ZONE_EXITS[exit_key]
	if not (ecfg.rect as Rect2).grow(56.0).has_point(actors[id].position): return
	actors[id].position = ecfg.arrival
	if destinations.has(id): destinations[id] = ecfg.arrival
	farm.mark_zone_visited(str(ecfg.target_zone), id)
	dirty = true
	var zname: String = Layout.ZONE_NAMES.get(str(ecfg.target_zone), "")
	if id == multiplayer.get_unique_id():
		hud.status("Região: %s" % zname)
	elif online:
		feedback.rpc_id(id, exit_key, "Região: %s" % zname, "discover")

func _cross_cabin_door(peer: int, dest: Vector2) -> void:
	if not actors.has(peer): return
	if test_mode or DisplayServer.get_name() == "headless" or peer != multiplayer.get_unique_id():
		actors[peer].position = dest
		sound.play(self, dest, "wood", -14)
		return
	if door_busy: return
	door_busy = true
	sound.play(self, dest, "wood", -12)
	await hud.fade_sleep(0.75, 0.14).finished
	if actors.has(peer):
		actors[peer].position = dest
		actors[peer].velocity = Vector2.ZERO
	await hud.fade_sleep(0.0, 0.16).finished
	door_busy = false

func _spawn_foot_dust(pos: Vector2) -> void:
	if DisplayServer.get_name() == "headless": return
	var puff := CPUParticles2D.new()
	puff.texture = art.soft_dot_texture()
	puff.position = pos + Vector2(0, 2)
	puff.one_shot = true
	puff.amount = 4
	puff.lifetime = 0.35
	puff.explosiveness = 0.90
	puff.direction = Vector2(0, -1)
	puff.spread = 55.0
	puff.gravity = Vector2(0, 12)
	puff.initial_velocity_min = 8.0
	puff.initial_velocity_max = 18.0
	puff.scale_amount_min = 2.0
	puff.scale_amount_max = 3.5
	puff.color = Color("#b59870", 0.42)
	puff.z_index = 18
	add_child(puff)
	puff.finished.connect(puff.queue_free)
	puff.emitting = true

func play_zone_transition(exit_key: String) -> void:
	if sleeping_busy or not Layout.ZONE_EXITS.has(exit_key): return
	sleeping_busy = true
	await hud.fade_sleep(0.88, 0.24).finished
	if connected:
		request_zone_travel.rpc_id(1, exit_key)
	else:
		perform_zone_travel(multiplayer.get_unique_id(), exit_key)
	await get_tree().create_timer(0.08).timeout
	await hud.fade_sleep(0.0, 0.26).finished
	sleeping_busy = false

func update_fishing_pose(peer: int, avatar: Actor) -> void:
	var key := farm.fishing_job_key(peer)
	var job: Dictionary = farm.state.jobs.get(key, {})
	avatar.swimming = land.in_water(avatar.position)
	avatar.wading = avatar.swimming and land.fishing_bank(avatar.position, true)
	if not connected and not job.is_empty():
		var departed := avatar.position.distance_to(Vector2(job.x, job.y)) > Survival.FISHING_REACH
		var wrong_terrain := not avatar.wading if job.method == "net" else avatar.swimming
		if departed or wrong_terrain:
			farm.state.jobs.erase(key)
			job = {}
			dirty = true
	avatar.shore_float = Vector2.ZERO
	avatar.fishing_active = job.get("method") == "rod"
	avatar.fishing_biting = avatar.fishing_active and (farm.can_tend(key) or farm.state.time >= job.ready)
	if avatar.fishing_active:
		avatar.shore_float = Vector2(job.cast_x, job.cast_y)
		avatar.last_dir = avatar.position.direction_to(avatar.shore_float)

func shore_method(id: int, tool: int) -> String:
	if not actors.has(id): return ""
	var method := "rod" if tool == 3 else ("net" if tool == 0 else "")
	if not farm.can_use_fishing_gear(id, method): return ""
	var pos: Vector2 = actors[id].position
	return method if land.fishing_cast(pos, method == "net") != Vector2.ZERO else ""

@rpc("any_peer", "call_remote", "reliable")
func request_shore_fishing(tool: int) -> void:
	if multiplayer.is_server(): fish_from_shore(multiplayer.get_remote_sender_id(), tool)

func fish_from_shore(id: int, tool: int) -> bool:
	var method := shore_method(id, tool)
	if method.is_empty(): return false
	var pos: Vector2 = actors[id].position
	var cast := land.fishing_cast(pos, method == "net")
	var job: Dictionary = farm.state.jobs.get(farm.fishing_job_key(id), {})
	var aim := cast if job.get("method") != method else Vector2(job.cast_x, job.cast_y)
	var msg := farm.fish(id, method, pos, cast)
	if msg.is_empty(): return false
	dirty = true
	feedback(id, method, msg, "fish", aim)
	if online: feedback.rpc(id, method, msg, "fish", aim)
	return true

func fishing_has_priority(id: int, method: String) -> bool:
	if method.is_empty(): return false
	if target.is_empty() or target in ["pier", "foz_pier", "stream_water", "water_varzea"]: return true
	var job: Dictionary = farm.state.jobs.get(farm.fishing_job_key(id), {})
	return job.get("method") == method or ((method == "rod" or method == "net") and target != "costa_peixe" and not target.begins_with("campfire_") and not target.begins_with("camp_") and not target.begins_with("st_") and not target.begins_with("spot_"))

func use_target() -> void:
	if joining: return
	var me := multiplayer.get_unique_id()
	if farm.state.hunting_drops.has(target):
		if connected: request_action.rpc_id(1, target, wildlife.drop_prompt(farm, target), hud.tool_id)
		else: perform(me, target)
		return
	if fishing_has_priority(me, shore_method(me, hud.tool_id)):
		if connected: request_shore_fishing.rpc_id(1, hud.tool_id)
		else: fish_from_shore(me, hud.tool_id)
		return
	if target.is_empty():
		if hud.tool_id == 4 and farm.has_tool(4) and actors.has(me) and not land.inside_building("home", actors[me].position):
			var aim: Vector2 = actors[me].last_dir
			if connected: request_hunt.rpc_id(1, aim)
			else: perform_hunt(1, aim)
		return
	if target == "home" and actors.has(me) and not land.inside_building("home", actors[me].position):
		_cross_cabin_door(me, Layout.HOME_ENTRY)
		return
	if target.begins_with("spot_") and not farm.state.get("placed_stations", {}).has(target):
		hud.open_workshop(farm, me, "stations", target)
		return
	if target == "forest_book" and bool(farm.state.get("book_found", false)):
		if not test_mode and not connected:
			Save.write(farm)
		hud.enter_village(0)
		hud.refresh(farm, me, "", "E")
		return
	if target == "shelter_work":
		var hand_s: String = farm.hands.get(me, "")
		if not Survival.SHELTER_MAT_GAINS.has(hand_s):
			hud.open_workshop(farm, me, "shelter")
			return
	if farm.state.campfires.has(target) or farm.state.get("placed_stations", {}).has(target):
		var hand_c: String = farm.hands.get(me, "")
		if farm.state.jobs.has(target) and (farm.state.time >= float(farm.state.jobs[target].ready) or farm.can_tend(target)):
			pass
		elif farm.state.campfires.has(target) and (not farm.campfire_lit(target) or hand_c in ["Lenha", "Resina de breu"] or farm.recipes["campfire"].has(hand_c)):
			pass
		elif not farm.state.jobs.has(target):
			hud.open_station_panel(farm, me, target, farm.station_type_of(target))
			return
	if target == "table":
		var hand_t: String = farm.hands.get(me, "")
		var feast_t: Dictionary = farm.state.get("table_feast", {})
		if hand_t.is_empty() and int(feast_t.get("servings", 0)) <= 0 and not farm.state.storage.is_empty():
			hud.open_storage(farm, me)
			return
	if target == "bed" and not connected and not test_mode and DisplayServer.get_name() != "headless":
		play_hammock_sleep(me)
		return
	if connected:
		request_action.rpc_id(1, target, farm.prompt(me, target, hud.tool_id), hud.tool_id)
	else:
		perform(1, target, hud.tool_id)

func play_hammock_sleep(id: int) -> void:
	if sleeping_busy or not actors.has(id) or not land.anchors.has("bed"): return
	sleeping_busy = true
	var w: Actor = actors[id]
	w.position = land.anchors["bed"] + Vector2(0, -10)
	w.sleeping = true
	w.sleep_time = 0.0
	spawn_float_text(w.position - Vector2(0, 48), "Zzz...", Color("#dce8ff"))
	sound.play(self, w.position, "heal", -14)
	await hud.fade_sleep(0.86, 0.85).finished
	perform(id, "bed")
	await get_tree().create_timer(0.25).timeout
	await hud.fade_sleep(0.0, 0.75).finished
	if actors.has(id):
		actors[id].sleeping = false
		actors[id].position = land.anchors["bed"] + Vector2(0, 24)
	sleeping_busy = false

@rpc("any_peer", "call_remote", "reliable")
func request_storage_action(item_name: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if not item_name.is_empty():
		perform_storage_take(id, item_name)

func perform_storage_take(id: int, item_name: String) -> bool:
	if not actors.has(id) or not land.anchors.has("table"): return false
	if not land.inside_building("home", actors[id].position) or actors[id].position.distance_to(land.anchors["table"]) > 96.0: return false
	var text := farm.take_from_storage(id, item_name)
	if text.is_empty():
		var reason := "Mãos ocupadas · esvazie para retirar" if not farm.hands.get(id, "").is_empty() else "Item indisponível"
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	dirty = true
	feedback(id, "table", text, "wood")
	if online: feedback.rpc(id, "table", text, "wood")
	land.refresh(farm)
	return true

@rpc("any_peer", "call_remote", "reliable")
func request_action(key: String, expected_action: String, tool: int) -> void:
	if not multiplayer.is_server() or not Survival.TOOL_NAMES.has(tool): return
	var id := multiplayer.get_remote_sender_id()
	var current_drop := wildlife.drop_prompt(farm, key)
	if not current_drop.is_empty():
		if expected_action == current_drop: perform(id, key, tool)
		return
	if not land.anchors.has(key): return
	var cur_prompt := farm.prompt(id, key, tool)
	var coop_shelter: bool = (key == "shelter_work" and not str(farm.hands.get(id, "")).is_empty() and expected_action.begins_with("Aplicar %s na reforma" % str(farm.hands[id]).to_lower()))
	if cur_prompt == expected_action or coop_shelter:
		perform(id, key, tool)

func perform(id: int, key: String, tool: int = 0) -> bool:
	if not actors.has(id): return false
	if farm.state.hunting_drops.has(key): return perform_collect_drop(id, key)
	if not land.anchors.has(key): return false
	if key == "home" and not land.inside_building("home", actors[id].position) and actors[id].position.distance_to(land.anchors["home"]) <= 74.0:
		_cross_cabin_door(id, Layout.HOME_ENTRY)
		return true
	if (key == "pier" or key == "foz_pier") and tool == 3:
		return actors[id].position.distance_to(land.anchors[key]) <= 68.0 and fish_from_shore(id, tool)
	if key in Layout.HOME_INDOOR and not land.inside_building("home", actors[id].position): return false
	var reach := 44.0 if (Survival.HERB_SPOTS.has(key) or Survival.WOOD_SPOTS.has(key)) else (74.0 if land.residents.has(key) else 68.0)
	if actors[id].position.distance_to(land.anchors[key]) > reach: return false
	if Time.get_ticks_msec() - int(last_actions.get(id, -1000)) < 210: return false
	last_actions[id] = Time.get_ticks_msec()
	var knew_boar: bool = key == "boar_tracks" and "Javali" in farm.state.book
	var text := farm.act(id, key, tool)
	if text.is_empty():
		var reason := farm.prompt(id, key, tool)
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	dirty = true
	var kind := "wood"
	if farm.state.campfires.has(key):
		kind = "fire" if ("acesa" in text or "Lenha" in text or "Resina" in text) else ("sizzle" if "ponto" in text else "meal")
	elif farm.state.get("placed_stations", {}).has(key):
		kind = "fire" if "aceso" in text else ("sizzle" if "ponto" in text else "mill")
	elif key == "shelter_work":
		kind = "unlock" if "evoluído" in text else "chop"
	elif key == "boar_tracks":
		kind = "discover" if not knew_boar and "Javali" in farm.state.book else "observe"
	elif key == "forest_book":
		kind = "discover"
		if not connected and (not test_mode or OS.get_user_data_dir().begins_with("/tmp/")):
			Save.write(farm)
	elif key in ["stream_water", "water_varzea"] or "água fresca" in text or "abastecida" in text:
		kind = "water"
	elif key in ["healer", "elder", "hunter_npc", "craftsman"]:
		if "Pajé" in text and ("cura" in text or "Tratei" in text or "Antídoto" in text):
			kind = "heal"
		elif "Troquei" in text:
			kind = "unlock"
		else:
			kind = "voice"
	elif key in ["table", "bed"]:
		kind = "heal"
	elif Survival.HERB_SPOTS.has(key) or Survival.GATHER_SPOTS.has(key):
		kind = "harvest"
	elif Survival.GROVES.has(key.get_slice("/", 0)):
		kind = "harvest"
	elif key == "craft_bench":
		kind = "unlock"
	if "desandou" in text or "Chuva forte!" in text:
		kind = "fail"
	feedback(id, key, text, kind)
	if online:
		feedback.rpc(id, key, text, kind)
	land.refresh(farm)
	_update_env()
	return true

@rpc("authority", "call_remote", "reliable")
func report_blocked(reason: String) -> void:
	hud.status(reason)
	if actors.has(multiplayer.get_unique_id()):
		sound.play(self, actors[multiplayer.get_unique_id()].position, "blocked", -16)

func spawn_float_text(pos: Vector2, text: String, color: Color) -> void:
	if DisplayServer.get_name() == "headless": return
	var now_ms := Time.get_ticks_msec()
	if text == _last_float_msg and (now_ms - _last_float_ms) < 650:
		return
	var y_bump := -22.0 if (now_ms - _last_float_ms) < 420 else 0.0
	_last_float_msg = text
	_last_float_ms = now_ms
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(82, -y_bump)
	lbl.custom_minimum_size.x = 164
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#1b130a"))
	lbl.add_theme_constant_override("outline_size", 2)
	var fl_sb := StyleBoxFlat.new()
	fl_sb.bg_color = Color(0.10, 0.08, 0.05, 0.88)
	fl_sb.border_color = Color("#8e6c3f", 0.85)
	fl_sb.set_border_width_all(1)
	fl_sb.set_corner_radius_all(5)
	fl_sb.content_margin_left = 7
	fl_sb.content_margin_right = 7
	fl_sb.content_margin_top = 2
	fl_sb.content_margin_bottom = 2
	lbl.add_theme_stylebox_override("normal", fl_sb)
	lbl.z_index = 50
	add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 28, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)

func add_trauma(amount: float) -> void:
	if hud and hud.steady and hud.steady.button_pressed:
		cam_trauma = 0.0
		return
	cam_trauma = clampf(cam_trauma + amount, 0.0, 1.0)

@rpc("authority", "call_remote", "reliable")
func feedback(id: int, key: String, message: String, kind: String, cast: Vector2 = Vector2.ZERO) -> void:
	if key in ["healer", "elder", "hunter_npc", "craftsman"]:
		if actors.has(id): land.face_speaker(key, actors[id].position)
		if multiplayer.get_unique_id() == id:
			hud.show_dialogue(key, message)
		sound.play(self, land.anchors.get(key, camera.position), kind, -10 if kind in ["heal", "unlock"] else -15)
		return
	if multiplayer.get_unique_id() == id:
		hud.status(message)
	if key in ["boar_tracks", "boar_sighting"]:
		if kind == "discover":
			sound.play(self, land.anchors.get(key, camera.position), kind, -12)
		return
	var spot: Vector2 = land.anchors.get(key, actors[id].position if actors.has(id) else camera.position)
	if key.begins_with("hunt_"): spot = cast
	if actors.has(id):
		var worker: Actor = actors[id]
		var act_kind := "pick"
		if key in ["net", "rod"]:
			act_kind = "net" if key == "net" else "fish"
			worker.last_dir = worker.position.direction_to(cast)
		elif kind == "water": act_kind = "pour" if farm.has_tool(1) else "pick"
		elif kind in ["chop", "fire", "unlock"]: act_kind = "build"
		elif kind == "harvest": act_kind = "harvest"
		elif kind == "herb": act_kind = "pick"
		elif kind in ["meal", "sizzle", "mill"]: act_kind = "cook"
		if act_kind != "fish" and absf(spot.x - worker.position.x) > 3.0:
			worker.last_dir = worker.position.direction_to(spot)
		worker.activity = act_kind
		var dur: float = Survival.ACTION_DURATION.get(act_kind, 0.65)
		worker.action_duration = dur
		worker.action_time = dur
	sound.play(self, spot, kind, -8 if kind in ["unlock", "heal", "sizzle", "discover", "fire", "hurt"] else -11)
	if not key.is_empty() and land.visuals.has(key):
		var prop: Node2D = land.visuals[key]
		var bounce := prop.create_tween()
		bounce.tween_property(prop, "scale", Vector2(1.04, 0.96), 0.09)
		bounce.tween_property(prop, "scale", Vector2.ONE, 0.2)
	if multiplayer.get_unique_id() == id:
		if kind == "fire":
			spawn_float_text(spot - Vector2(0, 48), "🔥 Fogueira acesa!", Color("#ffc266"))
		elif kind == "sizzle":
			spawn_float_text(spot - Vector2(0, 50), "No ponto! ★", Color("#ffdf73"))
		elif kind == "discover":
			spawn_float_text(spot - Vector2(0, 52), "Novo saber registrado!", Color("#ffef9e"))
		elif kind == "unlock":
			add_trauma(0.14)
			if not ("fogueira" in message.to_lower() and "acesa" in message.to_lower()):
				spawn_float_text(spot - Vector2(0, 54), "Construído!", Color("#d8f59c"))
		elif kind == "heal":
			spawn_float_text(spot - Vector2(0, 52), "Saúde & Vigor!", Color("#b4f09c"))
		elif kind == "hurt":
			add_trauma(0.35)
			spawn_float_text(spot - Vector2(0, 52), "Perigo!", Color("#ff6e59"))
		elif kind == "faint":
			add_trauma(0.35)
			spawn_float_text(spot - Vector2(0, 52), "Desmaiou...", Color("#ff9e6e"))

	if DisplayServer.get_name() != "headless":
		var dust := CPUParticles2D.new()
		dust.texture = art.soft_dot_texture()
		dust.position = spot - Vector2(0, 16)
		dust.one_shot = true
		dust.amount = 12
		dust.lifetime = 0.55
		dust.explosiveness = 0.92
		dust.direction = Vector2.UP
		dust.spread = 65
		dust.gravity = Vector2(0, -25 if kind in ["fire", "heal", "unlock", "discover"] else 140)
		dust.initial_velocity_min = 32
		dust.initial_velocity_max = 64
		dust.scale_amount_min = 1.6
		dust.scale_amount_max = 3.2
		dust.color = {
			"fire": Color("#ff9c3b"), "unlock": Color("#ffed94"), "chop": Color("#d8a465"),
			"harvest": Color("#9ad462"), "herb": Color("#7de06e"), "heal": Color("#b8f5a2"),
			"water": Color("#7ecce8"), "fish": Color("#8ae2ff"), "discover": Color("#ffe894"),
			"seed": Color("#9c6d43"), "sizzle": Color("#ffbe4f"), "hurt": Color("#ff5b45"), "faint": Color("#ff9e6e")
		}.get(kind, Color("#e7c276"))
		add_child(dust)
		dust.finished.connect(dust.queue_free)
		dust.emitting = true

@rpc("any_peer", "call_remote", "unreliable_ordered")
func input_intent(dir: Vector2) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and directions.has(id) and dir.is_finite():
		directions[id] = dir.limit_length(1.55)

@rpc("authority", "call_remote", "reliable")
func receive_world(s: Dictionary, hands_map: Dictionary) -> void:
	if not connected: return
	# MP-001: Validar estado recebido antes de aplicar para prevenir corrupção
	if not farm.validate_net_state(s, farm.state):
		print("receive_world: estado inválido recebido, ignorando pacote")
		return
	var prev_q: Array = farm.state.get("quests_completed", []).duplicate() if _client_synced else []
	var prev_a: Array = farm.state.get("achievements", []).duplicate() if _client_synced else []
	farm.state = s
	farm.hands = hands_map
	if _client_synced:
		for qid: Variant in farm.state.get("quests_completed", []):
			if not prev_q.has(qid):
				var qd: Dictionary = farm.quest_def(str(qid))
				if not qd.is_empty():
					hud.queue_toast({"kind": "quest", "id": str(qid), "title": str(qd.title), "subtitle": str(qd.get("reward_label", "")), "icon": str(qd.get("icon", "home_diary"))})
					sound.play(self, camera.position, "unlock", -6.0)
		for aid: Variant in farm.state.get("achievements", []):
			if not prev_a.has(aid):
				var ad: Dictionary = farm.achievement_def(str(aid))
				if not ad.is_empty():
					hud.queue_toast({"kind": "achievement", "id": str(aid), "title": str(ad.title), "subtitle": str(ad.desc), "icon": str(ad.get("icon", "tacaca_bowl"))})
					sound.play(self, camera.position, "festival", -6.0)
	_client_synced = true
	land.refresh(farm)
	_update_env()
	if hud.storage_page.visible:
		hud.refresh_storage(farm, multiplayer.get_unique_id())

@rpc("authority", "call_remote", "unreliable_ordered")
func receive(positions: Dictionary, styles: Dictionary, fauna_snap: PackedInt32Array, clock: float) -> void:
	if not connected: return
	farm.state.time = clock
	for id: int in positions:
		if not actors.has(id):
			spawn(id)
			actors[id].position = positions[id]
	for id: int in actors.keys():
		if not positions.has(id):
			remove_actor(id)
	for peer: int in styles:
		if actors.has(peer):
			if actors[peer].appearance != styles[peer]:
				actors[peer].appearance = styles[peer]
				actors[peer].facing_key = ""
	destinations = positions
	wildlife.apply_net_packed(fauna_snap, clock)

@rpc("any_peer", "call_remote", "reliable")
func choose_survivor(index: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and actors.has(id) and index >= 0 and index < hud.NAMES.size():
		actors[id].appearance = index
		actors[id].facing_key = ""

func chat_submit(message: String) -> void:
	if connected: send_chat.rpc_id(1, message)
	elif online: post_chat(1, message)

@rpc("any_peer", "call_remote", "reliable")
func send_chat(message: String) -> void:
	if multiplayer.is_server():
		post_chat(multiplayer.get_remote_sender_id(), message)

func post_chat(id: int, message: String) -> void:
	var clean := message.strip_edges().replace("\n", " ").left(120)
	if clean.is_empty() or not actors.has(id): return
	var now := Time.get_ticks_msec()
	if now - int(chat_times.get(id, -1000)) < 650: return
	chat_times[id] = now
	var line := "%s · %s" % ["Anfitrião" if id == 1 else "Companheiro %04d" % (id % 10000), clean]
	show_chat(line)
	show_chat.rpc(line)

@rpc("authority", "call_remote", "reliable")
func show_chat(line: String) -> void:
	chat_history.append(line)
	if chat_history.size() > 3: chat_history.remove_at(0)
	hud.chat_lines.text = "\n".join(chat_history)
	if not hud.page.visible:
		hud.status(line)

func local_direction() -> Vector2:
	if hud.is_intro_open() or hud.station_page.visible or hud.workshop_page.visible or hud.dialogue.visible or hud.cover.visible or hud.page.visible or hud.storage_page.visible or hud.inventory_page.visible or (hud.avatar_picker and hud.avatar_picker.visible) or (not get_window().has_focus() and not test_mode):
		return Vector2.ZERO
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var jump := Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var sprinting := Input.is_key_pressed(KEY_SHIFT)
	var mx := float(int(right) - int(left)) * (1.48 if sprinting else 1.0)
	var my := -1.0 if jump else (1.0 if down else 0.0)
	return Vector2(mx, my)

func _physics_process(dt: float) -> void:
	if joining: return
	var id := multiplayer.get_unique_id()
	net_timer += dt
	var transmit := net_timer >= 0.085
	if transmit: net_timer = 0.0
	var dir := local_direction()

	if connected:
		if transmit:
			input_intent.rpc_id(1, dir)
		for peer: int in destinations:
			var avatar: Actor = actors[peer]
			avatar.life_stage = farm.life_stage()
			avatar.poisoned = farm.is_poisoned(peer)
			avatar.wounded = farm.is_wounded(peer)
			avatar.ill = farm.is_ill(peer)
			avatar.sunlit = land.inside_building("home", avatar.position) and not Weather.is_night(farm.state.time) and not Weather.raining(farm.state.time) and Rect2(4348, 668, 130, 88).has_point(avatar.position)
			var old := avatar.position
			avatar.position = avatar.position.lerp(destinations[peer], 1.0 - exp(-19.0 * dt))
			update_fishing_pose(peer, avatar)
			avatar.pose((avatar.position - old) / maxf(dt, 0.001), dt, farm.hands.get(peer, ""))
		wildlife.advance_remote(dt)
		wildlife.tick_ambient(dt, farm.state.time)
		wildlife.sync_visuals(farm.state.time)
	else:
		directions[1] = dir
		var warm_peers: Array = []
		var sprinting_peers: Array = []
		for peer: int in actors:
			var avatar: Actor = actors[peer]
			avatar.life_stage = farm.life_stage()
			avatar.poisoned = farm.is_poisoned(peer)
			avatar.wounded = farm.is_wounded(peer)
			avatar.ill = farm.is_ill(peer)
			avatar.sunlit = land.inside_building("home", avatar.position) and not Weather.is_night(farm.state.time) and not Weather.raining(farm.state.time) and Rect2(4348, 668, 130, 88).has_point(avatar.position)
			if avatar.sleeping:
				avatar.pose(Vector2.ZERO, dt, "")
				continue
			var intent: Vector2 = directions.get(peer, Vector2.ZERO)
			var in_h2o: bool = land.in_water(avatar.position)
			var v_peer := farm.ensure_peer(peer)
			var move_x := intent.x
			var want_jump := intent.y < -0.5
			var want_down := intent.y > 0.5
			if absf(move_x) > 1.1 and not in_h2o:
				if float(v_peer.stamina) <= 2.0:
					sprint_exhausted[peer] = true
				elif bool(sprint_exhausted.get(peer, false)) and float(v_peer.stamina) >= 18.0:
					sprint_exhausted[peer] = false
				if not bool(sprint_exhausted.get(peer, false)) and float(v_peer.stamina) > 2.0:
					farm.spend_stamina(peer, dt * 7.5)
					sprinting_peers.append(peer)
				else:
					move_x = signf(move_x)
			elif in_h2o and absf(move_x) > 1.0:
				move_x = signf(move_x)
			elif bool(sprint_exhausted.get(peer, false)) and float(v_peer.stamina) >= 18.0:
				sprint_exhausted[peer] = false

			var base_spd := (195.0 if farm.life_stage() <= 1 else (188.0 if farm.life_stage() == 2 else 174.0)) * farm.move_speed_mult(peer)
			if in_h2o:
				base_spd *= 0.68
			if avatar.poisoned or avatar.wounded:
				base_spd *= 0.84

			# Física lateral estilo Mario / Kirby / Crash 2D (gravidade, pulo, coyote time, plataformas e nado)
			var on_floor := avatar.is_on_floor()
			if on_floor:
				avatar.coyote_time = 0.10
			else:
				avatar.coyote_time = maxf(0.0, avatar.coyote_time - dt)
			if want_jump:
				avatar.jump_buffer = 0.10
			else:
				avatar.jump_buffer = maxf(0.0, avatar.jump_buffer - dt)

			var accel := 18.0 if (on_floor or in_h2o) else 10.5
			avatar.velocity.x = lerpf(avatar.velocity.x, move_x * base_spd, clampf(dt * accel, 0.0, 1.0))

			if in_h2o:
				var target_vy := (-150.0 if want_jump else (130.0 if want_down else 24.0))
				avatar.velocity.y = lerpf(avatar.velocity.y, target_vy, clampf(dt * 7.5, 0.0, 1.0))
				if want_jump and avatar.position.y <= Layout.WATER_SURFACE_Y + 20.0:
					avatar.velocity.y = -440.0
					avatar.jump_buffer = 0.0
			else:
				avatar.velocity.y = minf(avatar.velocity.y + 1280.0 * dt, 780.0)
				if want_down and on_floor and avatar.position.y < Layout.GROUND_Y - 12.0 and not land.inside_building("home", avatar.position):
					# Descer de plataforma elevada one-way
					avatar.position.y += 6.0
				elif avatar.jump_buffer > 0.0 and avatar.coyote_time > 0.0:
					avatar.velocity.y = -535.0
					avatar.coyote_time = 0.0
					avatar.jump_buffer = 0.0
					if peer == id:
						sound.play(self, avatar.position, "step", -12)
						_spawn_foot_dust(avatar.position)
				if not want_jump and avatar.velocity.y < -190.0:
					avatar.velocity.y = lerpf(avatar.velocity.y, -190.0, clampf(dt * 14.0, 0.0, 1.0))

			avatar.move_and_slide()
			var landed := avatar.is_on_floor() and not avatar.was_on_floor and not in_h2o
			avatar.was_on_floor = avatar.is_on_floor()
			avatar.airborne = not avatar.is_on_floor() and not in_h2o
			if landed and peer == id:
				sound.play(self, avatar.position, "step", -14)
				_spawn_foot_dust(avatar.position)

			var was_in := land.inside_building("home", avatar.position)
			if not was_in and want_down and absf(avatar.position.x - (Layout.SITES.home[0].x + float(land.doorways.home))) < 42.0 and absf(avatar.position.y - Layout.GROUND_Y) < 28.0:
				_cross_cabin_door(peer, Layout.HOME_ENTRY)
			elif was_in and want_down and absf(avatar.position.x - Layout.HOME_ROOM_ORIGIN.x) < 52.0:
				_cross_cabin_door(peer, Layout.HOME_PORCH)
			var clamp_box: Rect2 = Layout.HOME_FLOOR_RECT if land.inside_building("home", avatar.position) else land.zone_bounds(avatar.position)
			avatar.position = avatar.position.clamp(clamp_box.position, clamp_box.end)
			update_fishing_pose(peer, avatar)
			avatar.pose(avatar.velocity, dt, farm.hands.get(peer, ""))

			if farm.near_any_lit_fire(avatar.position, land.anchors, 175.0) or land.inside_building("home", avatar.position):
				warm_peers.append(peer)

		if online or not (sleeping_busy or hud.is_intro_open() or hud.cover.visible or hud.page.visible or hud.storage_page.visible or hud.inventory_page.visible or hud.station_page.visible or hud.workshop_page.visible):
			var faint_events: Array = farm.tick(dt, warm_peers, true, sprinting_peers)
			for fev: Dictionary in faint_events:
				dirty = true
				var fvictim: int = int(fev.peer)
				if actors.has(fvictim):
					actors[fvictim].position = Layout.HOME_PORCH
				feedback(fvictim, "", str(fev.message), "faint")
				if online:
					feedback.rpc(fvictim, "", str(fev.message), "faint")
			var w_events := wildlife.tick(dt, farm, actors, land.anchors, Callable(land, "inside_building"))
			for ev: Dictionary in w_events:
				if ev.kind == "sighting":
					dirty = true
					var observer := int(ev.peer)
					var sp_obs := str(ev.get("species", "Javali"))
					var message := "Você observou %s e registrou no Livro da Floresta." % sp_obs.to_lower()
					if observer == multiplayer.get_unique_id():
						feedback(observer, "boar_sighting", message, "discover")
					elif online:
						feedback.rpc_id(observer, observer, "boar_sighting", message, "discover")
				elif ev.kind == "illness":
					dirty = true
					var ill_peer := int(ev.peer)
					feedback(ill_peer, "", str(ev.message), "hurt")
					if online:
						feedback.rpc(ill_peer, "", str(ev.message), "hurt")
				elif ev.kind == "alert":
					sound.play(self, ev.pos, "hiss" if ev.species in Wildlife.VENOMOUS_SPECIES else "animal", -11)
				elif ev.kind == "telegraph":
					sound.play(self, ev.pos, "hiss" if ev.species in Wildlife.VENOMOUS_SPECIES else "animal", -9)
					if actors.has(int(ev.peer)) and multiplayer.get_unique_id() == int(ev.peer):
						spawn_float_text(Vector2(ev.pos) - Vector2(0, 42), "⚠ Cuidado!", Color("#ff9d5c"))
				elif ev.kind == "dodge":
					sound.play(self, ev.pos, "step", -11)
					if actors.has(int(ev.peer)) and multiplayer.get_unique_id() == int(ev.peer):
						spawn_float_text(actors[int(ev.peer)].position - Vector2(0, 56), "Esquivou!", Color("#a8f0b8"))
				elif ev.kind == "bite":
					dirty = true
					var victim: int = int(ev.peer)
					if "desmaiou" in str(ev.message) or "despertou" in str(ev.message):
						actors[victim].position = land.anchors.healer + Vector2(-28, 22) if "Pajé" in str(ev.message) else Layout.HOME_PORCH
					elif actors.has(victim):
						var vpos: Vector2 = actors[victim].position
						var ppos: Vector2 = Vector2(ev.get("pos", vpos))
						var away := (vpos - ppos).normalized() if vpos.distance_to(ppos) > 0.1 else Vector2.LEFT
						var kbox: Rect2 = Layout.HOME_FLOOR_RECT if land.inside_building("home", vpos) else land.zone_bounds(vpos)
						actors[victim].position = (vpos + away * 28.0).clamp(kbox.position, kbox.end)
					feedback(victim, "", str(ev.message), "hurt")
					if online:
						feedback.rpc(victim, "", str(ev.message), "hurt")

		state_timer += dt
		save_timer += dt
		if save_timer >= 14.0:
			save_timer = 0.0
			if not test_mode and not Save.write(farm):
				# Tentativa de retry antes de reportar falha
				if not Save.write(farm):
					hud.status("Falha ao salvar o progresso. Verifique espaço em disco.")
		if transmit:
			if dirty:
				land.refresh(farm)
				if not online or multiplayer.get_peers().is_empty():
					dirty = false
			if online and multiplayer.get_peers().size() > 0:
				var positions := {}
				var styles := {}
				var active_zones: Array[int] = []
				for peer: int in actors:
					positions[peer] = actors[peer].position
					styles[peer] = actors[peer].appearance
					var z := Wildlife._zone_of(actors[peer].position)
					if not active_zones.has(z):
						active_zones.append(z)
				receive.rpc(positions, styles, wildlife.serialize_net_packed(active_zones), farm.state.time)
				if dirty or state_timer > 0.75:
					receive_world.rpc(farm.state, farm.hands)
					dirty = false
					state_timer = 0.0

	if not actors.has(id): return
	var viewer: Vector2 = actors[id].position
	if last_foot.distance_to(viewer) < 12.0:
		foot_distance += last_foot.distance_to(viewer)
	last_foot = viewer
	if foot_distance > 43.0:
		foot_distance = 0.0
		if actors[id].swimming:
			sound.play(self, viewer, "water", -13)
		else:
			sound.play(self, viewer, "step", -14)
			if actors[id].velocity.length() > 180.0 and land.zone_for_point(viewer) != "home":
				_spawn_foot_dust(viewer)

	var cur_zone := land.zone_for_point(viewer)
	var in_home := cur_zone == "home"
	if cur_zone == "home":
		camera.limit_left = int(Layout.HOME_ROOM_ORIGIN.x) - 550
		camera.limit_top = int(Layout.HOME_ROOM_ORIGIN.y) - 490
		camera.limit_right = int(Layout.HOME_ROOM_ORIGIN.x) + 550
		camera.limit_bottom = int(Layout.HOME_ROOM_ORIGIN.y) + 220
		camera.position = viewer + Vector2(0, -100)
	else:
		var zr: Rect2 = Layout.ZONE_RECTS.get(cur_zone, Layout.ZONE_RECTS["mata"])
		camera.limit_left = int(zr.position.x)
		camera.limit_top = int(zr.position.y)
		camera.limit_right = int(zr.end.x)
		camera.limit_bottom = int(zr.end.y)
		var look_ahead := 72.0 * (1.0 if actors[id].last_dir.x >= 0.0 else -1.0)
		camera.position = Vector2(viewer.x + look_ahead, 360.0)
		land.update_parallax(camera.get_screen_center_position().x, cur_zone)
	if cur_zone != current_zone_id:
		current_zone_id = cur_zone
		camera.reset_smoothing()
		if not connected:
			farm.mark_zone_visited(cur_zone, id)

	zone_transition_cooldown = maxf(0.0, zone_transition_cooldown - dt)
	if not sleeping_busy and zone_transition_cooldown <= 0.0 and not hud.cover.visible and not hud.page.visible and not hud.dialogue.visible and not placement_active:
		for exit_k: String in Layout.ZONE_EXITS:
			var ecfg: Dictionary = Layout.ZONE_EXITS[exit_k]
			if str(ecfg.zone) == cur_zone and (ecfg.rect as Rect2).has_point(viewer):
				zone_transition_cooldown = 1.2
				play_zone_transition(exit_k)
				break

	var season_idx := Weather.season_index(farm.state.time)
	var is_night := Weather.is_night(farm.state.time)
	var is_raining := Weather.raining(farm.state.time)
	if season_idx != _last_flood_season:
		_last_flood_season = season_idx
		RenderingServer.global_shader_parameter_set("flood_level", 1.0 if season_idx == 0 else 0.0)
	ambience.update_mood(season_idx, is_night, is_raining, in_home, "mata" if in_home else cur_zone)

	weather.position = camera.position - Vector2(0, 200)
	var today := Weather.day_index(farm.state.time)
	if Weather.rain_coming(farm.state.time) and rain_warned_day != today:
		rain_warned_day = today
		hud.status("Nuvens carregadas! Chuva da tarde chegando em ~30 s — proteja sua fogueira.")
		sound.play(self, viewer, "mill", -15)
	if today != _announced_event_day and bool(farm.state.get("book_found", false)) and not hud.cover.visible and not hud.is_intro_open():
		_announced_event_day = today
		var dev: Dictionary = farm.daily_event()
		hud.status("Evento do Dia · %s: %s" % [str(dev.name), str(dev.desc)])
	weather.emitting = is_raining and not in_home
	weather.modulate = Color(0.86, 0.96, 0.94, 0.78)

	if breu_torch_halo:
		var torch_on := is_night and not in_home and str(farm.hands.get(id, "")) == "Resina de breu"
		breu_torch_halo.visible = torch_on
		if torch_on:
			breu_torch_halo.position = viewer - Vector2(0, 24)
			var fscale := 1.0 + 0.05 * sin(farm.state.time * 7.5)
			breu_torch_halo.scale = Vector2.ONE * fscale

	if cam_trauma > 0.0 and not (hud and hud.steady and hud.steady.button_pressed):
		cam_trauma = maxf(0.0, cam_trauma - dt * 1.8)
		cam_noise_t += dt * 42.0
		var shk := pow(cam_trauma, 2.0) * 10.0
		camera.offset = Vector2(
			cam_noise.get_noise_2d(0.0, cam_noise_t) * shk,
			cam_noise.get_noise_2d(100.0, cam_noise_t) * shk
		)
	else:
		cam_trauma = 0.0
		camera.offset = Vector2.ZERO

	land.update_environment(farm, dt)
	var fishing_now := bool((actors[id] as Actor).fishing_biting)
	if fishing_now and not _fishing_bite_prev:
		sound.play(self, viewer, "water", -8.0)
	_fishing_bite_prev = fishing_now
	land.reveal_rooms(viewer, dt)

	if placement_rig:
		placement_rig.visible = placement_active
		if placement_active:
			var mouse_w: Vector2 = get_global_mouse_position()
			var av: Actor = actors[id]
			if not placement_dragging:
				var snap_y := Layout.HOME_FLOOR_RECT.end.y if land.inside_building("home", viewer) else Layout.GROUND_Y
				var cand_x := mouse_w.x if absf(viewer.x - mouse_w.x) <= 240.0 else (viewer.x + (74.0 if av.last_dir.x >= 0.0 else -74.0))
				placement_spot_key = ""
				placement_pos = Vector2(cand_x, snap_y)
			else:
				placement_pos = placement_drag_origin
			var ok_place := land.can_place_world_object(placement_pos, 56.0, placement_kind != "campfire")
			var g_key := "campfire_unlit" if placement_kind == "campfire" else str(farm.station_def(placement_kind).get("sprite", "clay_oven"))
			var g_h := 42.0 if placement_kind == "campfire" else float(farm.station_def(placement_kind).get("height", 104))
			art.paint(placement_ghost, g_key, g_h)
			placement_ghost.flip_h = placement_flip
			placement_rig.position = placement_pos
			var tint_c := Color("#5ce67a", 0.78) if ok_place else Color("#ff645c", 0.78)
			placement_ghost.modulate = tint_c
			if placement_ring:
				placement_ring.default_color = tint_c
			if placement_arrow:
				placement_arrow.scale.x = -1.0 if placement_flip else 1.0
				placement_arrow.color = Color("#ffe580", 0.94) if ok_place else Color("#ff8f88", 0.94)
			if placement_hint_lbl:
				placement_hint_lbl.text = "✓ Posicionar · [R/Q] Girar · [Clique/E]" if ok_place else "✕ Local inválido (água, trilha ou obstáculo)"
				placement_hint_lbl.add_theme_color_override("font_color", Color("#b8f5c4") if ok_place else Color("#ffb0a8"))
				placement_hint_lbl.position = Vector2(-130.0, -g_h - 38.0)

	land.update_canopy_fade(viewer, get_process_delta_time())
	var drop := wildlife.nearest_drop(farm, viewer)
	target = land.nearest(viewer) if drop.is_empty() else drop
	highlight.visible = target != "" and not hud.page.visible and not placement_active
	if highlight.visible:
		highlight.position = land.anchors[target] if drop.is_empty() else farm.state.hunting_drops[drop].pos

	if not farm.pending_toasts.is_empty():
		var toasts := farm.pending_toasts.duplicate()
		farm.pending_toasts.clear()
		for toast_info: Dictionary in toasts:
			hud.queue_toast(toast_info)
			sound.play(self, viewer, "festival" if str(toast_info.get("kind", "")) == "achievement" else "unlock", -6.0)

	update_goal(id)
	hud.current_zone_label = "Casa" if in_home else (
		("Aldeia" if viewer.x > 3040.0 and viewer.x < 4180.0 else "Clareira") if land.zone_for_point(viewer) == "mata"
		else ("Várzea" if land.zone_for_point(viewer) == "varzea" else "Foz")
	)
	hud.refresh(farm, id, target, OS.get_keycode_string(interact_key))
	var method := shore_method(id, hud.tool_id)
	var override_hint := ""
	if not drop.is_empty():
		override_hint = "[%s] %s" % [OS.get_keycode_string(interact_key), wildlife.drop_prompt(farm, drop)]
	elif fishing_has_priority(id, method):
		override_hint = "[%s] %s" % [OS.get_keycode_string(interact_key), farm.fishing_prompt(id, method)]
	elif target.is_empty() and hud.tool_id == 4 and farm.has_tool(4):
		override_hint = "Saia da água para usar o arco" if land.in_water(viewer) else "Clique para disparar o arco"
	elif (target.is_empty() or target == "pier" or target == "foz_pier") and hud.tool_id == 3 and farm.has_tool(3):
		override_hint = "Chegue à margem para lançar a vara"
	if not override_hint.is_empty():
		if hud.hint.text != override_hint:
			hud.hint.text = override_hint
		hud.hint.visible = not hud.dialogue.visible

	for jkey: String in farm.state.jobs:
		if not indicators.has(jkey) and land.visuals.has(jkey):
			var js: Sprite2D = art.sprite("tacaca_bowl", 22)
			land.visuals[jkey].add_child(js)
			indicators[jkey] = js
			js.tree_exiting.connect(func() -> void: indicators.erase(jkey), CONNECT_ONE_SHOT)
	for key: String in indicators:
		var s: Sprite2D = indicators[key]
		s.visible = farm.state.jobs.has(key)
		if s.visible:
			var job: Dictionary = farm.state.jobs[key]
			var icon_key := Survival.item_icon(str(job.product))
			if str(s.get_meta("icon_key", "")) != icon_key:
				s.set_meta("icon_key", icon_key)
				art.paint(s, icon_key, 22)
			var tending_ready := farm.can_tend(key)
			var is_tended := bool(job.get("tended", false))
			s.modulate = Color("#ffe066") if tending_ready else (Color("#fff2b2") if is_tended else Color.WHITE)
			var speed := 12.0 if tending_ready else 7.0
			var amp := 2.8 if tending_ready else 1.7
			var base_h: float = float(Layout.SITES[key][2]) if Layout.SITES.has(key) else float(farm.station_def(farm.station_type_of(key)).get("height", 64.0))
			s.position.y = -base_h * 0.55 + (sin(farm.state.time * speed) * amp if farm.state.time < float(job.ready) else 0.0)

	var cur_min := Weather.minute_of_day(farm.state.time)
	var hour := float(cur_min) / 1440.0
	var sun_raw := 0.0 if (is_raining or in_home or is_night) else clampf(-cos(hour * TAU) + 0.22, 0.0, 1.0)
	var sun_step := roundi(sun_raw * 24.0)
	if sun_step != last_sunlight_step:
		RenderingServer.global_shader_parameter_set("forest_sunlight", float(sun_step) / 24.0)
		last_sunlight_step = sun_step
	var night_factor := clampf((cos(hour * TAU) - 0.05) * 1.5, 0.0, 1.0)
	var day_tint := Color("#eaf4e4") if season_idx == 0 else Color("#fbf7e8")
	var dawn_w := 1.0 - clampf(absf(float(cur_min) - 375.0) / 55.0, 0.0, 1.0)
	var dusk_w := 1.0 - clampf(absf(float(cur_min) - 1065.0) / 55.0, 0.0, 1.0)
	var twilight_w := maxf(dawn_w, dusk_w)
	if sunbeams_rect:
		var show_beams := sun_step > 0 and not in_home and not hud.cover.visible
		if sunbeams_rect.visible != show_beams:
			sunbeams_rect.visible = show_beams
		if show_beams:
			var tw_step := roundi(twilight_w * 12.0)
			if sun_step != _last_beam_step or tw_step != _last_beam_twilight:
				_last_beam_step = sun_step
				_last_beam_twilight = tw_step
				var sun_f := float(sun_step) / 24.0
				var tw_f := float(tw_step) / 12.0
				var beam_int := (0.28 + 0.16 * sun_f) * (1.0 + 0.30 * tw_f)
				var bcol := Vector3(1.0, 0.90, 0.62).lerp(Vector3(1.0, 0.76, 0.40), tw_f)
				sunbeams_mat.set_shader_parameter("intensity", beam_int)
				sunbeams_mat.set_shader_parameter("beam_color", bcol)
			sunbeams_mat.set_shader_parameter("cam_center", camera.get_screen_center_position())
			sunbeams_mat.set_shader_parameter("view_world_size", get_viewport_rect().size / camera.zoom)
	if twilight_w > 0.01 and not is_raining:
		day_tint = day_tint.lerp(Color("#f5a962"), twilight_w * 0.68)
	if is_raining and not in_home:
		day_tint = Color("#92ada9")
	var night_tint := Color("#33444c") if not farm.near_any_lit_fire(viewer, land.anchors, 240.0) else Color("#9c8668")
	tint.color = day_tint.lerp(night_tint, night_factor if not in_home else night_factor * 0.35)

	birds -= dt
	if birds < 0.0:
		birds = randf_range(6.5, 13.0)
		var amb_sfx := "frog" if (is_night or is_raining) else "bird"
		sound.play(self, camera.position + Vector2(randf_range(-280, 280), -120), amb_sfx, -23)

	crackle_timer -= dt
	if crackle_timer < 0.0:
		crackle_timer = randf_range(2.2, 3.8)
		if farm.near_any_lit_fire(viewer, land.anchors, 220.0):
			sound.play(self, viewer, "fire", -22)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not connected and not joining and not test_mode:
		if not Save.write(farm):
			hud.status("Falha ao salvar o progresso. Verifique espaço em disco e permissões.")

func _any_campfire_key(lit_only: bool = false) -> String:
	for fk: String in farm.state.campfires:
		if not lit_only or farm.campfire_lit(fk):
			return fk
	return ""

func update_goal(id: int) -> void:
	var goal := "wood_clareira"
	var caption := "Colha 2× Lenha e pressione [B] para posicionar sua primeira fogueira"
	var hand: String = farm.hands.get(id, "")
	var any_camp := _any_campfire_key(false)
	var lit_camp := _any_campfire_key(true)
	if not bool(farm.state.get("book_found", false)):
		goal = "forest_book"
		caption = "Entre na casa abandonada e encontre o Livro da Floresta"
	elif farm.is_poisoned(id):
		goal = "healer"
		caption = "Envenenado! Busque o Pajé Raoni na aldeia a leste (ou use chá)"
	elif farm.is_ill(id):
		goal = "healer"
		caption = "Febre da Mata! Tome infusão calmante ou procure o Pajé na aldeia"
	elif farm.is_wounded(id):
		goal = "healer"
		caption = "Ferido! Trate-se com copaíba ou procure o Pajé na aldeia"
	elif int(farm.state.get("meals_eaten", 0)) == 0:
		if Survival.RAW_FOODS.has(hand) or Survival.MEAL_VALUES.has(hand) or not farm.culinary_dish_stats(hand).is_empty():
			goal = "self"
			caption = "Pressione [R] para comer %s e manter sua nutrição" % hand
		else:
			goal = "acaizal"
			caption = "Colha Açaí, abra a Mochila [I], arraste-o para a barra de atalhos e pressione [R]"
	elif float(farm.ensure_peer(id).get("hunger", 100.0)) < 30.0:
		if Survival.RAW_FOODS.has(hand) or Survival.MEAL_VALUES.has(hand) or not farm.culinary_dish_stats(hand).is_empty():
			goal = "self"
			caption = "Nutrição baixa · pressione [R] para comer %s" % hand
		else:
			goal = lit_camp if lit_camp != "" else "acaizal"
			caption = "Nutrição baixa · colha frutos ou cozinhe em uma estação"
	elif lit_camp == "" and Weather.is_night(farm.state.time) and any_camp != "":
		goal = any_camp if hand in ["Lenha", "Resina de breu"] else "wood_clareira"
		caption = "Noite na mata! Acenda sua fogueira com Lenha ou Resina de breu"
	else:
		var aq: Dictionary = farm.current_active_quest()
		if not aq.is_empty():
			var qid := str(aq.id)
			var qp: Dictionary = farm.quest_progress(qid)
			goal = str(aq.get("goal_target", "wood_clareira"))
			if qid == "q_first_fire":
				if any_camp != "" and lit_camp == "":
					goal = any_camp
				elif farm.inventory_total(id, "Lenha") >= 2:
					goal = "self"
			elif qid == "q_first_meal" and any_camp != "" and farm.recipes["campfire"].has(hand):
				goal = lit_camp if lit_camp != "" else any_camp
			elif qid == "q_first_tool":
				goal = "craft_bench"
			elif qid == "q_restored_home" and hand in Survival.SHELTER_MAT_GAINS:
				goal = "shelter_work"
			elif qid == "q_restored_home" and not (hand in Survival.SHELTER_MAT_GAINS):
				goal = "shelter_pile_1"
			caption = ("%s (%d/%d)" % [str(aq.title), int(qp.cur), int(qp.max)]) if int(qp.max) > 1 else str(aq.title)
		else:
			goal = "mata_to_varzea" if land.zone_for_point(actors[id].position if actors.has(id) else Layout.SPAWN) == "mata" else "healer"
			caption = "Explore a Amazônia, cozinhe receitas e complete conquistas!"

	var in_home := actors.has(id) and land.inside_building("home", actors[id].position)
	var target_in_home := goal in Layout.HOME_INDOOR
	var player_pos: Vector2 = actors[id].position if actors.has(id) else Layout.SPAWN
	var pzone: String = land.zone_for_point(player_pos)
	var world_anchor: Vector2 = (player_pos - Vector2(0, 74)) if goal == "self" else (Layout.ZONE_EXITS[goal].pos if Layout.ZONE_EXITS.has(goal) else (land.anchors.get(goal, Layout.SPAWN) - Vector2(0, 36)))
	if goal != "self":
		if in_home and not target_in_home:
			world_anchor = Layout.HOME_ROOM_ORIGIN + Vector2(0, -18)
		elif not in_home and target_in_home:
			world_anchor = Layout.SITES.home[0] + Vector2(float(land.doorways.get("home", -63.0)), -12.0)
		elif not in_home and not target_in_home:
			var tzone: String = str(Layout.ZONE_EXITS[goal].zone) if Layout.ZONE_EXITS.has(goal) else land.zone_for_point(world_anchor)
			if pzone != tzone:
				if pzone == "mata":
					world_anchor = Layout.ZONE_EXITS["mata_to_varzea"].pos
				elif pzone == "varzea":
					world_anchor = Layout.ZONE_EXITS["varzea_to_costa" if tzone == "costa" else "varzea_to_mata"].pos
				elif pzone == "costa":
					world_anchor = Layout.ZONE_EXITS["costa_to_varzea"].pos

	var point: Vector2 = get_canvas_transform() * world_anchor
	var vp := get_viewport_rect().size
	var pin_w := maxf(136.0, goal_pin.size.x + 22.0)
	var safe := point.clamp(Vector2(24, 92), vp - Vector2(pin_w, 108))
	var direction := point - safe
	var offscreen := direction.length() >= 1.0
	if offscreen:
		# Mantém o marcador fora do painel de barras/missão (canto sup. esquerdo) e da barra de menu (sup. direito)
		if safe.x < 605.0 and safe.y < 338.0:
			safe.y = 346.0
		if safe.x > vp.x - 490.0 and safe.y < 88.0:
			safe.y = 92.0
	var pin_sb_cur := goal_pin.get_theme_stylebox("normal") as StyleBoxFlat
	if pin_sb_cur:
		pin_sb_cur.bg_color.a = 0.82 if offscreen else 0.0
		pin_sb_cur.border_color.a = 0.85 if offscreen else 0.0
	var arrow: String = str(["→", "↘", "↓", "↙", "←", "↖", "↑", "↗"][posmod(roundi(direction.angle() / (PI / 4.0)), 8)])
	var short_tag := ""
	if offscreen:
		if target_in_home or goal == "home":
			short_tag = "Casa"
		elif goal == "healer":
			short_tag = "Pajé"
		elif world_anchor == Layout.ZONE_EXITS["mata_to_varzea"].pos or world_anchor == Layout.ZONE_EXITS["costa_to_varzea"].pos:
			short_tag = "Várzea"
		elif world_anchor == Layout.ZONE_EXITS["varzea_to_mata"].pos:
			short_tag = "Clareira"
		elif world_anchor == Layout.ZONE_EXITS["varzea_to_costa"].pos:
			short_tag = "Foz"
	var pin_txt: String = "◆" if not offscreen else (("◆ %s %s" % [arrow, short_tag]) if short_tag != "" else ("◆ " + arrow))
	if goal_pin.text != pin_txt:
		goal_pin.text = pin_txt
	goal_pin.position = safe + Vector2(0, 3.0 * sin(farm.state.time * 3.0))
	var near_self := goal == "self"
	var near_target := actors.has(id) and land.zone_for_point(world_anchor) == pzone and player_pos.distance_to(world_anchor) < 68.0 and direction.length() < 1.0
	var modal_up := hud.cover.visible or hud.is_intro_open() or hud.page.visible or hud.dialogue.visible or hud.station_page.visible or hud.workshop_page.visible or hud.inventory_page.visible or hud.storage_page.visible or (hud.avatar_picker != null and hud.avatar_picker.visible)
	goal_pin.visible = not modal_up and not near_self and not near_target
	var dest_txt := "◆  " + caption
	if hud.destination.text != dest_txt:
		hud.destination.text = dest_txt
