extends SceneTree

var game: Node
var count := 2
var role := ""
var start: int
const HUNT_SPOT := Vector2(1180, 560)
const HUNT_STANCE := HUNT_SPOT - Vector2(45, 0)
const SHORE_SPOT := Vector2(9480, 560)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	role = args[1]
	count = int(args[2])
	game = preload("res://scenes/village.tscn").instantiate()
	root.add_child(game)
	start = Time.get_ticks_msec()
	if role == "host":
		game.host_game()
		while game.actors.size() != count and elapsed() < 22:
			await process_frame
		if game.actors.size() != count: return fail("participantes P2P")
		if count == 4:
			if not await fifth_is_refused(): return fail("limite P2P de quatro")
			print("Quinta conexão P2P recusada com quatro sobreviventes ativos.")
		for peer: int in game.actors:
			game.actors[peer].position = game.land.anchors["mandioca_clareira"]
		game.farm.state.gather_cd["mandioca_clareira"] = 0.0
		game.dirty = true
		while elapsed() < 24 and not _any_peer_has_item("Mandioca"):
			await process_frame
		if not _any_peer_has_item("Mandioca"): return fail("coleta cooperativa remota")
		if count == 4:
			for peer: int in game.actors:
				if peer == 1: continue
				game.actors[peer].position = game.land.anchors["shelter_work"]
				if game.farm.inventory_total(peer, "Material de abrigo") == 0:
					game.farm.add_item(peer, "Material de abrigo", false, false, 1)
				game.farm.assign_item_to_usable(peer, "Material de abrigo", 0)
			game.dirty = true
			while int(game.farm.state.shelter_stage) < 1 and elapsed() < 22:
				await process_frame
			if int(game.farm.state.shelter_stage) < 1: return fail("reforma cooperativa do abrigo")
		game.farm.state.book_found = true
		for peer: int in game.actors:
			if peer != 1:
				game.actors[peer].position = game.land.anchors["boar_tracks"]
		game.dirty = true
		while not "Javali" in game.farm.state.book and elapsed() < 24:
			await process_frame
		if not "Javali" in game.farm.state.book: return fail("registro remoto dos rastros")
		await create_timer(0.35).timeout
		for peer: int in game.actors:
			if peer != 1 and game.actors[peer].appearance != 3: return fail("aparência remota")
		if count == 2:
			var guest: int = game.actors.keys().filter(func(peer: int) -> bool: return peer != 1)[0]
			game.actors[1].position = game.land.anchors.pier
			game.actors[guest].position = SHORE_SPOT
			game.farm.unlock_tool(3)
			if not game.perform(1, "pier", 3): return fail("lançamento do anfitrião no trapiche")
			game.dirty = true
			while elapsed() < 24 and not game.farm.state.jobs.has(game.farm.fishing_job_key(guest)):
				await process_frame
			if not (game.farm.state.jobs.has("shore_1") and game.farm.state.jobs.has(game.farm.fishing_job_key(guest))):
				return fail("lançamentos independentes no cooperativo")
			while elapsed() < 24 and _peer_fish_count(guest) != 1:
				await process_frame
			if _peer_fish_count(guest) != 1 or _peer_fish_count(1) != 0 or not game.farm.state.jobs.has("shore_1"):
				return fail("captura pertence apenas a quem recolheu a linha")

			var prey: Dictionary = game.wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.id == "prey_1")[0]
			prey.pos = HUNT_SPOT
			prey.speed = 0.0
			game.actors[guest].position = HUNT_STANCE
			game.farm.unlock_tool(4)
			game.dirty = true
			while elapsed() < 27 and game.farm.state.hunting_drops.is_empty():
				await process_frame
			if game.farm.state.hunting_drops.is_empty() or _total_item_across_peers("Carne de caça") != 0:
				return fail("abate remoto deixa a carne no chão")
			while elapsed() < 27 and not game.farm.state.hunting_drops.is_empty():
				await process_frame
			if game.farm.inventory_total(guest, "Carne de caça") != 1 or _total_item_across_peers("Carne de caça") != 1:
				return fail("coleta remota entrega a carne uma única vez")
		if _total_item_across_peers("Mandioca") != 2: return fail("coleta duplicada")
		while game.actors.size() != 1 and elapsed() < 25:
			await process_frame
		if not game.farm.state.storage.has("Mandioca"): return fail("preservação no baú ao desconectar")
	else:
		game.hud.show_avatar(3)
		game.apply_settings()
		game.join_game("127.0.0.1")
		while elapsed() < 22 and (not game.connected or not game.farm.state.gather_cd.has("mandioca_clareira")):
			await process_frame
		if not game.connected or not game.farm.state.gather_cd.has("mandioca_clareira"): return fail("snapshot P2P")
		var me: int = game.multiplayer.get_unique_id()
		game.request_action.rpc_id(1, "mandioca_clareira", game.farm.prompt(me, "mandioca_clareira", 0), 0)
		if count == 4:
			while game.farm.inventory_total(me, "Mandioca") == 0 and game.farm.inventory_total(me, "Material de abrigo") == 0 and elapsed() < 22:
				await process_frame
			if game.farm.inventory_total(me, "Material de abrigo") > 0:
				await create_timer(0.35).timeout
				game.request_action.rpc_id(1, "shelter_work", game.farm.prompt(me, "shelter_work", 0), 0)
			while int(game.farm.state.shelter_stage) < 1 and elapsed() < 22:
				await process_frame
		while not game.farm.state.book_found and elapsed() < 24:
			await process_frame
		await create_timer(0.25).timeout
		game.request_action.rpc_id(1, "boar_tracks", game.farm.prompt(me, "boar_tracks", 0), 0)
		while not "Javali" in game.farm.state.book and elapsed() < 24:
			await process_frame
		if game.farm.state.book.count("Javali") != 1: return fail("descoberta compartilhada no Livro")
		if count == 2:
			while elapsed() < 24 and (not game.farm.has_tool(3) or not game.actors.has(me) or game.actors[me].position.distance_to(SHORE_SPOT) > 10.0):
				await process_frame
			game.request_shore_fishing.rpc_id(1, 3)
			var key: String = game.farm.fishing_job_key(me)
			while elapsed() < 24 and (not game.farm.state.jobs.has(key) or game.farm.state.time < float(game.farm.state.jobs[key].ready)):
				await process_frame
			game.request_shore_fishing.rpc_id(1, 3)
			while elapsed() < 24 and _peer_fish_count(me) != 1:
				await process_frame
			if _peer_fish_count(me) != 1: return fail("captura recebida pelo cliente")
			while elapsed() < 27 and (not game.farm.has_tool(4) or game.actors[me].position.distance_to(HUNT_STANCE) > 6.0):
				await process_frame
			var prey: Dictionary = game.wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.id == "prey_1")[0]
			var aim: Vector2 = game.wildlife.hunt_target_center(prey) - (game.actors[me].position + game.ARROW_OFFSET)
			game.request_hunt.rpc_id(1, aim)
			while elapsed() < 27 and game.farm.state.hunting_drops.is_empty():
				await process_frame
			if game.farm.state.hunting_drops.is_empty(): return fail("carne no cenário chega ao cliente")
			var drop: String = game.farm.state.hunting_drops.keys()[0]
			var prompt: String = game.wildlife.drop_prompt(game.farm, drop)
			game.request_action.rpc_id(1, drop, prompt, 4)
			game.request_action.rpc_id(1, drop, prompt, 4)
			while elapsed() < 27 and (game.farm.state.hunting_drops.has(drop) or game.farm.inventory_total(me, "Carne de caça") != 1):
				await process_frame
			if game.farm.inventory_total(me, "Carne de caça") != 1: return fail("carne recolhida chega ao cliente")
		await create_timer(1.5).timeout
		game.leave_game()
	print("OK P2P ", role, " / ", count)
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit()

func _peer_fish_count(peer: int) -> int:
	return game.farm.inventory_total(peer, "Peixe fresco")

func _any_peer_has_item(item_name: String) -> bool:
	for peer: int in game.actors:
		if game.farm.inventory_total(peer, item_name) > 0:
			return true
	return false

func _total_item_across_peers(item_name: String) -> int:
	var sum := 0
	for peer: int in game.actors:
		sum += game.farm.inventory_total(peer, item_name)
	return sum

func elapsed() -> float:
	return (Time.get_ticks_msec() - start) / 1000.0

func fail(message: String) -> void:
	printerr("FALHOU ", role, " ", message)
	quit(1)

func fifth_is_refused() -> bool:
	var extra := ENetMultiplayerPeer.new()
	if extra.create_client("127.0.0.1", game.PORT) != OK: return false
	extra.get_peer(1).set_timeout(2, 800, 2500)
	var deadline := Time.get_ticks_msec() + 6000
	while extra.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING and Time.get_ticks_msec() < deadline:
		extra.poll()
		await process_frame
	var rejected := extra.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED
	extra.close()
	return rejected and game.actors.size() == 4
