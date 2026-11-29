extends Node2D

const Farm = preload("res://systems/farm.gd")
const Layout = preload("res://systems/placement.gd")
const Actor = preload("res://systems/actor.gd")
const Save = preload("res://systems/save.gd")
const Journal = preload("res://ui/journal.gd")
const Weather = preload("res://systems/weather.gd")
const PORT := 31842
var farm := Farm.new()
var land := Layout.new()
var art := preload("res://systems/art.gd").new()
var sound := preload("res://systems/sound.gd").new()
var hud := Journal.new()
var actors: Dictionary = {}
var directions: Dictionary = {}
var destinations: Dictionary = {}
var weather := preload("res://systems/weather.gd").new()
var chat_times: Dictionary = {}
var chat_history := PackedStringArray()
var last_actions: Dictionary = {}
var camera := Camera2D.new()
var kids: Array[Actor] = []
var routes := {}
var deadlines := {}
var play_points := [Vector2(520,585),Vector2(830,545),Vector2(1150,445),Vector2(940,580),Vector2(740,820)]
var tint := CanvasModulate.new()
var paths := preload("res://systems/paths.gd").new()
var target := ""
var goal_pin := Label.new()
var highlight := Line2D.new()
var interact_key := KEY_E
var rebinding := false
var room_secret := ""
var state_timer := 0.0
# Posição do alimento no tampo ou na abertura, em fração da altura da arte.
const DISPLAY_HEIGHT := {"table":0.60, "stove":0.62, "mill":0.17, "press":0.39,
	"wash":0.69, "grater":0.43, "sieve":0.59, "pan":0.60, "oven":0.40, "pier":0.55}

var dirty := true
var net_timer := 0.0
var save_timer := 0.0
var foot_distance := 0.0
var last_foot := Vector2.ZERO
var birds := 2.0
var connected := false
var joining := false
var online := false
var family_prev := ""
var child_targets := PackedVector2Array()
var tray_items: Array[Sprite2D] = []
var indicators: Dictionary = {}
var bench: Node2D
var settings := ConfigFile.new()
var test_mode := false
var ambience := preload("res://systems/ambience.gd").new()
var last_morning_bell_day := -1
var last_dismissal_bell_time := -1.0

func _ready() -> void:
	test_mode = "--test" in OS.get_cmdline_user_args()
	if not test_mode: farm.state = Save.recover(farm.state)
	var session := multiplayer as SceneMultiplayer
	session.server_relay = false
	session.auth_callback = authenticate
	session.peer_authenticating.connect(begin_auth)
	session.peer_authentication_failed.connect(auth_failed)
	land.build(self,art)
	paths.build(land)
	for i in range(Farm.TRAY_CAPACITY):
		var portion: Sprite2D = art.sprite("ear",16)
		portion.position = preload("res://systems/serving_tray.gd").PLACES[i]
		land.visuals.tray.add_child(portion)
		tray_items.append(portion)
	add_child(tint)
	bench = land.place("bench",Vector2(930,542),43)
	var stations: Array = farm.recipes.keys()
	stations.append("table")
	stations.append("pier")
	for k: String in stations:
		var s: Sprite2D = art.sprite("fishing_rod" if k == "pier" else "meal",24)
		var base_h: float = float(Layout.SITES[k][2]) if Layout.SITES.has(k) else 64.0
		s.position = Vector2(12, -base_h * DISPLAY_HEIGHT[k])
		land.visuals[k].add_child(s)
		indicators[k] = s
	for i in range(4):
		var kid := Actor.new()
		land.display.add_child(kid)
		kid.setup(art,true)
		kid.kid_index = i
		kid.position = play_points[i]
		kids.append(kid)
	add_child(camera)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(Layout.WORLD_SIZE.x)
	camera.limit_bottom = int(Layout.WORLD_SIZE.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8
	camera.zoom = Vector2.ONE * 1.32
	camera.offset = Vector2.ZERO
	var ear := AudioListener2D.new()
	camera.add_child(ear)
	ear.make_current()
	hud.base.add_child(goal_pin)
	goal_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_pin.add_theme_font_size_override("font_size",28)
	goal_pin.add_theme_color_override("font_color",Color("#ffda67"))
	goal_pin.add_theme_color_override("font_outline_color",Color("#482717"))
	goal_pin.add_theme_constant_override("outline_size",6)
	add_child(highlight)
	highlight.width = 2.5
	highlight.default_color = Color("#fff0b2")
	for i in range(33):
		var a := TAU*i/32.0
		highlight.add_point(Vector2(cos(a)*25,sin(a)*8))
	add_child(ambience)
	add_child(weather)
	add_child(hud)
	hud.manual_save_requested.connect(func() -> void:
		if connected:
			hud.status("Somente o anfitrião salva a vila compartilhada.")
			return
		if test_mode or Save.write(farm):
			hud.status("Diário da casa · progresso salvo manualmente!")
			sound.play(self, camera.position, "confirm", -10)
		else:
			report_blocked("Falha ao gravar o diário da casa."))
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
	hud.expand_land_requested.connect(func() -> void:
		if connected: request_expansion.rpc_id(1, "homestead")
		else: perform_expansion(1, "homestead"))
	hud.expand_building_requested.connect(func() -> void:
		if connected: request_expansion.rpc_id(1, "builder")
		else: perform_expansion(1, "builder"))
	hud.seed_picked.connect(func(plot_key: String, crop_idx: int) -> void:
		if connected: request_action.rpc_id(1, plot_key, farm.prompt(multiplayer.get_unique_id(), plot_key, 1, crop_idx), 1, crop_idx)
		else: perform(1, plot_key, 1, crop_idx))
	hud.storage_take_requested.connect(func(item_name: String) -> void:
		if connected: request_storage_action.rpc_id(1, item_name)
		else:
			perform_storage_take(1, item_name)
			hud.refresh_storage(farm, 1))
	hud.settings_changed.connect(apply_settings)
	settings.load("user://opcoes.cfg")
	interact_key = int(settings.get_value("input","interact",KEY_E))
	hud.quiet.set_pressed_no_signal(settings.get_value("audio","mute",false))
	hud.steady.set_pressed_no_signal(settings.get_value("camera","steady",false))
	for bus: String in hud.levels:
		hud.levels[bus].set_value_no_signal(settings.get_value("mix",bus,0.8))
	hud.show_avatar(int(settings.get_value("avatar","index",int(settings.get_value("avatar","female",false)))))
	hud.fullscreen.set_pressed_no_signal(settings.get_value("display","fullscreen",false))
	hud.resolution.select(clampi(int(settings.get_value("display","resolution",1)),0,hud.SIZES.size()-1))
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
	hud.net_status("Individual · Cooperativo para até %d pessoas" % MAX_PLAYERS,false)
	hud.status("Horta comunitária · aproxime-se de um canteiro")
	land.refresh(farm)

func apply_display() -> void:
	var full: bool = hud.fullscreen.button_pressed
	hud.resolution.disabled = full
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		window.mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
		if not full:
			var area := DisplayServer.screen_get_usable_rect(window.current_screen)
			var size_wanted: Vector2i = hud.SIZES[hud.resolution.selected]
			var room := Vector2(area.size - Vector2i(20,52))
			var scale_factor := minf(1.0,minf(room.x/size_wanted.x,room.y/size_wanted.y))
			window.size = Vector2i(Vector2(size_wanted)*scale_factor)
			window.position = area.position + (area.size-window.size)/2
	settings.set_value("display","fullscreen",full)
	settings.set_value("display","resolution",hud.resolution.selected)
	if not test_mode: settings.save("user://opcoes.cfg")

func apply_settings() -> void:
	camera.position_smoothing_enabled = not hud.steady.button_pressed
	AudioServer.set_bus_mute(0,hud.quiet.button_pressed)
	for bus: String in hud.levels:
		var level: float = hud.levels[bus].value
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus),linear_to_db(maxf(level,0.0001)))
		settings.set_value("mix",bus,level)
	settings.set_value("avatar","index",hud.avatar)
	hud.key_button.text = "Tecla de interação · " + OS.get_keycode_string(interact_key)
	if connected: choose_farmer.rpc_id(1,hud.avatar)
	elif actors.has(1): actors[1].appearance = hud.avatar
	settings.set_value("camera","steady",hud.steady.button_pressed)
	settings.set_value("audio","mute",hud.quiet.button_pressed)
	settings.set_value("input","interact",interact_key)
	if not test_mode: settings.save("user://opcoes.cfg")

