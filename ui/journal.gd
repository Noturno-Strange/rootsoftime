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
signal display_changed
signal bar_reordered
signal inventory_open_requested
signal inventory_select_requested(slot_idx: int)
signal inventory_swap_requested(slot_a: int, slot_b: int)
signal inventory_consume_requested(slot_idx: int)
signal inventory_drop_requested(slot_idx: int)
signal inventory_sort_requested
signal inventory_tool_requested(tool_idx: int)
signal usable_assign_requested(usable_idx: int, inv_slot_idx: int)
signal usable_swap_requested(usable_a: int, usable_b: int)
signal usable_clear_requested(usable_idx: int)
signal usable_activate_requested(usable_idx: int)
signal usable_select_requested(usable_idx: int)
signal slot_load_requested(slot_idx: int)
signal slot_new_requested(slot_idx: int, avatar_idx: int)
signal slot_delete_requested(slot_idx: int)
signal quest_pin_requested(qid: String)

class DragSlotButton extends Button:
	var drag_getter: Callable
	var drop_checker: Callable
	var drop_handler: Callable
	func _get_drag_data(at_position: Vector2) -> Variant:
		if drag_getter.is_valid():
			var data: Variant = drag_getter.call(at_position)
			if data is Dictionary and data.get("preview_tex") != null:
				var holder := Control.new()
				var tex_rect := TextureRect.new()
				tex_rect.texture = data["preview_tex"]
				tex_rect.custom_minimum_size = Vector2(40, 40)
				tex_rect.size = Vector2(40, 40)
				tex_rect.position = Vector2(-20, -20)
				tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				holder.add_child(tex_rect)
				set_drag_preview(holder)
			return data
		return null
	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return drop_checker.is_valid() and bool(drop_checker.call(data))
	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if drop_handler.is_valid():
			drop_handler.call(data)

const Survival = preload("res://systems/survival.gd")
const Weather = preload("res://systems/weather.gd")
const TOOL_NAMES := Survival.TOOL_NAMES
const TOOL_ICONS := Survival.TOOL_ICONS
const PORTRAITS := ["surv0_kid1", "surv1_kid1", "surv2_kid1", "surv3_kid1"]
const ELDER_PORTRAITS := ["surv0_elder1", "surv1_elder1", "surv2_elder1", "surv3_elder1"]
const ADULT_PORTRAITS := ["surv0_adult1", "surv1_adult1", "surv2_adult1", "surv3_adult1"]
const NAMES := ["Aruã", "Tainá", "Cauê", "Iara"]
const SIZES := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const SPEAKERS := {
	"healer": "Pajé Raoni",
	"elder": "Anciã Jaci",
	"hunter_npc": "Caçador Arari",
	"craftsman": "Artesão Rudá"
}
const SPEAKER_ROLES := {
	"healer": "Pajé e Curandeiro da Aldeia",
	"elder": "Guardiã dos Saberes da Mata",
	"hunter_npc": "Caçador da Floresta",
	"craftsman": "Artesão Indígena"
}

var art := preload("res://systems/art.gd").new()
const serif := preload("res://assets/lmromancaps10-regular.otf")
const reading_face := preload("res://assets/lmroman10-regular.otf")
const INK := Color("#2b241d")
const CREAM := Color("#efe0c4")

var base := Control.new()
var cover := Control.new()
var continue_btn: Button
var title_menu: PanelContainer
var records_panel: PanelContainer
var title_settings: PanelContainer
var book_options: Control
var title_play: Button
var title_records: Button
var title_options: Button
var slot_buttons: Array[Button] = []
const Save = preload("res://systems/save.gd")
var preferred_slot := -1
var selected_from_records := false
var slot_list_box: VBoxContainer
var slot_delete_armed := -1
var char_select_panel: PanelContainer
var char_select_title: Label
var char_cards: Array[Button] = []
var char_pending_slot := 0
var char_chosen := 0
const BIOS := [
	"Ágil nas trilhas da mata",
	"Sabedora de frutos e ervas",
	"Observador do igarapé",
	"Espírito firme na cheia"
]

var date_label: Label
var objective: Label
var current_zone_label := "Clareira"
var hp_bar := ProgressBar.new()
var stamina_bar := ProgressBar.new()
var water_bar := ProgressBar.new()
var hunger_bar := ProgressBar.new()
var vitals_label: Label
var condition_label: Label
var destination: Label
var task_detail: Label

var hotbar_panel: PanelContainer
var slot_order := [0, 1, 3, 4, 5, 6, 7, 8]
var hotbar_slots: Dictionary[int, Button] = {}
var hotbar_icons: Dictionary[int, TextureRect] = {}
var hotbar_counts: Dictionary[int, Label] = {}
var hotbar_nums: Dictionary[int, Label] = {}
var _styled_hotbar_slot := -1
var _hotbar_sb_norm: StyleBoxFlat
var _hotbar_sb_active: StyleBoxFlat

var carry_icon := TextureRect.new()
var carry: Label
var tool_icon := TextureRect.new()
var tool_label: Label
var news: Label
var hint: Label

var wheel_panel := Control.new()
var wheel_frames: Array[PanelContainer] = []
var wheel_icons: Array[TextureRect] = []
var wheel_counts: Array[Label] = []
var wheel_motion: Tween
var wheel_actor: Node2D
var carousel_idx := 0

var inventory_page: PanelContainer
var inv_capacity_label: Label
var inv_swap_hint: Label
var inv_grid: GridContainer
var inv_category := "Todos"
var inv_cat_buttons: Dictionary = {}
var inv_slot_buttons: Array[Button] = []
var inv_slot_icons: Array[TextureRect] = []
var inv_slot_counts: Array[Label] = []
var inv_slot_stars: Array[Label] = []
var inv_tool_buttons: Dictionary[int, Button] = {}
var inv_utensil_heading: Label
var inv_utensil_grid: GridContainer
var inv_utensil_buttons: Dictionary = {}
var inv_focused_utensil := ""
var inv_detail_art := TextureRect.new()
var inv_detail_name: Label
var inv_detail_cat: Label

var station_page: PanelContainer
var workshop_page: PanelContainer
var on_station_recipe: Callable
var on_craft_utensil: Callable
var on_enter_placement: Callable
var on_toggle_workshop: Callable
var on_build_station_at_spot: Callable
var on_shelter_apply: Callable
var inv_detail_desc: Label
var inv_btn_equip: Button
var inv_btn_consume: Button
var inv_btn_move: Button
var inv_btn_drop: Button
var inv_focused_slot := 0
var inv_moving_from := -1
var tool_id := 0
var avatar := 0

var dialogue: PanelContainer
var portrait := TextureRect.new()
var speaker: Label
var speaker_role: Label
var speech: Label
var avatar_btn: Button
var book_btn: Button
var avatar_picker: PanelContainer
var picker_cards: Array[Button] = []

var page: PanelContainer
var tabs := TabContainer.new()
var sections := TabContainer.new()
var spread_art := TextureRect.new()
var spread_caption: Label
var recipe_note: Label

var journey_summary: Label
var shelter_summary: Label
var compendium_list := VBoxContainer.new()
var buff_pill: PanelContainer
var buff_label: Label
var toast_panel: PanelContainer
var toast_icon := TextureRect.new()
var toast_kicker: Label
var toast_title: Label
var toast_sub: Label
var toast_queue: Array = []
var toast_busy := false
var mission_sub_mode := "quests"
var missions_btn: Button
var achievements_btn: Button
var village_order_label: Label
var mission_rows := VBoxContainer.new()
var quest_pin_btn: Button
var selected_quest_id := "q_book"
var selected_ach_id := "ach_book"
var _last_missions_sig := ""
var _last_survival_ref: RefCounted

const RECIPES_PER_PAGE := 8
var catalog: Array[String] = []
var methods := {}
var method_variants := {}
var prep_outputs := {}
var recipe_filter := OptionButton.new()
var recipe_index: Array[String] = []
var current_recipe := 0
var dishes: Array[Button] = []
var page_text: Label
var back_page: Button
var next_page: Button

var address: LineEdit
var pin: LineEdit
var host_button: Button
var join_button: Button
var leave_button: Button
var info: Label
var chat_box := VBoxContainer.new()
var chat_lines: Label
var chat_entry: LineEdit

var cards: Array[Button] = []
var resolution := OptionButton.new()
var fullscreen := CheckButton.new()
var steady: CheckButton
var quiet: CheckButton
var levels: Dictionary = {}
var key_button: Button

var storage_page: PanelContainer
var storage_grid: GridContainer
var storage_empty_label: Label
var storage_count_label: Label

var message_until := 0

