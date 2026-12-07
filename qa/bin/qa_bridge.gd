extends SceneTree
## Ponte mínima de QA (FASE 1). Carrega a cena principal SEM --test (fluxo real de título,
## salvamento em XDG_DATA_HOME temporário) e expõe somente:
##   - leitura de estado (posição, zona, vitais, alvo, painéis) -> state.json a cada 0,2 s;
##   - deslocamento de câmera/personagem para pontos distantes (tp) e ajuste de hora (time),
##     usados APENAS para encurtar trajetos longos entre biomas; toda interação de jogo é
##     enviada por xdotool como teclado/mouse reais.
## Comandos (uma linha por comando, anexadas em $QA_CMD): tp X Y | time DIA MINUTO | shot ARQ | quit

var world: Node
var cmd_path := ""
var state_path := ""
var cmd_offset := 0
var acc := 0.0

func _initialize() -> void:
	cmd_path = OS.get_environment("QA_CMD")
	state_path = OS.get_environment("QA_STATE")
	world = load("res://scenes/village.tscn").instantiate()
	root.add_child(world)

func _process(delta: float) -> bool:
	acc += delta
	if acc < 0.2:
		return false
	acc = 0.0
	_poll_commands()
	_dump_state()
	return false

func _survivor() -> Node:
	if world and "actors" in world and world.actors.has(1):
		return world.actors[1]
	return null

func _poll_commands() -> void:
	if cmd_path == "" or not FileAccess.file_exists(cmd_path):
		return
	var f := FileAccess.open(cmd_path, FileAccess.READ)
	var txt := f.get_as_text()
	f.close()
	if txt.length() <= cmd_offset:
		return
	var chunk := txt.substr(cmd_offset)
	cmd_offset = txt.length()
	for line in chunk.split("\n", false):
		var p := line.strip_edges().split(" ", false)
		if p.is_empty():
			continue
		match p[0]:
			"tp", "door", "anchor":
				var s := _survivor()
				if s:
					var pt := Vector2.ZERO
					if p[0] == "door":
						pt = Vector2(world.land.SITES.home[0].x + world.land.doorways.home, 408)
					elif p[0] == "anchor":
						pt = world.land.anchors[p[1]] + Vector2(float(p[2]), float(p[3]))
					else:
						pt = Vector2(float(p[1]), float(p[2]))
					s.position = pt
					s.velocity = Vector2.ZERO
					s.swimming = world.land.in_water(pt)
					world.camera.position = pt + Vector2(0, -32)
					world.camera.reset_smoothing()
			"time":
				world.farm.state.time = preload("res://systems/weather.gd").time_at(int(p[1]), int(p[2]))
				world.land.update_environment(world.farm)
			"shot":
				var img := root.get_texture().get_image()
				img.save_png(p[1])
			"quit":
				quit(0)

func _dump_state() -> void:
	if state_path == "":
		return
	var s := _survivor()
	var d := {"t_ms": Time.get_ticks_msec()}
	if s:
		var pv: Dictionary = world.farm.ensure_peer(1)
		d["pos"] = [int(s.position.x), int(s.position.y)]
		d["swimming"] = bool(s.swimming)
		d["zona"] = str(world.current_zone_id) if "current_zone_id" in world else ""
		d["alvo"] = str(world.target) if "target" in world else ""
		d["hp"] = snappedf(float(pv.get("hp", 0.0)), 0.1)
		d["fome"] = snappedf(float(pv.get("hunger", 0.0)), 0.1)
		d["sede"] = snappedf(float(pv.get("thirst", 0.0)), 0.1)
	var hud = world.hud if "hud" in world else null
	if hud:
		d["paineis"] = {
			"prologo": hud.is_intro_open(),
			"titulo": hud.cover.visible if "cover" in hud and hud.cover else false,
			"livro": hud.page.visible if "page" in hud and hud.page else false,
			"mochila": hud.inventory_page.visible if "inventory_page" in hud and hud.inventory_page else false,
			"oficina": hud.workshop_page.visible if "workshop_page" in hud and hud.workshop_page else false,
			"estacao": hud.station_page.visible if "station_page" in hud and hud.station_page else false,
			"dialogo": hud.dialogue.visible if "dialogue" in hud and hud.dialogue else false,
		}
	var f := FileAccess.open(state_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