func spawn(id: int) -> void:
	if actors.has(id): return
	var actor := Actor.new()
	land.display.add_child(actor)
	actor.setup(art)
	actor.position = Layout.SPAWN + Vector2(actors.size()*14,0)
	actor.appearance = hud.avatar if id == 1 and not connected else 0
	actors[id] = actor
	directions[id] = Vector2.ZERO

func remove_actor(id: int) -> void:
	if actors.has(id):
		actors[id].queue_free()
		actors.erase(id)
	directions.erase(id)
	destinations.erase(id)
	last_actions.erase(id)

func begin_auth(id: int) -> void:
	if not multiplayer.is_server():
		(multiplayer as SceneMultiplayer).send_auth(id,room_secret.to_utf8_buffer())

func authenticate(id: int, payload: PackedByteArray) -> void:
	var session := multiplayer as SceneMultiplayer
	if multiplayer.is_server():
		if payload != room_secret.to_utf8_buffer():
			session.send_auth(id,PackedByteArray([0]))
			return
		session.send_auth(id,PackedByteArray([1]))
	elif payload != PackedByteArray([1]):
		call_deferred("failed")
		return
	session.complete_auth(id)

func auth_failed(_id: int) -> void:
	if joining: call_deferred("failed")

const MAX_PLAYERS := 4

func host_game() -> void:
	if online or joining: return
	room_secret = "RootsOfTime:1:" + hud.pin.text
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT,MAX_PLAYERS-1) != OK:
		hud.net_status("Não foi possível abrir a porta UDP %d." % PORT,false)
		return
	multiplayer.multiplayer_peer = peer
	online = true
	hud.net_status("Hospedando · UDP %d" % PORT,true)

func join_game(address: String) -> void:
	if online or joining or address.is_empty(): return
	room_secret = "RootsOfTime:1:" + hud.pin.text
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address,PORT) != OK:
		hud.net_status("Endereço indisponível.",false)
		return
	if not test_mode and not Save.write(farm):
		hud.net_status("Falha ao guardar sua vila.",false)
		return
	multiplayer.multiplayer_peer = peer
	joining = true
	hud.net_status("Conectando…",true)

func joined() -> void:
	joining = false
	connected = true
	online = true
	choose_farmer.rpc_id(1,hud.avatar)
	hud.net_status("Conectado à vila compartilhada",true)

