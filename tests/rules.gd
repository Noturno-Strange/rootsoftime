extends SceneTree
const Farm = preload("res://systems/farm.gd")
const Save = preload("res://systems/save.gd")
var failures := 0
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ",title)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var village := preload("res://scenes/village.tscn").instantiate()
	root.add_child(village)
	await physics_frame
	var preview := Farm.new()
	preview.state.time = 1475.0
	preview.hands[1] = "Pequi"
	village.hud.refresh(preview,1,"wash","E")
	check("Madrugada" in village.hud.objective.text and not "[E]" in village.hud.hint.text,"Madrugada e tanque com ingrediente incompatível")
	preview.hands[1] = "Mandioca"
	village.hud.refresh(preview,1,"wash","E")
	check("[E]" in village.hud.hint.text,"Tanque oferece preparo com mandioca")
	village.hud.refresh(preview,1,"plot8","E")
	check(not "[" in village.hud.hint.text,"Terreno fechado não sugere equipar ou usar ferramenta")
	var hut: Sprite2D = village.land.hut_exteriors[0]
	village.land.reveal_rooms(hut.global_position-Vector2(0,80),1)
	check(hut.self_modulate.a < 0.4,"Telhado revela a pessoa atrás da casa")
	village.land.reveal_rooms(hut.global_position+Vector2(0,20),1)
	check(is_equal_approx(hut.self_modulate.a,1.0),"Casa opaca ao sair de trás dela")
	preview.hands[1] = "Suco de acerola"
	check(preview.hint_is_passive(1,"grain_stall"),"Barraca de grãos informa que não recebe suco")
	preview.hands[1] = "Milho"
	check(not preview.hint_is_passive(1,"grain_stall"),"Milho habilita a venda de grãos")
	village.land.reveal_rooms(village.land.SITES.home[0]+Vector2(180,-20),1)
	check(village.land.roofs.home.modulate.a < 0.5 and not village.land.interiors.home.visible,"Lateral da casa revela o jogador pelo exterior")
	var kitchen := Farm.new()
	for key in ["well","tray","storage","mix","table","school"]:
		check(kitchen.hint_is_passive(1,key),"Sem comando inativo em "+key)
	for key in ["cow","hen","orchard","lime_drop"]:
		kitchen.hands[1] = "Milho"
		check(kitchen.hint_is_passive(1,key),"Cesto ocupado em "+key)
		kitchen.hands[1] = ""
		check(not kitchen.hint_is_passive(1,key) and not kitchen.act(1,key).is_empty(),"Coleta disponível em "+key)
		kitchen.hands[1] = ""
		check(kitchen.hint_is_passive(1,key),"Intervalo entre coletas em "+key)
	kitchen.state.bowl = "Manga"
	kitchen.hands[1] = "Milho"
	check(kitchen.hint_is_passive(1,"mix"),"Tigela recusa mistura incompatível")
	kitchen.hands[1] = "Leite"
	check(not kitchen.hint_is_passive(1,"mix") and "Leite com manga" in kitchen.prompt(1,"mix"),"Tigela indica mistura disponível")
	var visitor := Farm.new()
	for stall: String in village.land.BOOTHS:
		var merchant: CharacterBody2D = village.land.merchants[stall]
		check(village.land.nearest(merchant.position) == stall,"Atendimento junto a "+str(merchant.name))
		check(visitor.act(1,stall) == Farm.GREETINGS[stall] and visitor.state.coins == 0,"Conversa sem alterar saldo em "+stall)
	var equipped: int = village.hud.tool_id
	village.hud.equip_tool(posmod(equipped-1,village.hud.TOOL_NAMES.size()))
	check(village.hud.tool_id == posmod(equipped-1,village.hud.TOOL_NAMES.size()),"Troca direta de ferramenta sem carrossel superior")
	village.hud.equip_tool(equipped)
	# Depósito guarda diretamente sem abrir página quando o cesto está cheio, e abre página só para retirar.
	var prev_pos: Vector2 = village.actors[1].position
	village.actors[1].position = village.land.anchors.storage
	village.target = "storage"
	village.farm.hands[1] = "Milho"
	village.use_target()
	check(not village.hud.storage_page.visible and village.farm.hands.get(1,"") == "" and village.farm.state.storage.has("Milho"),"Depósito guarda diretamente na interação sem abrir página")
	village.use_target()
	check(village.hud.storage_page.visible,"Depósito abre página de itens apenas para retirar")
	village.hud.close_storage()
	village.farm.state.storage.clear()
	village.last_actions.clear()
	village.actors[1].position = prev_pos
	village.return_to_title()
	check(village.hud.cover.visible and not village.hud.base.visible,"Voltar à tela inicial exibe capa")
	village.hud.enter_village(-1)
	check(not village.hud.cover.visible and village.hud.base.visible,"Continuar partida retorna à vila")
	for key: String in village.land.residents:
		var face: Sprite2D = village.land.residents[key]
		village.land.face_speaker(key,face.global_position-Vector2.RIGHT*30)
		check(face.flip_h,"Morador olha para a esquerda: "+key)
		village.land.face_speaker(key,face.global_position+Vector2.RIGHT*30)
		check(not face.flip_h,"Morador olha para a direita: "+key)
	var wheel := InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	var initial_zoom: Vector2 = village.camera.zoom
	village._input(wheel)
	check(village.hud.tool_id == 4 and village.camera.zoom == initial_zoom,"Roda volta à vara de pescar")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	village._input(wheel)
	check(village.hud.tool_id == 0,"Roda avança à enxada")
	wheel.ctrl_pressed = true
	village._input(wheel)
	check(village.hud.tool_id == 0 and village.camera.zoom.x < initial_zoom.x,"Ctrl e roda ajustam zoom")
	village.camera.zoom = initial_zoom
	check(village.kids.size() == 4,"Quatro crianças")
	for goal: Vector2 in village.play_points:
		check(not village.paths.route(village.land.CHILD_HOME,goal).is_empty(),"Trilha de brincadeira")
	var player: CharacterBody2D = village.actors[1]
	for name: String in ["home","school"]:
		var center: Vector2 = village.land.SITES[name][0]
		var door: float = village.land.doorways[name]
		for side in [-78,78]:
			var start := Transform2D(0,center+Vector2(side,30))
			check(player.test_move(start,Vector2(0,-48)),"Parede frontal "+name)
		check(not player.test_move(Transform2D(0,center+Vector2(door,30)),Vector2(0,-60)),"Porta livre "+name)
		check(player.test_move(Transform2D(0,center+Vector2(door,-31)),Vector2(0,-65)),"Limite do piso "+name)
	var school: Vector2 = village.land.SITES.school[0]
	var rear := school + Vector2(-183,-108)
	for dir in [1,-1]:
		var start := rear if dir == 1 else rear + Vector2(366,0)
		check(village.land.BOUNDS.has_point(start) and not player.test_move(Transform2D(0,start),Vector2(366*dir,0)), "Travessia física atrás da escola")
	village.land.reveal_rooms(rear+Vector2(183,0),1)
	check(not village.land.teacher.visible and not village.land.interiors.school.visible, "Passagem externa preserva a sala fechada")
	var desk: Vector2 = village.land.anchors.teacher
	player.position = desk
	village.land.reveal_rooms(desk,1)
	check(village.land.teacher.visible and village.land.nearest(desk) == "teacher", "Professora acessível dentro da sala")
	check(village.perform(1,"teacher") and village.hud.dialogue.visible and "Célia" in village.hud.speaker.text and village.hud.portrait.texture != null, "Conversa na escola")
	player.position = Vector2(desk.x,school.y+14)
	check(not village.perform(1,"teacher") and village.land.nearest(player.position) != "teacher", "Sem conversa através da parede")
	player.position = village.land.SITES.home[0] + Vector2(0,40)
	check(not village.perform(1,"stove") and village.land.nearest(player.position) != "stove", "Fogão interno inacessível do lado de fora")
	player.position = village.land.anchors.stove
	check(village.land.inside_building("home",player.position) and village.land.nearest(player.position) == "stove", "Fogão acessível dentro de casa")
	var ho: Vector2 = village.land.HOME_ROOM_ORIGIN
	check(player.test_move(Transform2D(0, ho + Vector2(0, -172)), Vector2(0, -32)), "Parede do fundo impede subir na decoração")
	check(player.test_move(Transform2D(0, ho + Vector2(-330, -120)), Vector2(-32, 0)), "Parede lateral esquerda bloqueia passagem")
	check(player.test_move(Transform2D(0, ho + Vector2(340, -105)), Vector2(32, 0)), "Parede lateral direita bloqueia passagem")
	# Grade proporcional de expansão territorial (passo uniforme PLOT_STEP em todos os setores)
	check(is_equal_approx((village.land.anchors.plot1 - village.land.anchors.plot0).x, village.land.PLOT_STEP.x) and is_equal_approx((village.land.anchors.plot13 - village.land.anchors.plot12).x, village.land.PLOT_STEP.x), "Expansão territorial usa passo métrico proporcional uniforme")
	check(is_equal_approx((village.land.anchors.plot16 - village.land.anchors.plot12).y, village.land.PLOT_STEP.y), "Fileiras expandidas mantêm espaçamento vertical proporcional")
	for s_i in range(village.land.shoppers.size()):
		var sh = village.land.shoppers[s_i]
		check(sh.npc_sprite_key == "shopper%d" % s_i and village.art.textures.has(sh.npc_sprite_key), "Visitante %d usa sprite exclusivo" % s_i)
	village.hud.open_seeds(village.farm, "plot0")
	check(village.hud.seed_page.visible and village.hud.seed_grid.get_child_count() == Farm.CROPS.size(), "Página de livro de sementes exibe cultivos")
	village.hud.close_seeds()
	for p_idx in range(4):
		player.appearance = p_idx
		player.activity = "fish"
		player.action_duration = Farm.ACTION_DURATION["fish"]
		player.action_time = 0.45
		player.pose(Vector2.ZERO, 0.05, "")
		var expected_prefix: String = ["bento", "clara", "davi", "rosa"][p_idx]
		check(player.facing_key.begins_with(expected_prefix + "_fish") and not player.tool_prop.visible, "Sprite-sheet nativo de pesca para personagem %d" % p_idx)
	player.appearance = 1
	player.activity = "pour"
	player.action_duration = Farm.ACTION_DURATION["pour"]
	player.action_time = 0.40
	player.pose(Vector2.ZERO, 0.05, "")
	check(player.tool_prop.visible, "Animação de regador ativa para Clara")
	player.action_time = 0.0
	player.pose(Vector2.ZERO, 0.05, "")
	check(not player.tool_prop.visible, "Ferramenta oculta ao finalizar ação")
	player.appearance = 0
	var class_farm := Farm.new()
	class_farm.state.family = "school"
	class_farm.state.bell = 24
	check("24 s" in class_farm.act(1,"teacher"), "Professora informa tempo de aula")
	class_farm.tick(24)
	check("terminou" in class_farm.act(1,"teacher") and class_farm.state.family == "school", "Professora avisa da saída sem concluir a escolta")
	player.position = village.land.SPAWN
	var grove := Farm.new()
	check(not grove.act(1,"pequi_drop").is_empty() and grove.act(2,"pequi_drop").is_empty(),"Fruto caído tem retirada exclusiva")
	grove.tick(33)
	check(not grove.act(2,"pequi_drop").is_empty(),"Novo pequi cai após intervalo")
	for i in Farm.HARVEST_LIMIT:
		grove.hands[2] = ""
		grove.tick(33)
		grove.act(2,"lime_drop")
	check(grove.unwell(2) and not grove.unwell(1),"Mal-estar individual após esforço")
	grove.hands[2] = ""
	grove.act(2,"healer")
	check(grove.unwell(2),"Pajé exige erva medicinal para cura")
	check(not grove.act(2,"herb_cidreira").is_empty() and grove.hands[2] == "Erva-cidreira","Colheita de erva medicinal")
	check(not grove.act(2,"healer").is_empty() and not grove.unwell(2),"Cuidados do pajé com erva restauram disposição")
	grove.state.effort[1] = Farm.HARVEST_LIMIT-1
	grove.hands[1] = ""
	grove.state.plots[0].stage = 4
	grove.act(1,"plot0")
	check(grove.sore(1) and not grove.sore(2),"Dor muscular na colheita do canteiro")
	grove.hands[1] = ""
	grove.act(1,"herb_camomila")
	grove.act(1,"healer")
	check(not grove.unwell(1),"Recuperação da dor muscular com camomila")
	check_workshop()
	check_south()
	check_rain_and_market()
	check_progression()
	var bed_farm := Farm.new()
	bed_farm.state.effort[1] = Farm.HARVEST_LIMIT
	bed_farm.state.plots[0].stage = 3
	bed_farm.state.plots[0].ready = 10.0
	check(not bed_farm.act(1,"bed").is_empty() and not bed_farm.unwell(1) and bed_farm.state.plots[0].stage == 4,"Dormir na cama avança para o amanhecer, restaura disposição e amadurece canteiros")
	var farm: Farm = village.farm
	for k: String in village.land.anchors:
		var origin: Vector2 = village.land.HOME_ENTRY if k in village.land.HOME_INDOOR else village.land.SPAWN
		var path: PackedVector2Array = village.paths.route(origin,village.land.anchors[k])
		check(not path.is_empty() and path[-1].distance_to(village.land.anchors[k]) < 65,"Acesso: "+k)
	check(not village.perform(1,"school"),"Distância validada")
	for i in range(3):
		check(farm.act(1,"plot0") != "","Etapa de cultivo %d" % i)
	check(farm.act(1,"plot0") == "","Colheita precoce")
	farm.tick(62)
	check(farm.act(1,"plot0") != "" and farm.hands[1] == "Milho","Colheita")
	farm.act(2,"plot0")
	check(farm.hands.get(2,"") == "","Colheita exclusiva")
	check(farm.act(1,"mill") != "","Moagem")
	check(farm.act(2,"mill") == "","Trava do moinho")
	farm.tick(8)
	check(farm.act(2,"mill") != "" and farm.act(1,"mill") == "","Retirada única")
	check(farm.act(2,"stove") != "","Cozimento")
	farm.tick(8)
	farm.act(1,"stove")
	check(farm.hands[1] == "Angu","Angu pronto")
	check(farm.act(1,"table") != "" and farm.state.served == 1,"Servir refeição")
	farm.tick(5)
	check(farm.act(1,"home") != "" and farm.act(1,"school") != "","Ida à escola")
	check(farm.act(2,"school") == "","Aula em andamento")
	farm.tick(25)
	check(farm.act(2,"school") != "","Buscar após aula")
	farm.release(2)
	check(farm.state.family == "school","Recuperação após desconexão")
	farm.act(1,"school")
	check(farm.act(1,"home") != "" and farm.state.trips == 1,"Chegada em casa")
	for i in range(3): farm.act(1,"plot1")
	farm.tick(86)
	farm.act(1,"plot1")
	for k: String in ["wash","grater","press","sieve","stove"]:
		check(farm.act(1,k) != "","Iniciar "+k)
		farm.tick(10)
		check(farm.act(1,k) != "","Finalizar "+k)
	check(farm.hands[1] == "Farinha de mandioca","Cadeia da mandioca")
	farm.act(1,"storage")
	farm.act(2,"storage")
	farm.release(2)
	check(farm.state.storage == ["Farinha de mandioca"],"Depósito e desconexão")
	farm.state.storage.append("Milho")
	farm.hands[1] = ""
	check(not farm.take_from_storage(1,"Milho").is_empty() and farm.hands[1] == "Milho" and farm.state.storage == ["Farinha de mandioca"],"Retirada específica do depósito")
	village.hud.open_storage(farm,1)
	check(village.hud.storage_page.visible and village.hud.storage_grid.get_child_count() == 1,"Menu em página de livro do depósito")
	village.hud.close_storage()
	check(not village.hud.storage_page.visible,"Fechamento do menu do depósito")
	for i in range(3):
		farm.hands[1] = "Angu"
		farm.act(1,"market")
	check(farm.state.coins == 24 and farm.act(1,"market") != "" and farm.state.upgrade,"Banco restaurado")
	farm.act(1,"hen")
	farm.act(1,"mix")
	farm.hands[2] = "Fubá"
	check(farm.act(2,"mix") != "" and farm.hands[2] == "Massa de broa","Mistura compartilhada")
	var old_save := farm.state.duplicate(true)
	old_save.plots.resize(8)
	old_save.version = 1
	old_save.erase("served_item")
	old_save.erase("tray")
	check(Save.valid(old_save,Farm.new().state) and old_save.tray.is_empty(),"Migração da bandeja")
	for item: String in ["Milho","Manga","Ovos","Leite"]:
		farm.hands[9] = item
		check(farm.act(9,"tray") != "" and farm.hands[9] == "","Posicionar "+item)
	farm.hands[9] = "Arroz"
	check(farm.act(9,"tray") == "" and farm.hands[9] == "Arroz","Preservar carga com bandeja cheia")
	check(farm.act(8,"tray") != "" and farm.hands[8] == "Leite" and farm.state.tray.size() == 3,"Retirada compartilhada")
	for station: Dictionary in farm.recipes.values():
		for ingredient: String in station:
			check(farm.ICON.has(ingredient) and farm.ICON.has(station[ingredient][0]),"Ícones de "+ingredient)
	check(Save.write(farm),"Gravação")
	check(Save.recover(Farm.new().state).tray == farm.state.tray,"Posições preservadas no salvamento")
	check(Save.write(farm),"Backup")
	check(Save.recover(Farm.new().state).storage.has("Massa de broa"),"Carga preservada")
	var file := FileAccess.open(Save.PATH,FileAccess.WRITE)
	file.store_var({"version":0})
	file.close()
	check(Save.recover(Farm.new().state).upgrade,"Recuperação pelo backup")
	for atlas: Texture2D in village.art.textures.values():
		check(atlas.get_width() > 0 and atlas.get_height() > 0,"Região do atlas")
	print("%d verificações, %d falhas." % [checks,failures])
	await create_timer(0.7).timeout
	village.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit(1 if failures else 0)

