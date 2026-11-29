extends CanvasLayer

signal host_requested
signal join_requested(address: String)
signal leave_requested
signal settings_changed
signal chat_requested(message: String)
signal remap_requested
signal storage_take_requested(item_name: String)
signal manual_save_requested
signal new_game_requested
signal continue_game_requested
signal title_screen_requested
signal seed_picked(plot_key: String, crop_idx: int)
signal expand_land_requested
signal expand_building_requested
const Farm = preload("res://systems/farm.gd")
const Weather = preload("res://systems/weather.gd")
var farm_stats_label: Label
var expand_land_btn: Button
var expand_build_btn: Button
var storage_page: PanelContainer
var storage_grid: GridContainer
var storage_empty_label: Label
var storage_count_label: Label
var seed_page: PanelContainer
var seed_grid: GridContainer
var seed_plot_key := ""
const TOOL_NAMES := ["Enxada","Sementes","Regador","Cesto","Vara de pescar"]
const TOOL_ICONS := ["hoe","seedling","can","basket","fishing_rod"]
const SEED_ICONS := ["corn","cassava","rice","bean"]
var wheel_panel := Control.new()
var wheel_icons: Array[TextureRect] = []
var wheel_shadows: Array[TextureRect] = []
var wheel_motion: Tween
var wheel_actor: Node2D
var levels_in_use := [1,1,1,1]
var tool_id := 0
var seed_id := 0
var dialogue: PanelContainer
var portrait := TextureRect.new()
var speaker: Label
var speech: Label
const SPEAKERS := {"market":"Dona Dica","fruit_stall":"Seu Chico","grain_stall":"Luzia","dairy_stall":"Zeca","teacher":"Professora Célia","gardener":"Horticultora","weaver":"Artesão","cook":"Cozinheira","healer":"Pajé"}
var task_meter := ProgressBar.new()
var task_detail: Label
var continue_btn: Button
var catalog: Array[String] = []
var methods := {}
const RECIPES_PER_PAGE := 8
var recipe_filter := OptionButton.new()
var recipe_index: Array[String] = []
var current_recipe := 0
var page_text: Label
var back_page: Button
var next_page: Button
var dishes: Array[Button] = []
var order_icon := TextureRect.new()
var destination: Label
var art := preload("res://systems/art.gd").new()
var carry_icon := TextureRect.new()
var date_label: Label
var objective: Label
var carry: Label
var hint: Label
var news: Label
var note: Label
var info: Label
var book: Label
var address: LineEdit
var pin: LineEdit
var order_label: Label
var cover := Control.new()
var spread_art := TextureRect.new()
var spread_caption: Label
var recipe_note: Label
var tabs := TabContainer.new()
var page: PanelContainer
var host_button: Button
var join_button: Button
var leave_button: Button
const PORTRAITS := ["farmer","woman1","davi0","rosa0"]
const NAMES := ["Bento","Clara","Davi","Rosa"]
const SIZES := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
var avatar := 0
var cards: Array[Button] = []
var sections := TabContainer.new()
var resolution := OptionButton.new()
var fullscreen := CheckButton.new()
var key_button: Button
signal display_changed
var chat_box := VBoxContainer.new()
var chat_lines: Label
var chat_entry: LineEdit
var levels: Dictionary = {}
var quiet: CheckButton
var steady: CheckButton
var message_until := 0
const serif := preload("res://assets/lmromancaps10-regular.otf")
const reading_face := preload("res://assets/lmroman10-regular.otf")
var base := Control.new()
const INK := Color("#302c25")
const CREAM := Color("#f3e5cc")