func leave_game() -> void:
	var restore := connected or joining
	if online and not restore:
		for id: int in actors.keys():
			if id != 1: farm.release(id)
	if multiplayer.multiplayer_peer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id: int in actors.keys(): remove_actor(id)
	online = false
	chat_history.clear()
	chat_times.clear()
	joining = false
	connected = false
	if restore:
		farm = Farm.new()
		if not test_mode: farm.state = Save.recover(farm.state)
	spawn(1)
	routes.clear()
	land.refresh(farm)
	hud.net_status("Individual · você está na sua vila.",false)

func failed() -> void:
	leave_game()
	hud.net_status("Conexão encerrada. Você pode entrar novamente.",false)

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

func start_new_game() -> void:
	if connected or online or joining:
		leave_game()
	if not test_mode:
		Save.erase_save()
	farm = Farm.new()
	routes.clear()
	deadlines.clear()
	family_prev = ""
	if actors.has(1):
		actors[1].position = Layout.SPAWN
		actors[1].appearance = hud.avatar
	for i in range(kids.size()):
		kids[i].position = play_points[i % play_points.size()]
	camera.position = Layout.SPAWN
	camera.reset_smoothing()
	hud.equip_tool(0)
	hud.page.hide()
	hud.storage_page.hide()
	hud.dialogue.hide()
	land.refresh(farm)
	hud.status("Novo jogo iniciado · bem-vindo à vila!")

func continue_game() -> void:
	if not test_mode and not connected and Save.has_save():
		farm = Farm.new()
		farm.state = Save.recover(farm.state)
		land.refresh(farm)
	hud.page.hide()

func return_to_title() -> void:
	if not connected and not joining and not test_mode:
		Save.write(farm)
	if connected or online or joining:
		leave_game()
	hud.show_title_screen(Save.has_save())

func _input(event: InputEvent) -> void:
	if not is_node_ready() or hud.cover.visible: return
	if hud.dialogue.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [interact_key,KEY_F,KEY_ESCAPE,KEY_ENTER,KEY_SPACE]:
		hud.close_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if rebinding:
			rebinding = false
			if event.keycode not in [KEY_ESCAPE,KEY_SHIFT,KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
				interact_key = event.keycode
				apply_settings()
			hud.key_button.text = "Tecla de interação · " + OS.get_keycode_string(interact_key)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_Q and not hud.page.visible and not hud.dialogue.visible and not hud.storage_page.visible:
			if hud.tool_id == 1 and actors.has(multiplayer.get_unique_id()):
				hud.cycle_seed(1)
				var me := actors[multiplayer.get_unique_id()] as Node2D
				sound.play(self,me.position,"tool",-16)
				spawn_float_text(me.position - Vector2(0,72), "Semente: " + Farm.CROPS[hud.seed_id], Color("#f6e49b"))
				get_viewport().set_input_as_handled()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_5 and not hud.page.visible and not hud.dialogue.visible and not hud.storage_page.visible:
			var next_tool: int = int(event.keycode) - KEY_1
			if next_tool < hud.TOOL_NAMES.size() and actors.has(multiplayer.get_unique_id()):
				hud.cycle_tool(next_tool - hud.tool_id, actors[multiplayer.get_unique_id()])
				sound.play(self,actors[multiplayer.get_unique_id()].position,"tool",-16)
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if hud.storage_page.visible: hud.close_storage()
			elif hud.seed_page.visible: hud.close_seeds()
			else: hud.toggle()
			get_viewport().set_input_as_handled()
		elif not hud.page.visible and not hud.storage_page.visible and not hud.seed_page.visible and event.keycode in [interact_key,KEY_F]:
			use_target()
	if event is InputEventMouseButton and event.pressed and not hud.page.visible and not hud.storage_page.visible and not hud.seed_page.visible:
		if event.button_index == MOUSE_BUTTON_RIGHT and not hud.dialogue.visible and hud.tool_id == 1 and actors.has(multiplayer.get_unique_id()):
			hud.cycle_seed(1)
			var me := actors[multiplayer.get_unique_id()] as Node2D
			sound.play(self,me.position,"tool",-16)
			spawn_float_text(me.position - Vector2(0,72), "Semente: " + Farm.CROPS[hud.seed_id], Color("#f6e49b"))
			get_viewport().set_input_as_handled()
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if event.ctrl_pressed:
				var z := clampf(camera.zoom.x-step*0.1,0.86,1.75)
				camera.zoom = Vector2.ONE*z
			elif not hud.dialogue.visible and actors.has(multiplayer.get_unique_id()):
				hud.cycle_tool(step,actors[multiplayer.get_unique_id()])
				sound.play(self,actors[multiplayer.get_unique_id()].position,"tool",-17)
			get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if hud.cover.visible or hud.dialogue.visible or hud.storage_page.visible or hud.seed_page.visible: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not hud.page.visible:
		var selected := land.nearest(get_global_mouse_position())
		if selected != "" and selected == target: use_target()

func use_target() -> void:
	if joining: return
	var me := multiplayer.get_unique_id()
	if target.is_empty():
		if farm.hands.get(me, "") in Farm.HEALING_TEAS and not connected:
			var msg := farm.drink_tea(1)
			if not msg.is_empty():
				dirty = true
				hud.status(msg)
				if actors.has(1): sound.play(self, actors[1].position, "heal", -8)
		return
	if target == "storage":
		if not farm.hands.get(me, "").is_empty():
			if connected: request_action.rpc_id(1, "storage", farm.prompt(me, "storage", hud.tool_id, hud.seed_id), hud.tool_id, hud.seed_id)
			else: perform(1, "storage", hud.tool_id, hud.seed_id)
			return
		if farm.state.storage.is_empty():
			report_blocked("Depósito vazio")
		else:
			hud.open_storage(farm, me)
		return
	if target.begins_with("plot") and hud.tool_id == 1:
		var p_idx := target.trim_prefix("plot").to_int()
		if farm.plot_unlocked(p_idx) and int(farm.state.plots[p_idx].stage) == 1:
			hud.open_seeds(farm, target)
			return
	if connected: request_action.rpc_id(1,target,farm.prompt(me,target,hud.tool_id,hud.seed_id),hud.tool_id,hud.seed_id)
	else: perform(1,target,hud.tool_id,hud.seed_id)

@rpc("any_peer","call_remote","reliable")
func request_expansion(kind: String) -> void:
	if not multiplayer.is_server(): return
	if kind not in ["homestead", "builder"]: return
	perform_expansion(multiplayer.get_remote_sender_id(), kind)

func perform_expansion(id: int, kind: String) -> bool:
	var text := farm.act(id, kind)
	if text.is_empty():
		var reason := farm.prompt(id, kind)
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	dirty = true
	land.refresh(farm)
	if id == multiplayer.get_unique_id():
		hud.status(text)
		if actors.has(id): sound.play(self, actors[id].position, "unlock", -8)
	return true

@rpc("any_peer","call_remote","reliable")
func request_storage_action(item_name: String) -> void:
	if not multiplayer.is_server(): return
	var id := multiplayer.get_remote_sender_id()
	if item_name.is_empty(): perform(id, "storage", 0, -1)
	else: perform_storage_take(id, item_name)

func perform_storage_take(id: int, item_name: String) -> bool:
	if not actors.has(id) or not land.anchors.has("storage"): return false
	if actors[id].position.distance_to(land.anchors["storage"]) > 68: return false
	var text := farm.take_from_storage(id, item_name)
	if text.is_empty():
		var reason := "Esvazie o cesto para retirar" if not farm.hands.get(id, "").is_empty() else "Item indisponível"
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id, reason)
		return false
	dirty = true
	feedback(id, "storage", text, "wood")
	if online: feedback.rpc(id, "storage", text, "wood")
	land.refresh(farm)
	return true