# Reproduz as ações disponíveis na vila, sempre com um único cesto.
func make_product(farm: Farm, product: String) -> bool:
	if product in Farm.FISH_SPECIES:
		if product in ["Traíra", "Pintado"]: farm.state.rod_level = 2
		if product == "Traíra":
			farm.state.rod_xp = maxi(5, int(farm.state.rod_xp))
			while int(farm.state.rod_xp + int(farm.state.time)) % 10 < 5:
				farm.tick(1.0)
		if farm.act(1, "pier", 4).is_empty(): return false
		farm.tick(2.1)
		if product == "Pintado":
			farm.state.rod_xp = 6
			while int(farm.state.rod_xp + int(farm.state.time)) % 10 < 6:
				farm.tick(1.0)
			farm.act(1, "pier", 4)
		farm.tick(4.0)
		return not farm.act(1, "pier", 4).is_empty() and farm.hands.get(1, "") == product
	if product in Farm.CROPS:
		var key := "plot%d" % Farm.CROPS.find(product)
		if farm.state.water == 0: farm.act(1,"well",2)
		for step in 3:
			if farm.required_tool(key) != step or farm.act(1,key).is_empty(): return false
		farm.tick(90)
		return farm.required_tool(key) == 3 and not farm.act(1,key).is_empty() and farm.hands[1] == product
	var sources := {"Leite":"cow","Ovos":"hen","Manga":"orchard"}
	for spot: String in Farm.FRUIT_SPOTS:
		if Farm.FRUIT_SPOTS[spot] == product:
			farm.tick(33)
			return not farm.act(1,spot).is_empty() and farm.hands[1] == product
	for field: String in Farm.CULTIVOS:
		if Farm.CULTIVOS[field] == product:
			if not farm.state.land:
				farm.state.coins = Farm.LAND_PRICE
				if farm.act(1,"homestead").is_empty(): return false
			farm.tick(40)
			return not farm.act(1,field).is_empty() and farm.hands[1] == product
	if sources.has(product):
		farm.tick(40)
		return not farm.act(1,sources[product]).is_empty() and farm.hands[1] == product
	for pair: String in Farm.BLENDS:
		if Farm.BLENDS[pair] != product: continue
		for ingredient in pair.split("|"):
			if not make_product(farm,ingredient) or farm.act(1,"mix").is_empty(): return false
		return farm.hands[1] == product
	for station: String in farm.recipes:
		for ingredient: String in farm.recipes[station]:
			var recipe: Array = farm.recipes[station][ingredient]
			if recipe[0] != product: continue
			if not make_product(farm,ingredient) or farm.act(1,station).is_empty(): continue
			farm.tick(float(recipe[1])+0.1)
			if not farm.act(1,station).is_empty() and farm.hands[1] == product:
				return true
	return false