var sleep_curtain: ColorRect
var intro_layer: Control
var intro_title: Label
var intro_body: Label
var intro_next: Button
var intro_step := 0
const INTRO_SLIDES := [
	["Prólogo · I", "Sozinho na imensidão da Amazônia, você desperta em uma clareira silenciosa sob a copa das castanheiras.

O canto das aves e o murmúrio do igarapé anunciam o início da sua jornada."],
	["Prólogo · II", "Logo ao norte, tomada por cipós e raízes, surge uma antiga casa abandonada.

Lá dentro repousa o Livro da Floresta — cheio de saberes ancestrais sobre frutos, ervas medicinais e o domínio do fogo."],
	["Prólogo · III", "Você começa sem ferramentas prontas, apenas com as próprias mãos.

Colha frutos, acenda sua primeira fogueira antes do anoitecer, descanse na rede e reconstrua o abrigo passo a passo."]
]

func box(bg: Color, border: Color, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	s.shadow_color = Color(0.08, 0.08, 0.05, 0.25)
	s.shadow_size = 2
	return s

func label(parent: Control, value: String, size: int, ink: Color = INK, title: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color", ink)
	l.add_theme_font_size_override("font_size", size)
	if title: l.add_theme_font_override("font", serif)
	parent.add_child(l)
	return l

func button(parent: Control, value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func parchment(pad_h: int = 26, pad_v: int = 11) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = preload("res://assets/binding.webp")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 24)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		frame.set_content_margin(side, pad_h)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, pad_v)
	return frame

func panel(parent: Control, dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	if dark:
		p.add_theme_stylebox_override("panel", box(Color("#243625"), Color("#8e7a50"), 10))
	else:
		p.add_theme_stylebox_override("panel", parchment())
	parent.add_child(p)
	return p

func _make_glossy_bar_fill(top_c: Color, mid_c: Color, bot_c: Color) -> StyleBoxTexture:
	var w := 24
	var h := 16
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var t := float(y) / float(h - 1)
		var col := top_c.lerp(mid_c, clampf(t * 2.2, 0.0, 1.0)) if t < 0.45 else mid_c.lerp(bot_c, clampf((t - 0.45) / 0.55, 0.0, 1.0))
		if y >= 2 and y <= 4:
			col = col.lightened(0.24)
		elif y >= h - 2:
			col = col.darkened(0.18)
		for x in range(w):
			var a := 1.0
			# Rounded 5 px capsule corners
			var dx := maxf(0.0, 5.0 - float(x) if x < 5 else (float(x) - float(w - 6) if x > w - 6 else 0.0))
			var dy := maxf(0.0, 5.0 - float(y) if y < 5 else (float(y) - float(h - 6) if y > h - 6 else 0.0))
			if dx > 0.0 and dy > 0.0:
				a = clampf(1.0 - (Vector2(dx, dy).length() - 4.4), 0.0, 1.0)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = 6
	sb.texture_margin_right = 6
	sb.texture_margin_top = 4
	sb.texture_margin_bottom = 4
	return sb

func _style_vital_bar(bar: ProgressBar, top_c: Color, mid_c: Color, bot_c: Color) -> void:
	bar.custom_minimum_size = Vector2(166, 17)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = 100
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#1b1d17", 0.88)
	bg.border_color = Color("#6e5b3b")
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(8)
	bg.set_content_margin_all(2)
	bg.shadow_color = Color(0.05, 0.04, 0.02, 0.42)
	bg.shadow_size = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", _make_glossy_bar_fill(top_c, mid_c, bot_c))

func _ready() -> void:
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.default_font = reading_face
	theme.set_font("font", "TabContainer", serif)
	theme.set_font("font", "Button", reading_face)
	var button_colors := {"normal": "#403226", "hover": "#675037", "pressed": "#284a36"}
	for st: String in button_colors:
		theme.set_stylebox(st, "Button", box(Color(button_colors[st]), Color("#b8955d"), 10))
	theme.set_stylebox("disabled", "Button", box(Color("#1f1a15", 0.45), Color("#504335", 0.55), 10))
	theme.set_color("font_disabled_color", "Button", Color("#93856f"))
	var focus_frame := box(Color.TRANSPARENT, Color("#ffe39a"), 10)
	focus_frame.set_border_width_all(3)
	focus_frame.draw_center = false
	focus_frame.shadow_size = 0
	theme.set_stylebox("focus", "Button", focus_frame)
	base.theme = theme
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_wheel_feedback()

	# Top-left: Amazônia Almanac (Age, Season, Time, Weather)
	var almanac := PanelContainer.new()
	var alm_sb := StyleBoxFlat.new()
	alm_sb.bg_color = Color("#1b1610", 0.90)
	alm_sb.border_color = Color("#8e6c3f", 0.94)
	alm_sb.set_border_width_all(1)
	alm_sb.set_corner_radius_all(7)
	alm_sb.content_margin_left = 10
	alm_sb.content_margin_right = 10
	alm_sb.content_margin_top = 6
	alm_sb.content_margin_bottom = 6
	almanac.add_theme_stylebox_override("panel", alm_sb)
	base.add_child(almanac)
	almanac.position = Vector2(16, 12)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	almanac.add_child(top_row)

	date_label = label(top_row, "", 16, Color("#f6dfb0"), true)
	objective = label(top_row, "", 14, CREAM)

	# Below almanac: 4 stacked Amazon vital bars with painted icons + dark wood goal strip
	var vitals_hud := VBoxContainer.new()
	vitals_hud.position = Vector2(16, 62)
	vitals_hud.add_theme_constant_override("separation", 5)
	vitals_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(vitals_hud)

	var bars_card := PanelContainer.new()
	var bars_sb := StyleBoxFlat.new()
	bars_sb.bg_color = Color("#1b1610", 0.88)
	bars_sb.border_color = Color("#8e6c3f", 0.94)
	bars_sb.set_border_width_all(1)
	bars_sb.set_corner_radius_all(7)
	bars_sb.content_margin_left = 8
	bars_sb.content_margin_right = 8
	bars_sb.content_margin_top = 5
	bars_sb.content_margin_bottom = 5
	bars_card.add_theme_stylebox_override("panel", bars_sb)
	bars_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_hud.add_child(bars_card)
	var bars_col := VBoxContainer.new()
	bars_col.add_theme_constant_override("separation", 4)
	bars_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars_card.add_child(bars_col)

	_style_vital_bar(hp_bar, Color("#f25c50"), Color("#d63329"), Color("#8e1912"))
	_style_vital_bar(stamina_bar, Color("#f7c84d"), Color("#e39b1e"), Color("#9e630b"))
	_style_vital_bar(water_bar, Color("#56c8fa"), Color("#228ed9"), Color("#12558a"))
	_style_vital_bar(hunger_bar, Color("#7fda4c"), Color("#52a829"), Color("#2e6b12"))

	var vital_specs := [
		["hud_heart", hp_bar, "Saúde", "Saúde"],
		["hud_bolt", stamina_bar, "Vigor", "Vigor"],
		["hud_drop", water_bar, "Água", "Hidratação"],
		["hud_leaf", hunger_bar, "Nutrição", "Nutrição"]
	]
	for spec: Array in vital_specs:
		var vrow := HBoxContainer.new()
		vrow.add_theme_constant_override("separation", 6)
		vrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars_col.add_child(vrow)
		var vico := TextureRect.new()
		vico.texture = art.textures.get(str(spec[0]))
		vico.custom_minimum_size = Vector2(22, 22)
		vico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		vico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vrow.add_child(vico)
		var vlbl := label(vrow, str(spec[2]), 12, CREAM, true)
		vlbl.custom_minimum_size.x = 56
		vlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pbar: ProgressBar = spec[1]
		pbar.tooltip_text = str(spec[3])
		vrow.add_child(pbar)

	var status_card := PanelContainer.new()
	status_card.custom_minimum_size.x = 360
	var goal_sb := StyleBoxFlat.new()
	goal_sb.bg_color = Color("#211a12", 0.88)
	goal_sb.border_color = Color("#8e6c3f")
	goal_sb.set_border_width_all(2)
	goal_sb.set_corner_radius_all(7)
	goal_sb.content_margin_left = 10
	goal_sb.content_margin_right = 10
	goal_sb.content_margin_top = 6
	goal_sb.content_margin_bottom = 6
	status_card.add_theme_stylebox_override("panel", goal_sb)
	vitals_hud.add_child(status_card)
	var status_col := VBoxContainer.new()
	status_col.add_theme_constant_override("separation", 2)
	status_card.add_child(status_col)
	condition_label = label(status_col, "", 13, Color("#ffb4a2"), false)
	condition_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	condition_label.custom_minimum_size.x = 340
	destination = label(status_col, "", 13, CREAM)
	destination.add_theme_color_override("font_outline_color", Color("#121610"))
	destination.add_theme_constant_override("outline_size", 2)
	task_detail = label(status_col, "", 12, Color("#d4e6c3"))
	vitals_label = Label.new()
	vitals_label.visible = false
	status_col.add_child(vitals_label)

	buff_pill = PanelContainer.new()
	var buff_sb := StyleBoxFlat.new()
	buff_sb.bg_color = Color("#1e2d1a", 0.90)
	buff_sb.border_color = Color("#c89b44")
	buff_sb.set_border_width_all(1)
	buff_sb.set_corner_radius_all(6)
	buff_sb.content_margin_left = 10
	buff_sb.content_margin_right = 10
	buff_sb.content_margin_top = 4
	buff_sb.content_margin_bottom = 4
	buff_pill.add_theme_stylebox_override("panel", buff_sb)
	buff_pill.visible = false
	vitals_hud.add_child(buff_pill)
	buff_label = label(buff_pill, "", 12, Color("#f7dc88"), true)
	_build_toast_banner()

	# Top-right: Personagem [C] + Mochila [I] + Livro da Floresta [J] / Menu [Esc]
	var tools := PanelContainer.new()
	var tools_sb := StyleBoxFlat.new()
	tools_sb.bg_color = Color("#1b1610", 0.90)
	tools_sb.border_color = Color("#8e6c3f", 0.94)
	tools_sb.set_border_width_all(1)
	tools_sb.set_corner_radius_all(7)
	tools_sb.content_margin_left = 8
	tools_sb.content_margin_right = 8
	tools_sb.content_margin_top = 5
	tools_sb.content_margin_bottom = 5
	tools.add_theme_stylebox_override("panel", tools_sb)
	base.add_child(tools)
	tools.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.offset_right = -16
	tools.offset_top = 12
	var top_btns := HBoxContainer.new()
	top_btns.add_theme_constant_override("separation", 6)
	tools.add_child(top_btns)
	avatar_btn = button(top_btns, "[C] Aruã", toggle_avatar_picker)
	avatar_btn.expand_icon = true
	avatar_btn.icon = art.textures[PORTRAITS[0]]
	avatar_btn.add_theme_constant_override("icon_max_width", 22)
	avatar_btn.tooltip_text = "Trocar de personagem durante a partida (C)"
	var sep_dot0 := label(top_btns, "·", 14, Color("#8e6c3f"), true)
	sep_dot0.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var bag_btn := button(top_btns, "[I] Mochila", func() -> void: inventory_open_requested.emit())
	bag_btn.tooltip_text = "Abrir Mochila / Inventário (I ou Tab)"
	var sep_dot := label(top_btns, "·", 14, Color("#8e6c3f"), true)
	sep_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	book_btn = button(top_btns, "[J] Livro", func() -> void:
		if page.visible:
			toggle()
		else:
			enter_village(0))
	book_btn.tooltip_text = "Consultar o Livro da Floresta (J)"
	var menu_btn := button(top_btns, "[Esc] Menu", func() -> void:
		if page.visible:
			toggle()
		else:
			enter_village(5))
	menu_btn.tooltip_text = "Abrir Opções e Pausa (Esc)"
	var hud_btn_norm := _inv_slot_style(Color("#2b2218", 0.88), Color("#6e5638"), 1)
	var hud_btn_hov := _inv_slot_style(Color("#473623", 0.96), Color("#d4ad64"), 1)
	for hsb: StyleBoxFlat in [hud_btn_norm, hud_btn_hov]:
		hsb.content_margin_left = 8
		hsb.content_margin_right = 8
		hsb.content_margin_top = 3
		hsb.content_margin_bottom = 3
	for compact: Button in [avatar_btn, bag_btn, book_btn, menu_btn]:
		compact.custom_minimum_size = Vector2(0, 28)
		compact.add_theme_font_size_override("font_size", 14)
		compact.add_theme_stylebox_override("normal", hud_btn_norm)
		compact.add_theme_stylebox_override("hover", hud_btn_hov)
		compact.add_theme_stylebox_override("pressed", hud_btn_hov)
		compact.add_theme_stylebox_override("focus", hud_btn_hov)
		for hcol in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			compact.add_theme_color_override(hcol, CREAM)
	sep_dot.hide()
	sep_dot0.hide()

	# Hidden legacy bottom_left helpers preserved in tree to keep signal/property compatibility cleanly
	var bottom_left := HBoxContainer.new()
	bottom_left.visible = false
	base.add_child(bottom_left)
	carry_icon.visible = false
	bottom_left.add_child(carry_icon)
	carry = Label.new()
	carry.visible = false
	bottom_left.add_child(carry)
	tool_icon.visible = false
	bottom_left.add_child(tool_icon)
	tool_label = Label.new()
	tool_label.visible = false
	bottom_left.add_child(tool_label)

	# Bottom-center: Rustic wood/olive 9-slot hotbar (1-5 Ferramentas + 6-9 Barra de Itens Usáveis)
	hotbar_panel = PanelContainer.new()
	var hb_frame := StyleBoxFlat.new()
	hb_frame.bg_color = Color("#2c291e", 0.93)
	hb_frame.border_color = Color("#6e5c3d")
	hb_frame.set_border_width_all(2)
	hb_frame.set_corner_radius_all(7)
	hb_frame.set_content_margin_all(6)
	hb_frame.shadow_color = Color(0.05, 0.04, 0.02, 0.45)
	hb_frame.shadow_size = 3
	hotbar_panel.add_theme_stylebox_override("panel", hb_frame)
	hotbar_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hotbar_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hotbar_panel.offset_bottom = -12
	base.add_child(hotbar_panel)

	_hotbar_sb_norm = StyleBoxFlat.new()
	_hotbar_sb_norm.bg_color = Color("#1c1a13", 0.92)
	_hotbar_sb_norm.border_color = Color("#574931")
	_hotbar_sb_norm.set_border_width_all(1)
	_hotbar_sb_norm.set_corner_radius_all(5)

	_hotbar_sb_active = StyleBoxFlat.new()
	_hotbar_sb_active.bg_color = Color("#302a1a", 0.96)
	_hotbar_sb_active.border_color = Color("#f0be49")
	_hotbar_sb_active.set_border_width_all(2)
	_hotbar_sb_active.set_corner_radius_all(5)

	var hb_row := HBoxContainer.new()
	hb_row.add_theme_constant_override("separation", 5)
	hotbar_panel.add_child(hb_row)
	hotbar_slots.clear()
	hotbar_icons.clear()
	hotbar_counts.clear()
	hotbar_nums.clear()
	for slot_idx: int in slot_order:
		var sb_btn := DragSlotButton.new()
		sb_btn.custom_minimum_size = Vector2(54, 54)
		sb_btn.focus_mode = Control.FOCUS_NONE
		for st_nm in ["normal", "hover", "pressed", "disabled"]:
			sb_btn.add_theme_stylebox_override(st_nm, _hotbar_sb_norm)
		if slot_idx < 5:
			sb_btn.pressed.connect(func() -> void:
				inventory_tool_requested.emit(slot_idx))
		else:
			var u_idx := slot_idx - 5
			sb_btn.pressed.connect(func() -> void:
				usable_activate_requested.emit(u_idx))
			sb_btn.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
					usable_clear_requested.emit(u_idx))
		sb_btn.drag_getter = func(_pos: Vector2) -> Variant:
			return {"kind": "bar", "slot": slot_idx, "preview_tex": hotbar_icons[slot_idx].texture}
		sb_btn.drop_checker = func(data: Variant) -> bool:
			return data is Dictionary and data.get("kind") in ["inv", "bar"]
		sb_btn.drop_handler = func(data: Variant) -> void:
			var source := int(data.slot)
			if data.kind == "inv":
				if slot_idx >= 5:
					usable_assign_requested.emit(slot_idx - 5, source)
					return
				var available := 5
				var bar: Array = _last_survival_ref.ensure_usable_bar(_last_inv_me)
				for index in range(bar.size()):
					if str(bar[index].item).is_empty():
						available = index + 5
						break
				usable_assign_requested.emit(available - 5, source)
				source = available
			swap_bar_positions(source, slot_idx)
		hb_row.add_child(sb_btn)

		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sb_btn.add_child(inner)

		var num_lbl := Label.new()
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_lbl.text = str(slot_order.find(slot_idx) + 1)
		num_lbl.add_theme_font_size_override("font_size", 11)
		num_lbl.add_theme_color_override("font_color", Color("#b8ae92"))
		num_lbl.add_theme_color_override("font_outline_color", Color("#12100a"))
		num_lbl.add_theme_constant_override("outline_size", 2)
		num_lbl.position = Vector2(5, 2)
		inner.add_child(num_lbl)

		var hico := TextureRect.new()
		hico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hico.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		hico.custom_minimum_size = Vector2(36, 36)
		hico.size = Vector2(36, 36)
		hico.position = Vector2(-18, -17)
		inner.add_child(hico)

		var hcnt := Label.new()
		hcnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcnt.add_theme_font_size_override("font_size", 14)
		hcnt.add_theme_color_override("font_color", Color("#fff6dc"))
		hcnt.add_theme_color_override("font_outline_color", Color("#18120a"))
		hcnt.add_theme_constant_override("outline_size", 3)
		hcnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hcnt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		hcnt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hcnt.offset_right = -5
		hcnt.offset_bottom = -2
		inner.add_child(hcnt)

		hotbar_slots[slot_idx] = sb_btn
		hotbar_icons[slot_idx] = hico
		hotbar_counts[slot_idx] = hcnt
		hotbar_nums[slot_idx] = num_lbl

	var fire_btn := Button.new()
	fire_btn.custom_minimum_size = Vector2(72, 46)
	fire_btn.focus_mode = Control.FOCUS_NONE
	fire_btn.text = "🔨 [B]"
	fire_btn.tooltip_text = "Abrir Oficina, Fogueira e Construções [B]"
	fire_btn.add_theme_font_size_override("font_size", 13)
	fire_btn.add_theme_color_override("font_color", Color("#ffd57a"))
	var fire_sb := _hotbar_sb_norm.duplicate()
	fire_sb.border_color = Color("#b86b2a")
	for st_f in ["normal", "hover", "pressed"]:
		fire_btn.add_theme_stylebox_override(st_f, fire_sb)
	fire_btn.pressed.connect(func() -> void:
		if on_toggle_workshop.is_valid():
			on_toggle_workshop.call())
	hb_row.add_child(fire_btn)

	# Bottom-center contextual prompt (positioned neatly above the hotbar)
	var context := VBoxContainer.new()
	base.add_child(context)
	context.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	context.grow_horizontal = Control.GROW_DIRECTION_BOTH
	context.grow_vertical = Control.GROW_DIRECTION_BEGIN
	context.offset_bottom = -84
	news = label(context, "", 16, Color.WHITE)
	news.add_theme_stylebox_override("normal", box(Color("#19261b", 0.88), Color("#a88951", 0.90), 8))
	news.visible = false
	hint = label(context, "", 16, CREAM)
	hint.add_theme_stylebox_override("normal", box(Color("#243625"), Color("#b8955d"), 10))
	for l in [news, hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("#1e1a12"))
		l.add_theme_constant_override("outline_size", 5)

	build_dialogue()
	_build_avatar_picker()
	_build_forest_book()
	_build_station_page()
	_build_workshop_page()

	var update_hud_widgets := func() -> void:
		var modal := page.visible or storage_page.visible or inventory_page.visible or station_page.visible or workshop_page.visible or (avatar_picker != null and avatar_picker.visible)
		for widget in [almanac, vitals_hud, tools]:
			widget.visible = not modal
		hotbar_panel.visible = ((not modal) or inventory_page.visible) and (not dialogue.visible)
		if inventory_page.visible:
			hotbar_panel.move_to_front()
		context.visible = (not modal) and (not dialogue.visible)
	page.visibility_changed.connect(update_hud_widgets)
	storage_page.visibility_changed.connect(update_hud_widgets)
	inventory_page.visibility_changed.connect(update_hud_widgets)
	station_page.visibility_changed.connect(update_hud_widgets)
	workshop_page.visibility_changed.connect(update_hud_widgets)
	dialogue.visibility_changed.connect(update_hud_widgets)
	avatar_picker.visibility_changed.connect(update_hud_widgets)

	_build_title_screen(theme)
	_build_intro_and_curtain(theme)

func _build_forest_book() -> void:
	page = panel(base)
	var binding := StyleBoxTexture.new()
	binding.texture = preload("res://assets/book.webp")
	for side in [SIDE_LEFT, SIDE_RIGHT]: binding.set_content_margin(side, 70)
	binding.set_content_margin(SIDE_TOP, 62)
	binding.set_content_margin(SIDE_BOTTOM, 58)
	page.add_theme_stylebox_override("panel", binding)
	page.custom_minimum_size = Vector2(1040, 525)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH

	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 52)
	page.add_child(spread)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.custom_minimum_size.y = 400
	spread.add_child(layout)

	var illustration := VBoxContainer.new()
	illustration.alignment = BoxContainer.ALIGNMENT_CENTER
	illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(illustration)
	spread_art.custom_minimum_size = Vector2(180, 160)
	spread_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spread_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.add_child(spread_art)
	spread_caption = label(illustration, "Livro da Floresta", 24, INK, true)
	spread_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spread_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note = label(illustration, "", 15, INK)
	recipe_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_pin_btn = button(illustration, "Acompanhar no HUD", func() -> void:
		if selected_quest_id != "":
			quest_pin_requested.emit(selected_quest_id)
			if _last_survival_ref:
				_last_missions_sig = ""
				_refresh_missions(_last_survival_ref))
	quest_pin_btn.visible = false

	label(layout, "Livro da Floresta", 31, Color("#54311c"), true)
	var left_scroll := ScrollContainer.new()
	left_scroll.clip_contents = true
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(440, 295)
	layout.add_child(left_scroll)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(420, 0)
	left_scroll.add_child(tabs)

	var herb_tab := VBoxContainer.new()
	herb_tab.name = "Floresta"
	tabs.add_child(herb_tab)
	var cookbook := VBoxContainer.new()
	cookbook.name = "Receitas"
	tabs.add_child(cookbook)
	var missions_tab := VBoxContainer.new()
	missions_tab.name = "Missões"
	tabs.add_child(missions_tab)
	var shelter_tab := VBoxContainer.new()
	shelter_tab.name = "Jornada"
	tabs.add_child(shelter_tab)
	var session := VBoxContainer.new()
	session.name = "Cooperativo"
	tabs.add_child(session)
	var options := VBoxContainer.new()
	options.name = "Opções"
	tabs.add_child(options)
	for tab in [herb_tab, cookbook, missions_tab, shelter_tab, session, options]:
		tab.add_theme_constant_override("separation", 6)
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	tabs.tab_changed.connect(func(i: int) -> void:
		var arts := ["acai_bunch", "tacaca_bowl", "home_diary", "cabin_restored", "campfire_lit", "surv0_kid1"]
		var captions := ["Saberes da Amazônia", "Culinária e Curas", "Missões e Conquistas", "Abrigo e Ciclo de Vida", "Sobrevivência Cooperativa", "Opções"]
		spread_art.texture = art.textures[arts[clampi(i, 0, arts.size() - 1)]]
		spread_caption.text = captions[clampi(i, 0, captions.size() - 1)]
		recipe_note.visible = (i == 1 or i == 2 or i == 3)
		quest_pin_btn.visible = false
		if i == 1: show_recipe(current_recipe)
		if i == 2 and _last_survival_ref:
			_last_missions_sig = ""
			_refresh_missions(_last_survival_ref)
		if i == 3: _show_controls_note()
		if i == 5: show_avatar(avatar))
	spread_art.texture = art.textures["acai_bunch"]

	# Tab 0: Floresta (Herbário & Fauna)
	label(herb_tab, "Herbário, Frutos e Fauna", 20, INK, true)
	label(herb_tab, "Cada espécie coletada ou avistada na Amazônia revela suas propriedades neste livro.", 15).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	herb_tab.add_child(compendium_list)

	# Tab 1: Receitas Amazônicas
	var index_header := HBoxContainer.new()
	index_header.add_theme_constant_override("separation", 8)
	cookbook.add_child(index_header)
	label(index_header, "Saberes:", 20, INK, true)
	var rf_norm := _inv_slot_style(Color("#3b2c1d"), Color("#9c7844"), 2)
	var rf_hov := _inv_slot_style(Color("#543f29"), Color("#d4ad64"), 2)
	for rf_st in ["normal", "hover", "pressed", "focus"]:
		recipe_filter.add_theme_stylebox_override(rf_st, rf_norm if rf_st == "normal" else rf_hov)
	for rf_col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		recipe_filter.add_theme_color_override(rf_col, Color("#f5e6c4"))
	recipe_filter.custom_minimum_size = Vector2(180, 30)
	index_header.add_child(recipe_filter)
	for category in ["Tudo", "Refeições", "Curas e Preparos"]:
		recipe_filter.add_item(category)
	var surv := Survival.new()
	var station_names := {
		"campfire": "Fogueira"
	}
	catalog.assign(Survival.MEALS)
	for rem_k: String in Survival.REMEDIES:
		if not catalog.has(rem_k): catalog.append(rem_k)
	var _add_method := func(prod: String, st_label: String, ings: Array) -> void:
		var pair := [st_label, ings]
		if not methods.has(prod):
			methods[prod] = pair
		if not method_variants.has(prod):
			method_variants[prod] = []
		var arr: Array = method_variants[prod]
		for ex: Array in arr:
			if str(ex[0]) == st_label and ex[1] == ings:
				return
		arr.append(pair)
	for st: String in surv.recipes:
		for ing: String in surv.recipes[st]:
			var prod: String = surv.recipes[st][ing][0]
			_add_method.call(prod, station_names.get(st, st), [ing])
			if not catalog.has(prod): catalog.append(prod)
	for prec: Dictionary in surv.culinary.get("processing_recipes", []):
		var pname := str(prec.out)
		var pst_ids: Array = prec.get("stations", [])
		var pst_disp: Array[String] = []
		for psid: Variant in pst_ids:
			var psd := surv.station_def(str(psid))
			pst_disp.append(str(psd.name) if not psd.is_empty() else "Fogueira")
		_add_method.call(pname, ", ".join(pst_disp), prec.get("ingredients", {}).keys())
		prep_outputs[pname] = true
		if not catalog.has(pname): catalog.append(pname)
	for rec: Dictionary in surv.culinary.get("dish_recipes", []):
		var rname := str(rec.out)
		var st_ids: Array = rec.get("stations", [])
		var st_disp: Array[String] = []
		for sid: Variant in st_ids:
			var sd := surv.station_def(str(sid))
			st_disp.append(str(sd.name) if not sd.is_empty() else "Fogueira")
		var ing_list: Array = rec.get("ingredients", {}).keys()
		_add_method.call(rname, ", ".join(st_disp), ing_list)
		if not catalog.has(rname): catalog.append(rname)
	var _pt_key := func(s: String) -> String:
		var t := s.to_lower()
		for pair: Array in [["á","a"],["à","a"],["â","a"],["ã","a"],["é","e"],["ê","e"],["í","i"],["ó","o"],["ô","o"],["õ","o"],["ú","u"],["ü","u"],["ç","c"]]:
			t = t.replace(pair[0], pair[1])
		return t
	catalog.sort_custom(func(a: String, b: String) -> bool: return _pt_key.call(a) < _pt_key.call(b))
	recipe_index.assign(catalog)
	var pure_remedies := ["Bálsamo de copaíba", "Infusão calmante", "Antídoto da floresta", "Chá antiveneno", "Infusão de andiroba", "Ervas de cura"]
	recipe_filter.item_selected.connect(func(category: int) -> void:
		recipe_index.clear()
		for rname in catalog:
			var is_cure := Survival.REMEDIES.has(rname) or (rname in pure_remedies) or prep_outputs.has(rname)
			var is_meal := not is_cure and ((rname in Survival.MEALS) or not surv.culinary_dish_stats(rname).is_empty())
			if category == 0 or is_meal == (category == 1):
				recipe_index.append(rname)
		show_recipe(0))
	var plates := GridContainer.new()
	plates.columns = 2
	cookbook.add_child(plates)
	for i in range(RECIPES_PER_PAGE):
		var card := button(plates, "", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE) * RECIPES_PER_PAGE + i))
		card.custom_minimum_size = Vector2(174, 34)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 23)
		dishes.append(card)
	var pages := HBoxContainer.new()
	cookbook.add_child(pages)
	back_page = button(pages, "‹ Anterior", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE - 1) * RECIPES_PER_PAGE))
	page_text = label(pages, "", 16)
	next_page = button(pages, "Próxima ›", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE + 1) * RECIPES_PER_PAGE))

	# Tab 2: Missões e Conquistas
	var m_hdr := HBoxContainer.new()
	m_hdr.add_theme_constant_override("separation", 12)
	missions_tab.add_child(m_hdr)
	missions_btn = button(m_hdr, "Missões", func() -> void:
		mission_sub_mode = "quests"
		_last_missions_sig = ""
		if _last_survival_ref: _refresh_missions(_last_survival_ref))
	achievements_btn = button(m_hdr, "Conquistas", func() -> void:
		mission_sub_mode = "achievements"
		_last_missions_sig = ""
		if _last_survival_ref: _refresh_missions(_last_survival_ref))
	for sub_b: Button in [missions_btn, achievements_btn]:
		sub_b.custom_minimum_size = Vector2(150, 30)
		sub_b.add_theme_font_size_override("font_size", 14)
	village_order_label = label(missions_tab, "", 13, Color("#4a250d"), false)
	village_order_label.custom_minimum_size.x = 390
	village_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mission_rows.add_theme_constant_override("separation", 3)
	missions_tab.add_child(mission_rows)

	# Tab 3: Jornada (Ciclo de Vida, Abrigo e Controles)
	label(shelter_tab, "Crescimento e Abrigo", 19, Color("#1b1007"), true)
	journey_summary = label(shelter_tab, "", 14, Color("#1b1007"))
	journey_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journey_summary.add_theme_color_override("font_outline_color", Color("#f6e4ba"))
	journey_summary.add_theme_constant_override("outline_size", 1)
	shelter_summary = label(shelter_tab, "", 14, Color("#241509"))
	shelter_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shelter_summary.add_theme_color_override("font_outline_color", Color("#f6e4ba"))
	shelter_summary.add_theme_constant_override("outline_size", 1)

	# Tab 3: Cooperativo
	var coop_wrap := MarginContainer.new()
	coop_wrap.add_theme_constant_override("margin_right", 20)
	session.add_child(coop_wrap)
	var coop_col := VBoxContainer.new()
	coop_col.add_theme_constant_override("separation", 6)
	coop_wrap.add_child(coop_col)
	label(coop_col, "Sessão Cooperativa (até 4 sobreviventes)", 19, INK, true)
	var coop_row := HBoxContainer.new()
	coop_row.add_theme_constant_override("separation", 6)
	coop_col.add_child(coop_row)
	address = LineEdit.new()
	address.placeholder_text = "IP do anfitrião"
	address.custom_minimum_size = Vector2(148, 34)
	coop_row.add_child(address)
	host_button = button(coop_row, "Criar sala", func() -> void: host_requested.emit())
	join_button = button(coop_row, "Conectar", func() -> void: join_requested.emit(address.text.strip_edges()))
	leave_button = button(coop_row, "Desconectar", func() -> void: leave_requested.emit())
	pin = LineEdit.new()
	pin.placeholder_text = "Senha opcional da sessão"
	pin.custom_minimum_size.y = 32
	pin.secret = true
	pin.max_length = 48
	coop_col.add_child(pin)
	info = label(coop_col, "", 14)
	coop_col.add_child(chat_box)
	chat_lines = label(chat_box, "", 14)
	chat_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_entry = LineEdit.new()
	chat_entry.placeholder_text = "Mensagem para o grupo · Enter"
	chat_entry.custom_minimum_size.y = 32
	chat_entry.max_length = 120
	chat_box.add_child(chat_entry)
	chat_entry.text_submitted.connect(func(msg: String) -> void:
		chat_requested.emit(msg)
		chat_entry.clear())
	var input_sb := _inv_slot_style(Color("#f8edd2"), Color("#8f6a3f"), 1)
	input_sb.content_margin_left = 8
	input_sb.content_margin_right = 8
	input_sb.content_margin_top = 4
	input_sb.content_margin_bottom = 4
	for le: LineEdit in [address, pin, chat_entry]:
		le.add_theme_stylebox_override("normal", input_sb)
		le.add_theme_stylebox_override("focus", _inv_slot_style(Color("#fff5dc"), Color("#c88d1e"), 2))
		le.add_theme_color_override("font_color", INK)
		le.add_theme_color_override("font_placeholder_color", Color("#6a563d"))
		le.add_theme_color_override("caret_color", INK)

	# Tab 4: Opções
	book_options = options
	var opt_pad := MarginContainer.new()
	opt_pad.add_theme_constant_override("margin_right", 20)
	options.add_child(opt_pad)
	opt_pad.add_child(sections)
	sections.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var cast := section("Personagem")
	var screen := section("Tela")
	var audio := section("Som e controles")
	sections.tab_changed.connect(func(_i: int) -> void: show_avatar(avatar))
	label(cast, "Escolha seu sobrevivente", 20, INK, true)
	var choices := GridContainer.new()
	choices.columns = 2
	cast.add_child(choices)
	var group := ButtonGroup.new()
	for i in range(NAMES.size()):
		var cbtn := button(choices, NAMES[i], func() -> void: show_avatar(i); settings_changed.emit())
		cbtn.toggle_mode = true
		cbtn.button_group = group
		cbtn.custom_minimum_size = Vector2(174, 56)
		cbtn.expand_icon = true
		cbtn.icon = art.textures[PORTRAITS[i]]
		cbtn.add_theme_constant_override("icon_max_width", 24)
		cards.append(cbtn)
	label(screen, "Exibição", 20, INK, true)
	fullscreen.text = "Tela cheia"
	style_check(fullscreen)
	screen.add_child(fullscreen)
	fullscreen.toggled.connect(func(_on: bool) -> void: display_changed.emit())
	label(screen, "Resolução em janela", 16)
	var res_norm := _inv_slot_style(Color("#3b2c1d"), Color("#9c7844"), 2)
	var res_hov := _inv_slot_style(Color("#543f29"), Color("#d4ad64"), 2)
	for res_st in ["normal", "hover", "pressed", "focus"]:
		resolution.add_theme_stylebox_override(res_st, res_norm if res_st == "normal" else res_hov)
	for res_col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		resolution.add_theme_color_override(res_col, Color("#f5e6c4"))
	screen.add_child(resolution)
	for dims: Vector2i in SIZES:
		resolution.add_item("%d × %d" % [dims.x, dims.y])
	resolution.item_selected.connect(func(_i: int) -> void: display_changed.emit())
	steady = CheckButton.new()
	steady.text = "Câmera sem suavização"
	quiet = CheckButton.new()
	quiet.text = "Silenciar o jogo"
	for chk in [steady, quiet]:
		style_check(chk)
		(audio if chk == quiet else screen).add_child(chk)
		chk.toggled.connect(func(_on: bool) -> void: settings_changed.emit())
	var volumes := GridContainer.new()
	volumes.columns = 2
	audio.add_child(volumes)
	for bus: String in ["Música", "Ambiente", "Efeitos"]:
		label(volumes, bus, 15)
		var vol := HSlider.new()
		vol.custom_minimum_size.x = 180
		vol.max_value = 1.0
		vol.step = 0.05
		vol.value = 0.8
		volumes.add_child(vol)
		levels[bus] = vol
		vol.value_changed.connect(func(_v: float) -> void: settings_changed.emit())
	key_button = button(audio, "Tecla de interação", func() -> void: remap_requested.emit())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(actions)
	button(actions, "Voltar ao jogo", toggle)
	button(actions, "Salvar", func() -> void: manual_save_requested.emit())
	var journey_actions := HBoxContainer.new()
	shelter_tab.add_child(journey_actions)
	button(journey_actions, "Nova jornada", func() -> void: new_game_requested.emit())
	button(actions, "Tela inicial", func() -> void: title_screen_requested.emit())
	button(journey_actions, "Sair do jogo", exit_game)

	style_notebook()
	_style_book_actions(actions)
	_style_book_actions(journey_actions)
	_style_book_actions(coop_row)
	page.hide()
	build_storage(binding)
	build_inventory_page(binding)