@rpc("any_peer","call_remote","reliable")
func request_action(key: String, expected_action: String, tool: int, seed_type: int = -1) -> void:
	if not multiplayer.is_server() or not land.anchors.has(key): return
	var id := multiplayer.get_remote_sender_id()
	if tool < 0 or tool >= Farm.TOOL_NAMES.size(): return
	if farm.prompt(id,key,tool,seed_type) == expected_action: perform(id,key,tool,seed_type)

func perform(id: int, key: String, tool: int = 0, seed_type: int = -1) -> bool:
	if not actors.has(id) or not land.anchors.has(key): return false
	if key == "teacher" and not land.inside_building("school",actors[id].position): return false
	if key in Layout.HOME_INDOOR and not land.inside_building("home",actors[id].position): return false
	var applying_fertilizer: bool = key.begins_with("plot") and str(farm.hands.get(id, "")) == "Adubo"
	var needed := farm.required_tool(key)
	if not applying_fertilizer and needed >= 0 and tool != needed: return false
	var reach := 38 if (Farm.FRUIT_SPOTS.has(key) or Farm.HERB_SPOTS.has(key)) else 68
	if actors[id].position.distance_to(land.anchors[key]) > reach: return false
	var recovery := 850 if farm.sore(id) and key.begins_with("plot") else 220
	if Time.get_ticks_msec() - int(last_actions.get(id,-1000)) < recovery: return false
	last_actions[id] = Time.get_ticks_msec()
	if (key == "school" and farm.state.family == "out") or (key == "home" and farm.state.family == "back"):
		if kids.any(func(k: Actor) -> bool: return k.position.distance_to(land.anchors[key]) > 105):
			if id == 1: hud.status("Espere as crianças alcançarem a entrada.")
			return false
	if key == "diary" and not test_mode and not connected:
		Save.write(farm)
	var text := farm.act(id,key,tool,seed_type)
	if text.is_empty():
		var reason := farm.prompt(id,key,tool,seed_type)
		if id == multiplayer.get_unique_id(): report_blocked(reason)
		elif online: report_blocked.rpc_id(id,reason)
		return false
	dirty = true
	var kind := "grain" if key.begins_with("plot") else "wood"
	if text == "Terra preparada.": kind = "hoe"
	elif text.begins_with("Sementes de "): kind = "seed"
	if key == "well" or text.begins_with("Canteiro regado"): kind = "water"
	if key in ["table","market","stove","oven","pan"]: kind = "meal"
	if text.begins_with("No ponto!") or text.begins_with("Fisgada"): kind = "sizzle"
	if key in ["market"] or Farm.OFFERS.has(key): kind = "coin"
	if Farm.GREETINGS.has(key) and text == Farm.GREETINGS[key]: kind = "voice"
	if key in ["homestead","warehouse","builder","tackle"]: kind = "unlock"
	if key == "builder": kind = "chop"
	if key == "pier":
		kind = "discover" if ("★" in text or "Pintado" in text) else "fish"
	if key == "diary": kind = "confirm"
	if Farm.ALL_STOCK_PRICE.has(key) or key in ["hen","cow"]: kind = "animal" if Farm.ALL_STOCK_PRICE.has(key) else "care"
	if Farm.HERB_SPOTS.has(key): kind = "herb"
	if key in ["home","school","teacher","healer"] or Farm.NEIGHBORS.has(key):
		kind = "festival" if "casar" in text else ("confirm" if "Afeição:" in text else "voice")
	if key == "healer" and ("restaurada" in text or "Tônico" in text or "Troquei" in text): kind = "heal"
	if key == "table" and "tomou" in text: kind = "heal"
	if key == "bed": kind = "heal"
	if Farm.CULTIVOS.has(key.get_slice("/",0)) or Farm.FRUIT_SPOTS.has(key) or text.begins_with("Colheita"): kind = "harvest"
	if key in ["mill","grater","sieve","press","wash"]: kind = "mill"
	if "desmaiou" in text: kind = "faint"
	elif "Fora da estação" in text or "desandaram" in text or "amizade reduzida" in text or "amizade diminuiu" in text: kind = "fail"
	feedback(id,key,text,kind)
	if online: feedback.rpc(id,key,text,kind)
	land.refresh(farm)
	return true

