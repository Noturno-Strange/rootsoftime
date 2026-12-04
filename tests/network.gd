extends SceneTree

var game: Node
var count := 2
var role := ""
var start: int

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
			game.actors[peer].position = game.land.anchors["plot0"]
		game.farm.unlock_tool(2)
		game.farm.state.plots[2].stage = 4
		game.farm.state.plots[2].crop = 0
		game.dirty = true
		for peer: int in game.actors:
			game.actors[peer].position = game.land.anchors["plot2"]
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
		if _total_item_across_peers("Mandioca") > 1: return fail("coleta duplicada")
		while game.actors.size() != 1 and elapsed() < 25:
			await process_frame
		if not game.farm.state.storage.has("Mandioca"): return fail("preservação no baú ao desconectar")
	else:
		game.hud.show_avatar(3)
		game.apply_settings()
		game.join_game("127.0.0.1")
		while elapsed() < 22 and (not game.connected or int(game.farm.state.plots[2].stage) != 4):
			await process_frame
		if not game.connected or int(game.farm.state.plots[2].stage) != 4: return fail("snapshot P2P")
		var me: int = game.multiplayer.get_unique_id()
		game.request_action.rpc_id(1, "plot2", game.farm.prompt(me, "plot2", 0), 0)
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
		await create_timer(1.5).timeout
		game.leave_game()
	print("OK P2P ", role, " / ", count)
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit()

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