func _format_playtime(secs: float) -> String:
	var total := maxi(0, int(secs))
	var h := total / 3600
	var m := (total % 3600) / 60
	var sc := total % 60
	return "%02d:%02d:%02d" % [h, m, sc]

func _build_title_screen(theme: Theme) -> void:
	add_child(cover)
	cover.theme = theme
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scene := TextureRect.new()
	scene.texture = preload("res://assets/amazon_title.webp")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	title_menu = PanelContainer.new()
	title_menu.add_theme_stylebox_override("panel", box(Color("#14281ff8"), Color("#a98750"), 20))
	scene.add_child(title_menu)
	title_menu.position = Vector2(50, 90)
	title_menu.custom_minimum_size.x = 320
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 8)
	title_menu.add_child(main)
	label(main, "Roots of Time", 42, CREAM, true)
	label(main, "Crônicas da Amazônia", 18, Color("#c6d7b3"))
	main.add_child(HSeparator.new())
	title_play = button(main, "Iniciar jornada", func() -> void:
		if continue_btn: continue_btn.pressed.emit())
	title_play.custom_minimum_size.y = 52
	title_play.add_theme_stylebox_override("normal", box(Color("#365d3e"), Color("#cfa860"), 14))
	title_records = button(main, "Escolher jornada", func() -> void:
		open_records())
	title_options = button(main, "Opções", func() -> void:
		title_menu.hide()
		sections.reparent(title_settings.get_child(0), false)
		sections.get_parent().move_child(sections, 1)
		sections.set_tab_hidden(0, true)
		sections.current_tab = 1
		title_settings.show()
		sections.get_tab_bar().grab_focus())
	button(main, "Sair do jogo", exit_game)
	for child in main.get_children():
		if child is Button: child.custom_minimum_size.y = maxf(child.custom_minimum_size.y, 40)

	title_settings = PanelContainer.new()
	title_settings.add_theme_stylebox_override("panel", parchment(34, 22))
	scene.add_child(title_settings)
	title_settings.position = Vector2(50, 72)
	title_settings.custom_minimum_size = Vector2(510, 360)
	var settings_col := VBoxContainer.new()
	settings_col.add_theme_constant_override("separation", 12)
	title_settings.add_child(settings_col)
	label(settings_col, "Opções", 30, INK, true)
	button(settings_col, "Voltar", close_title_submenu)
	title_settings.hide()

	records_panel = PanelContainer.new()
	records_panel.add_theme_stylebox_override("panel", box(Color("#15261cf2"), Color("#a98750"), 20))
	records_panel.position = Vector2(44, 42)
	records_panel.custom_minimum_size = Vector2(530, 435)
	scene.add_child(records_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	records_panel.add_child(col)
	label(col, "Suas jornadas", 30, CREAM, true)
	records_panel.hide()
	slot_list_box = VBoxContainer.new()
	slot_list_box.add_theme_constant_override("separation", 10)
	slot_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(slot_list_box)

	button(col, "Voltar", close_title_submenu)

	# Painel de seleção dos 4 sobreviventes ao iniciar Nova Jornada num slot
	char_select_panel = PanelContainer.new()
	char_select_panel.add_theme_stylebox_override("panel", box(Color(0.09, 0.14, 0.10, 0.94), Color("#d4ad64"), 22))
	char_select_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	char_select_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	char_select_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	char_select_panel.custom_minimum_size = Vector2(764, 368)
	char_select_panel.visible = false
	scene.add_child(char_select_panel)

	var ccol := VBoxContainer.new()
	ccol.add_theme_constant_override("separation", 14)
	char_select_panel.add_child(ccol)
	char_select_title = label(ccol, "Escolha seu Sobrevivente · Slot 1", 26, Color("#f6e4b8"), true)
	char_select_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var csub := label(ccol, "Você acompanhará o mesmo personagem da infância até a velhice na floresta amazônica.", 15, CREAM)
	csub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 14)
	ccol.add_child(crow)
	char_cards.clear()
	for ci in range(NAMES.size()):
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(162, 196)
		cb.focus_mode = Control.FOCUS_ALL
		var ci_copy := ci
		cb.pressed.connect(func() -> void: _select_char_card(ci_copy))
		crow.add_child(cb)
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_BEGIN
		vb.add_theme_constant_override("separation", 4)
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8
		vb.offset_right = -8
		vb.offset_top = 10
		vb.offset_bottom = -8
		cb.add_child(vb)
		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = art.textures[PORTRAITS[ci]]
		pic.custom_minimum_size = Vector2(88, 92)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(pic)
		var nm_l := label(vb, NAMES[ci], 19, Color("#f7e7be"), true)
		nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm_l.custom_minimum_size.y = 26
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bio_l := label(vb, BIOS[ci], 13, Color("#d4e0c8"))
		bio_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bio_l.custom_minimum_size = Vector2(146, 42)
		bio_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		bio_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		char_cards.append(cb)

	var cfoot := HBoxContainer.new()
	cfoot.alignment = BoxContainer.ALIGNMENT_CENTER
	cfoot.add_theme_constant_override("separation", 18)
	ccol.add_child(cfoot)
	var back_c := button(cfoot, "Voltar", close_title_submenu)
	back_c.custom_minimum_size = Vector2(210, 42)
	back_c.add_theme_color_override("font_color", CREAM)
	var go_c := button(cfoot, "Iniciar jornada", func() -> void:
		char_select_panel.hide()
		slot_new_requested.emit(char_pending_slot, char_chosen)
		if "--test" not in OS.get_cmdline_user_args():
			show_intro()
		else:
			enter_village(-1))
	go_c.custom_minimum_size = Vector2(220, 42)
	go_c.add_theme_color_override("font_color", Color("#fff4cf"))
	_select_char_card(0)

	refresh_save_slots([{"exists": false, "slot": 0}, {"exists": false, "slot": 1}, {"exists": false, "slot": 2}])
	cover.visible = "--test" not in OS.get_cmdline_user_args()
	base.visible = not cover.visible

func _select_char_card(idx: int) -> void:
	char_chosen = clampi(idx, 0, NAMES.size() - 1)
	for i in range(char_cards.size()):
		var picked := i == char_chosen
		var sb := box(Color(0.20, 0.30, 0.18, 0.96) if picked else Color(0.14, 0.20, 0.14, 0.86), Color("#f2c968") if picked else Color("#7d643e"), 10)
		sb.set_border_width_all(3 if picked else 2)
		for st_name in ["normal", "hover", "pressed"]:
			char_cards[i].add_theme_stylebox_override(st_name, sb)

func open_char_select(slot_idx: int) -> void:
	selected_from_records = records_panel.visible
	char_pending_slot = slot_idx
	char_select_title.text = "Escolha seu sobrevivente · Jornada %d" % (slot_idx + 1)
	_select_char_card(avatar)
	title_menu.hide()
	records_panel.hide()
	char_select_panel.show()
	char_cards[char_chosen].grab_focus()

func open_records() -> void:
	title_menu.hide()
	char_select_panel.hide()
	records_panel.show()
	if continue_btn: continue_btn.grab_focus()

func close_title_submenu() -> void:
	if title_settings.visible:
		sections.reparent(book_options, false)
		sections.set_tab_hidden(0, false)
		title_settings.hide()
		title_menu.show()
		title_options.grab_focus()
	elif char_select_panel.visible:
		char_select_panel.hide()
		if selected_from_records:
			open_records()
			if char_pending_slot < slot_buttons.size(): slot_buttons[char_pending_slot].grab_focus()
		else:
			title_menu.show()
			title_play.grab_focus()
	elif records_panel.visible:
		records_panel.hide()
		title_menu.show()
		title_records.grab_focus()

func refresh_save_slots(summaries: Array) -> void:
	if not slot_list_box: return
	continue_btn = null
	slot_buttons.clear()
	preferred_slot = -1
	for ch in slot_list_box.get_children():
		slot_list_box.remove_child(ch)
		ch.queue_free()
	for s_info: Dictionary in summaries:
		var slot_idx := int(s_info.get("slot", 0))
		var exists := bool(s_info.get("exists", false))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(490, 94)
		card.add_theme_stylebox_override("panel", box(Color(0.14, 0.21, 0.14, 0.92) if exists else Color(0.11, 0.16, 0.12, 0.72), Color("#d4ad64") if exists else Color("#6e5c3f"), 12))
		slot_list_box.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		# Moldura de retrato estilo Memory Card
		var pframe := PanelContainer.new()
		pframe.custom_minimum_size = Vector2(58, 72)
		pframe.add_theme_stylebox_override("panel", box(Color("#243322") if exists else Color("#232d21"), Color("#b8955d") if exists else Color("#7d6b4a"), 4))
		row.add_child(pframe)
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if exists:
			var av := clampi(int(s_info.get("avatar", 0)), 0, PORTRAITS.size() - 1)
			var ls := int(s_info.get("age_stage", 0))
			pic.texture = art.textures[[PORTRAITS, PORTRAITS, ADULT_PORTRAITS, ELDER_PORTRAITS][clampi(ls, 0, 3)][av]]
		else:
			pic.texture = art.textures["home_diary"]
			pic.modulate = Color(0.85, 0.80, 0.68, 0.58)
		pframe.add_child(pic)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		info_col.add_theme_constant_override("separation", 3)
		row.add_child(info_col)
		if exists:
			var av := clampi(int(s_info.get("avatar", 0)), 0, NAMES.size() - 1)
			var ls := clampi(int(s_info.get("age_stage", 0)), 0, Survival.LIFE_STAGES.size() - 1)
			var sh := clampi(int(s_info.get("shelter_stage", 0)), 0, Survival.SHELTER_STAGES.size() - 1)
			var s_month := str(s_info.get("month", Weather.MONTHS[maxi(0, (int(s_info.get("day", 1)) - 1) / Weather.DAYS_PER_MONTH) % Weather.MONTHS.size()]))
			var s_dom := int(s_info.get("day_of_month", ((maxi(1, int(s_info.get("day", 1))) - 1) % Weather.DAYS_PER_MONTH) + 1))
			label(info_col, "Jornada %d · %s (%s)" % [slot_idx + 1, NAMES[av], Survival.LIFE_STAGES[ls]], 17, Color("#f7e6bd"), true)
			label(info_col, "Tempo: %s · %s · %s · Dia %02d" % [_format_playtime(float(s_info.get("playtime", 0.0))), str(s_info.get("season", "Cheia")), s_month, s_dom], 14, Color("#d4e4c4"))
			label(info_col, "Abrigo: %s  ·  %d saberes" % [Survival.SHELTER_STAGES[sh], int(s_info.get("book_count", 0))], 13, Color("#c8bfa8"))
		else:
			label(info_col, "Jornada %d" % (slot_idx + 1), 17, Color("#c9bda4"), true)
			label(info_col, "Espaço disponível", 13, Color("#c6ceb9"))

		var btn_col := VBoxContainer.new()
		btn_col.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_col.add_theme_constant_override("separation", 6)
		row.add_child(btn_col)
		if exists:
			var load_b := button(btn_col, "Continuar", func() -> void:
				slot_delete_armed = -1
				slot_load_requested.emit(slot_idx)
				enter_village(-1))
			load_b.custom_minimum_size = Vector2(124, 36)
			load_b.add_theme_color_override("font_color", Color("#fff4cf"))
			slot_buttons.append(load_b)
			if preferred_slot < 0 or slot_idx == Save.active_slot:
				preferred_slot = slot_idx
				continue_btn = load_b
			var armed := slot_delete_armed == slot_idx
			var del_b := button(btn_col, "Confirmar exclusão" if armed else "Apagar", func() -> void:
				if slot_delete_armed == slot_idx:
					slot_delete_armed = -1
					slot_delete_requested.emit(slot_idx)
				else:
					slot_delete_armed = slot_idx
					refresh_save_slots(summaries)
					slot_buttons[slot_idx].grab_focus())
			del_b.custom_minimum_size = Vector2(124, 30)
			var del_sb := _inv_slot_style(Color("#5a231c") if armed else Color("#36251f"), Color("#d66b5a") if armed else Color("#7d4f44"), 2 if armed else 1)
			del_b.add_theme_stylebox_override("normal", del_sb)
			del_b.add_theme_stylebox_override("hover", _inv_slot_style(Color("#732c22"), Color("#eb8878"), 2))
			del_b.add_theme_color_override("font_color", Color("#ffd4c8") if armed else Color("#e8b8a8"))
		else:
			var new_b := button(btn_col, "+ Nova Jornada", func() -> void:
				slot_delete_armed = -1
				open_char_select(slot_idx))
			new_b.custom_minimum_size = Vector2(138, 40)
			new_b.add_theme_color_override("font_color", CREAM)
			slot_buttons.append(new_b)
			if continue_btn == null: continue_btn = new_b
	title_play.text = "Continuar jornada" if preferred_slot >= 0 else "Iniciar jornada"
	if title_menu.is_visible_in_tree(): title_play.grab_focus()