func check_progression() -> void:
	for dish: String in Farm.MEALS:
		var kitchen := Farm.new()
		check(make_product(kitchen,dish) and not kitchen.act(1,"table").is_empty(),"Preparar e servir "+dish)
	for size in [1,2,4]:
		var market := Farm.new()
		market.participants = size
		for dish: String in Farm.ORDERS:
			var quota := int(market.state.quota)
			for unit in quota:
				if market.unwell(1): market.act(1, "bed")
				if market.state.time >= 14.0 * preload("res://systems/weather.gd").SECONDS_PER_DAY: market.state.time = 10.0
				check(make_product(market,dish) and not market.act(1,"market").is_empty(),"Entregar "+dish)
		check(market.state.feasts == 1,"Festa após ciclo de encomendas")
		check(not market.act(1,"market").is_empty() and market.state.upgrade,"Restaurar banco com as vendas")

func check_workshop() -> void:
	var farm := Farm.new()
	check(farm.act(1,"warehouse",0).is_empty(),"Melhoria exige moedas")
	farm.state.coins = 140
	for tool in 4:
		for level in [2,3]:
			check(not farm.act(1,"warehouse",tool).is_empty() and farm.state.levels[tool] == level,"Comprar nível %d" % level)
		check(farm.act(1,"warehouse",tool).is_empty(),"Limite de três níveis")
	check(farm.state.coins == 0,"Custo das melhorias")
	farm.state.water = 0
	farm.act(1,"plot0")
	farm.act(1,"plot0")
	check(farm.state.plots[2].stage == 2 and farm.act(1,"plot0").is_empty(),"Fileira plantada precisa de água")
	check(not farm.act(2,"well",2).is_empty() and farm.state.water == 6,"Abastecimento no poço")
	check(not farm.act(1,"plot0").is_empty() and farm.state.water == 5,"Consumo na rega")
	farm.tick(65)
	farm.act(1,"plot0")
	check(farm.state.storage.size() == 2,"Colheita extra no depósito")