func box(bg: Color, border: Color, margin: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin*0.65
	s.content_margin_bottom = margin*0.65
	s.shadow_color = Color(0.10,0.09,0.05,0.22)
	s.shadow_size = 2
	return s

func label(parent: Control, value: String, size: int, ink: Color = INK, title: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color",ink)
	l.add_theme_font_size_override("font_size",size)
	if title: l.add_theme_font_override("font",serif)
	parent.add_child(l)
	return l

func button(parent: Control, value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func parchment() -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = preload("res://assets/binding.webp")
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		frame.set_texture_margin(side,24)
		frame.set_content_margin(side,20)
	return frame

func panel(parent: Control, dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",box(Color("#344433") if dark else CREAM,Color("#9f865e")))
	if not dark: p.add_theme_stylebox_override("panel",parchment())
	parent.add_child(p)
	return p

func _ready() -> void:
	var theme := Theme.new()
	theme.default_font_size = 17
	theme.default_font = reading_face
	theme.set_font("font","TabContainer",serif)
	theme.set_font("font","Button",serif)
	var button_colors := {"normal":"#7c412e","hover":"#975739","pressed":"#40573a"}
	for state: String in button_colors:
		theme.set_stylebox(state,"Button",box(Color(button_colors[state]),Color("#b99562"),12))
	var focus_frame := box(Color.TRANSPARENT,Color("#ffe39a"),12)
	focus_frame.draw_center = false
	focus_frame.shadow_size = 0
	theme.set_stylebox("focus","Button",focus_frame)
	for state in ["tab_selected","tab_unselected","tab_hovered"]:
		theme.set_stylebox(state,"TabContainer",box(Color("#43593d") if state=="tab_selected" else Color("#765035"),Color("#b99053"),10))
	for state in ["font_selected_color","font_unselected_color","font_hovered_color"]:
		theme.set_color(state,"TabContainer",Color.WHITE)
	base.theme = theme
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_wheel_feedback()
	var almanac := panel(base)
	almanac.position = Vector2(24,20)
	var column := HBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	almanac.add_child(column)
	label(column,"Roots of Time",20,INK,true)
	date_label = label(column,"",18,INK,true)
	objective = label(column,"",14)
	var requests := panel(base)
	requests.position = Vector2(24,108)
	var orders := VBoxContainer.new()
	requests.add_child(orders)
	label(orders,"Pedidos da vila",20,Color("#87371f"),true)
	var item_row := HBoxContainer.new()
	item_row.add_theme_constant_override("separation",10)
	orders.add_child(item_row)
	order_icon.custom_minimum_size = Vector2(42,36)
	order_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	order_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_row.add_child(order_icon)
	order_label = label(item_row,"",18,INK,true)
	destination = label(orders,"",16,Color("#435626"))
	task_detail = label(orders,"",15)
	task_meter.custom_minimum_size = Vector2(200,9)
	task_meter.show_percentage = false
	task_meter.add_theme_stylebox_override("fill",box(Color("#526a37"),Color("#a79348"),0))
	orders.add_child(task_meter)
	var tools := panel(base)
	tools.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.offset_right = -24
	tools.offset_top = 20
	var journal_btn := button(tools,"Caderno · Esc",toggle)
	style_notebook_node(tools)
	journal_btn.tooltip_text = "Abrir caderno da vila (Esc)"
	var pouch := panel(base,true)
	pouch.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	pouch.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pouch.offset_left = 24
	pouch.offset_bottom = -20
	var held_row := HBoxContainer.new()
	pouch.add_child(held_row)
	carry_icon.custom_minimum_size = Vector2(39,35)
	carry_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carry_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	held_row.add_child(carry_icon)
	carry = label(held_row,"",17,CREAM)
	var context := VBoxContainer.new()
	base.add_child(context)
	context.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	context.grow_horizontal = Control.GROW_DIRECTION_BOTH
	context.grow_vertical = Control.GROW_DIRECTION_BEGIN
	context.offset_bottom = -22
	news = label(context,"",17,Color.WHITE)
	hint = label(context,"",18,CREAM)
	hint.add_theme_stylebox_override("normal",box(Color("#344433"),Color("#b99562"),13))
	for l in [news,hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color",Color("#403b2a"))
		l.add_theme_constant_override("outline_size",5)
	build_dialogue()
	page = panel(base)
	var binding := StyleBoxTexture.new()
	binding.texture = preload("res://assets/book.webp")
	for side in [SIDE_LEFT,SIDE_RIGHT]: binding.set_content_margin(side,84)
	binding.set_content_margin(SIDE_TOP,65)
	binding.set_content_margin(SIDE_BOTTOM,60)
	page.add_theme_stylebox_override("panel",binding)
	page.custom_minimum_size = Vector2(1140,560)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation",8)
	var spread := HBoxContainer.new()
	page.add_child(spread)
	spread.add_theme_constant_override("separation",72)
	var left_leaf := book_leaf(spread)
	left_leaf.add_child(layout)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var illustration := VBoxContainer.new()
	illustration.alignment = BoxContainer.ALIGNMENT_CENTER
	illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(illustration)
	spread_art.custom_minimum_size = Vector2(175,156)
	spread_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spread_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.add_child(spread_art)
	spread_caption = label(illustration,"",24,INK,true)
	spread_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spread_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note = label(illustration,"",17,INK)
	recipe_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recipe_note.hide()
	tabs.tab_changed.connect(func(i: int) -> void:
		recipe_note.visible = i == 1
		if i == 1: recipe_note.text = "Leve milho ao moinho. Retire o fubá e cozinhe no fogão."
		var arts := ["home","angu","market","farmer","fishing_rod"]
		var captions := ["A vila","Angu","Feira comunitária","Personagem","Fazenda e Expansão"]
		spread_art.texture = art.textures[arts[clampi(i,0,arts.size()-1)]]
		spread_caption.text = captions[clampi(i,0,captions.size()-1)]
		if i == 1: show_recipe(current_recipe)
		if i == 3: show_avatar(avatar))
	spread_art.texture = art.textures["home"]
	spread_caption.text = "A vila"
	label(layout,"Caderno da vila",34,Color("#61351f"),true)
	tabs.custom_minimum_size = Vector2(440,288)
	layout.add_child(tabs)
	var village_tab := VBoxContainer.new()
	village_tab.name = "Vila"
	tabs.add_child(village_tab)
	var cookbook := VBoxContainer.new()
	cookbook.name = "Receitas"
	tabs.add_child(cookbook)
	var session := VBoxContainer.new()
	session.name = "Cooperativo"
	tabs.add_child(session)
	var options := VBoxContainer.new()
	options.name = "Opções"
	tabs.add_child(options)
	var farm_tab := VBoxContainer.new()
	farm_tab.name = "Fazenda"
	tabs.add_child(farm_tab)
	for tab in [village_tab,cookbook,session,options,farm_tab]: tab.add_theme_constant_override("separation",8)
	tabs.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	label(farm_tab,"Expansão territorial e lavoura",20,INK,true)
	expand_land_btn = button(farm_tab,"Expandir terra",func() -> void: expand_land_requested.emit())
	expand_build_btn = button(farm_tab,"Ampliar construções",func() -> void: expand_building_requested.emit())
	farm_stats_label = label(farm_tab,"",15)
	farm_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(village_tab,"Do canteiro à mesa",22,INK,true)
	label(village_tab,"Plante e regue o milho. Depois da colheita, moa os grãos. Leve o fubá ao fogão junto à casa para fazer angu.",18).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(village_tab,"Pelos caminhos da vila",20,Color("#744327"),true)
	label(village_tab,"A feira e a terra à venda ficam ao sul. Além da criação ficam o vinhedo, o jabuticabal e o cafezal. Para visitar o pomar e a aldeia, siga a leste.",17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note = label(village_tab,"",16)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book = label(village_tab,"",15)
	book.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var index_header := HBoxContainer.new()
	cookbook.add_child(index_header)
	label(index_header,"Índice",22,INK,true)
	index_header.add_child(recipe_filter)
	for category in ["Tudo","Pratos e bebidas","Preparos de base"]: recipe_filter.add_item(category)
	recipe_filter.accessibility_name = "Filtrar receitas por categoria"
	var farm := Farm.new()
	var stations := {"mill":"Moinho","press":"Prensa","stove":"Fogão","wash":"Tanque","grater":"Ralador","sieve":"Peneira","oven":"Forno","pan":"Chapa"}
	catalog.assign(Farm.MEALS)
	for station: String in farm.recipes:
		for ingredient: String in farm.recipes[station]:
			var product: String = farm.recipes[station][ingredient][0]
			methods[product] = [stations[station],[ingredient]]
	for pair: String in Farm.BLENDS:
		methods[Farm.BLENDS[pair]] = ["Bancada",pair.split("|")]
	for product: String in methods:
		if not catalog.has(product): catalog.append(product)
	catalog.sort()
	recipe_index.assign(catalog)
	recipe_filter.item_selected.connect(func(category: int) -> void:
		recipe_index.clear()
		for name_of_recipe in catalog:
			if category == 0 or (name_of_recipe in Farm.MEALS) == (category == 1):
				recipe_index.append(name_of_recipe)
		show_recipe(0))
	var plates := GridContainer.new()
	plates.columns = 2
	cookbook.add_child(plates)
	for i in RECIPES_PER_PAGE:
		var card := button(plates,"",func() -> void: show_recipe((current_recipe/RECIPES_PER_PAGE)*RECIPES_PER_PAGE+i))
		card.custom_minimum_size = Vector2(174,35)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_constant_override("icon_max_width",23)
		dishes.append(card)
	var pages := HBoxContainer.new()
	cookbook.add_child(pages)
	back_page = button(pages,"‹ Anterior",func() -> void: show_recipe((current_recipe/RECIPES_PER_PAGE-1)*RECIPES_PER_PAGE))
	page_text = label(pages,"",17)
	next_page = button(pages,"Próxima ›",func() -> void: show_recipe((current_recipe/RECIPES_PER_PAGE+1)*RECIPES_PER_PAGE))
	options.add_child(sections)
	sections.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var cast := section("Personagem")
	var screen := section("Tela")
	var audio := section("Som e controles")
	sections.tab_changed.connect(func(_i: int) -> void: show_avatar(avatar))
	label(cast,"Quem vai cuidar da vila?",22,INK,true)
	var choices := GridContainer.new()
	choices.columns = 2
	cast.add_child(choices)
	var group := ButtonGroup.new()
	for i in NAMES.size():
		var card := button(choices,NAMES[i],func() -> void: show_avatar(i); settings_changed.emit())
		card.toggle_mode = true
		card.button_group = group
		card.custom_minimum_size = Vector2(174,61)
		card.icon = art.textures[PORTRAITS[i]]
		card.add_theme_constant_override("icon_max_width",23)
		cards.append(card)
	label(screen,"Exibição do jogo",22,INK,true)
	screen.add_child(fullscreen)
	fullscreen.text = "Tela cheia"
	style_check(fullscreen)
	fullscreen.toggled.connect(func(_on: bool) -> void: display_changed.emit())
	label(screen,"Resolução em janela",17)
	screen.add_child(resolution)
	for dimensions: Vector2i in SIZES:
		resolution.add_item("%d × %d" % [dimensions.x,dimensions.y])
	resolution.item_selected.connect(func(_i: int) -> void: display_changed.emit())
	label(session,"Partida cooperativa",23,INK,true)
	var row := HBoxContainer.new()
	session.add_child(row)
	address = LineEdit.new()
	address.placeholder_text = "Endereço do anfitrião"
	address.custom_minimum_size.x = 195
	row.add_child(address)
	host_button = button(row,"Hospedar",func() -> void: host_requested.emit())
	join_button = button(row,"Entrar",func() -> void: join_requested.emit(address.text.strip_edges()))
	leave_button = button(row,"Sair da sala",func() -> void: leave_requested.emit())
	pin = LineEdit.new()
	pin.placeholder_text = "Senha opcional da sala"
	pin.secret = true
	pin.max_length = 48
	session.add_child(pin)
	info = label(session,"",14)
	steady = CheckButton.new()
	steady.text = "Câmera sem suavização"
	quiet = CheckButton.new()
	quiet.text = "Silenciar o jogo"
	session.add_child(chat_box)
	chat_lines = label(chat_box,"",14)
	chat_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_entry = LineEdit.new()
	chat_entry.placeholder_text = "Converse com a vila · Enter para enviar"
	chat_entry.max_length = 120
	chat_box.add_child(chat_entry)
	chat_entry.text_submitted.connect(func(message: String) -> void:
		chat_requested.emit(message)
		chat_entry.clear())
	for check in [steady,quiet]:
		style_check(check)
		(audio if check == quiet else screen).add_child(check)
		check.toggled.connect(func(_on: bool) -> void: settings_changed.emit())
	var volumes := GridContainer.new()
	volumes.columns = 2
	audio.add_child(volumes)
	for bus: String in ["Música","Ambiente","Efeitos"]:
		label(volumes,bus,16)
		var volume := HSlider.new()
		volume.custom_minimum_size.x = 180
		volume.max_value = 1.0
		volume.step = 0.05
		volume.value = 0.8
		volumes.add_child(volume)
		levels[bus] = volume
		volume.value_changed.connect(func(_v: float) -> void: settings_changed.emit())
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	layout.add_child(actions)
	key_button = button(audio,"Tecla de interação",func() -> void: remap_requested.emit())
	button(actions,"Continuar",toggle)
	button(actions,"Salvar",func() -> void: manual_save_requested.emit())
	button(actions,"Novo jogo",func() -> void: new_game_requested.emit())
	button(actions,"Tela inicial",func() -> void: title_screen_requested.emit())
	button(actions,"Sair",exit_game)
	style_notebook()
	page.hide()
	build_storage(binding)
	build_seed_page(binding)
	var update_hud_widgets := func() -> void:
		var modal := page.visible or storage_page.visible or seed_page.visible
		for widget in [almanac,requests,tools,pouch,context]: widget.visible = not modal
	page.visibility_changed.connect(update_hud_widgets)
	storage_page.visibility_changed.connect(update_hud_widgets)
	seed_page.visibility_changed.connect(update_hud_widgets)

	add_child(cover)
	cover.theme = theme
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scene := TextureRect.new()
	scene.texture = preload("res://assets/title.webp")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var enter: Button
	var entries := ["Continuar partida","Novo jogo","Cooperativo","Opções","Sair"]
	for i in range(entries.size()):
		var b := Button.new()
		b.tooltip_text = entries[i]
		b.accessibility_name = entries[i]
		scene.add_child(b)
		b.anchor_left = 0.058
		b.anchor_right = 0.277
		b.anchor_top = [0.392,0.476,0.555,0.636,0.717][i]
		b.anchor_bottom = b.anchor_top+0.075
		var blank := StyleBoxFlat.new()
		blank.bg_color = Color.TRANSPARENT
		b.add_theme_stylebox_override("normal",blank)
		var focus := blank.duplicate() as StyleBoxFlat
		focus.bg_color = Color(1,0.87,0.53,0.16)
		focus.set_corner_radius_all(24)
		for state in ["hover","pressed","focus"]: b.add_theme_stylebox_override(state,focus)
		if i == 1:
			b.text = "Novo jogo"
			b.add_theme_font_override("font",serif)
			b.add_theme_font_size_override("font_size",26)
			b.add_theme_color_override("font_color",INK)
			b.add_theme_color_override("font_hover_color",INK)
			b.add_theme_color_override("font_focus_color",INK)

		if i == 0:
			enter = b
			continue_btn = b
		b.pressed.connect(func() -> void:
			if i == 0:
				continue_game_requested.emit()
				enter_village(-1)
			elif i == 1:
				new_game_requested.emit()
				enter_village(-1)
			elif i == 2:
				enter_village(2)
			elif i == 3:
				sections.current_tab = 0
				enter_village(3)
			else:
				exit_game())
	cover.visible = "--test" not in OS.get_cmdline_user_args()
	base.visible = not cover.visible
	if cover.visible: enter.grab_focus()

func show_title_screen(has_saved: bool = true) -> void:
	dialogue.hide()
	page.hide()
	storage_page.hide()
	seed_page.hide()
	wheel_panel.hide()
	base.hide()
	cover.show()
	if continue_btn:
		continue_btn.tooltip_text = "Continuar partida salva" if has_saved else "Iniciar partida na vila"
		continue_btn.grab_focus()

func section(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = title
	column.add_theme_constant_override("separation",8)
	sections.add_child(column)
	return column

func style_check(check: CheckButton) -> void:
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		check.add_theme_color_override(key,INK)

func show_avatar(index: int) -> void:
	avatar = clampi(index,0,NAMES.size()-1)
	for i in cards.size(): cards[i].set_pressed_no_signal(i == avatar)
	if tabs.current_tab == 3:
		spread_art.texture = art.textures[PORTRAITS[avatar]]
		spread_caption.text = NAMES[avatar]
		if sections.current_tab == 1:
			spread_art.texture = art.textures["home"]
			spread_caption.text = "Exibição da vila"
		elif sections.current_tab == 2:
			spread_art.texture = art.textures["market"]
			spread_caption.text = "Som e controles"

func exit_game() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()

func enter_village(tab: int) -> void:
	cover.hide()
	base.show()
	if tab >= 0:
		tabs.current_tab = tab
		page.show()

func toggle() -> void:
	dialogue.hide()
	page.visible = not page.visible
	if not page.visible: base.get_viewport().gui_release_focus()

func status(message: String) -> void:
	news.text = message
	message_until = Time.get_ticks_msec()+3200

func refresh(farm: RefCounted, me: int, target: String, key: String) -> void:
	var s: Dictionary = farm.state
	levels_in_use = s.levels
	var minutes := Weather.minute_of_day(s.time)
	var season := Weather.season_name(s.time)
	var sday := Weather.season_day(s.time)
	var fest := Weather.festival_name(s.time)
	date_label.text = "%s · Dia %02d  ·  %02d:%02d" % [season, sday, (minutes/60)%24, minutes%60]
	var hour := (minutes/60)%24
	var clim := Weather.climate_kind(s.time)
	var sky := "%s de %s" % [clim, season.to_lower()]
	if hour < 6: sky = "Madrugada"
	elif hour >= 18 and clim != "Chuva": sky = "Noite de %s" % season.to_lower()
	var emax: int = farm.get_energy_max()
	var ecur: int = maxi(0, emax - int(s.effort.get(me, 0)))
	var fest_tag := (" · %s" % fest) if not fest.is_empty() else ""
	objective.text = "%s%s · %d moedas · ⚡ %d/%d" % [sky, fest_tag, s.coins, ecur, emax]
	order_icon.texture = art.textures[Farm.ICON[farm.ORDERS[int(s.order)]]]
	order_label.text = "%s   %d/%d" % [farm.ORDERS[int(s.order)],s.delivered,s.quota]
	var item: String = farm.hands.get(me,"")
	var is_special := bool(s.get("special_hands",{}).get(me,false))
	carry_icon.texture = art.textures.get(farm.ICON.get(item,"meal") if item != "" else "basket")
	carry.text = "Cesto  ·  " + ((item + " ★" if is_special else item) if item != "" else "vazio")
	hint.text = farm.prompt(me,target,tool_id,seed_id) if target != "" else ""
	var passive: bool = farm.hint_is_passive(me,target,tool_id)
	if not passive and not hint.text.is_empty(): hint.text = "["+key+"]  "+hint.text
	var needed: int = farm.required_tool(target)
	if not passive and needed >= 0 and needed != tool_id: hint.text = "[%d / Roda] Equipar %s · %s" % [needed + 1, TOOL_NAMES[needed], farm.prompt(me,target,tool_id,seed_id)]
	hint.visible = not hint.text.is_empty()
	task_detail.text = ""
	task_meter.max_value = s.quota
	task_meter.value = s.delivered
	if s.jobs.has(target):
		var job: Dictionary = s.jobs[target]
		var left := maxi(0,ceili(float(job.ready)-float(s.time)))
		if farm.can_tend(target):
			task_detail.text = "%s · %s para qualidade Especial ★ (%d s)" % [job.product, "puxe agora" if target == "pier" else "mexa agora", left]
		else:
			var star := " ★" if bool(job.get("tended",false)) else ""
			task_detail.text = ("%s%s · %d s" % [job.product,star,left]) if left > 0 else ("%s%s pronto para retirar" % [job.product,star])
	elif target.begins_with("plot") and farm.plot_unlocked(target.trim_prefix("plot").to_int()):
		var plot: Dictionary = s.plots[target.trim_prefix("plot").to_int()]
		var stage := int(plot.stage)
		var gstage: int = farm.plot_growth_stage(plot)
		var fert_tag := " · adubada" if bool(plot.get("fertilized", false)) else ""
		task_detail.text = ["1. Preparar a terra (Enxada)", "2. Escolher semente e plantar", "3. Regar ou adubar%s" % fert_tag, "Crescimento · estágio %d/3%s" % [gstage, fert_tag], "4º estágio · Pronto para colher"][stage]
		if stage == 3: task_detail.text += " · %d s" % maxi(0,ceili(float(plot.ready)-float(s.time)))
	if target == "warehouse":
		task_detail.text = ["Prepara até 1/2/4 canteiros na fileira","Planta até 1/2/4 canteiros na fileira","Capacidade 2/4/6 e rega até 4 canteiros","Colheita extra no depósito e menos esforço","Melhore a vara junto ao açude"][tool_id]
	elif tool_id == 1 and task_detail.text == "":
		task_detail.text = "Semente · %s (interaja no canteiro para escolher)" % Farm.CROPS[seed_id]
	elif tool_id == 2 and task_detail.text == "":
		task_detail.text = "Água · %d/%d" % [s.water,farm.water_capacity()]
	elif tool_id == 4 and task_detail.text == "":
		task_detail.text = "Vara de pescar · Nv. %d" % int(s.get("rod_level", 1))
	task_detail.visible = task_detail.text != ""
	if Time.get_ticks_msec() > message_until: news.text = ""
	note.text = "WASD ou setas · andar     Shift · correr\nRoda · ferramenta     Ctrl + roda · zoom"
	book.text = "Descobertas no caderno · %d\nRefeições · %d     Vendas · %d     Idas à escola · %d" % [s.book.size(),s.served,s.sales,s.trips]
	book.tooltip_text = ", ".join(s.book)
	if expand_land_btn:
		var tier := int(s.land_tier)
		if tier >= Farm.LAND_PRICES.size():
			expand_land_btn.text = "Terra expandida ao máximo (20 canteiros)"
			expand_land_btn.disabled = true
		else:
			var next_plots := 8 + (tier + 1) * 4
			expand_land_btn.text = "Expandir terra → %d canteiros (%d moedas)" % [next_plots, Farm.LAND_PRICES[tier]]
			expand_land_btn.disabled = int(s.coins) < Farm.LAND_PRICES[tier]
	if expand_build_btn:
		var binfo: Dictionary = farm.builder_target_info()
		if binfo.is_empty():
			expand_build_btn.text = "Todas as ampliações concluídas"
			expand_build_btn.disabled = true
		else:
			expand_build_btn.text = "%s (%d moedas)" % [binfo.label, int(binfo.cost)]
			expand_build_btn.disabled = int(s.coins) < int(binfo.cost)
	if farm_stats_label:
		var lines := PackedStringArray()
		lines.append("Exp. agrícola: %d · Vara Nv. %d (XP %d)" % [int(s.get("farm_xp",0)), int(s.get("rod_level",1)), int(s.get("rod_xp",0))])
		lines.append("Ampliações · Terra Nv.%d · Casa Nv.%d · Curral Nv.%d · Feira Nv.%d" % [int(s.land_tier), int(s.get("house_tier",0)), int(s.get("coop_tier",0)), int(s.get("commerce_tier",0))])
		var anim_parts := PackedStringArray()
		var care_map: Dictionary = s.get("animal_care", {})
		for ak: String in s.stock:
			var c: Dictionary = care_map.get(ak, {})
			var st := "doente" if bool(c.get("sick", false)) else "saudável"
			anim_parts.append("%s (%s)" % [Farm.STOCK_NAME[ak], st])
		lines.append("Animais: " + (", ".join(anim_parts) if not anim_parts.is_empty() else "nenhum adquirido"))
		var sold_parts := PackedStringArray()
		var sold_map: Dictionary = s.get("sold_log", {})
		for sk: String in sold_map:
			sold_parts.append("%s ×%d" % [sk, int(sold_map[sk])])
		lines.append("Vendas: " + (", ".join(sold_parts) if not sold_parts.is_empty() else "nenhuma registrada"))
		lines.append("Calendário · Dias de festival (Dia 5): Verão Feira Rural · Outono Colheita · Inverno Festa Junina · Primavera Flores")
		farm_stats_label.text = "\n".join(lines)

func net_status(message: String, in_session: bool) -> void:
	pin.visible = not in_session
	chat_box.visible = in_session
	if not in_session: chat_lines.text = ""
	info.text = message
	host_button.visible = not in_session
	join_button.visible = not in_session
	address.visible = not in_session
	leave_button.visible = in_session

func equip_tool(index: int) -> void:
	tool_id = posmod(index, TOOL_NAMES.size())

func cycle_seed(direction: int) -> void:
	seed_id = posmod(seed_id + direction, Farm.CROPS.size())

func build_wheel_feedback() -> void:
	base.add_child(wheel_panel)
	wheel_panel.size = Vector2(148,54)
	wheel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var shadow := TextureRect.new()
		shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		shadow.size = Vector2.ONE * (46 if i == 1 else 30)
		shadow.modulate = Color(0.05,0.04,0.02,0.72 if i == 1 else 0.45)
		wheel_panel.add_child(shadow)
		wheel_shadows.append(shadow)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.size = Vector2.ONE * (46 if i == 1 else 30)
		icon.modulate = Color.WHITE if i == 1 else Color(1,1,1,0.82)
		wheel_panel.add_child(icon)
		wheel_icons.append(icon)
	wheel_panel.hide()

func cycle_tool(direction: int, actor: Node2D) -> void:
	equip_tool(posmod(tool_id+direction,TOOL_NAMES.size()))
	wheel_actor = actor
	if wheel_motion: wheel_motion.kill()
	wheel_panel.modulate.a = 1.0
	wheel_panel.show()
	update_wheel_position()
	wheel_motion = create_tween().set_parallel(true)
	for i in wheel_icons.size():
		var tex: Texture2D = art.textures[TOOL_ICONS[posmod(tool_id+i-1,TOOL_NAMES.size())]]
		var icon := wheel_icons[i]
		var shadow := wheel_shadows[i]
		icon.texture = tex
		shadow.texture = tex
		var slot := Vector2(74+(i-1)*44,27)-icon.size/2
		icon.position = slot+Vector2(direction*16,0)
		shadow.position = icon.position+Vector2(2,2.5)
		wheel_motion.tween_property(icon,"position",slot,0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		wheel_motion.tween_property(shadow,"position",slot+Vector2(2,2.5),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wheel_motion.chain().tween_interval(0.75)
	wheel_motion.chain().tween_property(wheel_panel,"modulate:a",0.0,0.18)
	wheel_motion.chain().tween_callback(wheel_panel.hide)

func _process(_delta: float) -> void:
	if wheel_panel.visible: update_wheel_position()

func update_wheel_position() -> void:
	if not is_instance_valid(wheel_actor) or page.visible or dialogue.visible or cover.visible or storage_page.visible or seed_page.visible:
		wheel_panel.hide()
		return
	var head := wheel_actor.get_global_transform_with_canvas() * Vector2(0,-94)
	wheel_panel.position = head-Vector2(wheel_panel.size.x/2,wheel_panel.size.y+4)

func build_seed_page(binding: StyleBoxTexture) -> void:
	seed_page = panel(base)
	seed_page.add_theme_stylebox_override("panel", binding)
	seed_page.custom_minimum_size = Vector2(1140, 560)
	seed_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	seed_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	seed_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 72)
	seed_page.add_child(spread)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)
	label(left, "Sementes da roça", 34, Color("#61351f"), true)
	label(left, "Escolha a semente para plantar na terra preparada. Depois, regue ou aplique adubo natural e acompanhe os 3 estágios até a colheita no 4º estágio.", 17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(left, "Voltar à vila   [Esc]", close_seeds)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)
	label(right, "Cultivos disponíveis", 24, Color("#61351f"), true)
	seed_grid = GridContainer.new()
	seed_grid.columns = 1
	seed_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(seed_grid)
	style_notebook_node(seed_page)
	seed_page.hide()

func open_seeds(farm: RefCounted, plot_key: String) -> void:
	dialogue.hide()
	seed_plot_key = plot_key
	for child in seed_grid.get_children():
		seed_grid.remove_child(child)
		child.queue_free()
	for i in range(Farm.CROPS.size()):
		var crop_name: String = Farm.CROPS[i]
		var season_ok: bool = farm.crop_season_ok(i)
		var tag := "%s  ·  %d s%s" % [crop_name, int(Farm.GROW[i]), "" if season_ok else " (fora de estação)"]
		var card := button(seed_grid, tag, func() -> void:
			seed_id = i
			var chosen_plot := seed_plot_key
			close_seeds()
			seed_picked.emit(chosen_plot, i))
		card.custom_minimum_size = Vector2(280, 44)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.icon = art.textures.get(Farm.ICON.get(crop_name, SEED_ICONS[i]))
		card.add_theme_constant_override("icon_max_width", 28)
	style_notebook_node(seed_grid)
	seed_page.show()

func close_seeds() -> void:
	seed_page.hide()
	base.get_viewport().gui_release_focus()

func build_storage(binding: StyleBoxTexture) -> void:
	storage_page = panel(base)
	storage_page.add_theme_stylebox_override("panel", binding)
	storage_page.custom_minimum_size = Vector2(1140, 560)
	storage_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	storage_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	storage_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 72)
	storage_page.add_child(spread)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)
	label(left, "Depósito da vila", 34, Color("#61351f"), true)
	label(left, "Escolha qual item deseja retirar para o cesto. Para guardar, basta interagir com o depósito segurando o item.", 17).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storage_count_label = label(left, "", 16)
	button(left, "Voltar à vila   [Esc]", close_storage)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)
	label(right, "Itens guardados", 24, Color("#61351f"), true)
	storage_empty_label = label(right, "O depósito está vazio.", 17)
	storage_grid = GridContainer.new()
	storage_grid.columns = 2
	storage_grid.add_theme_constant_override("h_separation", 10)
	storage_grid.add_theme_constant_override("v_separation", 6)
	right.add_child(storage_grid)
	style_notebook_node(storage_page)
	storage_page.hide()

func open_storage(farm: RefCounted, me: int) -> void:
	dialogue.hide()
	refresh_storage(farm, me)
	storage_page.show()

func close_storage() -> void:
	storage_page.hide()
	base.get_viewport().gui_release_focus()

func refresh_storage(farm: RefCounted, me: int) -> void:
	var item: String = farm.hands.get(me, "")
	storage_count_label.text = "Total guardado: %d itens" % farm.state.storage.size()
	for child in storage_grid.get_children():
		storage_grid.remove_child(child)
		child.queue_free()
	var counts := {}
	var order: Array[String] = []
	for entry: String in farm.state.storage:
		if not counts.has(entry):
			counts[entry] = 0
			order.append(entry)
		counts[entry] = int(counts[entry]) + 1
	storage_empty_label.visible = order.is_empty()
	for entry: String in order:
		var card := button(storage_grid, "%s  ×%d" % [entry, int(counts[entry])], func() -> void:
			storage_take_requested.emit(entry)
			close_storage())
		card.custom_minimum_size = Vector2(182, 38)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.icon = art.textures.get(Farm.ICON.get(entry, "meal"))
		card.add_theme_constant_override("icon_max_width", 26)
		card.disabled = not item.is_empty()
	style_notebook_node(storage_grid)

func show_recipe(index: int) -> void:
	current_recipe = clampi(index,0,recipe_index.size()-1)
	var leaf := current_recipe/RECIPES_PER_PAGE
	for i in dishes.size():
		var n := leaf*RECIPES_PER_PAGE+i
		dishes[i].visible = n < recipe_index.size()
		if dishes[i].visible:
			dishes[i].text = recipe_index[n]
			dishes[i].icon = art.textures[Farm.ICON[recipe_index[n]]]
			dishes[i].add_theme_color_override("font_color",Color("#94401f") if n == current_recipe else INK)
	page_text.text = "%d / %d" % [leaf+1,ceili(recipe_index.size()/float(RECIPES_PER_PAGE))]
	back_page.disabled = leaf == 0
	next_page.disabled = (leaf+1)*RECIPES_PER_PAGE >= recipe_index.size()
	var product := recipe_index[current_recipe]
	spread_art.texture = art.textures[Farm.ICON[product]]
	spread_caption.text = product
	recipe_note.text = "\n".join(recipe_steps(product))

func recipe_steps(product: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var field: Variant = Farm.CULTIVOS.find_key(product)
	if field != null: lines.append("Terra ao sul · colher %s no %s." % [product.to_lower(),field])
	if product in Farm.FRUIT_SPOTS.values(): lines.append("Pomar a leste · recolha %s do chão." % product.to_lower())
	if methods.has(product):
		var entry: Array = methods[product]
		for ingredient: String in entry[1]: lines.append_array(recipe_steps(ingredient))
		lines.append("%s · %s → %s" % [entry[0]," + ".join(entry[1]),product])
	return lines

func style_notebook_node(container: Node) -> void:
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT,SIDE_RIGHT]: paper.set_content_margin(side,6)
	for side in [SIDE_TOP,SIDE_BOTTOM]: paper.set_content_margin(side,5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#94512d")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		underline.set_content_margin(side,paper.get_content_margin(side))
	for entry in container.find_children("*","Button",true,false):
		var link := entry as Button
		link.add_theme_font_override("font",face)
		for state in ["normal","disabled"]: link.add_theme_stylebox_override(state,paper)
		for state in ["focus","hover","pressed","hover_pressed"]: link.add_theme_stylebox_override(state,underline)
		for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]: link.add_theme_color_override(state,INK)
		link.add_theme_color_override("font_disabled_color",Color("#716048"))

func style_notebook() -> void:
	style_notebook_node(page)
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT,SIDE_RIGHT]: paper.set_content_margin(side,6)
	for side in [SIDE_TOP,SIDE_BOTTOM]: paper.set_content_margin(side,5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#94512d")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		underline.set_content_margin(side,paper.get_content_margin(side))
	for group in [tabs,sections]:
		group.add_theme_font_override("font",face)
		for state in ["tab_selected","tab_hovered","tab_focus"]: group.add_theme_stylebox_override(state,underline)
		group.add_theme_stylebox_override("tab_unselected",paper)
		for state in ["font_selected_color","font_unselected_color","font_hovered_color"]: group.add_theme_color_override(state,INK)

func book_leaf(spread: HBoxContainer) -> ScrollContainer:
	var leaf := ScrollContainer.new()
	leaf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf.custom_minimum_size.y = 405
	spread.add_child(leaf)
	return leaf

func build_dialogue() -> void:
	dialogue = panel(base)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dialogue.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.offset_right = -16
	dialogue.offset_bottom = -16
	dialogue.custom_minimum_size.x = 314
	var lines := VBoxContainer.new()
	dialogue.add_child(lines)
	var heading := HBoxContainer.new()
	lines.add_child(heading)
	portrait.custom_minimum_size = Vector2(42,44)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(portrait)
	speaker = label(heading,"",18,Color("#853d26"),true)
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := button(heading,"×",close_dialogue)
	close.tooltip_text = "Fechar conversa (Esc)"
	speech = label(lines,"",16)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.hide()

func close_dialogue() -> void:
	dialogue.hide()
	base.get_viewport().gui_release_focus()

func show_dialogue(key: String, message: String) -> void:
	if not SPEAKERS.has(key): return
	var image_key := key+"_portrait"
	if art.textures.has(image_key):
		portrait.texture = art.textures[image_key]
	else:
		var original: AtlasTexture = art.textures[key]
		var head := AtlasTexture.new()
		head.atlas = original.atlas
		var height := original.region.size.y*0.34
		head.region = Rect2(original.region.position,Vector2(original.region.size.x,height))
		head.filter_clip = true
		portrait.texture = head
	speaker.text = SPEAKERS[key]
	speech.text = message.substr(message.find(" · ")+3) if " · " in message else message
	news.text = ""
	dialogue.show()
	dialogue.move_to_front()