func _build_intro_and_curtain(theme: Theme) -> void:
	sleep_curtain = ColorRect.new()
	sleep_curtain.color = Color("#0c120d")
	sleep_curtain.modulate.a = 0.0
	sleep_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sleep_curtain)

	intro_layer = Control.new()
	intro_layer.theme = theme
	intro_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.visible = false
	add_child(intro_layer)

	var bg := TextureRect.new()
	bg.texture = preload("res://assets/amazon_title.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.08, 0.05, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.add_child(shade)

	var card := panel(intro_layer)
	card.custom_minimum_size = Vector2(680, 310)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)
	intro_title = label(col, "Prólogo · I", 26, Color("#54311c"), true)
	intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_body = label(col, "", 18, INK)
	intro_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var skip_btn := button(row, "Pular", func() -> void: close_intro())
	skip_btn.custom_minimum_size = Vector2(200, 40)
	skip_btn.add_theme_color_override("font_color", CREAM)
	intro_next = button(row, "Continuar →", func() -> void: advance_intro())
	intro_next.custom_minimum_size = Vector2(200, 40)
	intro_next.add_theme_color_override("font_color", CREAM)

func show_intro() -> void:
	cover.hide()
	base.hide()
	intro_step = 0
	_render_intro_slide()
	intro_layer.show()
	intro_next.grab_focus()

func _render_intro_slide() -> void:
	var slide: Array = INTRO_SLIDES[clampi(intro_step, 0, INTRO_SLIDES.size() - 1)]
	var roman: String = ["I", "II", "III"][clampi(intro_step, 0, 2)]
	intro_title.text = "PRÓLOGO · %s / III" % roman
	intro_body.text = str(slide[1])
	intro_next.text = "Entrar na floresta" if intro_step >= INTRO_SLIDES.size() - 1 else "Continuar →"

func advance_intro() -> void:
	if not intro_layer or not intro_layer.visible: return
	if intro_step < INTRO_SLIDES.size() - 1:
		intro_step += 1
		_render_intro_slide()
	else:
		close_intro()

func close_intro() -> void:
	if intro_layer:
		intro_layer.hide()
	enter_village(-1)

func is_intro_open() -> bool:
	return intro_layer != null and intro_layer.visible