func check_rain_and_market() -> void:
	var farm := Farm.new()
	farm.state.plots[0].stage = 2
	farm.tick(180)
	check(farm.state.plots[0].stage == 2, "Sementes aguardam água no tempo seco")
	var single_tick := Farm.new()
	single_tick.state = farm.state.duplicate(true)
	farm.tick(1)
	check(farm.state.plots[0].stage == 3 and farm.state.water == 2, "Chuva irriga sem consumir água")
	farm.tick(65)
	single_tick.tick(66)
	check(farm.state.plots == single_tick.state.plots and farm.state.plots[0].stage == 4, "Chuva e crescimento independem do tamanho do tick")
	farm.state.quota = 2
	for id in [1,2]:
		farm.hands[id] = "Angu"
		var payout := farm.market_payout("Angu")
		var before: int = farm.state.coins
		check(str(payout) in farm.prompt(id,"market"), "Preço indicado na feira")
		var receipt := farm.act(id,"market")
		check(("parcial" in receipt) == (id == 1), "Comprovante de entrega parcial ou completa")
		check(farm.state.coins == before + payout, "Feira paga o preço anunciado")
	check(farm.state.coins == 17 and farm.state.order == 1, "Bônus único na última entrega")
	check(farm.sale_price("Beiju") > farm.sale_price("Arroz branco") and farm.sale_price("Milho") == 0, "Valor artesanal e ingredientes crus")
	farm.hands[1] = "Beiju"
	check("Venda na feira" in farm.act(1,"market") and farm.state.delivered == 0, "Venda avulsa preserva encomenda")