@rpc("authority","call_remote","reliable")
func report_blocked(reason: String) -> void:
	hud.status(reason)
	if actors.has(multiplayer.get_unique_id()):
		sound.play(self,actors[multiplayer.get_unique_id()].position,"blocked",-16)

func spawn_float_text(pos: Vector2, text: String, color: Color) -> void:
	if DisplayServer.get_name() == "headless": return
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos - Vector2(60, 0)
	lbl.custom_minimum_size.x = 120
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#2a1e12"))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.z_index = 50
	add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 28, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)

@rpc("authority","call_remote","reliable")
func feedback(id: int, key: String, message: String, kind: String) -> void:
	if kind == "voice":
		if actors.has(id): land.face_speaker(key,actors[id].position)
		if multiplayer.get_unique_id() == id: hud.show_dialogue(key,message)
		sound.play(self,land.anchors[key],kind,-16)
		return
	if multiplayer.get_unique_id() == id: hud.status(message)
	if actors.has(id):
		var worker: Actor = actors[id]
		var act_kind := "pick"
		if key == "pier" or kind in ["fish","discover"]:
			act_kind = "fish"
			worker.last_dir = Vector2.RIGHT
		elif kind == "water": act_kind = "pour"
		elif kind in ["hoe","chop"]: act_kind = "hoe"
		elif kind == "seed": act_kind = "seed"
		elif "Adubo natural" in message or "Compostagem" in message: act_kind = "fertilize"
		elif kind in ["harvest","herb"]: act_kind = "harvest"
		elif kind in ["meal","sizzle","mill"]: act_kind = "cook"
		worker.activity = act_kind
		var dur: float = Farm.ACTION_DURATION.get(act_kind, 0.65)
		worker.action_duration = dur
		worker.action_time = dur
	var spot: Vector2 = land.anchors[key]
	sound.play(self,spot,kind,-8 if kind in ["unlock","heal","coin","sizzle","discover","festival","confirm"] else -10)
	if land.visuals.has(key):
		var prop: Node2D = land.visuals[key]
		var bounce := prop.create_tween()
		bounce.tween_property(prop,"scale",Vector2(1.04,0.96),0.09)
		bounce.tween_property(prop,"scale",Vector2.ONE,0.2)
	if multiplayer.get_unique_id() == id:
		if kind == "coin" and "+" in message:
			spawn_float_text(spot - Vector2(0,48), "+" + message.get_slice("+",1), Color("#ffe066"))
		elif kind == "sizzle":
			spawn_float_text(spot - Vector2(0,52), "No ponto! ★", Color("#ffdf73"))
		elif kind == "discover":
			spawn_float_text(spot - Vector2(0,54), "Captura especial! ★", Color("#9eeeff"))
		elif kind == "festival":
			spawn_float_text(spot - Vector2(0,60), "♥ Casamento & Família! ♥", Color("#ff9fc0"))
		elif kind == "confirm":
			var tag := "♥ Afeição!" if "Afeição:" in message else "Diário salvo!"
			spawn_float_text(spot - Vector2(0,52), tag, Color("#ffb3c6") if "Afeição:" in message else Color("#d9f5a8"))
		elif kind == "animal":
			spawn_float_text(spot - Vector2(0,46), "♥", Color("#ffb3c6"))
		elif kind == "fail" or kind == "faint":
			spawn_float_text(spot - Vector2(0,52), "Desmaio!" if kind == "faint" else "Atenção!", Color("#ff8a75"))
		elif kind == "unlock" or kind == "chop":
			spawn_float_text(spot - Vector2(0,54), message.get_slice(" · ",0), Color("#ffef9e"))
		elif kind == "heal":
			var tag := "Energia máxima +2!" if "Fôlego permanente" in message else "Disposição restaurada!"
			spawn_float_text(spot - Vector2(0,54), tag, Color("#b4f09c"))
		elif kind == "herb":
			spawn_float_text(spot - Vector2(0,36), Farm.HERB_SPOTS[key], Color("#a8e688"))

	var dust := CPUParticles2D.new()
	dust.position = spot-Vector2(0,16)
	dust.one_shot = true
	dust.amount = 11
	dust.lifetime = 0.55
	dust.explosiveness = 0.92
	dust.direction = Vector2.UP
	dust.spread = 65
	dust.gravity = Vector2(0,155)
	dust.initial_velocity_min = 34
	dust.initial_velocity_max = 68
	dust.scale_amount_min = 1.6
	dust.scale_amount_max = 3.2
	dust.color = {
		"coin":Color("#ffd34f"), "unlock":Color("#ffed94"), "chop":Color("#e6b672"),
		"harvest":Color("#a4ce66"), "herb":Color("#8be072"), "heal":Color("#b8f5a2"),
		"care":Color("#ffbbaa"), "animal":Color("#ffbbaa"), "confirm":Color("#ffaec4"),
		"festival":Color("#ff8fb8"), "water":Color("#7ecce8"), "fish":Color("#8ae2ff"),
		"discover":Color("#b8f6ff"), "hoe":Color("#9c6d43"), "seed":Color("#f0cc75"),
		"sizzle":Color("#ffbe4f"), "meal":Color("#fff0cb"), "fail":Color("#9a8b82"), "faint":Color("#a898c8")
	}.get(kind,Color("#e7c276"))
	if kind in ["unlock","coin","care","animal","harvest","herb","heal","sizzle","confirm","festival","discover"]:
		dust.gravity = Vector2(0,-30)
		dust.amount = 18 if kind in ["unlock","heal","festival","discover"] else 10
		dust.lifetime = 0.8
	add_child(dust)
	dust.finished.connect(dust.queue_free)
	dust.emitting = true