func fade_sleep(to_alpha: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(sleep_curtain, "modulate:a", to_alpha, dur)
	return tw

func show_title_screen(_has_saved: bool = true) -> void:
	if intro_layer: intro_layer.hide()
	if char_select_panel: char_select_panel.hide()
	if title_settings.visible: close_title_submenu()
	records_panel.hide()
	title_menu.show()
	slot_delete_armed = -1
	dialogue.hide()
	if avatar_picker: avatar_picker.hide()
	page.hide()
	storage_page.hide()
	if inventory_page: inventory_page.hide()
	if station_page: station_page.hide()
	if workshop_page: workshop_page.hide()
	wheel_panel.hide()
	base.hide()
	cover.show()
	title_play.grab_focus()

func section(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = title
	column.add_theme_constant_override("separation", 8)
	sections.add_child(column)
	return column

func style_check(check: CheckButton) -> void:
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		check.add_theme_color_override(key, INK)

func show_avatar(index: int) -> void:
	avatar = clampi(index, 0, NAMES.size() - 1)
	for i in range(cards.size()):
		cards[i].set_pressed_no_signal(i == avatar)
	if avatar_btn:
		avatar_btn.text = "[C] %s" % NAMES[avatar]
		avatar_btn.icon = art.textures[PORTRAITS[avatar]]
	for i in range(picker_cards.size()):
		var picked := i == avatar
		var sb := _inv_slot_style(Color("#fff3cf") if picked else Color("#efe0c4"), Color("#c88d1e") if picked else Color("#8f6a3f"), 3 if picked else 2)
		for st_name in ["normal", "hover", "pressed"]:
			picker_cards[i].add_theme_stylebox_override(st_name, sb)
	if tabs.current_tab == 5:
		spread_art.texture = art.textures[PORTRAITS[avatar]]
		spread_caption.text = NAMES[avatar]
		if sections.current_tab == 1:
			spread_art.texture = art.textures["cabin_restored"]
			spread_caption.text = "Exibição"
		elif sections.current_tab == 2:
			spread_art.texture = art.textures["campfire_lit"]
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
	if avatar_picker: avatar_picker.hide()
	page.visible = not page.visible
	if page.visible:
		tabs.get_tab_bar().grab_focus()
	else:
		base.get_viewport().gui_release_focus()

func status(message: String) -> void:
	news.text = message
	news.visible = not message.is_empty()
	message_until = Time.get_ticks_msec() + 3400

func _rebuild_compendium(discovered: Array) -> void:
	if compendium_list.get_meta("entries", []) == discovered and compendium_list.get_child_count() > 0:
		return
	compendium_list.set_meta("entries", discovered.duplicate())
	for c in compendium_list.get_children():
		compendium_list.remove_child(c)
		c.queue_free()
	for key: String in Survival.COMPENDIUM:
		var known := discovered.has(key)
		var entry_arr: Array = Survival.COMPENDIUM[key]
		var line := ("• %s (%s) — %s" % [key, entry_arr[0], entry_arr[1]]) if known else ("• ??? (%s) — Explore a mata para descobrir." % entry_arr[0])
		var l := label(compendium_list, line, 14, INK if known else Color("#4d3c28"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _set_text(lbl: Label, txt: String) -> void:
	if lbl.text != txt:
		lbl.text = txt

func refresh(survival: RefCounted, me: int, target: String, key: String) -> void:
	_last_survival_ref = survival
	var s: Dictionary = survival.state
	var v: Dictionary = survival.ensure_peer(me)
	var minutes := Weather.minute_of_day(s.time)
	var season := Weather.season_name(s.time)
	var mname := Weather.month_name(s.time)
	var sday := Weather.day_of_month(s.time)
	_set_text(date_label, "%02d %s · %02d:%02d" % [sday, mname.left(3), (minutes / 60) % 24, minutes % 60])
	var clim := Weather.climate_kind(s.time)
	var dev: Dictionary = survival.daily_event()
	_set_text(objective, "%s · %s · %s" % [current_zone_label, season, clim])
	var obj_tip := "Evento do Dia: %s — %s" % [str(dev.name), str(dev.desc)]
	if objective.tooltip_text != obj_tip:
		objective.tooltip_text = obj_tip
	if book_btn:
		book_btn.visible = bool(s.get("book_found", false))
		book_btn.tooltip_text = "Abrir Livro da Floresta (J)"

	var m_hp: int = survival.max_hp()
	var m_st: int = survival.max_stamina()
	hp_bar.max_value = m_hp
	hp_bar.value = float(v.hp)
	stamina_bar.max_value = m_st
	stamina_bar.value = float(v.stamina)
	water_bar.max_value = 100
	water_bar.value = float(v.get("thirst", 85.0))
	hunger_bar.max_value = 100
	hunger_bar.value = float(v.hunger)
	_set_text(vitals_label, "♥ %d/%d   Nutrição %d%%   ⚡ %d/%d" % [roundi(float(v.hp)), m_hp, roundi(float(v.hunger)), roundi(float(v.stamina)), m_st])

	var conds := PackedStringArray()
	if float(v.poison) > 0.0:
		conds.append("☠ VENENO (%ds) — tome chá antiveneno ou vá ao Pajé!" % ceili(float(v.poison)))
	if float(v.get("illness", 0.0)) > 0.0:
		conds.append("🌡 Febre da Mata (%ds) — tome infusão ou procure o Pajé!" % ceili(float(v.illness)))
	if float(v.wound) > 0.0:
		conds.append("✚ Ferimento (%ds) — use copaíba ou descanse" % ceili(float(v.wound)))
	if float(v.hunger) < 22.0:
		conds.append("Fome intensa — asse ou prepare alimento!")
	_set_text(condition_label, "\n".join(conds))
	condition_label.visible = not conds.is_empty()

	if not survival.has_tool(tool_id):
		tool_id = 0
	var item: String = survival.hands.get(me, "")
	var is_sp := bool(s.get("special_hands", {}).get(me, false))
	var stack_cnt: int = int(survival.active_stack_count(me))
	if item != "" and tool_id == 0:
		carry_icon.texture = art.textures.get(Survival.item_icon(item))
		carry_icon.modulate = Color.WHITE
		var cnt_txt := (" ×%d" % stack_cnt) if stack_cnt > 1 else ""
		var eat_tag := "  [R comer]" if (Survival.MEAL_VALUES.has(item) or Survival.RAW_FOODS.has(item) or Survival.REMEDIES.has(item) or not survival.culinary_dish_stats(item).is_empty()) else ""
		_set_text(carry, item + (" ★" if is_sp else "") + cnt_txt + eat_tag)
	else:
		carry_icon.texture = art.textures.get(TOOL_ICONS.get(tool_id, TOOL_ICONS[0]))
		carry_icon.modulate = Color.WHITE if tool_id > 0 else Color(0.86, 0.82, 0.74, 0.90)
		var carry_txt := ""
		match tool_id:
			1: carry_txt = ("Cuia · %d/%d  [R beber]" % [int(s.water), survival.water_capacity()]) if int(s.water) > 0 else ("Cuia · 0/%d (encha no igarapé)" % survival.water_capacity())
			3: carry_txt = "Vara de pesca · Nv.%d" % survival.fish_level()
			4: carry_txt = "Arco · Caça Nv.%d [Clique]" % survival.hunt_level()
			_:
				var bag_total: int = int(survival.inventory_count(me))
				carry_txt = ("Mãos livres · Mochila %d [I]" % bag_total) if bag_total > 0 else "Mãos livres · [I] Mochila"
		_set_text(carry, carry_txt)

	# Ferramentas e itens usáveis na ordem escolhida pelo jogador
	var ubar: Array = survival.ensure_usable_bar(me)
	var active_u: int = int(survival.active_usable_of(me))
	var active_hotbar := (5 + active_u) if (tool_id == 0 and active_u >= 0 and active_u < Survival.USABLE_SLOTS) else tool_id
	for hi: int in slot_order:
		var sb_btn := hotbar_slots[hi]
		var hico := hotbar_icons[hi]
		var hcnt := hotbar_counts[hi]
		var hnum := hotbar_nums[hi]
		var is_active := hi == active_hotbar
		if active_hotbar != _styled_hotbar_slot and (is_active or hi == _styled_hotbar_slot):
			var style := _hotbar_sb_active if is_active else _hotbar_sb_norm
			for st_nm in ["normal", "hover", "pressed", "disabled"]:
				sb_btn.add_theme_stylebox_override(st_nm, style)
			hnum.add_theme_color_override("font_color", Color("#ffe082") if is_active else Color("#b8ae92"))

		if TOOL_NAMES.has(hi):
			var unlocked: bool = bool(survival.has_tool(hi))
			sb_btn.disabled = not unlocked
			hico.texture = art.textures.get(TOOL_ICONS[hi])
			hico.modulate = Color.WHITE if unlocked else Color(0.38, 0.36, 0.32, 0.34)
			_set_text(hcnt, str(int(s.water)) if (hi == 1 and unlocked and int(s.water) > 0) else "")
			var ttip := ("%s [%d]" if unlocked else "%s [%d] (Bloqueada · fabrique no tronco de criação)") % [TOOL_NAMES[hi], slot_order.find(hi) + 1]
			if sb_btn.tooltip_text != ttip:
				sb_btn.tooltip_text = ttip
			hico.visible = true
		else:
			var u_idx := hi - 5
			var ue: Dictionary = ubar[u_idx] if u_idx < ubar.size() else {}
			var nm := str(ue.get("item", ""))
			var cnt := int(survival.inventory_count(me, nm)) if nm != "" else 0
			if cnt > 0 and nm != "":
				hico.texture = art.textures.get(Survival.item_icon(nm))
				hico.modulate = Color.WHITE
				hico.visible = true
				_set_text(hcnt, str(cnt))
				var utip := "%s (×%d) [%d] · Clique p/ escolher ou usar · Botão dir. p/ remover" % [nm, cnt, slot_order.find(hi) + 1]
				if sb_btn.tooltip_text != utip:
					sb_btn.tooltip_text = utip
			else:
				hico.visible = false
				_set_text(hcnt, "")
				var etip := "Item usável [%d] · Arraste da Mochila [I] para cá" % (slot_order.find(hi) + 1)
				if sb_btn.tooltip_text != etip:
					sb_btn.tooltip_text = etip
			sb_btn.disabled = false

	_styled_hotbar_slot = active_hotbar
	var hint_txt: String = str(survival.prompt(me, target, tool_id)) if target != "" else ""
	var passive: bool = survival.hint_is_passive(me, target, tool_id)
	if not passive and not hint_txt.is_empty():
		hint_txt = "[%s]  %s" % [key, hint_txt]
	_set_text(hint, hint_txt)
	hint.visible = not hint_txt.is_empty() and not dialogue.visible

	var task_txt := ""
	if s.jobs.has(target):
		var job: Dictionary = s.jobs[target]
		var left := maxi(0, ceili(float(job.ready) - float(s.time)))
		if survival.can_tend(target):
			task_txt = "%s · %s para qualidade Especial ★ (%d s)" % [job.product, "puxe agora" if (target == "pier" or target == "foz_pier") else "vire/mexa agora", left]
		else:
			task_txt = ("%s · %d s" % [job.product, left]) if left > 0 else ("%s pronto para retirar" % job.product)
	_set_text(task_detail, task_txt)
	task_detail.visible = task_txt != "" and not dialogue.visible

	if Time.get_ticks_msec() > message_until:
		_set_text(news, "")
		news.visible = false
	else:
		news.visible = not news.text.is_empty()

	var abuff: Dictionary = survival.active_buff(me)
	var buff_parts := PackedStringArray()
	var buff_tips := PackedStringArray()
	if not abuff.is_empty():
		var rem_s := maxi(1, ceili(float(abuff.get("until", 0.0)) - float(s.time)))
		@warning_ignore("integer_division")
		buff_parts.append("✦ %s · %02d:%02d" % [str(abuff.name), rem_s / 60, rem_s % 60])
		buff_tips.append(str(abuff.get("desc", "")))
	if survival.is_rested():
		var rest_s := maxi(1, ceili(survival.rested_remaining()))
		@warning_ignore("integer_division")
		buff_parts.append("☀ Descansado · %02d:%02d" % [rest_s / 60, rest_s % 60])
		buff_tips.append("+25% recuperação de vigor e +1 XP em tarefas")
	if not buff_parts.is_empty():
		_set_text(buff_label, "  |  ".join(buff_parts))
		var btip := " · ".join(buff_tips)
		if buff_pill.tooltip_text != btip:
			buff_pill.tooltip_text = btip
		buff_pill.visible = true
	else:
		buff_pill.visible = false

	if toast_busy:
		toast_panel.visible = not (page.visible or station_page.visible or inventory_page.visible or workshop_page.visible or storage_page.visible or dialogue.visible or (avatar_picker != null and avatar_picker.visible))
	if not page.visible:
		return
	_rebuild_compendium(s.book)
	var tc_stage := int(s.get("tool_craft_stage", 0))
	var next_tool_txt := ("Tronco de criação: %s · %s" % [Survival.TOOL_CRAFT_STEPS[tc_stage].name, survival.tool_materials(tc_stage)]) if tc_stage < Survival.TOOL_CRAFT_STEPS.size() else "Todas as ferramentas de sobrevivência construídas!"
	var comp_known := 0
	for ck: String in Survival.COMPENDIUM:
		if s.book.has(ck): comp_known += 1
	var days_lived := Weather.day_index(s.time) + 1
	var days_str := "1 dia vivido" if days_lived == 1 else "%d dias vividos" % days_lived
	var utensils_owned := int(s.get("unlocked_utensils", []).size())
	var utensils_total := int(survival.utensil_defs().size())
	journey_summary.text = (
		"Calendário: %s · %s · Dia %02d (Ano %d · %s)\n" % [season, mname, sday, Weather.year_number(s.time), days_str] +
		"Fase atual: %s\n%s\n" % [survival.life_stage_name(), survival.next_life_milestone_note()] +
		"Ferramentas: %d / %d  ·  Utensílios: %d / %d\n%s\n" % [s.get("unlocked_tools", [0]).size(), TOOL_NAMES.size(), utensils_owned, utensils_total, next_tool_txt] +
		"Saberes registrados no Livro: %d / %d\n" % [comp_known, Survival.COMPENDIUM.size()] +
		"Caça: Nv. %d (XP %d)  ·  Pesca: Nv. %d (XP %d)\nCulinária: Nv. %d (XP %d)\n" % [survival.hunt_level(), int(s.hunt_xp), survival.fish_level(), int(s.fish_xp), survival.cook_level(), int(s.get("cook_xp", 0))] +
		survival.seasonal_ecology_note() + "\n" +
		"Evento de hoje: %s — %s" % [str(dev.name), str(dev.desc)]
	)
	var sh_st := int(s.shelter_stage)
	var next_sh := ("Próxima etapa: %s (%d/%d materiais na bancada da casa)" % [Survival.SHELTER_STAGES[sh_st + 1], int(s.shelter_progress), Survival.SHELTER_COSTS[sh_st]]) if sh_st < Survival.SHELTER_COSTS.size() else "Morada Amazônica totalmente concluída!"
	var built_cnt := int(s.get("placed_stations", []).size())
	var total_st := int(survival.station_defs().size())
	shelter_summary.text = (
		"Estado do Abrigo: %s\nEstações construídas: %d / %d\n%s" % [Survival.SHELTER_STAGES[sh_st], built_cnt, total_st, next_sh]
	)
	if tabs.current_tab == 2:
		_refresh_missions(survival)
	elif tabs.current_tab == 3:
		quest_pin_btn.visible = false
		_show_controls_note()
	else:
		if quest_pin_btn: quest_pin_btn.visible = false

func _build_toast_banner() -> void:
	toast_panel = PanelContainer.new()
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = Color("#20170f", 0.94)
	t_sb.border_color = Color("#e0b254")
	t_sb.set_border_width_all(2)
	t_sb.set_corner_radius_all(9)
	t_sb.content_margin_left = 14
	t_sb.content_margin_right = 16
	t_sb.content_margin_top = 8
	t_sb.content_margin_bottom = 8
	t_sb.shadow_color = Color(0.03, 0.02, 0.01, 0.55)
	t_sb.shadow_size = 6
	toast_panel.add_theme_stylebox_override("panel", t_sb)
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.offset_top = 56
	toast_panel.custom_minimum_size = Vector2(360, 56)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	base.add_child(toast_panel)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_child(hbox)
	toast_icon.custom_minimum_size = Vector2(36, 36)
	toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	toast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(toast_icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(col)
	toast_kicker = label(col, "", 11, Color("#e8c36b"), true)
	toast_title = label(col, "", 16, Color("#fff5d6"), true)
	toast_sub = label(col, "", 12, Color("#d4e2bd"))

func queue_toast(info_dict: Dictionary) -> void:
	toast_queue.append(info_dict)
	if not toast_busy:
		_show_next_toast()

func _show_next_toast() -> void:
	if toast_queue.is_empty():
		toast_busy = false
		toast_panel.visible = false
		return
	if DisplayServer.get_name() == "headless":
		toast_queue.clear()
		toast_busy = false
		toast_panel.visible = false
		return
	toast_busy = true
	var entry: Dictionary = toast_queue.pop_front()
	var is_ach := str(entry.get("kind", "")) == "achievement"
	toast_kicker.text = "✦ CONQUISTA DESBLOQUEADA" if is_ach else "◆ MISSÃO CONCLUÍDA"
	toast_title.text = str(entry.get("title", ""))
	toast_sub.text = str(entry.get("subtitle", ""))
	toast_sub.visible = not toast_sub.text.is_empty()
	var ico_k := str(entry.get("icon", "home_diary"))
	toast_icon.texture = art.textures.get(ico_k, art.textures.get("tacaca_bowl"))
	toast_panel.modulate.a = 0.0
	toast_panel.offset_top = 44
	toast_panel.visible = true
	var tw := toast_panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(toast_panel, "modulate:a", 1.0, 0.22)
	tw.tween_property(toast_panel, "offset_top", 58.0, 0.22)
	tw.chain().tween_interval(2.2)
	tw.chain().tween_property(toast_panel, "modulate:a", 0.0, 0.10)
	tw.finished.connect(func() -> void:
		toast_panel.visible = false
		_show_next_toast())

func _refresh_missions(survival: RefCounted) -> void:
	var s: Dictionary = survival.state
	var d_ord: Dictionary = survival.daily_order()
	if village_order_label:
		var ord_st := "Concluída ✓" if bool(d_ord.done) else "Em aberto"
		village_order_label.text = "Aldeia · Respeito Nv. %d\nEncomenda do Dia: %s pede %s (%s)" % [survival.village_trust_level(), str(d_ord.npc_name), str(d_ord.item), ord_st]
	var sig := "%s|%d|%d|%s|%s|%d|%d|%d|%d|%d" % [
		mission_sub_mode,
		s.get("quests_completed", []).size(),
		s.get("achievements", []).size(),
		str(s.get("active_quest", "")),
		selected_quest_id,
		int(s.shelter_stage),
		int(s.book.size()),
		int(s.get("cooked_dishes", []).size()),
		int(s.get("village_trust", 0)),
		int(s.get("daily_order_done_day", -1))
	]
	if sig != _last_missions_sig:
		_last_missions_sig = sig
		var q_done := int(s.get("quests_completed", []).size())
		var a_done := int(s.get("achievements", []).size())
		missions_btn.text = ("◆ Missões (%d/%d)" if mission_sub_mode == "quests" else "Missões (%d/%d)") % [q_done, Survival.QUESTS.size()]
		achievements_btn.text = ("✦ Conquistas (%d/%d)" if mission_sub_mode == "achievements" else "Conquistas (%d/%d)") % [a_done, Survival.ACHIEVEMENTS.size()]
		var sub_act := _inv_slot_style(Color("#47321d"), Color("#d4ad64"), 2)
		var sub_idle := _inv_slot_style(Color("#d8c29a"), Color("#8e6c3f"), 1)
		for st_nm in ["normal", "hover", "pressed"]:
			missions_btn.add_theme_stylebox_override(st_nm, sub_act if mission_sub_mode == "quests" else sub_idle)
			achievements_btn.add_theme_stylebox_override(st_nm, sub_act if mission_sub_mode == "achievements" else sub_idle)
		missions_btn.add_theme_color_override("font_color", CREAM if mission_sub_mode == "quests" else INK)
		achievements_btn.add_theme_color_override("font_color", CREAM if mission_sub_mode == "achievements" else INK)
		for ch in mission_rows.get_children():
			mission_rows.remove_child(ch)
			ch.queue_free()
		if mission_sub_mode == "quests":
			var aq := str(s.get("active_quest", ""))
			for q: Dictionary in Survival.QUESTS:
				var qid := str(q.id)
				var qp: Dictionary = survival.quest_progress(qid)
				var done := bool(qp.get("done", false))
				var badge := "✓ " if done else ("◆ " if qid == aq else "○ ")
				var prog_txt := "Concluída" if done else ("%d/%d" % [int(qp.cur), int(qp.max)])
				var b := button(mission_rows, "%s%s  [%s]" % [badge, str(q.title), prog_txt], func() -> void:
					selected_quest_id = qid
					_last_missions_sig = ""
					_refresh_missions(survival))
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.add_theme_font_size_override("font_size", 14)
				if qid == selected_quest_id:
					b.add_theme_color_override("font_color", Color("#8a391b"))
		else:
			for a: Dictionary in Survival.ACHIEVEMENTS:
				var aid := str(a.id)
				var ap: Dictionary = survival.achievement_progress(aid)
				var done := bool(ap.get("done", false))
				var badge := "✦ " if done else "○ "
				var prog_txt := "Desbloqueada" if done else ("%d/%d" % [int(ap.cur), int(ap.max)])
				var b := button(mission_rows, "%s%s  [%s]" % [badge, str(a.title), prog_txt], func() -> void:
					selected_ach_id = aid
					_last_missions_sig = ""
					_refresh_missions(survival))
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.add_theme_font_size_override("font_size", 14)
				if aid == selected_ach_id:
					b.add_theme_color_override("font_color", Color("#8a391b"))
		style_notebook_node(mission_rows)
	_show_mission_detail(survival)

func _show_mission_detail(survival: RefCounted) -> void:
	recipe_note.add_theme_color_override("font_color", INK)
	if mission_sub_mode == "quests":
		var qd: Dictionary = survival.quest_def(selected_quest_id)
		if qd.is_empty():
			qd = survival.current_active_quest()
			if qd.is_empty() and not Survival.QUESTS.is_empty():
				qd = Survival.QUESTS[0]
			selected_quest_id = str(qd.get("id", ""))
		if qd.is_empty():
			quest_pin_btn.visible = false
			return
		var qp: Dictionary = survival.quest_progress(str(qd.id))
		var done := bool(qp.get("done", false))
		var aq := str(survival.state.get("active_quest", ""))
		spread_art.texture = art.textures.get(str(qd.get("icon", "home_diary")), art.textures["home_diary"])
		spread_caption.text = str(qd.title)
		var track_lbl := ("Missão da Aldeia · %s" % str(qd.npc)) if str(qd.track) == "village" else "Jornada Principal"
		recipe_note.text = (
			"%s\n\n%s\n\nProgresso: %d / %d (%s)\nRecompensa: %s" % [
				track_lbl,
				str(qd.desc),
				int(qp.cur),
				int(qp.max),
				"Concluída ✓" if done else ("Ativa no HUD ◆" if str(qd.id) == aq else "Em aberto"),
				str(qd.get("reward_label", ""))
			]
		)
		quest_pin_btn.visible = not done and str(qd.id) != aq
	else:
		var ad: Dictionary = survival.achievement_def(selected_ach_id)
		if ad.is_empty() and not Survival.ACHIEVEMENTS.is_empty():
			ad = Survival.ACHIEVEMENTS[0]
			selected_ach_id = str(ad.id)
		if ad.is_empty():
			quest_pin_btn.visible = false
			return
		var ap: Dictionary = survival.achievement_progress(str(ad.id))
		var done := bool(ap.get("done", false))
		spread_art.texture = art.textures.get(str(ad.get("icon", "tacaca_bowl")), art.textures["tacaca_bowl"])
		spread_caption.text = str(ad.title)
		recipe_note.text = (
			"Categoria: %s\n\n%s\n\nEstado: %s (%d / %d)" % [
				str(ad.category),
				str(ad.desc),
				"Desbloqueada ✦" if done else "Bloqueada",
				int(ap.cur),
				int(ap.max)
			]
		)
		quest_pin_btn.visible = false

func _show_controls_note() -> void:
	recipe_note.add_theme_color_override("font_color", Color("#1b1007"))
	recipe_note.add_theme_font_size_override("font_size", 13)
	recipe_note.text = (
		"CONTROLES\n" +
		"WASD / Setas · Andar\n" +
		"Shift · Correr / Fugir\n" +
		"B · Oficina (fogueira, estações e ferramentas)\n" +
		"E / F / Espaço · Interagir, coletar e rede\n" +
		"J · Livro da Floresta  |  Esc · Menu\n" +
		"R · Usar item na barra de atalhos\n" +
		"I / Tab · Abrir Mochila\n" +
		"Roda do mouse · Alternar ferramentas"
	)

func net_status(message: String, in_session: bool) -> void:
	pin.visible = not in_session
	chat_box.visible = in_session
	if not in_session: chat_lines.text = ""
	info.text = message
	host_button.visible = not in_session
	join_button.visible = not in_session
	address.visible = not in_session
	leave_button.visible = in_session

func swap_bar_positions(source: int, target_slot: int) -> void:
	var first := slot_order.find(source)
	var second := slot_order.find(target_slot)
	if first < 0 or second < 0: return
	slot_order[first] = target_slot
	slot_order[second] = source
	for i in range(slot_order.size()):
		var logical := int(slot_order[i])
		var btn := hotbar_slots[logical]
		btn.get_parent().move_child(btn, i)
		hotbar_nums[logical].text = str(i + 1)
	bar_reordered.emit()

func equip_tool(index: int) -> void:
	tool_id = index if TOOL_NAMES.has(index) else 0

func build_wheel_feedback() -> void:
	base.add_child(wheel_panel)
	wheel_panel.size = Vector2(240, 62)
	wheel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 5 slots centrados acima da cabeça — SOMENTE ÍCONES (sem texto, sem barra fixa)
	var sizes := [32, 40, 54, 40, 32]
	for i in range(5):
		var is_center := i == 2
		var fr := PanelContainer.new()
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.size = Vector2.ONE * sizes[i]
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#1e2e1d", 0.94 if is_center else 0.88)
		sb.border_color = Color("#f0c869") if is_center else Color("#9c7c4a", 0.90)
		sb.set_border_width_all(2 if is_center else 1)
		sb.set_corner_radius_all(int(sizes[i] / 2))
		sb.set_content_margin_all(5 if is_center else 4)
		sb.shadow_color = Color(0.05, 0.04, 0.02, 0.45)
		sb.shadow_size = 3 if is_center else 1
		fr.add_theme_stylebox_override("panel", sb)
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.add_child(holder)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(icon)
		var cnt := Label.new()
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cnt.add_theme_font_size_override("font_size", 11 if is_center else 10)
		cnt.add_theme_color_override("font_color", Color("#fff2c2"))
		cnt.add_theme_color_override("font_outline_color", Color("#1b130a"))
		cnt.add_theme_constant_override("outline_size", 3)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		cnt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(cnt)
		wheel_panel.add_child(fr)
		wheel_frames.append(fr)
		wheel_icons.append(icon)
		wheel_counts.append(cnt)
	wheel_panel.hide()

func ordered_carousel(survival: RefCounted, peer_id: int) -> Array[Dictionary]:
	var entries: Array[Dictionary] = survival.carousel_entries(peer_id)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var left := int(a.get("tool_id", 5 + int(a.get("usable_idx", 0))))
		var right := int(b.get("tool_id", 5 + int(b.get("usable_idx", 0))))
		return slot_order.find(left) < slot_order.find(right))
	return entries

func cycle_tool(direction: int, actor: Node2D, survival: RefCounted = null, peer_id: int = 1) -> void:
	if survival == null:
		var tools := TOOL_NAMES.keys()
		equip_tool(tools[posmod(tools.find(tool_id) + direction, tools.size())])
		show_tool_wheel(direction, actor, survival, peer_id)
		return
	var entries: Array[Dictionary] = ordered_carousel(survival, peer_id)
	if entries.size() <= 1:
		equip_tool(0)
		inventory_select_requested.emit(-1)
		show_tool_wheel(0, actor, survival, peer_id)
		return
	var cur := _find_carousel_index(entries, survival, peer_id)
	carousel_idx = posmod(cur + direction, entries.size())
	var chosen: Dictionary = entries[carousel_idx]
	if chosen.kind == "tool":
		equip_tool(int(chosen.tool_id))
		inventory_select_requested.emit(-1)
	else:
		equip_tool(0)
		usable_select_requested.emit(int(chosen.usable_idx))
	show_tool_wheel(direction, actor, survival, peer_id)

func _find_carousel_index(entries: Array[Dictionary], survival: RefCounted, peer_id: int) -> int:
	var active_u: int = int(survival.active_usable_of(peer_id))
	if tool_id == 0 and active_u >= 0:
		for i in range(entries.size()):
			if entries[i].kind == "usable" and int(entries[i].usable_idx) == active_u:
				return i
	for i in range(entries.size()):
		if entries[i].kind == "tool" and int(entries[i].tool_id) == tool_id:
			return i
	return 0

func show_tool_wheel(direction: int, actor: Node2D, survival: RefCounted = null, peer_id: int = 1) -> void:
	wheel_actor = actor
	if wheel_motion: wheel_motion.kill()
	wheel_panel.modulate.a = 1.0
	wheel_panel.show()
	update_wheel_position()
	var entries: Array[Dictionary] = ordered_carousel(survival, peer_id) if survival != null else []
	if entries.is_empty():
		for ti: int in TOOL_NAMES:
			entries.append({"kind": "tool", "tool_id": ti, "icon": TOOL_ICONS[ti], "count": 0, "special": false})
	var cur := _find_carousel_index(entries, survival, peer_id) if survival != null else TOOL_NAMES.keys().find(tool_id)
	var offsets := [-88.0, -48.0, 0.0, 48.0, 88.0]
	var alphas := [0.40, 0.78, 1.0, 0.78, 0.40]
	var y_arc := [6.0, 2.0, 0.0, 2.0, 6.0]
	wheel_motion = create_tween().set_parallel(true)
	for i in range(wheel_frames.size()):
		var rel := i - 2
		var fr := wheel_frames[i]
		var icon := wheel_icons[i]
		var cnt_lbl := wheel_counts[i]
		var show_slot: bool = (i == 2) or (entries.size() >= 2 and absi(rel) == 1) or (entries.size() >= 4)
		fr.visible = show_slot
		if not show_slot: continue
		var e: Dictionary = entries[posmod(cur + rel, entries.size())]
		var tex: Texture2D = art.textures.get(str(e.icon), art.textures["hud_leaf"])
		icon.texture = tex
		cnt_lbl.text = str(int(e.count)) if int(e.count) > 1 else ""
		fr.modulate = Color(1, 1, 1, alphas[i])
		var target_pos := Vector2(120.0 + offsets[i], 31.0 + y_arc[i]) - fr.size * 0.5
		fr.position = target_pos + Vector2(direction * 18.0, 0.0)
		wheel_motion.tween_property(fr, "position", target_pos, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wheel_motion.chain().tween_interval(1.35)
	wheel_motion.chain().tween_property(wheel_panel, "modulate:a", 0.0, 0.24)
	wheel_motion.chain().tween_callback(wheel_panel.hide)

func _process(_delta: float) -> void:
	if wheel_panel.visible:
		update_wheel_position()

func update_wheel_position() -> void:
	if not is_instance_valid(wheel_actor) or page.visible or dialogue.visible or cover.visible or storage_page.visible or (inventory_page and inventory_page.visible) or (avatar_picker and avatar_picker.visible):
		wheel_panel.hide()
		return
	var head := wheel_actor.get_global_transform_with_canvas() * Vector2(0, -88)
	wheel_panel.position = head - Vector2(wheel_panel.size.x * 0.5, wheel_panel.size.y + 2.0)

func build_storage(binding: StyleBoxTexture) -> void:
	storage_page = panel(base)
	storage_page.add_theme_stylebox_override("panel", binding)
	storage_page.custom_minimum_size = Vector2(1040, 525)
	storage_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	storage_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	storage_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 52)
	storage_page.add_child(spread)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)
	label(left, "Baú do Abrigo", 32, Color("#54311c"), true)
	label(left, "Guarde lenha, ervas medicinais, frutos e alimentos preparados para o grupo sobreviver às chuvas e noites na mata.", 16).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storage_count_label = label(left, "", 16)
	button(left, "Voltar à floresta   [Esc]", close_storage)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)
	label(right, "Recursos guardados", 24, Color("#54311c"), true)
	storage_empty_label = label(right, "O baú do abrigo está vazio.", 16)
	storage_grid = GridContainer.new()
	storage_grid.columns = 2
	storage_grid.add_theme_constant_override("h_separation", 10)
	storage_grid.add_theme_constant_override("v_separation", 6)
	right.add_child(storage_grid)
	style_notebook_node(storage_page)
	storage_page.hide()

func open_storage(survival: RefCounted, me: int) -> void:
	dialogue.hide()
	refresh_storage(survival, me)
	storage_page.show()

func close_storage() -> void:
	storage_page.hide()
	base.get_viewport().gui_release_focus()

func refresh_storage(survival: RefCounted, me: int) -> void:
	var item: String = survival.hands.get(me, "")
	storage_count_label.text = "Total guardado: %d itens" % survival.state.storage.size()
	for child in storage_grid.get_children():
		storage_grid.remove_child(child)
		child.queue_free()
	var counts := {}
	var order: Array[String] = []
	for entry: String in survival.state.storage:
		if not counts.has(entry):
			counts[entry] = 0
			order.append(entry)
		counts[entry] = int(counts[entry]) + 1
	storage_empty_label.visible = order.is_empty()
	var special_map: Dictionary = survival.state.get("special_storage", {})
	for entry: String in order:
		var sp_cnt := int(special_map.get(entry, 0))
		var lbl := "%s  ×%d%s" % [entry, int(counts[entry]), (" (%d★)" % sp_cnt) if sp_cnt > 0 else ""]
		var card := button(storage_grid, lbl, func() -> void:
			storage_take_requested.emit(entry)
			close_storage())
		card.custom_minimum_size = Vector2(182, 36)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		card.icon = art.textures.get(Survival.item_icon(entry, "tacaca_bowl"))
		card.add_theme_constant_override("icon_max_width", 26)
		card.disabled = not survival.has_space_for(me, entry)
	style_notebook_node(storage_grid)

func show_recipe(index: int) -> void:
	if recipe_index.is_empty():
		for d_btn: Button in dishes:
			d_btn.visible = false
		page_text.text = "0 / 0"
		back_page.disabled = true
		next_page.disabled = true
		spread_caption.text = ""
		recipe_note.text = "Nenhuma receita nesta categoria."
		return
	current_recipe = clampi(index, 0, recipe_index.size() - 1)
	var leaf := current_recipe / RECIPES_PER_PAGE
	for i in range(dishes.size()):
		var n := leaf * RECIPES_PER_PAGE + i
		dishes[i].visible = n < recipe_index.size()
		if dishes[i].visible:
			dishes[i].text = recipe_index[n]
			dishes[i].icon = art.textures.get(Survival.item_icon(recipe_index[n], "tacaca_bowl"))
			dishes[i].add_theme_color_override("font_color", Color("#8a391b") if n == current_recipe else INK)
	page_text.text = "%d / %d" % [leaf + 1, ceili(recipe_index.size() / float(RECIPES_PER_PAGE))]
	back_page.disabled = leaf == 0
	next_page.disabled = (leaf + 1) * RECIPES_PER_PAGE >= recipe_index.size()
	var product := recipe_index[current_recipe]
	spread_art.texture = art.textures.get(Survival.item_icon(product, "tacaca_bowl"))
	spread_caption.text = product
	recipe_note.text = "\n".join(recipe_steps(product))

func recipe_steps(product: String, seen: Dictionary = {}, is_root: bool = true) -> PackedStringArray:
	var lines := PackedStringArray()
	if seen.has(product):
		return lines
	seen[product] = true
	var variants: Array = method_variants.get(product, [methods[product]] if methods.has(product) else [])
	for entry: Array in variants:
		for ingredient: String in entry[1]:
			if seen.has(ingredient): continue
			var sub_lines := recipe_steps(ingredient, seen, false)
			for sl in sub_lines:
				if " · " in sl and " → " in sl and sl not in lines:
					lines.append(sl)
		lines.append("%s · %s → %s" % [entry[0], " + ".join(entry[1]), product])
	if is_root:
		var cs: Dictionary = _last_survival_ref.culinary_dish_stats(product) if _last_survival_ref != null else {}
		if Survival.REMEDIES.has(product):
			lines.append("Uso medicinal: pressione [R] com o item na barra de itens usáveis.")
		elif not cs.is_empty():
			var th := int(cs.get("thirst", 0))
			var w_tag := (" · +%d Água" % th) if th > 0 else ""
			lines.append("Nutrição +%d · Vigor +%d · Saúde +%d%s" % [int(cs.get("hunger", 0)), int(cs.get("stamina", 0)), int(cs.get("hp", 0)), w_tag])
		elif Survival.MEAL_VALUES.has(product):
			var mv: Array = Survival.MEAL_VALUES[product]
			var hydrating := product in ["Tigela de açaí", "Tucupi cozido", "Caldo de peixe", "Caldo de piranha", "Tacacá", "Caldo de caruru", "Peixe no tucupi", "Suco de cupuaçu"]
			lines.append("Nutrição +%d · Vigor +%d · Saúde +%d%s" % [mv[0], mv[1], mv[2], " · +15 Água" if hydrating else ""])
	return lines

func _style_book_actions(actions: HBoxContainer) -> void:
	var norm := _inv_slot_style(Color("#4a3520"), Color("#9c7844"), 2)
	for side in [SIDE_LEFT, SIDE_RIGHT]: norm.set_content_margin(side, 14)
	for side in [SIDE_TOP, SIDE_BOTTOM]: norm.set_content_margin(side, 6)
	var hov := _inv_slot_style(Color("#63482b"), Color("#d4ad64"), 2)
	for side in [SIDE_LEFT, SIDE_RIGHT]: hov.set_content_margin(side, 14)
	for side in [SIDE_TOP, SIDE_BOTTOM]: hov.set_content_margin(side, 6)
	for entry in actions.get_children():
		if not entry is Button: continue
		var b := entry as Button
		b.add_theme_stylebox_override("normal", norm)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("pressed", hov)
		b.add_theme_stylebox_override("focus", hov)
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(st, Color("#f5e6c4"))

func style_notebook_node(container: Node) -> void:
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_RIGHT]: paper.set_content_margin(side, 6)
	for side in [SIDE_TOP, SIDE_BOTTOM]: paper.set_content_margin(side, 5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#8a4a27")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		underline.set_content_margin(side, paper.get_content_margin(side))
	for entry in container.find_children("*", "Button", true, false):
		var link := entry as Button
		link.add_theme_font_override("font", face)
		for st in ["normal", "disabled"]: link.add_theme_stylebox_override(st, paper)
		for st in ["focus", "hover", "pressed", "hover_pressed"]: link.add_theme_stylebox_override(st, underline)
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			link.add_theme_color_override(st, INK)
		link.add_theme_color_override("font_disabled_color", Color("#716048"))

func style_notebook() -> void:
	style_notebook_node(page)
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_RIGHT]: paper.set_content_margin(side, 6)
	for side in [SIDE_TOP, SIDE_BOTTOM]: paper.set_content_margin(side, 5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#8a4a27")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		underline.set_content_margin(side, paper.get_content_margin(side))
	for group in [tabs, sections]:
		group.add_theme_font_override("font", face)
		group.add_theme_font_size_override("font_size", 14)
		for st in ["tab_selected", "tab_hovered", "tab_focus"]: group.add_theme_stylebox_override(st, underline)
		group.add_theme_stylebox_override("tab_unselected", paper)
		for st in ["font_selected_color", "font_unselected_color", "font_hovered_color"]:
			group.add_theme_color_override(st, INK)

func book_leaf(spread: HBoxContainer) -> ScrollContainer:
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.custom_minimum_size.y = 405
	pad.add_theme_constant_override("margin_right", 16)
	spread.add_child(pad)
	var leaf := ScrollContainer.new()
	leaf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_child(leaf)
	return leaf

func build_dialogue() -> void:
	dialogue = panel(base)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.offset_bottom = -20
	dialogue.custom_minimum_size = Vector2(760, 168)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	dialogue.add_child(hbox)

	# Moldura clássica de retrato RPG à esquerda
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(134, 134)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color("#241b13")
	frame_sb.border_color = Color("#c89f5d")
	frame_sb.set_border_width_all(3)
	frame_sb.set_corner_radius_all(8)
	frame_sb.set_content_margin_all(5)
	frame_sb.shadow_color = Color(0.08, 0.05, 0.02, 0.35)
	frame_sb.shadow_size = 3
	frame.add_theme_stylebox_override("panel", frame_sb)
	hbox.add_child(frame)

	portrait.custom_minimum_size = Vector2(122, 122)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(portrait)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	hbox.add_child(right)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 10)
	right.add_child(heading)
	speaker = label(heading, "", 22, Color("#6e2916"), true)
	speaker_role = label(heading, "", 14, Color("#6e5638"))
	speaker_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_role.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var close := button(heading, "×", close_dialogue)
	close.custom_minimum_size = Vector2(30, 28)
	close.tooltip_text = "Fechar conversa (Esc)"

	var divider := ColorRect.new()
	divider.custom_minimum_size.y = 2
	divider.color = Color("#b8955d", 0.72)
	right.add_child(divider)

	speech = label(right, "", 18, INK)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	speech.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var prompt_lbl := label(right, "[E / Espaço] Continuar  ·  [Esc] Fechar", 13, Color("#3d2614"), true)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	dialogue.hide()

func close_dialogue() -> void:
	dialogue.hide()
	base.get_viewport().gui_release_focus()

func show_dialogue(key: String, message: String) -> void:
	if not SPEAKERS.has(key): return
	var pkey := key + "_portrait"
	if art.textures.has(pkey):
		portrait.texture = art.textures[pkey]
	else:
		var sprite_map := {"healer": "healer", "elder": "cook", "hunter_npc": "gardener", "craftsman": "weaver"}
		var src_key: String = sprite_map.get(key, "healer")
		var original: AtlasTexture = art.textures[src_key]
		var head := AtlasTexture.new()
		head.atlas = original.atlas
		head.region = Rect2(original.region.position, Vector2(original.region.size.x, original.region.size.y * 0.34))
		head.filter_clip = true
		portrait.texture = head
	speaker.text = SPEAKERS[key]
	speaker_role.text = "·  " + str(SPEAKER_ROLES.get(key, "Morador da Aldeia"))
	speech.text = message.substr(message.find(" · ") + 3) if " · " in message else message
	news.text = ""
	dialogue.show()
	dialogue.move_to_front()

func _build_avatar_picker() -> void:
	avatar_picker = panel(base)
	avatar_picker.custom_minimum_size = Vector2(716, 344)
	avatar_picker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	avatar_picker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	avatar_picker.grow_vertical = Control.GROW_DIRECTION_BOTH

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	avatar_picker.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	var title := label(head, "Trocar Sobrevivente em Jogo", 24, Color("#54311c"), true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_b := button(head, "[Esc] Fechar", close_avatar_picker)
	close_b.add_theme_color_override("font_color", CREAM)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)

	picker_cards.clear()
	for i in range(NAMES.size()):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(158, 224)
		btn.focus_mode = Control.FOCUS_ALL
		var idx_copy := i
		btn.pressed.connect(func() -> void:
			show_avatar(idx_copy)
			settings_changed.emit()
			close_avatar_picker())
		row.add_child(btn)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8
		vb.offset_right = -8
		vb.offset_top = 8
		vb.offset_bottom = -8
		btn.add_child(vb)

		var pic := TextureRect.new()
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture = art.textures[PORTRAITS[i]]
		pic.custom_minimum_size = Vector2(82, 108)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(pic)

		var nm := label(vb, NAMES[i], 18, Color("#4e2c16"), true)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bio := label(vb, BIOS[i], 12, Color("#5a4630"))
		bio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bio.custom_minimum_size = Vector2(138, 42)
		bio.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		picker_cards.append(btn)

	avatar_picker.hide()

func toggle_avatar_picker() -> void:
	if page.visible or storage_page.visible or inventory_page.visible or dialogue.visible:
		return
	avatar_picker.visible = not avatar_picker.visible
	if avatar_picker.visible:
		show_avatar(avatar)
		avatar_picker.move_to_front()
		picker_cards[avatar].grab_focus()
	else:
		base.get_viewport().gui_release_focus()

func close_avatar_picker() -> void:
	if avatar_picker:
		avatar_picker.hide()
	base.get_viewport().gui_release_focus()

func _inv_slot_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(4)
	sb.shadow_color = Color(0.16, 0.10, 0.04, 0.16)
	sb.shadow_size = 2
	return sb

func build_inventory_page(binding: StyleBoxTexture) -> void:
	inventory_page = panel(base)
	inventory_page.add_theme_stylebox_override("panel", binding)
	inventory_page.custom_minimum_size = Vector2(1060, 500)
	inventory_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	inventory_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	inventory_page.grow_vertical = Control.GROW_DIRECTION_END
	inventory_page.offset_top = 34

	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 68)
	inventory_page.add_child(spread)

	# LEFT LEAF: 4x3 woven Amazonian backpack grid + 5 tool medallions
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)

	label(left, "Mochila da Floresta", 26, Color("#4e2c16"), true)
	inv_capacity_label = label(left, "Arraste itens para a barra de atalhos abaixo para utilizá-los.", 12, Color("#3a2412"))
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	left.add_child(cat_row)
	for cname: String in ["Todos", "Ingredientes", "Pratos", "Materiais"]:
		var cb := button(cat_row, cname, func() -> void:
			inv_category = cname
			if _last_inv_survival != null:
				refresh_inventory(_last_inv_survival, _last_inv_me))
		cb.custom_minimum_size = Vector2(92, 24)
		cb.add_theme_font_size_override("font_size", 12)
		inv_cat_buttons[cname] = cb
	inv_swap_hint = label(left, "", 13, Color("#1f5e2c"), true)
	inv_swap_hint.visible = false

	var inv_scroll := ScrollContainer.new()
	inv_scroll.custom_minimum_size = Vector2(420, 142)
	inv_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(inv_scroll)

	inv_grid = GridContainer.new()
	inv_grid.columns = 4
	inv_grid.add_theme_constant_override("h_separation", 10)
	inv_grid.add_theme_constant_override("v_separation", 10)
	inv_scroll.add_child(inv_grid)

	inv_slot_buttons.clear()
	inv_slot_icons.clear()
	inv_slot_counts.clear()
	inv_slot_stars.clear()
	_ensure_inv_slot_widgets(Survival.INV_SLOTS)

	label(left, "Ferramentas construídas", 16, Color("#4e2c16"), true)
	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 8)
	left.add_child(tool_row)
	inv_tool_buttons.clear()
	for ti: int in TOOL_NAMES:
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(73, 38)
		tb.expand_icon = true
		tb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.add_theme_constant_override("icon_max_width", 28)
		tb.icon = art.textures.get(TOOL_ICONS[ti])
		tb.tooltip_text = TOOL_NAMES[ti]
		var ti_copy := ti
		tb.pressed.connect(func() -> void:
			inventory_tool_requested.emit(ti_copy)
			close_inventory())
		tool_row.add_child(tb)
		inv_tool_buttons[ti] = tb

	inv_utensil_heading = label(left, "Utensílios de trabalho (0/7)", 16, Color("#4e2c16"), true)
	inv_utensil_grid = GridContainer.new()
	inv_utensil_grid.columns = 8
	inv_utensil_grid.add_theme_constant_override("h_separation", 4)
	inv_utensil_grid.add_theme_constant_override("v_separation", 4)
	left.add_child(inv_utensil_grid)
	inv_utensil_buttons.clear()

	# RIGHT LEAF: Botanical detail medallion + high-contrast notes + actions
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(124, 92)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", _inv_slot_style(Color("#f4e5c0", 0.92), Color("#9c7442"), 2))
	right.add_child(frame)
	inv_detail_art.custom_minimum_size = Vector2(96, 76)
	inv_detail_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inv_detail_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(inv_detail_art)

	inv_detail_name = label(right, "Mochila vazia", 21, Color("#3f220e"), true)
	inv_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_detail_cat = label(right, "Explore a floresta para coletar", 13, Color("#6e4c2a"), true)
	inv_detail_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_detail_desc = label(right, "", 14, Color("#1c1108"))
	inv_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inv_detail_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inv_detail_desc.custom_minimum_size = Vector2(340, 38)

	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.add_theme_constant_override("h_separation", 8)
	act_grid.add_theme_constant_override("v_separation", 6)
	act_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(act_grid)

	inv_btn_equip = button(act_grid, "Colocar nos atalhos", func() -> void:
		usable_assign_requested.emit(-1, inv_focused_slot))
	inv_btn_consume = button(act_grid, "Consumir", func() -> void:
		inventory_consume_requested.emit(inv_focused_slot))
	inv_btn_consume.visible = false
	inv_btn_move = button(act_grid, "Mover item", func() -> void:
		if inv_moving_from == inv_focused_slot:
			inv_moving_from = -1
		else:
			inv_moving_from = inv_focused_slot
		_update_inv_swap_banner())
	inv_btn_drop = button(act_grid, "Descartar 1", func() -> void:
		inv_moving_from = -1
		inventory_drop_requested.emit(inv_focused_slot))
	var sort_btn := button(act_grid, "Organizar (agrupar)", func() -> void:
		inv_moving_from = -1
		inventory_sort_requested.emit())
	for ab in [inv_btn_equip, inv_btn_consume, inv_btn_move, inv_btn_drop, sort_btn]:
		ab.custom_minimum_size = Vector2(166, 30)
		ab.add_theme_color_override("font_color", CREAM)

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 10)
	right.add_child(util_row)
	var close_btn := button(util_row, "Fechar  [I]", close_inventory)
	close_btn.custom_minimum_size = Vector2(340, 32)
	close_btn.add_theme_color_override("font_color", CREAM)

	inventory_page.hide()