func check_south() -> void:
	var farm := Farm.new()
	check(farm.act(1,"homestead").is_empty() and farm.act(2,"plot8").is_empty(),"Sítio fechado sem compra")
	for field: String in Farm.CULTIVOS:
		check(farm.act(1,field).is_empty(),"Cultivo exige a compra da terra")
	farm.state.coins = 50
	check(not farm.act(1,"homestead").is_empty() and farm.act(2,"homestead").is_empty() and farm.state.coins == 25,"Compra única do setor 1 compartilhada")
	check(not farm.act(2,"plot8").is_empty() and farm.act(2,"plot12").is_empty(),"Setor 1 liberado e setor 2 ainda bloqueado")
	var old_land: Dictionary = farm.state.duplicate(true)
	old_land.version = 5
	old_land.erase("safras")
	old_land.erase("land_tier")
	old_land.erase("herbs")
	old_land.erase("special_hands")
	old_land.plots.resize(8)
	check(Save.valid(old_land,Farm.new().state) and old_land.land and old_land.land_tier == 1 and old_land.plots.size() == 20 and old_land.safras.is_empty(),"Terra antiga migra para v7 mantendo posse")
	for field: String in Farm.CULTIVOS:
		check(not farm.act(1,field).is_empty() and farm.act(2,field).is_empty(),"Colheita compartilhada por planta")
		check(not farm.act(2,field+"/1").is_empty(),"Plantas vizinhas amadurecem separadamente")
		farm.hands.clear()
	for animal: String in Farm.STOCK_PRICE:
		check(not farm.act(1,animal).is_empty(),"Criação de "+animal)
	check(farm.state.coins == 0,"Preço de terreno e animais")
	# Expansão progressiva setores 2 e 3 + escolha de semente + simulador de receita + regador Nv3
	farm.state.coins = 100
	check(not farm.act(1,"homestead").is_empty() and farm.state.land_tier == 2 and not farm.act(1,"plot12").is_empty(),"Setor 2 desbloqueado")
	check(not farm.act(1,"homestead").is_empty() and farm.state.land_tier == 3,"Setor 3 desbloqueado (20 canteiros)")
	farm.state.levels = [3, 3, 3, 3]
	farm.act(1,"well",2)
	check(farm.state.water == 6,"Regador nível 3 comporta 6 cargas")
	farm.act(1,"plot16",0)
	check(farm.state.plots[16].stage == 1 and farm.state.plots[19].stage == 1,"Enxada nível 3 prepara toda a fileira de 4")
	farm.act(1,"plot16",1,2)
	check(farm.state.plots[16].crop == 2 and farm.state.plots[19].crop == 2,"Escolha de semente (Arroz) aplicada na fileira")
	farm.act(1,"plot16",2)
	check(farm.state.water == 5 and farm.state.plots[16].stage == 3,"Regador nível 3 rega canteiro")
	farm.hands[1] = "Fubá"
	farm.act(1,"stove")
	farm.tick(3.0)
	check(farm.can_tend("stove") and not farm.act(1,"stove").is_empty() and farm.state.jobs.stove.tended,"Mexer receita no ponto certo")
	farm.tick(4.0)
	farm.hands[1] = ""
	farm.act(1,"stove")
	check(farm.hands[1] == "Angu" and bool(farm.state.special_hands.get(1,false)),"Prato especial ★ no cesto")
	var before_coins: int = farm.state.coins
	farm.act(1,"market")
	check(farm.state.coins - before_coins == farm.sale_price("Angu") + Farm.ORDER_BONUS + 3,"Bônus de qualidade especial ★ na feira")
	farm.hands[2] = "Milho"
	farm.act(2,"farm_hen")
	check(farm.hands[2] == "Ovos" and farm.act(1,"farm_hen").is_empty(),"Milho por ovos com descanso")
	check(farm.act(2,"fruit_stall").is_empty() and not farm.act(2,"dairy_stall").is_empty() and farm.state.coins > 0,"Comprador especializado em laticínios e ovos")
	farm.hands[2] = "Feijão"
	farm.act(2,"farm_pig")
	farm.state.plots[8].stage = 3
	check(farm.hands[2] == "Adubo" and not farm.act(2,"plot8").is_empty() and farm.state.plots[8].stage == 4,"Adubo do chiqueiro na plantação nova")
	farm.state.effort[2] = Farm.HARVEST_LIMIT
	farm.act(2,"farm_cat")
	check(not farm.unwell(2),"Cuidado do gato recupera disposição")
	check(Save.valid(farm.state.duplicate(true),Farm.new().state),"Criação e terreno persistem")
	for stall: String in Farm.OFFERS:
		for item: String in Farm.OFFERS[stall]:
			farm.hands[1] = item
			check(not farm.act(1,stall).is_empty() and farm.hands[1] == "","Vender "+item)
	check_expanded_systems()