@rpc("any_peer","call_remote","unreliable_ordered")
func input_intent(dir: Vector2) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and directions.has(id) and dir.is_finite():
		directions[id] = dir.limit_length(1.55)

@rpc("authority","call_remote","reliable")
func receive_world(s: Dictionary, hands: Dictionary) -> void:
	if not connected: return
	farm.state = s
	farm.hands = hands
	land.refresh(farm)
	if hud.storage_page.visible: hud.refresh_storage(farm, multiplayer.get_unique_id())

@rpc("authority","call_remote","unreliable_ordered")
func receive(positions: Dictionary, styles: Dictionary, child_pos: PackedVector2Array, clock: float) -> void:
	if not connected: return
	farm.state.time = clock
	for id: int in positions:
		if not actors.has(id):
			spawn(id)
			actors[id].position = positions[id]
	for id: int in actors.keys():
		if not positions.has(id): remove_actor(id)
	for peer: int in styles:
		if actors.has(peer): actors[peer].appearance = styles[peer]
	destinations = positions
	child_targets = child_pos

@rpc("any_peer","call_remote","reliable")
func choose_farmer(index: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and actors.has(id) and index >= 0 and index < hud.NAMES.size(): actors[id].appearance = index

func chat_submit(message: String) -> void:
	if connected: send_chat.rpc_id(1,message)
	elif online: post_chat(1,message)

@rpc("any_peer","call_remote","reliable")
func send_chat(message: String) -> void:
	if multiplayer.is_server(): post_chat(multiplayer.get_remote_sender_id(),message)

func post_chat(id: int, message: String) -> void:
	var clean := message.strip_edges().replace("\n"," ").left(120)
	if clean.is_empty() or not actors.has(id): return
	var now := Time.get_ticks_msec()
	if now-int(chat_times.get(id,-1000)) < 650: return
	chat_times[id] = now
	var line := "%s · %s" % ["Anfitrião" if id == 1 else "Vizinho %04d" % (id%10000),clean]
	show_chat(line)
	show_chat.rpc(line)

@rpc("authority","call_remote","reliable")
func show_chat(line: String) -> void:
	chat_history.append(line)
	if chat_history.size() > 3: chat_history.remove_at(0)
	hud.chat_lines.text = "\n".join(chat_history)
	if not hud.page.visible: hud.status(line)

func local_direction() -> Vector2:
	if hud.dialogue.visible or hud.cover.visible or hud.page.visible or hud.storage_page.visible or hud.seed_page.visible or not get_window().has_focus() and not test_mode: return Vector2.ZERO
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	return Vector2(int(right)-int(left), int(down)-int(up)).normalized() * (1.55 if Input.is_key_pressed(KEY_SHIFT) else 1.0)

func _physics_process(dt: float) -> void:
	if joining: return
	var id := multiplayer.get_unique_id()
	net_timer += dt
	var transmit := net_timer >= 0.085
	if transmit: net_timer = 0.0
	var dir := local_direction()
	if connected:
		if transmit: input_intent.rpc_id(1,dir)
		for peer: int in destinations:
			var avatar: Actor = actors[peer]
			var old := avatar.position
			avatar.position = avatar.position.lerp(destinations[peer],1-exp(-19*dt))
			avatar.pose((avatar.position-old)/dt,dt,farm.hands.get(peer,""))
		for i in range(mini(kids.size(),child_targets.size())):
			var kid := kids[i]
			var old := kid.position
			kid.position = kid.position.lerp(child_targets[i],1-exp(-18*dt))
			kid.pose((kid.position-old)/dt,dt,"")
	else:
		directions[1] = dir
		for peer: int in actors:
			var avatar: Actor = actors[peer]
			avatar.velocity = directions.get(peer,Vector2.ZERO)*(120 if farm.unwell(peer) and not farm.sore(peer) else 155)
			avatar.move_and_slide()
			var was_in := land.inside_building("home", avatar.position)
			if not was_in and absf(avatar.position.x - (Layout.SITES.home[0].x + float(land.doorways.home))) < 22.0 and avatar.position.y < Layout.SITES.home[0].y - 2.0 and avatar.position.y > Layout.SITES.home[0].y - 38.0:
				avatar.position = Layout.HOME_ENTRY
			elif was_in and avatar.position.y > 798.0 and absf(avatar.position.x - Layout.HOME_ROOM_ORIGIN.x) < 38.0:
				avatar.position = Layout.HOME_PORCH
			var clamp_box: Rect2 = Layout.HOME_FLOOR_RECT if land.inside_building("home", avatar.position) else Layout.BOUNDS
			avatar.position = avatar.position.clamp(clamp_box.position, clamp_box.end)
			avatar.pose(avatar.get_real_velocity(),dt,farm.hands.get(peer,""))
		if online or not (hud.cover.visible or hud.page.visible):
			farm.tick(dt)
			update_escort(dt)
		state_timer += dt
		save_timer += dt
		if save_timer >= 12:
			save_timer = 0
			if not test_mode and not Save.write(farm): hud.status("Falha ao salvar a vila.")
		if transmit:
			land.refresh(farm)
			if online and multiplayer.get_peers().size() > 0:
				var positions := {}
				var styles := {}
				for peer: int in actors:
					positions[peer] = actors[peer].position
					styles[peer] = actors[peer].appearance
				var spots := PackedVector2Array()
				for kid in kids: spots.append(kid.position)
				receive.rpc(positions,styles,spots,farm.state.time)
				if dirty or state_timer > 0.75:
					receive_world.rpc(farm.state,farm.hands)
					dirty = false
					state_timer = 0.0
	if not actors.has(id): return
	var viewer: Vector2 = actors[id].position
	if last_foot.distance_to(viewer)<12: foot_distance += last_foot.distance_to(viewer)
	last_foot = viewer
	if foot_distance > 43:
		foot_distance = 0
		sound.play(self,viewer,"step",-14)
	var in_home := land.inside_building("home", viewer)
	var prev_in_home := camera.limit_left >= int(Layout.WORLD_SIZE.x)
	if in_home:
		camera.limit_left = int(Layout.HOME_ROOM_ORIGIN.x) - 550
		camera.limit_top = int(Layout.HOME_ROOM_ORIGIN.y) - 490
		camera.limit_right = int(Layout.HOME_ROOM_ORIGIN.x) + 550
		camera.limit_bottom = int(Layout.HOME_ROOM_ORIGIN.y) + 220
		camera.position = viewer + Vector2(0,-100)
	else:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(Layout.WORLD_SIZE.x)
		camera.limit_bottom = int(Layout.WORLD_SIZE.y)
		camera.position = viewer + Vector2(40,-155)
	if in_home != prev_in_home:
		camera.reset_smoothing()
	var season_idx := Weather.season_index(farm.state.time)
	var fest := Weather.festival_name(farm.state.time)
	ambience.update_mood(season_idx, fest)
	weather.position = camera.position-Vector2(0,200)
	var is_raining := Weather.raining(farm.state.time)
	var is_cold := season_idx == 2 and not is_raining
	weather.emitting = (is_raining or is_cold) and not in_home
	weather.modulate = Color(0.95, 0.98, 1.0, 0.65) if is_cold else Color.WHITE
	weather.gravity = Vector2(-10, 30) if is_cold else Vector2(-14, 100)
	land.update_fruits(farm)
	land.update_fair(farm,dt,viewer,sound)
	for kid in kids:
		kid.eating = farm.state.family == "eating"
	land.reveal_rooms(viewer,dt)
	for kid in kids: kid.visible = (farm.state.family != "school" or land.interiors.school.visible) and (farm.state.family != "eating" or in_home)
	target = land.nearest(viewer)
	highlight.visible = target != "" and not hud.page.visible
	if highlight.visible: highlight.position = land.anchors[target]
	update_goal(id)
	hud.refresh(farm,id,target,OS.get_keycode_string(interact_key))
	bench.visible = farm.state.upgrade
	for i in range(tray_items.size()):
		var portion := tray_items[i]
		portion.visible = i < farm.state.tray.size()
		if portion.visible: art.paint(portion,Farm.ICON[farm.state.tray[i]],16)
	for key: String in indicators:
		var s: Sprite2D = indicators[key]
		if key == "table":
			s.visible = farm.state.family == "eating"
		elif key == "pier":
			s.visible = farm.state.jobs.has("pier") and farm.state.time >= float(farm.state.jobs["pier"].ready)
		else:
			s.visible = farm.state.jobs.has(key)
		if s.visible and key == "table" and farm.state.served_item != "":
			art.paint(s,Farm.ICON[farm.state.served_item],20)
		if s.visible and key != "table":
			var job: Dictionary = farm.state.jobs[key]
			art.paint(s,Farm.ICON.get(job.product,"meal"),22)
			var tending_ready := farm.can_tend(key)
			var is_tended := bool(job.get("tended",false))
			s.modulate = Color("#ffe066") if tending_ready else (Color("#fff2b2") if is_tended else Color.WHITE)
			var speed := 12.0 if tending_ready else 7.0
			var amp := 2.8 if tending_ready else 1.7
			var base_h: float = float(Layout.SITES[key][2]) if Layout.SITES.has(key) else 64.0
			s.position.y = -base_h * DISPLAY_HEIGHT[key] + (sin(farm.state.time*speed)*amp if farm.state.time < job.ready else 0.0)
	var cur_min := Weather.minute_of_day(farm.state.time)
	var cur_day := Weather.day_index(farm.state.time)
	if farm.state.family == "home" and cur_min >= Weather.SCHOOL_BELL_MINUTE and cur_min < 600 and last_morning_bell_day != cur_day:
		last_morning_bell_day = cur_day
		sound.play(self, land.anchors.school, "bell", -6)
		hud.status("Sino da escola (07:00)! Hora de levar as crianças à aula.")
	if farm.state.family == "school" and farm.state.time >= farm.state.bell and last_dismissal_bell_time != farm.state.bell:
		last_dismissal_bell_time = farm.state.bell
		sound.play(self, land.anchors.school, "bell", -6)
		hud.status("Sino da escola! A aula terminou — busque as crianças.")
	var hour := float(cur_min) / 1440.0
	var night := clampf((cos(hour*TAU)-0.05)*1.5,0,1)
	var season_tint: Color = [Color.WHITE, Color("#fff3e2"), Color("#e8effa"), Color("#f9fff2")][season_idx]
	tint.color = season_tint.lerp(Color("#7784a4"),night)
	birds -= dt
	if birds < 0:
		birds = randf_range(7,14)
		sound.play(self,camera.position+Vector2(randf_range(-300,300),-125),"bird",-24)

func update_escort(dt: float) -> void:
	var phase: String = farm.state.family
	if phase == "eating" and farm.state.time >= farm.state.bell:
		farm.state.family = "home"
		phase = "home"
	var changed := phase != family_prev
	family_prev = phase
	for i in range(kids.size()):
		var kid := kids[i]
		var offset := Vector2((i%2)*29-15,(i/2)*22+9)
		var goal := Layout.CHILD_HOME + offset
		if phase == "school":
			kid.position = Layout.SITES.school[0]+Vector2(-84+(i%2)*64,-44+(i/2)*36)
			kid.pose(Vector2.ZERO,dt,"")
			continue
		if changed and phase == "back": kid.position = Layout.CHILD_SCHOOL+offset
		if changed and phase == "home" and land.inside_building("home", kid.position):
			kid.position = Layout.CHILD_HOME + offset
		if phase == "home":
			var turn := float(farm.state.time)/6.5 + i*0.42
			goal = play_points[(int(turn)+i)%play_points.size()]
		elif phase in ["out","back"] and actors.has(farm.state.escort):
			var spacing := Vector2([-44,39,-62,65][i],[30,39,69,78][i])
			var leader: Vector2 = actors[farm.state.escort].position
			var entrance: Vector2 = land.anchors.school if phase == "out" else land.anchors.home
			goal = entrance+offset if leader.distance_to(entrance) < 68 else leader+spacing
		elif phase == "eating":
			var seats := [Vector2(-52, -16), Vector2(52, -16), Vector2(-42, 16), Vector2(42, 16)]
			kid.position = land.anchors.table + seats[i % seats.size()]
		if changed or farm.state.time >= deadlines.get(i,0.0):
			routes[i] = paths.route(kid.position,goal)
			deadlines[i] = farm.state.time+0.5
		var path: PackedVector2Array = routes.get(i,PackedVector2Array())
		while not path.is_empty() and kid.position.distance_to(path[0]) < 5: path.remove_at(0)
		routes[i] = path
		var prev := kid.position
		if phase != "eating" and not path.is_empty() and kid.position.distance_to(goal)>12:
			var speed := 122.0 if phase == "home" else 250.0
			kid.velocity = kid.position.direction_to(path[0])*minf(speed,kid.position.distance_to(path[0])/dt)
			kid.move_and_slide()
		kid.pose((kid.position-prev)/dt,dt,"")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready() and not connected and not joining and not test_mode:
		Save.write(farm)

func update_goal(id: int) -> void:
	var goal := "market"
	var order: String = Farm.ORDERS[int(farm.state.order)]
	var caption := "Feira · pedido de " + order
	if farm.hands.get(id,"") == order: caption = "Entregar " + order
	elif farm.state.jobs.size() > 0:
		for station: String in farm.state.jobs:
			var job: Dictionary = farm.state.jobs[station]
			if farm.state.time >= job.ready and farm.hands.get(id,"") == "":
				goal = station
				caption = "Retirar " + str(job.product)
				break
	if farm.state.water == 0 and hud.tool_id == 2:
		goal = "well"
		caption = "Abasteça o regador no poço"
	if farm.state.escort == id:
		goal = "home" if farm.state.family == "back" else "school"
		caption = "Voltar para casa" if goal == "home" else "Levar à escola"
	elif farm.state.family == "school" and farm.state.time >= farm.state.bell:
		goal = "school"
		caption = "Buscar na escola"
	elif farm.state.family == "home" and Weather.minute_of_day(farm.state.time) >= Weather.SCHOOL_BELL_MINUTE and Weather.minute_of_day(farm.state.time) < 600:
		goal = "home"
		caption = "Sino da escola · levar as crianças"
	if farm.unwell(id):
		goal = "healer"
		caption = ("Dor muscular" if farm.sore(id) else "Mal-estar") + " · procure o pajé a leste"
	var point: Vector2 = get_canvas_transform()*(land.anchors[goal]-Vector2(0,38))
	var safe := point.clamp(Vector2(20,92),get_viewport_rect().size-Vector2(48,90))
	var direction := point-safe
	goal_pin.text = "◆" if direction.length()<1 else ["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi(direction.angle()/(PI/4)),8)]
	goal_pin.position = safe+Vector2(0,3*sin(farm.state.time*3))
	goal_pin.visible = not hud.page.visible
	hud.destination.text = "◆  "+caption