var _last_inv_survival: RefCounted
var _last_inv_me := 1

func _on_inv_slot_clicked(idx: int) -> void:
	inv_focused_utensil = ""
	if inv_moving_from >= 0:
		var src := inv_moving_from
		inv_moving_from = -1
		inv_focused_slot = idx
		if src != idx:
			inventory_swap_requested.emit(src, idx)
		elif _last_inv_survival != null:
			refresh_inventory(_last_inv_survival, _last_inv_me)
		return
	inv_focused_slot = idx
	if _last_inv_survival != null:
		refresh_inventory(_last_inv_survival, _last_inv_me)

func _ensure_inv_utensil_widgets(survival: RefCounted) -> void:
	if not inv_utensil_grid or not inv_utensil_buttons.is_empty():
		return
	for ud: Dictionary in survival.utensil_defs():
		var uid := str(ud.get("id", ""))
		if uid.is_empty():
			continue
		var ub := Button.new()
		ub.custom_minimum_size = Vector2(46, 38)
		ub.focus_mode = Control.FOCUS_ALL
		ub.expand_icon = true
		ub.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ub.add_theme_constant_override("icon_max_width", 26)
		ub.icon = art.textures.get(str(ud.get("icon", "utensil_bowl_spoon_icon")), art.textures.get("utensil_bowl_spoon_icon"))
		ub.tooltip_text = str(ud.get("name", uid))
		var uid_copy := uid
		ub.pressed.connect(func() -> void:
			inv_focused_utensil = uid_copy
			inv_moving_from = -1
			if _last_inv_survival != null:
				refresh_inventory(_last_inv_survival, _last_inv_me))
		inv_utensil_grid.add_child(ub)
		inv_utensil_buttons[uid] = ub