func check_expanded_systems() -> void:
	const Weather = preload("res://systems/weather.gd")
	var f := Farm.new()
	# Estações, clima e perda fora da estação (Inverno = dia 14 -> time = 14 * SECONDS_PER_DAY)
	f.state.time = 14.0 * Weather.SECONDS_PER_DAY
	check(Weather.season_name(f.state.time) == "Inverno" and Weather.climate_kind(f.state.time) == "Frio", "Estação de Inverno e clima frio")
	# Ervas distribuídas pelo mapa e troca por chá de cura com o pajé
	check(Farm.HERB_SPOTS.size() >= 9, "Ervas medicinais distribuídas pelo mapa")
	f.hands[1] = ""
	check(not f.act(1, "herb_alecrim_oeste").is_empty() and f.hands[1] == "Alecrim", "Colheita de erva fora da aldeia")
	check(not f.act(1, "healer").is_empty() and f.hands[1] == "Chá de alecrim", "Pajé troca erva medicinal por chá de cura")
	f.state.effort[1] = Farm.HARVEST_LIMIT
	check(not f.drink_tea(1).is_empty() and not f.unwell(1) and f.hands[1] == "", "Beber chá de cura restaura disposição")
	f.state.plots[0].stage = 1
	var out_msg := f.act(1, "plot0", 1, 0)
	check("Fora da estação" in out_msg and f.state.plots[0].stage == 0, "Plantar milho fora da estação perde o cultivo")
	# Energia permanente e desmaio
	f.state.coins = 50
	check("Fôlego permanente" in f.act(1, "healer") and f.get_energy_max() == 12, "Tônico de raiz amplia energia máxima permanentemente")
	f.state.effort[1] = 13
	f.tick(35)
	var before_day := Weather.day_index(f.state.time)
	check("desmaiou" in f.act(1, "lime_drop") and Weather.day_index(f.state.time) > before_day, "Trabalhar além do limite causa desmaio até o amanhecer")
	# Pesca com vara de pescar obrigatória (ferramenta 4) e melhoria da vara
	f.state.time = 10.0
	f.state.coins = 50
	check(not f.act(1, "tackle").is_empty() and f.state.rod_level == 2, "Melhoria da vara de pescar")
	f.hands[1] = ""
	check(f.required_tool("pier") == 4 and f.act(1, "pier", 0).is_empty(), "Pesca exige vara de pescar equipada")
	check(not f.act(1, "pier", 4).is_empty(), "Lançar vara no açude")
	f.tick(1.8)
	f.state.rod_xp = 6
	check("Fisgada" in f.act(1, "pier", 4), "Fisgada especial no açude")
	f.tick(3.0)
	var caught := f.act(1, "pier", 4)
	check("Pintado" in caught and f.hands[1] == "Pintado", "Captura especial de Pintado")
	# Compostagem natural de matéria orgânica vs descarte inadequado
	f.hands[1] = "Milho"
	check("Compostagem" in f.act(1, "compost"), "Matéria orgânica inicia compostagem natural")
	f.tick(Farm.COMPOST_TIME + 0.5)
	check(not f.act(1, "compost").is_empty() and f.hands[1] == "Adubo", "Compostagem produz adubo natural após decomposição")
	# 3 estágios de crescimento + 4º estágio de colheita
	f.hands[1] = ""
	f.state.plots[0] = {"stage":3, "crop":0, "ready":f.state.time + float(Farm.GROW[0])}
	check(f.plot_growth_stage(f.state.plots[0]) == 1, "Estágio 1 de crescimento")
	f.tick(float(Farm.GROW[0]) * 0.45)
	check(f.plot_growth_stage(f.state.plots[0]) == 2, "Estágio 2 de crescimento")
	f.tick(float(Farm.GROW[0]) * 0.35)
	check(f.plot_growth_stage(f.state.plots[0]) == 3, "Estágio 3 de crescimento")
	f.tick(float(Farm.GROW[0]) * 0.30)
	check(f.state.plots[0].stage == 4 and f.plot_growth_stage(f.state.plots[0]) == 4, "4º estágio pronto para colheita")
	# Desperdício em mistura incorreta e recusa de não-orgânico na composteira (sem sistema social)
	f.state.bowl = "Manga"
	f.hands[1] = "Milho"
	check("desandaram" in f.act(1, "mix") and f.hands[1] == "Mistura desandada", "Receita incorreta desperdiça ingredientes")
	f.hands[1] = "Angu"
	check(f.act(1, "compost").is_empty() and not f.state.has("relations"), "Composteira recusa não-orgânico e sistema social foi removido")
	# Construções e pecuária ampliada
	f.state.land = true
	f.state.coins = 300
	for step in 4:
		check(not f.act(1, "builder").is_empty(), "Ampliação de construção #%d" % (step + 1))
	check(f.state.house_tier == 2 and f.state.coop_tier == 1 and f.state.commerce_tier == 1, "Casa, curral e cooperativa ampliados")
	f.state.coins = 60
	for extra_anim: String in Farm.EXTRA_STOCK_PRICE:
		check(not f.act(1, extra_anim).is_empty(), "Adquirir " + extra_anim)
	check(not f.act(1, "diary").is_empty(), "Diário físico da casa responde ao salvamento manual")