func _update_inv_swap_banner() -> void:
	inv_swap_hint.visible = inv_moving_from >= 0
	if inv_moving_from >= 0:
		inv_swap_hint.text = "Clique em outro espaço da mochila para mover ou agrupar este item"
		inv_btn_move.text = "Cancelar mover"
	else:
		inv_btn_move.text = "Mover item"
	if _last_inv_survival != null:
		refresh_inventory(_last_inv_survival, _last_inv_me)

func open_inventory(survival: RefCounted, me: int) -> void:
	page.hide()
	dialogue.hide()
	if avatar_picker: avatar_picker.hide()
	storage_page.hide()
	wheel_panel.hide()
	inv_moving_from = -1
	inv_focused_utensil = ""
	var active: int = int(survival.selected_slot_of(me))
	if active >= 0:
		inv_focused_slot = active
	else:
		var inv: Array = survival.ensure_inventory(me)
		inv_focused_slot = 0
		for i in range(inv.size()):
			if int(inv[i].get("count", 0)) > 0:
				inv_focused_slot = i
				break
	refresh_inventory(survival, me)
	inventory_page.show()
	hotbar_panel.show()
	hotbar_panel.move_to_front()
	if inv_focused_slot < inv_slot_buttons.size() and inv_focused_slot >= 0 and inv_slot_buttons[inv_focused_slot].is_visible_in_tree():
		inv_slot_buttons[inv_focused_slot].grab_focus()

func close_inventory() -> void:
	inv_moving_from = -1
	if inventory_page:
		inventory_page.hide()
	base.get_viewport().gui_release_focus()

func _item_category(item: String) -> String:
	if Survival.REMEDIES.has(item): return "Remédio indígena"
	if item in Survival.MEALS or Survival.MEAL_VALUES.has(item) or (_last_inv_survival != null and not _last_inv_survival.culinary_dish_stats(item).is_empty()):
		return "Prato tradicional"
	if Survival.RAW_FOODS.has(item): return "Alimento natural"
	if item in Survival.HERBS: return "Erva medicinal"
	if item in Survival.FISH_SPECIES: return "Peixe do igarapé"
	return "Recurso natural"

func _ensure_inv_slot_widgets(count: int) -> void:
	while inv_slot_buttons.size() < count:
		var i := inv_slot_buttons.size()
		var slot_btn := DragSlotButton.new()
		slot_btn.custom_minimum_size = Vector2(92, 68)
		slot_btn.focus_mode = Control.FOCUS_ALL
		var idx_copy := i
		slot_btn.pressed.connect(func() -> void: _on_inv_slot_clicked(idx_copy))
		slot_btn.drag_getter = func(_pos: Vector2) -> Variant:
			if _last_inv_survival == null:
				return null
			var inv: Array = _last_inv_survival.ensure_inventory(_last_inv_me)
			if idx_copy < inv.size():
				var sl: Dictionary = inv[idx_copy]
				var nm := str(sl.get("item", ""))
				if int(sl.get("count", 0)) > 0 and nm != "":
					return {
						"kind": "inv",
						"slot": idx_copy,
						"preview_tex": art.textures.get(Survival.item_icon(nm))
					}
			return null
		slot_btn.drop_checker = func(data: Variant) -> bool:
			return data is Dictionary and (data.get("kind") == "inv" or (data.get("kind") == "bar" and int(data.slot) >= 5))
		slot_btn.drop_handler = func(data: Variant) -> void:
			if not data is Dictionary:
				return
			var k := str(data.get("kind", ""))
			if k == "inv":
				var src := int(data.get("slot", -1))
				if src >= 0 and src != idx_copy:
					inv_moving_from = -1
					inv_focused_slot = idx_copy
					inventory_swap_requested.emit(src, idx_copy)
			elif k == "bar":
				var from_u := int(data.slot) - 5
				if from_u >= 0:
					usable_clear_requested.emit(from_u)
		inv_grid.add_child(slot_btn)

		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_btn.add_child(inner)

		var ico := TextureRect.new()
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		ico.custom_minimum_size = Vector2(42, 42)
		ico.size = Vector2(42, 42)
		ico.position = Vector2(-21, -23)
		inner.add_child(ico)

		var cnt := Label.new()
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cnt.add_theme_font_size_override("font_size", 13)
		cnt.add_theme_color_override("font_color", Color("#241407"))
		cnt.add_theme_color_override("font_outline_color", Color("#f8ebcb"))
		cnt.add_theme_constant_override("outline_size", 3)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		cnt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cnt.offset_right = -5
		cnt.offset_bottom = -2
		inner.add_child(cnt)

		var star := Label.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.add_theme_font_size_override("font_size", 12)
		star.add_theme_color_override("font_color", Color("#c78614"))
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		star.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		star.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		star.offset_right = -5
		star.offset_top = 2
		inner.add_child(star)

		inv_slot_buttons.append(slot_btn)
		inv_slot_icons.append(ico)
		inv_slot_counts.append(cnt)
		inv_slot_stars.append(star)

func _inv_matches_cat(survival: RefCounted, nm: String, cat: String) -> bool:
	if cat == "Todos" or nm == "":
		return true
	var is_dish: bool = Survival.MEAL_VALUES.has(nm) or not survival.culinary_dish_stats(nm).is_empty() or Survival.REMEDIES.has(nm)
	if cat == "Pratos":
		return is_dish
	var is_mat := nm in ["Lenha", "Argila", "Material de abrigo", "Resina de breu", "Cipó", "Pedra", "Palha de milho", "Barbante vegetal"]
	if cat == "Materiais":
		return is_mat
	return (not is_dish) and (not is_mat)

func refresh_inventory(survival: RefCounted, me: int) -> void:
	_last_inv_survival = survival
	_last_inv_me = me
	var inv: Array = survival.ensure_inventory(me)
	_ensure_inv_slot_widgets(inv.size())
	for cname: String in inv_cat_buttons:
		var cb: Button = inv_cat_buttons[cname]
		var act_c := cname == inv_category
		cb.add_theme_color_override("font_color", Color("#ffe082") if act_c else CREAM)
	var active_slot: int = int(survival.selected_slot_of(me))
	var used := 0
	var total_items := 0
	for i in range(inv_slot_buttons.size()):
		var btn := inv_slot_buttons[i]
		if i >= inv.size():
			btn.visible = false
			continue
		var sl: Dictionary = inv[i]
		var cnt := int(sl.get("count", 0))
		var nm := str(sl.get("item", ""))
		var sp := bool(sl.get("special", false))
		var occupied := cnt > 0 and nm != ""
		if occupied:
			used += 1
			total_items += cnt
		btn.visible = (not occupied and inv_category == "Todos") or (occupied and _inv_matches_cat(survival, nm, inv_category))
		var ico := inv_slot_icons[i]
		var clbl := inv_slot_counts[i]
		var slbl := inv_slot_stars[i]
		if occupied:
			ico.texture = art.textures.get(Survival.item_icon(nm))
			ico.visible = true
			clbl.text = "×%d" % cnt
			slbl.text = ("★%d" % Survival.star_count(sl) if Survival.star_count(sl) < cnt else "★") if sp else ""
			btn.tooltip_text = "%s (×%d)" % [nm, cnt]
		else:
			ico.visible = false
			clbl.text = ""
			slbl.text = ""
			btn.tooltip_text = "Espaço vazio"
		var bg := Color("#f7ebd0") if occupied else Color("#e4cfa2", 0.62)
		var border := Color("#8f6a3f")
		var bw := 2
		if i == inv_moving_from:
			bg = Color("#d9efd6")
			border = Color("#256934")
			bw = 3
		elif i == inv_focused_slot:
			bg = Color("#fff4cf")
			border = Color("#c88d1e")
			bw = 3
		elif i == active_slot and tool_id == 0:
			border = Color("#a87018")
			bw = 2
		var sb := _inv_slot_style(bg, border, bw)
		for st_name in ["normal", "hover", "pressed"]:
			btn.add_theme_stylebox_override(st_name, sb)

	inv_capacity_label.text = "Itens: %d (%d tipos) · Arraste para a barra de atalhos abaixo" % [total_items, used]
	inv_swap_hint.visible = inv_moving_from >= 0

	for ti: int in inv_tool_buttons:
		var tb := inv_tool_buttons[ti]
		var unlocked: bool = bool(survival.has_tool(ti))
		tb.disabled = not unlocked
		var tbg := Color("#fff0c4") if (unlocked and ti == tool_id) else (Color("#f3e2bc") if unlocked else Color("#d8c6a0", 0.45))
		var tbd := Color("#c88d1e") if (unlocked and ti == tool_id) else (Color("#8a6539") if unlocked else Color("#9a8564", 0.5))
		var tsb := _inv_slot_style(tbg, tbd, 3 if (unlocked and ti == tool_id) else 1)
		for st_name in ["normal", "hover", "pressed", "disabled"]:
			tb.add_theme_stylebox_override(st_name, tsb)
		tb.modulate = Color.WHITE if unlocked else Color(0.55, 0.50, 0.42, 0.55)

	_ensure_inv_utensil_widgets(survival)
	var udefs: Array = survival.utensil_defs()
	var built_u := 0
	var focused_udef: Dictionary = {}
	for ud: Dictionary in udefs:
		var uid := str(ud.get("id", ""))
		var owned_u: bool = survival.has_utensil(uid)
		if owned_u:
			built_u += 1
		if uid == inv_focused_utensil:
			focused_udef = ud
		if inv_utensil_buttons.has(uid):
			var ub: Button = inv_utensil_buttons[uid]
			var sel_u := uid == inv_focused_utensil
			var ubg := Color("#fff0c4") if sel_u else (Color("#eef6ea") if owned_u else Color("#d8c6a0", 0.45))
			var ubd := Color("#c88d1e") if sel_u else (Color("#497c46") if owned_u else Color("#9a8564", 0.5))
			var usb := _inv_slot_style(ubg, ubd, 3 if sel_u else (2 if owned_u else 1))
			for st_name in ["normal", "hover", "pressed", "disabled"]:
				ub.add_theme_stylebox_override(st_name, usb)
			ub.modulate = Color.WHITE if owned_u else Color(0.55, 0.50, 0.42, 0.50)
			ub.tooltip_text = "%s (%s)" % [str(ud.get("name", uid)), "Construído" if owned_u else "Não construído — faça na oficina"]
	if inv_utensil_heading:
		inv_utensil_heading.text = "Utensílios de trabalho (%d/%d)" % [built_u, udefs.size()]

	# Update right detail leaf
	if not focused_udef.is_empty():
		var uid_f := str(focused_udef.get("id", ""))
		var owned_f: bool = survival.has_utensil(uid_f)
		inv_detail_art.texture = art.textures.get(str(focused_udef.get("icon", "utensil_bowl_spoon_icon")), art.textures.get("utensil_bowl_spoon_icon"))
		inv_detail_name.text = str(focused_udef.get("name", uid_f))
		inv_detail_cat.text = "Utensílio de trabalho · Construído" if owned_f else "Utensílio de trabalho · Ainda não construído"
		var udesc := str(focused_udef.get("desc", ""))
		udesc += "\n\n✓ Disponível na oficina e nas estações culinárias." if owned_f else "\n\nConstrua na Criação [B] com os materiais indicados."
		inv_detail_desc.text = udesc
		inv_btn_equip.disabled = true
		inv_btn_move.disabled = true
		inv_btn_drop.disabled = true
		inv_btn_consume.visible = false
		return

	var fsl: Dictionary = inv[clampi(inv_focused_slot, 0, inv.size() - 1)]
	var fnm := str(fsl.get("item", ""))
	var fcnt := int(fsl.get("count", 0))
	var fsp := bool(fsl.get("special", false))
	var dstats: Dictionary = survival.culinary_dish_stats(fnm) if occupied_name(fnm, fcnt) else {}
	if fcnt > 0 and fnm != "":
		inv_detail_art.texture = art.textures.get(Survival.item_icon(fnm))
		inv_detail_name.text = fnm + (" ★" if fsp else "") + "  (×%d)" % fcnt
		inv_detail_cat.text = _item_category(fnm)
		var desc := "Recurso ou preparo tradicional brasileiro."
		if Survival.COMPENDIUM.has(fnm):
			var cpair: Array = Survival.COMPENDIUM[fnm]
			desc = "%s — %s" % [str(cpair[0]), str(cpair[1])]
		if not dstats.is_empty():
			desc += "\n\n+%d Nutrição · +%d Vigor · +%d Saúde" % [int(dstats.get("hunger", 35)), int(dstats.get("stamina", 24)), int(dstats.get("hp", 12))]
		elif Survival.MEAL_VALUES.has(fnm):
			var mv: Array = Survival.MEAL_VALUES[fnm]
			desc += "\n\n+%d Nutrição · +%d Vigor · +%d Saúde" % [int(mv[0]), int(mv[1]), int(mv[2])]
		elif Survival.RAW_FOODS.has(fnm):
			var rv: Array = Survival.RAW_FOODS[fnm]
			desc += "\n\n+%d Nutrição · +%d Vigor (pode comer cru com [R])" % [int(rv[0]), int(rv[1])]
		elif Survival.REMEDIES.has(fnm):
			var rem: Dictionary = Survival.REMEDIES[fnm]
			desc += "\n\n+%d Saúde · +%d Vigor" % [int(rem.get("heal", 0)), int(rem.get("stamina", 0))]
		inv_detail_desc.text = desc
		inv_detail_art.visible = true
		inv_btn_equip.disabled = false
		inv_btn_move.disabled = false
		inv_btn_drop.disabled = false
		inv_btn_equip.modulate.a = 1.0
		inv_btn_move.modulate.a = 1.0
		inv_btn_drop.modulate.a = 1.0
		inv_btn_consume.visible = not dstats.is_empty() or Survival.MEAL_VALUES.has(fnm) or Survival.RAW_FOODS.has(fnm) or Survival.REMEDIES.has(fnm)
	else:
		inv_detail_art.visible = false
		inv_detail_name.text = "Espaço livre"
		inv_detail_cat.text = "Mochila ilimitada"
		inv_detail_desc.text = "Colete frutos, lenha, ervas medicinais e ingredientes da floresta à vontade, sem limite de espaço."
		inv_btn_equip.disabled = true
		inv_btn_move.disabled = true
		inv_btn_drop.disabled = true
		inv_btn_equip.modulate.a = 0.52
		inv_btn_move.modulate.a = 0.52
		inv_btn_drop.modulate.a = 0.52
		inv_btn_consume.visible = false

func occupied_name(nm: String, cnt: int) -> bool:
	return cnt > 0 and nm != ""

# ===================== PAINEL ESTILIZADO DE ESTAÇÃO =====================

var _st_key := ""
var _st_type := ""
var _st_rec_id := ""
var _staged_ings: Dictionary = {}
var _st_surv: RefCounted
var _st_me := 1
var _st_header_ico: TextureRect
var _st_header_lbl: Label
var _st_fire_lbl: Label
var _st_list_box: VBoxContainer
var _st_detail_box: VBoxContainer
var _st_footer_box: HBoxContainer

func _build_station_page() -> void:
	station_page = panel(base, true)
	station_page.add_theme_stylebox_override("panel", box(Color("#241b13", 0.96), Color("#d8b36a"), 16))
	station_page.custom_minimum_size = Vector2(880, 510)
	station_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	station_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	station_page.grow_vertical = Control.GROW_DIRECTION_BOTH

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	station_page.add_child(root_box)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_box.add_child(hdr)
	_st_header_ico = TextureRect.new()
	_st_header_ico.custom_minimum_size = Vector2(44, 44)
	_st_header_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_st_header_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr.add_child(_st_header_ico)
	var hinfo := VBoxContainer.new()
	hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hinfo)
	_st_header_lbl = label(hinfo, "Estação de Preparo", 24, Color("#f6dfb0"), true)
	_st_fire_lbl = label(hinfo, "Pronta para preparo", 13, Color("#a5d68c"))
	var close_b := button(hdr, "Fechar  [Esc]", close_station_panel)
	close_b.custom_minimum_size = Vector2(126, 36)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body)

	var left_fr := PanelContainer.new()
	left_fr.add_theme_stylebox_override("panel", box(Color("#1a140e", 0.90), Color("#7d623b"), 10))
	left_fr.custom_minimum_size = Vector2(262, 374)
	body.add_child(left_fr)
	var lscr := ScrollContainer.new()
	lscr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_fr.add_child(lscr)
	_st_list_box = VBoxContainer.new()
	_st_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_st_list_box.add_theme_constant_override("separation", 6)
	lscr.add_child(_st_list_box)

	var right_fr := PanelContainer.new()
	right_fr.add_theme_stylebox_override("panel", box(Color("#e8d4ad", 0.96), Color("#a88246"), 12))
	right_fr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right_fr)
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 8)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_fr.add_child(right_col)
	var rscr := ScrollContainer.new()
	rscr.clip_contents = true
	rscr.custom_minimum_size = Vector2(540, 305)
	rscr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(rscr)
	_st_detail_box = VBoxContainer.new()
	_st_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_st_detail_box.add_theme_constant_override("separation", 10)
	rscr.add_child(_st_detail_box)
	var st_sep := HSeparator.new()
	right_col.add_child(st_sep)
	_st_footer_box = HBoxContainer.new()
	_st_footer_box.add_theme_constant_override("separation", 10)
	_st_footer_box.alignment = BoxContainer.ALIGNMENT_END
	right_col.add_child(_st_footer_box)

	station_page.hide()

func open_station_panel(survival: RefCounted, me: int, st_key: String, st_type: String) -> void:
	page.hide()
	inventory_page.hide()
	workshop_page.hide()
	storage_page.hide()
	dialogue.hide()
	_st_surv = survival
	_st_me = me
	_st_key = st_key
	_st_type = st_type
	_staged_ings.clear()
	var recs: Array = survival.recipes_for_station(st_type)
	_st_rec_id = str(recs[0].id) if not recs.is_empty() else ""
	_refresh_station_panel()
	station_page.show()

func close_station_panel() -> void:
	if station_page:
		station_page.hide()
	base.get_viewport().gui_release_focus()

func _refresh_station_panel() -> void:
	if _st_surv == null: return
	for c in _st_list_box.get_children(): c.queue_free()
	for c in _st_detail_box.get_children(): c.queue_free()
	for c in _st_footer_box.get_children(): c.queue_free()
	_st_footer_box.visible = false

	var sdef: Dictionary = _st_surv.station_def(_st_type)
	_st_header_ico.texture = art.textures.get("campfire_lit" if _st_type == "campfire" else str(sdef.get("sprite", "clay_oven")))
	_st_header_lbl.text = "Fogueira de Acampamento" if _st_type == "campfire" else str(sdef.get("name", _st_type))
	if _st_type == "campfire":
		_st_fire_lbl.text = "🔥 Brasa acesa" if _st_surv.campfire_lit(_st_key) else "🪵 Apagada (acende com 1× Lenha ao iniciar)"
	elif bool(sdef.get("thermal", false)):
		var ps: Dictionary = _st_surv.state.get("placed_stations", {}).get(_st_key, {})
		_st_fire_lbl.text = "🔥 Calor pronto na estação" if ps.is_empty() or bool(ps.get("lit", false)) else "🪵 Sem brasa (consome 1× Lenha ao acender)"
	else:
		_st_fire_lbl.text = "⚙ Equipamento artesanal — " + str(sdef.get("desc", ""))

	var recs: Array = _st_surv.recipes_for_station(_st_type)
	var selected_rec := {}
	for r: Dictionary in recs:
		if str(r.id) == _st_rec_id:
			selected_rec = r
		var can_u := true
		for uid: Variant in r.get("utensils", []):
			if not _st_surv.has_utensil(str(uid)):
				can_u = false
				break
		var can_i: bool = _st_surv.has_ingredients(_st_me, r.get("ingredients", {})) and int(_st_surv.state.water) >= int(r.get("water", 0))
		var rec_label := str(r.out)
		var row := button(_st_list_box, ("✓ " if (can_u and can_i) else "") + rec_label, func() -> void:
			_st_rec_id = str(r.id)
			_staged_ings.clear()
			_refresh_station_panel())
		row.icon = art.textures.get(Survival.item_icon(str(r.out)))
		row.expand_icon = true
		row.add_theme_constant_override("icon_max_width", 26)
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(274, 38)
		var is_sel := str(r.id) == _st_rec_id
		row.add_theme_color_override("font_color", Color("#ffe285") if is_sel else (Color("#9be084") if (can_u and can_i) else CREAM))

	if selected_rec.is_empty():
		label(_st_detail_box, "Nenhuma receita disponível para este equipamento.", 16, INK)
		return

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	_st_detail_box.add_child(top_h)
	var rico := TextureRect.new()
	rico.texture = art.textures.get(Survival.item_icon(str(selected_rec.out)))
	rico.custom_minimum_size = Vector2(56, 56)
	rico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_h.add_child(rico)
	var rmeta := VBoxContainer.new()
	rmeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(rmeta)
	var sel_title := str(selected_rec.out)
	label(rmeta, sel_title + (" (×%d)" % int(selected_rec.get("qty", 1)) if int(selected_rec.get("qty", 1)) > 1 else ""), 22, Color("#3e210e"), true)
	var st_info: Dictionary = selected_rec.get("stats", {})
	if not st_info.is_empty():
		label(rmeta, "+%d Nutrição · +%d Vigor · +%d Saúde · Tempo: %.1fs" % [int(st_info.get("hunger", 30)), int(st_info.get("stamina", 20)), int(st_info.get("hp", 10)), float(selected_rec.get("time", 4.5))], 13, Color("#4e3418"))
	else:
		label(rmeta, "Beneficiamento artesanal · Tempo: %.1fs" % float(selected_rec.get("time", 4.0)), 13, Color("#4e3418"))

	var proc_lbl := label(_st_detail_box, "Processo: " + str(selected_rec.get("process", "")), 13, Color("#4b2e16"))
	proc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var req_utensils: Array = selected_rec.get("utensils", [])
	var all_utensils_ok := true
	if not req_utensils.is_empty():
		label(_st_detail_box, "Ferramentas / Utensílios necessários:", 14, INK, true)
		var uflow := HFlowContainer.new()
		uflow.add_theme_constant_override("h_separation", 8)
		uflow.add_theme_constant_override("v_separation", 6)
		_st_detail_box.add_child(uflow)
		for uid: Variant in req_utensils:
			var ok_u: bool = _st_surv.has_utensil(str(uid))
			if not ok_u: all_utensils_ok = false
			var uname := str(uid)
			for ud: Dictionary in _st_surv.utensil_defs():
				if str(ud.id) == str(uid):
					uname = str(ud.name)
					break
			var chip := label(uflow, ("✓ " if ok_u else "✗ ") + uname, 12, Color("#1f5a27") if ok_u else Color("#9e2b1d"), true)
			chip.add_theme_stylebox_override("normal", _inv_slot_style(Color("#dff0d8") if ok_u else Color("#f8dcd6"), Color("#4b8352") if ok_u else Color("#b04a3c"), 1))

	label(_st_detail_box, "Encaixe os ingredientes da mochila na estação:", 15, INK, true)
	var ing_grid := HFlowContainer.new()
	ing_grid.add_theme_constant_override("h_separation", 8)
	ing_grid.add_theme_constant_override("v_separation", 6)
	_st_detail_box.add_child(ing_grid)

	var reqs: Dictionary = selected_rec.get("ingredients", {})
	var water_needed := int(selected_rec.get("water", 0))
	var all_staged := int(_st_surv.state.water) >= water_needed
	if water_needed > 0:
		label(_st_detail_box, "Água na cuia · %d/%d" % [int(_st_surv.state.water), water_needed], 14, INK)
	for ing_name: String in reqs:
		var need_qty := int(reqs[ing_name])
		var bag_qty := int(_st_surv.inventory_total(_st_me, ing_name))
		var cur_staged := int(_staged_ings.get(ing_name, 0))
		if cur_staged < need_qty:
			all_staged = false
		var slot_card := Button.new()
		slot_card.custom_minimum_size = Vector2(154, 72)
		slot_card.focus_mode = Control.FOCUS_ALL
		var filled := cur_staged >= need_qty
		var can_fill := bag_qty >= need_qty
		var sb := _inv_slot_style(
			Color("#d8f0cf") if filled else (Color("#f8ebd0") if can_fill else Color("#efd8cc")),
			Color("#2c7238") if filled else (Color("#9b7442") if can_fill else Color("#a64c3d")),
			2
		)
		for st_nm in ["normal", "hover", "pressed"]:
			slot_card.add_theme_stylebox_override(st_nm, sb)
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8
		vb.offset_right = -8
		vb.offset_top = 5
		vb.offset_bottom = -5
		slot_card.add_child(vb)
		var rline := HBoxContainer.new()
		rline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(rline)
		var i_tex := TextureRect.new()
		i_tex.texture = art.textures.get(Survival.item_icon(ing_name))
		i_tex.custom_minimum_size = Vector2(30, 30)
		i_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rline.add_child(i_tex)
		label(rline, "%d/%d" % [cur_staged, need_qty], 15, Color("#224f28") if filled else INK, true)
		var ilbl := label(vb, ing_name, 12, Color("#2a190a"), true)
		ilbl.clip_text = true
		label(vb, "Mochila: %d" % bag_qty, 11, Color("#5e4324") if can_fill else Color("#9e2b1d"))
		var ing_copy := ing_name
		var nq_copy := need_qty
		slot_card.pressed.connect(func() -> void:
			if int(_staged_ings.get(ing_copy, 0)) >= nq_copy:
				_staged_ings.erase(ing_copy)
			elif int(_st_surv.inventory_total(_st_me, ing_copy)) >= nq_copy:
				_staged_ings[ing_copy] = nq_copy
			_refresh_station_panel())
		ing_grid.add_child(slot_card)

	_st_footer_box.visible = true
	var fill_all := button(_st_footer_box, "Colocar Ingredientes", func() -> void:
		for ing_name: String in reqs:
			var nq := int(reqs[ing_name])
			if int(_st_surv.inventory_total(_st_me, ing_name)) >= nq:
				_staged_ings[ing_name] = nq
		_refresh_station_panel())
	fill_all.custom_minimum_size = Vector2(236, 38)
	fill_all.add_theme_color_override("font_color", CREAM)

	var cook_verb := "Cozinhar"
	match _st_type:
		"tipiti", "prensa_mandioca": cook_verb = "Prensar / Extrair"
		"moinho_pedra", "pilao_madeira", "moenda_cana": cook_verb = "Moer / Pilar"
		"esteira_secagem": cook_verb = "Secar"
		"defumador": cook_verb = "Defumar"
		"forno_lenha", "forno_farinha": cook_verb = "Assar / Torrar"
		"peneira_artesanal": cook_verb = "Peneirar"
		"batedor_manteiga": cook_verb = "Bater"
		"ralador_manual": cook_verb = "Ralar"
	var cook_btn := button(_st_footer_box, cook_verb, func() -> void:
		close_station_panel()
		if on_station_recipe.is_valid():
			on_station_recipe.call(_st_key, str(selected_rec.id)))
	cook_btn.custom_minimum_size = Vector2(210, 38)
	cook_btn.disabled = not (all_staged and all_utensils_ok)
	var cook_dis := box(Color("#3a322a", 0.72), Color("#6e5d49"), 10)
	cook_btn.add_theme_stylebox_override("disabled", cook_dis)
	cook_btn.add_theme_color_override("font_disabled_color", Color("#b6a78e"))
	cook_btn.add_theme_color_override("font_color", Color("#fff4cf"))

# ===================== PAINEL DA OFICINA & REFORMA DA CASA =====================

var _ws_tab := "utensils"
var _ws_surv: RefCounted
var _ws_me := 1
var _ws_body: VBoxContainer
var _ws_tab_btns: Dictionary = {}
var _ws_spot_key := ""

func _build_workshop_page() -> void:
	workshop_page = panel(base, true)
	workshop_page.add_theme_stylebox_override("panel", box(Color("#241b13", 0.96), Color("#d8b36a"), 16))
	workshop_page.custom_minimum_size = Vector2(836, 486)
	workshop_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	workshop_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	workshop_page.grow_vertical = Control.GROW_DIRECTION_BOTH

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	workshop_page.add_child(root_box)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_box.add_child(hdr)
	label(hdr, "Oficina", 24, Color("#f6dfb0"), true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t_pair: Array in [["stations", "Construções"], ["utensils", "Utensílios e ferramentas"], ["shelter", "Reforma da Casa"]]:
		var tid: String = t_pair[0]
		var tb := button(hdr, str(t_pair[1]), func() -> void:
			_ws_tab = tid
			if _ws_surv != null:
				refresh_workshop(_ws_surv, _ws_me))
		tb.custom_minimum_size = Vector2(140, 34)
		_ws_tab_btns[tid] = tb
	var sep_ws := VSeparator.new()
	hdr.add_child(sep_ws)
	var wclose := button(hdr, "× Fechar [Esc]", close_workshop)
	wclose.custom_minimum_size = Vector2(124, 34)
	var wclose_sb := _inv_slot_style(Color("#4a261e", 0.92), Color("#a86552"), 1)
	for st_nm in ["normal", "hover", "pressed"]:
		wclose.add_theme_stylebox_override(st_nm, wclose_sb)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(790, 386)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)

	_ws_body = VBoxContainer.new()
	_ws_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ws_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_ws_body)

	workshop_page.hide()

func open_workshop(survival: RefCounted, me: int, initial_tab: String = "utensils", target_spot_key: String = "") -> void:
	page.hide()
	inventory_page.hide()
	station_page.hide()
	storage_page.hide()
	dialogue.hide()
	_ws_tab = initial_tab
	_ws_spot_key = target_spot_key
	refresh_workshop(survival, me)
	workshop_page.show()

func close_workshop() -> void:
	if workshop_page:
		workshop_page.hide()
	base.get_viewport().gui_release_focus()

func _cost_str(survival: RefCounted, me: int, cost: Dictionary) -> String:
	var parts: Array[String] = []
	for k: String in cost:
		var need := int(cost[k])
		var have := int(survival.inventory_total(me, k))
		parts.append("%s (%d/%d)" % [k, have, need])
	return ", ".join(parts)

func refresh_workshop(survival: RefCounted, me: int) -> void:
	_ws_surv = survival
	_ws_me = me
	for tid: String in _ws_tab_btns:
		var tb: Button = _ws_tab_btns[tid]
		tb.add_theme_color_override("font_color", Color("#ffe285") if tid == _ws_tab else CREAM)
	for c in _ws_body.get_children():
		c.queue_free()

	if _ws_tab == "utensils":
		var tc_st := int(survival.state.get("tool_craft_stage", 0))
		if tc_st < Survival.TOOL_CRAFT_STEPS.size():
			var scfg: Dictionary = Survival.TOOL_CRAFT_STEPS[tc_st]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			_ws_body.add_child(row)
			label(row, "No tronco junto à casa: %s · %s" % [scfg.name, survival.tool_materials(tc_st)], 14, Color("#ffd57a"), true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		_ws_body.add_child(grid)
		for ud: Dictionary in survival.utensil_defs():
			var uid := str(ud.id)
			var owned: bool = survival.has_utensil(uid)
			var afford: bool = survival.has_ingredients(me, ud.get("cost", {}))
			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(405, 86)
			card.add_theme_stylebox_override("panel", _inv_slot_style(Color("#3a2f22") if not owned else Color("#243925"), Color("#8e6c3f") if not owned else Color("#5ca662"), 2))
			grid.add_child(card)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			card.add_child(hb)
			var ico := TextureRect.new()
			ico.texture = art.textures.get(str(ud.icon))
			ico.custom_minimum_size = Vector2(44, 44)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(ico)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(vb)
			label(vb, str(ud.name), 15, Color("#f5e3ba"), true)
			label(vb, str(ud.desc), 11, Color("#d4c39e")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label(vb, "Custo: " + _cost_str(survival, me, ud.get("cost", {})), 11, Color("#ffe082") if afford else Color("#ffab99"))
			var ub := button(hb, "✓ Pronto" if owned else "Produzir", func() -> void:
				if on_craft_utensil.is_valid(): on_craft_utensil.call(uid))
			ub.disabled = owned or not afford
			ub.modulate.a = 0.52 if ub.disabled else 1.0
			ub.custom_minimum_size = Vector2(96, 34)

	elif _ws_tab == "stations":
		var ws_spot_hint := "Marco de construção selecionado · Clique em 'Construir aqui' para erguer diretamente neste ponto." if _ws_spot_key != "" else "Posicione a Fogueira, o Forno de barro e equipamentos em solo seco · Gire com [R], [Q], roda do mouse ou arrastando."
		label(_ws_body, ws_spot_hint, 12, Color("#f2d491") if _ws_spot_key != "" else Color("#d4c39e"))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 6)
		_ws_body.add_child(grid)

		# Card de destaque: Fogueira de Acampamento
		var fire_have := int(survival.inventory_total(me, "Lenha"))
		var fire_afford := fire_have >= 2
		var fcard := PanelContainer.new()
		fcard.custom_minimum_size = Vector2(405, 80)
		fcard.add_theme_stylebox_override("panel", _inv_slot_style(Color("#3b2818"), Color("#d4893b"), 2))
		grid.add_child(fcard)
		var fhb := HBoxContainer.new()
		fhb.add_theme_constant_override("separation", 10)
		fcard.add_child(fhb)
		var fico := TextureRect.new()
		fico.texture = art.textures.get("campfire_unlit")
		fico.custom_minimum_size = Vector2(48, 48)
		fico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fhb.add_child(fico)
		var fvb := VBoxContainer.new()
		fvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fhb.add_child(fvb)
		label(fvb, "Fogueira de Acampamento", 15, Color("#ffd992"), true)
		label(fvb, "Ilumina a noite, afasta predadores e assa alimentos. Posicione e depois pressione [E] para acender.", 11, Color("#e2d0ab")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label(fvb, "Custo: Lenha (%d/2)" % fire_have, 11, Color("#9be084") if fire_afford else Color("#ffab99"))
		var fbtn := button(fhb, "Posicionar", func() -> void:
			if on_enter_placement.is_valid():
				on_enter_placement.call("campfire"))
		fbtn.disabled = not fire_afford
		fbtn.modulate.a = 0.52 if fbtn.disabled else 1.0
		fbtn.custom_minimum_size = Vector2(112, 34)

		for sd: Dictionary in survival.station_defs():
			var sid := str(sd.id)
			var afford: bool = survival.has_ingredients(me, sd.get("cost", {}))
			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(405, 80)
			card.add_theme_stylebox_override("panel", _inv_slot_style(Color("#32271d"), Color("#8e6c3f"), 2))
			grid.add_child(card)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			card.add_child(hb)
			var ico := TextureRect.new()
			ico.texture = art.textures.get(str(sd.sprite))
			ico.custom_minimum_size = Vector2(48, 48)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(ico)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(vb)
			label(vb, str(sd.name), 15, Color("#f5e3ba"), true)
			label(vb, str(sd.desc), 11, Color("#d4c39e")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label(vb, "Custo: " + _cost_str(survival, me, sd.get("cost", {})), 11, Color("#9be084") if afford else Color("#ffab99"))
			var pbtn := button(hb, "Construir aqui" if _ws_spot_key != "" else "Posicionar", func() -> void:
				if _ws_spot_key != "" and on_build_station_at_spot.is_valid():
					on_build_station_at_spot.call(sid, _ws_spot_key)
				elif on_enter_placement.is_valid():
					on_enter_placement.call(sid))
			pbtn.disabled = not afford
			pbtn.modulate.a = 0.52 if pbtn.disabled else 1.0
			pbtn.custom_minimum_size = Vector2(112, 34)

	else:
		var st := clampi(int(survival.state.get("shelter_stage", 0)), 0, 5)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 18)
		_ws_body.add_child(hb)
		var prev := TextureRect.new()
		prev.texture = art.textures.get("cabin_stage_%d" % st)
		prev.custom_minimum_size = Vector2(280, 240)
		prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(prev)
		var rvb := VBoxContainer.new()
		rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rvb.add_theme_constant_override("separation", 10)
		hb.add_child(rvb)
		label(rvb, "Estágio %d / 5 · %s" % [st, Survival.SHELTER_STAGES[st]], 22, Color("#f6dfb0"), true)
		if st < Survival.SHELTER_COSTS.size():
			var need_p: int = Survival.SHELTER_COSTS[st]
			var cur_p := int(survival.state.get("shelter_progress", 0))
			label(rvb, "Próxima etapa: %s (%d / %d pts)" % [Survival.SHELTER_STAGES[st + 1], cur_p, need_p], 15, CREAM)
			label(rvb, "Clique nos materiais disponíveis na sua mochila para aplicar na reforma do abrigo.", 13, Color("#d4c39e")).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var mgrid := GridContainer.new()
			mgrid.columns = 2
			mgrid.add_theme_constant_override("h_separation", 8)
			mgrid.add_theme_constant_override("v_separation", 8)
			rvb.add_child(mgrid)
			for mat_name: String in Survival.SHELTER_MAT_GAINS:
				var have := int(survival.inventory_total(me, mat_name))
				var gain := int(Survival.SHELTER_MAT_GAINS[mat_name])
				var mb := button(mgrid, "%s (+%d) · [%d]" % [mat_name, gain, have], func() -> void:
					if on_shelter_apply.is_valid(): on_shelter_apply.call(mat_name))
				mb.disabled = have < 1
				mb.custom_minimum_size = Vector2(236, 36)
		else:
			label(rvb, "Todos os buracos e rachaduras foram reparados! Morada amazônica completa.", 16, Color("#9be084"), true)
