class_name GameHUD
extends CanvasLayer
## Clash Royale HUD: Battle/Deck/TrophyRoad/Quests Lobby, Chests, Upgrades, Drag-Drop Cards, and Emotes.

signal start_requested
signal restart_requested
signal host_requested(port: int)
signal join_requested(ip: String, port: int)
signal cancel_net_requested
signal menu_requested
signal card_slot_clicked(slot_idx: int)
signal card_drag_started(slot_idx: int)
signal mode_selected(mode_int: int)
signal emote_requested(text: String)

var game_manager: GameManager
var profile_mgr: ProfileManager
var sound_mgr: SoundManager
var player_king: Building
var enemy_king: Building

var left_panel: Control
var right_panel: Control
var menu_overlay: Control
var end_overlay: Control

# Lobby widgets
var lobby_trophy_lbl: Label
var lobby_gold_lbl: Label
var lobby_arena_lbl: Label
var lobby_record_lbl: Label
var lobby_next_lbl: Label
var lobby_progress_bar: ProgressBar

var tab_battle: Control
var tab_deck: Control
var tab_road: Control
var tab_quests: Control
var tab_btns: Array[Button] = []

var mode_btns: Array[Button] = []
var selected_mode: int = 0

var deck_preview_row: HBoxContainer
var chest_row: HBoxContainer
var deck_grid: GridContainer
var deck_info_lbl: Label
var road_vbox: VBoxContainer
var quests_vbox: VBoxContainer

var ip_input: LineEdit
var port_input: LineEdit
var lobby_status_lbl: Label
var cancel_lobby_btn: Button

# In-game widgets
var timer_lbl: Label
var double_elixir_lbl: Label
var player_crown_lbl: Label
var enemy_crown_lbl: Label
var king_hp_lbl: Label
var mute_btn: Button

var elixir_bar: ProgressBar
var elixir_num_lbl: Label
var card_buttons: Array[Button] = []
var card_portraits: Array[TextureRect] = []
var card_cost_lbls: Array[Label] = []
var card_name_lbls: Array[Label] = []
var next_portrait: TextureRect
var next_name_lbl: Label

var toast_lbl: Label
var toast_timer: float = 0.0
var end_title_lbl: Label
var end_stats_lbl: Label
var end_reward_lbl: Label


func setup(p_gm: GameManager, p_pm: ProfileManager = null, p_sfx: SoundManager = null) -> void:
	game_manager = p_gm
	profile_mgr = p_pm
	sound_mgr = p_sfx
	if game_manager:
		game_manager.hand_changed.connect(_refresh_hand)
		game_manager.state_changed.connect(_refresh_match_info)
	if profile_mgr:
		profile_mgr.profile_updated.connect(_refresh_lobby)


func set_kings(p_player_king: Building, p_enemy_king: Building) -> void:
	player_king = p_player_king
	enemy_king = p_enemy_king


func _ready() -> void:
	layer = 20
	_build_left_panel()
	_build_right_panel()
	_build_toast()
	_build_start_menu()
	_build_end_menu()
	show_menu()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_lbl.visible = false

	if game_manager and game_manager.state == GameManager.State.PLAYING:
		_refresh_live_bars()


func _make_ninepatch(tex_path: String, margin: int = 32) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = load(tex_path)
	n.patch_margin_left = margin
	n.patch_margin_right = margin
	n.patch_margin_top = margin
	n.patch_margin_bottom = margin
	return n


func _styled_label(initial: String, fsize: int = 16, col: Color = Color(0.97, 0.94, 0.86)) -> Label:
	var lbl := Label.new()
	lbl.text = initial
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.12))
	lbl.add_theme_constant_override("outline_size", 3)
	return lbl


func _make_tiny_button(title: String, blue: bool = true) -> Button:
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	var color_name := "Blue" if blue else "Red"
	var normal_sb := StyleBoxTexture.new()
	normal_sb.texture = load("res://assets/tiny_swords/UI/Buttons/Button_%s_3Slides.png" % color_name)
	normal_sb.texture_margin_left = 20
	normal_sb.texture_margin_right = 20
	normal_sb.texture_margin_top = 12
	normal_sb.texture_margin_bottom = 18

	var hover_sb := StyleBoxTexture.new()
	hover_sb.texture = load("res://assets/tiny_swords/UI/Buttons/Button_Hover_3Slides.png")
	hover_sb.texture_margin_left = 20
	hover_sb.texture_margin_right = 20
	hover_sb.texture_margin_top = 12
	hover_sb.texture_margin_bottom = 18

	var pressed_sb := StyleBoxTexture.new()
	pressed_sb.texture = load("res://assets/tiny_swords/UI/Buttons/Button_%s_3Slides_Pressed.png" % color_name)
	pressed_sb.texture_margin_left = 20
	pressed_sb.texture_margin_right = 20
	pressed_sb.texture_margin_top = 14
	pressed_sb.texture_margin_bottom = 16

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.9))
	btn.add_theme_color_override("font_outline_color", Color(0.1, 0.1, 0.15))
	btn.add_theme_constant_override("outline_size", 3)
	btn.text = title
	return btn


func _build_left_panel() -> void:
	left_panel = Control.new()
	left_panel.position = Vector2(18, 18)
	left_panel.size = Vector2(310, 684)
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_panel)

	var bg := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_9Slides.png", 28)
	bg.size = Vector2(310, 620)
	left_panel.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(22, 20)
	vbox.size = Vector2(266, 580)
	vbox.add_theme_constant_override("separation", 10)
	bg.add_child(vbox)

	var hdr := _styled_label("CLASH: TINY SWORDS", 20, Color(1.0, 0.88, 0.45))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hdr)

	timer_lbl = _styled_label("Süre: 02:30", 26, Color(1.0, 1.0, 1.0))
	timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(timer_lbl)

	double_elixir_lbl = _styled_label("", 16, Color(0.95, 0.45, 1.0))
	double_elixir_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(double_elixir_lbl)

	vbox.add_child(HSeparator.new())

	var crown_hdr := _styled_label("TAÇ SKORU", 16, Color(1.0, 0.88, 0.45))
	crown_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(crown_hdr)

	player_crown_lbl = _styled_label("Mavi (Sen): 0 Taç", 18, Color(0.45, 0.82, 1.0))
	player_crown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(player_crown_lbl)

	enemy_crown_lbl = _styled_label("Kırmızı (Rakip): 0 Taç", 18, Color(1.0, 0.45, 0.4))
	enemy_crown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(enemy_crown_lbl)

	king_hp_lbl = _styled_label("Kral Kuleleri\nSen: 2400  |  Rakip: 2400", 14, Color(0.9, 0.92, 0.95))
	king_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(king_hp_lbl)

	vbox.add_child(HSeparator.new())

	var emote_hdr := _styled_label("EMOTE GÖNDER", 14, Color(1.0, 0.9, 0.5))
	emote_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(emote_hdr)

	var emote_grid := GridContainer.new()
	emote_grid.columns = 2
	emote_grid.add_theme_constant_override("h_separation", 8)
	emote_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(emote_grid)

	for em in ["👍 İyi Oyun!", "😄 Harika!", "😱 Eyvah!", "🔥 Haydi!"]:
		var eb := _make_tiny_button(em, true)
		eb.custom_minimum_size = Vector2(128, 38)
		eb.add_theme_font_size_override("font_size", 12)
		var em_txt: String = em
		eb.pressed.connect(func(): emote_requested.emit(em_txt))
		emote_grid.add_child(eb)

	mute_btn = _make_tiny_button("🔊 Ses: Açık", false)
	mute_btn.custom_minimum_size = Vector2(260, 40)
	mute_btn.add_theme_font_size_override("font_size", 13)
	mute_btn.pressed.connect(func():
		if sound_mgr:
			sound_mgr.muted = not sound_mgr.muted
			mute_btn.text = "🔇 Ses: Kapalı" if sound_mgr.muted else "🔊 Ses: Açık"
	)
	vbox.add_child(mute_btn)

	var tips := _styled_label(
		"Kartı Sürükle-Bırak veya\n[1-4] + Arenaya Sol Tık",
		12,
		Color(0.84, 0.86, 0.9)
	)
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tips)


func _build_right_panel() -> void:
	right_panel = Control.new()
	right_panel.position = Vector2(944, 18)
	right_panel.size = Vector2(318, 684)
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_panel)

	var bg := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_9Slides.png", 28)
	bg.size = Vector2(318, 684)
	right_panel.add_child(bg)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(20, 20)
	vbox.size = Vector2(278, 644)
	vbox.add_theme_constant_override("separation", 12)
	bg.add_child(vbox)

	var el_row := HBoxContainer.new()
	vbox.add_child(el_row)
	var el_title := _styled_label("İKSİR", 18, Color(0.95, 0.52, 1.0))
	el_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	el_row.add_child(el_title)
	elixir_num_lbl = _styled_label("5 / 10", 18, Color(1.0, 0.85, 1.0))
	el_row.add_child(elixir_num_lbl)

	elixir_bar = ProgressBar.new()
	elixir_bar.custom_minimum_size = Vector2(278, 22)
	elixir_bar.max_value = 10.0
	elixir_bar.value = 5.0
	elixir_bar.show_percentage = false
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.76, 0.2, 0.88)
	fill_sb.set_corner_radius_all(4)
	elixir_bar.add_theme_stylebox_override("fill", fill_sb)
	vbox.add_child(elixir_bar)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	card_buttons.clear()
	card_portraits.clear()
	card_cost_lbls.clear()
	card_name_lbls.clear()

	for i in range(4):
		var card_btn := Button.new()
		card_btn.custom_minimum_size = Vector2(134, 178)
		card_btn.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxTexture.new()
		sb.texture = load("res://assets/tiny_swords/UI/Buttons/Button_Blue_9Slides.png")
		sb.texture_margin_left = 20
		sb.texture_margin_right = 20
		sb.texture_margin_top = 20
		sb.texture_margin_bottom = 24
		card_btn.add_theme_stylebox_override("normal", sb)
		card_btn.add_theme_stylebox_override("hover", sb)
		card_btn.add_theme_stylebox_override("pressed", sb)
		card_btn.add_theme_stylebox_override("disabled", sb)

		var idx := i
		card_btn.button_down.connect(func(): card_drag_started.emit(idx))
		card_btn.pressed.connect(func(): card_slot_clicked.emit(idx))
		grid.add_child(card_btn)
		card_buttons.append(card_btn)

		var inner := VBoxContainer.new()
		inner.position = Vector2(10, 10)
		inner.size = Vector2(114, 152)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 4)
		card_btn.add_child(inner)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(top_row)

		var key_lbl := _styled_label("[%d]" % (i + 1), 12, Color(0.85, 0.9, 1.0))
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(key_lbl)

		var cost_lbl := _styled_label("3", 16, Color(1.0, 0.55, 1.0))
		top_row.add_child(cost_lbl)
		card_cost_lbls.append(cost_lbl)

		var portrait := TextureRect.new()
		portrait.custom_minimum_size = Vector2(104, 88)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(portrait)
		card_portraits.append(portrait)

		var name_lbl := _styled_label("Kart", 12, Color(1.0, 0.96, 0.88))
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(name_lbl)
		card_name_lbls.append(name_lbl)

	var next_box := HBoxContainer.new()
	next_box.add_theme_constant_override("separation", 10)
	vbox.add_child(next_box)

	next_box.add_child(_styled_label("Sıradaki:", 15, Color(0.85, 0.88, 0.92)))

	next_portrait = TextureRect.new()
	next_portrait.custom_minimum_size = Vector2(46, 46)
	next_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	next_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	next_box.add_child(next_portrait)

	next_name_lbl = _styled_label("...", 14, Color(1.0, 0.92, 0.65))
	next_box.add_child(next_name_lbl)


func _build_toast() -> void:
	toast_lbl = _styled_label("", 20, Color(1.0, 0.92, 0.35))
	toast_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_lbl.offset_top = 18
	toast_lbl.offset_bottom = 54
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.visible = false
	add_child(toast_lbl)


func show_toast(msg: String, duration: float = 2.6) -> void:
	toast_lbl.text = msg
	toast_lbl.visible = true
	toast_timer = duration


func _build_start_menu() -> void:
	menu_overlay = Control.new()
	menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.08, 0.14, 0.78)
	menu_overlay.add_child(dim)

	var main_card := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_9Slides.png", 32)
	main_card.set_anchors_preset(Control.PRESET_CENTER)
	main_card.position = Vector2(-500, -340)
	main_card.size = Vector2(1000, 680)
	menu_overlay.add_child(main_card)

	var root_vbox := VBoxContainer.new()
	root_vbox.position = Vector2(30, 20)
	root_vbox.size = Vector2(940, 640)
	root_vbox.add_theme_constant_override("separation", 10)
	main_card.add_child(root_vbox)

	# --- Top Clash Profile Header ---
	var header_panel := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Banner_Horizontal.png", 28)
	header_panel.custom_minimum_size = Vector2(940, 88)
	root_vbox.add_child(header_panel)

	var h_row := HBoxContainer.new()
	h_row.position = Vector2(46, 12)
	h_row.size = Vector2(848, 64)
	h_row.add_theme_constant_override("separation", 16)
	header_panel.add_child(h_row)

	var left_info := VBoxContainer.new()
	left_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_row.add_child(left_info)

	lobby_arena_lbl = _styled_label("Arena 1: Eğitim Kampı", 18, Color(0.16, 0.14, 0.12))
	lobby_arena_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	left_info.add_child(lobby_arena_lbl)

	lobby_record_lbl = _styled_label("Galibiyet: 0  |  Mağlubiyet: 0", 13, Color(0.22, 0.18, 0.14))
	lobby_record_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	left_info.add_child(lobby_record_lbl)

	var mid_prog := VBoxContainer.new()
	mid_prog.custom_minimum_size = Vector2(270, 56)
	mid_prog.alignment = BoxContainer.ALIGNMENT_CENTER
	h_row.add_child(mid_prog)

	lobby_next_lbl = _styled_label("Sonraki Kart: ...", 12, Color(0.18, 0.14, 0.1))
	lobby_next_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	lobby_next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_prog.add_child(lobby_next_lbl)

	lobby_progress_bar = ProgressBar.new()
	lobby_progress_bar.custom_minimum_size = Vector2(260, 15)
	lobby_progress_bar.show_percentage = false
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.95, 0.7, 0.15)
	lobby_progress_bar.add_theme_stylebox_override("fill", p_sb)
	mid_prog.add_child(lobby_progress_bar)

	lobby_gold_lbl = _styled_label("💰 120", 19, Color(0.7, 0.45, 0.0))
	lobby_gold_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	lobby_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_row.add_child(lobby_gold_lbl)

	lobby_trophy_lbl = _styled_label("🏆 0", 20, Color(0.75, 0.42, 0.0))
	lobby_trophy_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	lobby_trophy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h_row.add_child(lobby_trophy_lbl)

	# --- Content Area ---
	var content_area := Control.new()
	content_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(content_area)

	_build_tab_battle(content_area)
	_build_tab_deck(content_area)
	_build_tab_road(content_area)
	_build_tab_quests(content_area)

	# --- Bottom Navigation Tabs ---
	var nav_row := HBoxContainer.new()
	nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
	nav_row.add_theme_constant_override("separation", 12)
	root_vbox.add_child(nav_row)

	tab_btns.clear()
	var tab_specs := ["⚔️ SAVAŞ", "🃏 DESTEM & GÜÇLENDİR", "🏆 KUPA YOLU", "📜 GÖREVLER"]
	for i in range(tab_specs.size()):
		var t_btn := _make_tiny_button(tab_specs[i], i == 0)
		t_btn.custom_minimum_size = Vector2(210, 50)
		t_btn.add_theme_font_size_override("font_size", 14)
		var idx := i
		t_btn.pressed.connect(func():
			if sound_mgr:
				sound_mgr.play("click")
			_switch_tab(idx)
		)
		nav_row.add_child(t_btn)
		tab_btns.append(t_btn)

	_switch_tab(0)


func _build_tab_battle(parent: Control) -> void:
	tab_battle = VBoxContainer.new()
	tab_battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_battle.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_battle.add_theme_constant_override("separation", 9)
	parent.add_child(tab_battle)

	# Active Deck Preview
	var deck_hdr := _styled_label("Aktif Savaş Desten:", 14, Color(0.88, 0.92, 0.98))
	deck_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_battle.add_child(deck_hdr)

	var deck_center := CenterContainer.new()
	tab_battle.add_child(deck_center)
	deck_preview_row = HBoxContainer.new()
	deck_preview_row.add_theme_constant_override("separation", 8)
	deck_center.add_child(deck_preview_row)

	# Chest Slots
	var chest_hdr := _styled_label("Sandıklar (Açmak için tıkla):", 14, Color(1.0, 0.88, 0.45))
	chest_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_battle.add_child(chest_hdr)

	var chest_center := CenterContainer.new()
	tab_battle.add_child(chest_center)
	chest_row = HBoxContainer.new()
	chest_row.add_theme_constant_override("separation", 10)
	chest_center.add_child(chest_row)

	# Game Mode Selector
	var mode_row := HBoxContainer.new()
	mode_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("separation", 10)
	tab_battle.add_child(mode_row)
	mode_row.add_child(_styled_label("Oyun Modu:", 14))

	mode_btns.clear()
	var mode_names := ["Klasik Maç", "2x İksir Çılgınlığı", "Ani Ölüm (Tek Taç)"]
	for m in range(mode_names.size()):
		var mb := _make_tiny_button(mode_names[m], true)
		mb.custom_minimum_size = Vector2(180, 40)
		mb.add_theme_font_size_override("font_size", 13)
		var m_idx := m
		mb.pressed.connect(func():
			selected_mode = m_idx
			mode_selected.emit(m_idx)
			_refresh_mode_buttons()
		)
		mode_row.add_child(mb)
		mode_btns.append(mb)
	_refresh_mode_buttons()

	# Solo Fight Button
	var solo_wrap := CenterContainer.new()
	tab_battle.add_child(solo_wrap)
	var solo_btn := _make_tiny_button("⚔️ BOTA KARŞI SAVAŞ (+30 Kupa)", true)
	solo_btn.custom_minimum_size = Vector2(390, 52)
	solo_btn.add_theme_font_size_override("font_size", 16)
	solo_btn.pressed.connect(func(): start_requested.emit())
	solo_wrap.add_child(solo_btn)

	tab_battle.add_child(HSeparator.new())

	# Online Host / Join
	var net_row := HBoxContainer.new()
	net_row.alignment = BoxContainer.ALIGNMENT_CENTER
	net_row.add_theme_constant_override("separation", 10)
	tab_battle.add_child(net_row)

	net_row.add_child(_styled_label("Online 1v1  |  IP:", 14, Color(0.95, 0.88, 0.65)))
	ip_input = LineEdit.new()
	ip_input.text = "127.0.0.1"
	ip_input.custom_minimum_size = Vector2(165, 34)
	net_row.add_child(ip_input)

	net_row.add_child(_styled_label("Port:", 14))
	port_input = LineEdit.new()
	port_input.text = "7777"
	port_input.custom_minimum_size = Vector2(72, 34)
	net_row.add_child(port_input)

	var host_btn := _make_tiny_button("ODA KUR", true)
	host_btn.custom_minimum_size = Vector2(150, 44)
	host_btn.add_theme_font_size_override("font_size", 14)
	host_btn.pressed.connect(func():
		var port := int(port_input.text) if port_input.text.is_valid_int() else NetworkManager.DEFAULT_PORT
		host_requested.emit(port)
	)
	net_row.add_child(host_btn)

	var join_btn := _make_tiny_button("KATIL", false)
	join_btn.custom_minimum_size = Vector2(140, 44)
	join_btn.add_theme_font_size_override("font_size", 14)
	join_btn.pressed.connect(func():
		var port := int(port_input.text) if port_input.text.is_valid_int() else NetworkManager.DEFAULT_PORT
		join_requested.emit(ip_input.text, port)
	)
	net_row.add_child(join_btn)

	lobby_status_lbl = _styled_label("", 13, Color(0.55, 1.0, 0.65))
	lobby_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_battle.add_child(lobby_status_lbl)

	var cancel_wrap := CenterContainer.new()
	tab_battle.add_child(cancel_wrap)
	cancel_lobby_btn = _make_tiny_button("BAĞLANTIYI İPTAL ET", false)
	cancel_lobby_btn.custom_minimum_size = Vector2(200, 38)
	cancel_lobby_btn.visible = false
	cancel_lobby_btn.pressed.connect(func():
		cancel_lobby_btn.visible = false
		cancel_net_requested.emit()
	)
	cancel_wrap.add_child(cancel_lobby_btn)


func _refresh_mode_buttons() -> void:
	for i in range(mode_btns.size()):
		mode_btns[i].modulate = Color(1.15, 1.25, 0.75) if i == selected_mode else Color(0.75, 0.78, 0.85)


func _build_tab_deck(parent: Control) -> void:
	tab_deck = VBoxContainer.new()
	tab_deck.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_deck.add_theme_constant_override("separation", 8)
	tab_deck.visible = false
	parent.add_child(tab_deck)

	deck_info_lbl = _styled_label("Destem (5/8) — Kartı desteye ekle/çıkar veya seviye yükselt", 15, Color(1.0, 0.9, 0.5))
	deck_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_deck.add_child(deck_info_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_deck.add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	deck_grid = GridContainer.new()
	deck_grid.columns = 4
	deck_grid.add_theme_constant_override("h_separation", 12)
	deck_grid.add_theme_constant_override("v_separation", 12)
	center.add_child(deck_grid)


func _build_tab_road(parent: Control) -> void:
	tab_road = VBoxContainer.new()
	tab_road.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_road.add_theme_constant_override("separation", 8)
	tab_road.visible = false
	parent.add_child(tab_road)

	var hdr := _styled_label("KUPA YOLU — Kupalarla yeni kartlar, büyüler ve binalar aç!", 16, Color(1.0, 0.88, 0.4))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_road.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_road.add_child(scroll)

	road_vbox = VBoxContainer.new()
	road_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	road_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(road_vbox)


func _build_tab_quests(parent: Control) -> void:
	tab_quests = VBoxContainer.new()
	tab_quests.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_quests.add_theme_constant_override("separation", 10)
	tab_quests.visible = false
	parent.add_child(tab_quests)

	var hdr := _styled_label("GÖREVLER — Görevleri tamamla, Altın ve Kart Kopyası kazan!", 17, Color(1.0, 0.9, 0.45))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_quests.add_child(hdr)

	quests_vbox = VBoxContainer.new()
	quests_vbox.add_theme_constant_override("separation", 12)
	tab_quests.add_child(quests_vbox)


func _switch_tab(tab_idx: int) -> void:
	tab_battle.visible = (tab_idx == 0)
	tab_deck.visible = (tab_idx == 1)
	tab_road.visible = (tab_idx == 2)
	tab_quests.visible = (tab_idx == 3)
	for i in range(tab_btns.size()):
		tab_btns[i].modulate = Color(1.15, 1.2, 0.8) if i == tab_idx else Color(0.85, 0.85, 0.9)
	_refresh_lobby()


func _refresh_lobby() -> void:
	if profile_mgr == null:
		return

	var arena := profile_mgr.get_current_arena()
	lobby_arena_lbl.text = arena.get("name", "Arena 1")
	lobby_gold_lbl.text = "💰 %d" % profile_mgr.gold
	lobby_trophy_lbl.text = "🏆 %d" % profile_mgr.trophies
	lobby_record_lbl.text = "Galibiyet: %d  |  Mağlubiyet: %d  |  Rekor: %d 🏆" % [
		profile_mgr.wins, profile_mgr.losses, profile_mgr.best_trophies
	]

	var nxt := profile_mgr.get_next_unlock()
	if nxt.is_empty():
		lobby_next_lbl.text = "Tüm kartlar açıldı! 🎉"
		lobby_progress_bar.max_value = 100
		lobby_progress_bar.value = 100
	else:
		var req: int = nxt["trophies"]
		var cname: String = CardData.get_card(nxt["card_id"]).get("name", nxt["card_id"])
		lobby_next_lbl.text = "Sonraki Ödül: %s (%d/%d 🏆)" % [cname, profile_mgr.trophies, req]
		lobby_progress_bar.max_value = maxf(1.0, float(req))
		lobby_progress_bar.value = minf(float(req), float(profile_mgr.trophies))

	# Battle Tab: Active Deck Strip
	for ch in deck_preview_row.get_children():
		ch.queue_free()
	for cid in profile_mgr.active_deck:
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(68, 86)
		var tr := TextureRect.new()
		tr.texture = CardData.get_portrait(cid)
		tr.custom_minimum_size = Vector2(58, 52)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(tr)
		var lbl := _styled_label("%s\nSv.%d" % [CardData.get_card(cid).get("name", cid).left(9), profile_mgr.get_card_level(cid)], 10, Color(1, 0.95, 0.8))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lbl)
		deck_preview_row.add_child(box)

	# Battle Tab: Chests
	for ch in chest_row.get_children():
		ch.queue_free()
	if profile_mgr.chests.is_empty():
		chest_row.add_child(_styled_label("Boş (Maç kazanarak sandık topla!)", 13, Color(0.75, 0.78, 0.82)))
	else:
		for i in range(profile_mgr.chests.size()):
			var c_info: Dictionary = profile_mgr.chests[i]
			var is_royal: bool = c_info.get("type", "") == "royal"
			var c_btn := _make_tiny_button("🎁 %s\n(Aç!)" % c_info.get("title", "Sandık"), not is_royal)
			c_btn.custom_minimum_size = Vector2(185, 54)
			c_btn.add_theme_font_size_override("font_size", 12)
			var c_idx := i
			c_btn.pressed.connect(func():
				var res := profile_mgr.open_chest(c_idx)
				if not res.is_empty():
					if sound_mgr:
						sound_mgr.play("chest")
					var parts: Array[String] = []
					for k in res["cards"].keys():
						parts.append("+%d %s" % [int(res["cards"][k]), CardData.get_card(str(k)).get("name", str(k))])
					show_toast("🎁 %s Açıldı! +%d 💰  |  %s" % [res["title"], int(res["gold"]), ", ".join(parts)], 4.0)
			)
			chest_row.add_child(c_btn)

	# Deck & Upgrade Tab
	deck_info_lbl.text = "Aktif Destem (%d / %d)  |  💰 Altın: %d  —  Karta tıkla (Ekle/Çıkar) veya Yükselt!" % [
		profile_mgr.active_deck.size(), ProfileManager.MAX_DECK_SIZE, profile_mgr.gold
	]
	for ch in deck_grid.get_children():
		ch.queue_free()

	for step in ProfileManager.TROPHY_ROAD:
		var cid: String = step["card_id"]
		var req: int = step["trophies"]
		var card := CardData.get_card(cid)
		var unlocked := profile_mgr.is_card_unlocked(cid)
		var in_deck := profile_mgr.is_in_deck(cid)
		var lvl := profile_mgr.get_card_level(cid)
		var copies := profile_mgr.get_card_copies(cid)
		var upg_cost := profile_mgr.get_upgrade_cost(cid)
		var can_upg := profile_mgr.can_upgrade_card(cid)

		var panel := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_9Slides.png", 18)
		panel.custom_minimum_size = Vector2(204, 178)
		panel.modulate = Color(0.95, 1.08, 0.88) if in_deck else (Color.WHITE if unlocked else Color(0.55, 0.55, 0.6))
		deck_grid.add_child(panel)

		var vb := VBoxContainer.new()
		vb.position = Vector2(12, 10)
		vb.size = Vector2(180, 158)
		vb.add_theme_constant_override("separation", 3)
		panel.add_child(vb)

		var top_r := HBoxContainer.new()
		vb.add_child(top_r)
		var st_t := "Sv.%d" % lvl if unlocked else "🔒 %d🏆" % req
		var st_l := _styled_label(st_t, 12, Color(0.45, 1.0, 0.55) if unlocked else Color(1.0, 0.65, 0.4))
		st_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(st_l)
		top_r.add_child(_styled_label("%d İksir" % int(card.get("cost", 0)), 12, Color(1.0, 0.6, 1.0)))

		var pic := TextureRect.new()
		pic.texture = CardData.get_portrait(cid)
		pic.custom_minimum_size = Vector2(58, 50)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(pic)

		var nm := _styled_label(card.get("name", cid), 13, Color(1, 0.96, 0.88))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nm)

		var btn_r := HBoxContainer.new()
		btn_r.alignment = BoxContainer.ALIGNMENT_CENTER
		btn_r.add_theme_constant_override("separation", 6)
		vb.add_child(btn_r)

		var card_ref := cid
		var tog_btn := _make_tiny_button("Çıkar" if in_deck else "Seç", not in_deck)
		tog_btn.custom_minimum_size = Vector2(72, 34)
		tog_btn.add_theme_font_size_override("font_size", 11)
		tog_btn.disabled = not unlocked
		tog_btn.pressed.connect(func():
			if sound_mgr:
				sound_mgr.play("click")
			show_toast(profile_mgr.toggle_deck_card(card_ref), 1.8)
		)
		btn_r.add_child(tog_btn)

		var upg_txt := "MAX" if lvl >= ProfileManager.MAX_CARD_LEVEL else "⬆ %d/%d (%d💰)" % [copies, int(upg_cost["copies"]), int(upg_cost["gold"])]
		var upg_btn := _make_tiny_button(upg_txt, true)
		upg_btn.custom_minimum_size = Vector2(100, 34)
		upg_btn.add_theme_font_size_override("font_size", 10)
		upg_btn.disabled = not can_upg
		upg_btn.pressed.connect(func():
			var msg := profile_mgr.upgrade_card(card_ref)
			if sound_mgr:
				sound_mgr.play("chest")
			show_toast(msg, 2.4)
		)
		btn_r.add_child(upg_btn)

	# Trophy Road Tab
	for ch in road_vbox.get_children():
		ch.queue_free()

	for step in ProfileManager.TROPHY_ROAD:
		var cid: String = step["card_id"]
		var req: int = step["trophies"]
		var arena_n: String = step["arena"]
		var card := CardData.get_card(cid)
		var unlocked := profile_mgr.is_card_unlocked(cid)

		var row_bg := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_3Slides.png", 20)
		row_bg.custom_minimum_size = Vector2(880, 68)
		row_bg.modulate = Color(0.92, 1.05, 0.88) if unlocked else Color(0.76, 0.78, 0.84)
		road_vbox.add_child(row_bg)

		var hb := HBoxContainer.new()
		hb.position = Vector2(20, 7)
		hb.size = Vector2(840, 54)
		hb.add_theme_constant_override("separation", 14)
		row_bg.add_child(hb)

		var req_lbl := _styled_label("🏆 %d" % req, 17, Color(1.0, 0.85, 0.25))
		req_lbl.custom_minimum_size = Vector2(90, 0)
		hb.add_child(req_lbl)

		var pic := TextureRect.new()
		pic.texture = CardData.get_portrait(cid)
		pic.custom_minimum_size = Vector2(50, 50)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(pic)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(info_v)
		info_v.add_child(_styled_label("%s (%d İksir)" % [card.get("name", cid), int(card.get("cost", 0))], 15, Color(1, 0.96, 0.88)))
		info_v.add_child(_styled_label("%s — %s" % [arena_n, card.get("desc", "")], 12, Color(0.86, 0.88, 0.92)))

		var badge_txt := "✅ AÇILDI" if unlocked else "🔒 %d Kupa Kaldı" % maxi(0, req - profile_mgr.trophies)
		var badge_col := Color(0.42, 1.0, 0.55) if unlocked else Color(1.0, 0.62, 0.42)
		hb.add_child(_styled_label(badge_txt, 14, badge_col))

	# Quests Tab
	for ch in quests_vbox.get_children():
		ch.queue_free()

	for i in range(profile_mgr.quests.size()):
		var q: Dictionary = profile_mgr.quests[i]
		var prog: int = int(q["progress"])
		var targ: int = int(q["target"])
		var done := prog >= targ

		var q_bg := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Carved_3Slides.png", 20)
		q_bg.custom_minimum_size = Vector2(860, 86)
		quests_vbox.add_child(q_bg)

		var hb := HBoxContainer.new()
		hb.position = Vector2(24, 14)
		hb.size = Vector2(812, 58)
		hb.add_theme_constant_override("separation", 16)
		q_bg.add_child(hb)

		var qv := VBoxContainer.new()
		qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(qv)
		qv.add_child(_styled_label("%s (%d / %d)" % [q["title"], prog, targ], 17, Color(1, 0.96, 0.88)))
		qv.add_child(_styled_label("Ödül: +%d 💰 Altın  &  +%d Kart Kopyası" % [int(q["reward_gold"]), int(q["reward_copies"])], 13, Color(0.95, 0.85, 0.45)))

		var q_idx := i
		var claim_btn := _make_tiny_button("ÖDÜLÜ AL!" if done else "DEVAM EDİYOR", done)
		claim_btn.custom_minimum_size = Vector2(180, 48)
		claim_btn.disabled = not done
		claim_btn.pressed.connect(func():
			var res := profile_mgr.claim_quest(q_idx)
			if not res.is_empty():
				if sound_mgr:
					sound_mgr.play("chest")
				show_toast("📜 Görev Ödülü Alındı! +%d 💰" % int(res["gold"]), 3.0)
		)
		hb.add_child(claim_btn)


func set_lobby_status(msg: String, is_error: bool) -> void:
	lobby_status_lbl.text = msg
	if is_error:
		lobby_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
		cancel_lobby_btn.visible = false
	else:
		lobby_status_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
		cancel_lobby_btn.visible = (msg != "")


func _build_end_menu() -> void:
	end_overlay = Control.new()
	end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_overlay.visible = false
	add_child(end_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.06, 0.1, 0.74)
	end_overlay.add_child(dim)

	var card := _make_ninepatch("res://assets/tiny_swords/UI/Banners/Banner_Vertical.png", 44)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-300, -220)
	card.size = Vector2(600, 440)
	end_overlay.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(44, 42)
	vbox.size = Vector2(512, 356)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	end_title_lbl = _styled_label("ZAFER!", 32, Color(0.15, 0.45, 0.2))
	end_title_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(end_title_lbl)

	end_stats_lbl = _styled_label("", 17, Color(0.2, 0.16, 0.12))
	end_stats_lbl.add_theme_color_override("font_outline_color", Color(1, 0.96, 0.88))
	end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(end_stats_lbl)

	end_reward_lbl = _styled_label("", 16, Color(0.65, 0.35, 0.0))
	end_reward_lbl.add_theme_color_override("font_outline_color", Color(1, 0.97, 0.88))
	end_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(end_reward_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var restart_btn := _make_tiny_button("YENİDEN OYNA", true)
	restart_btn.custom_minimum_size = Vector2(195, 56)
	restart_btn.add_theme_font_size_override("font_size", 16)
	restart_btn.pressed.connect(func(): restart_requested.emit())
	btn_row.add_child(restart_btn)

	var menu_btn := _make_tiny_button("ANA MENÜ", false)
	menu_btn.custom_minimum_size = Vector2(165, 56)
	menu_btn.add_theme_font_size_override("font_size", 16)
	menu_btn.pressed.connect(func(): menu_requested.emit())
	btn_row.add_child(menu_btn)


func show_menu() -> void:
	menu_overlay.visible = true
	end_overlay.visible = false
	left_panel.visible = false
	right_panel.visible = false
	cancel_lobby_btn.visible = false
	_refresh_lobby()


func show_playing() -> void:
	menu_overlay.visible = false
	end_overlay.visible = false
	left_panel.visible = true
	right_panel.visible = true
	_refresh_hand()
	_refresh_match_info()


func show_end(result: String, reward_info: Dictionary = {}) -> void:
	end_overlay.visible = true
	left_panel.visible = true
	right_panel.visible = false
	match result:
		"victory":
			end_title_lbl.text = "ZAFER!"
			end_title_lbl.add_theme_color_override("font_color", Color(0.12, 0.48, 0.22))
		"defeat":
			end_title_lbl.text = "YENİLGİ!"
			end_title_lbl.add_theme_color_override("font_color", Color(0.65, 0.12, 0.12))
		_:
			end_title_lbl.text = "BERABERE!"
			end_title_lbl.add_theme_color_override("font_color", Color(0.45, 0.38, 0.15))

	if game_manager:
		end_stats_lbl.text = (
			"Taç Skoru: %d - %d  |  Yok Edilen Birim: %d"
		) % [game_manager.player_crowns, game_manager.enemy_crowns, game_manager.enemies_killed]

	if not reward_info.is_empty():
		var delta: int = reward_info.get("delta", 0)
		var total: int = reward_info.get("trophies", 0)
		var gold_e: int = reward_info.get("gold_earned", 0)
		var chest_e: String = reward_info.get("chest_earned", "")
		var sign_s := "+" if delta >= 0 else ""
		var msg := "🏆 Kupa: %s%d (Toplam: %d)  |  💰 +%d Altın" % [sign_s, delta, total, gold_e]
		if chest_e != "":
			msg += "\n🎁 Sandık Kazanıldı: %s!" % chest_e
		var unlocked: Array = reward_info.get("newly_unlocked", [])
		if not unlocked.is_empty():
			var names: Array[String] = []
			for cid in unlocked:
				names.append(CardData.get_card(str(cid)).get("name", str(cid)))
			msg += "\n🎉 YENİ KART AÇILDI: %s!" % ", ".join(names)
		end_reward_lbl.text = msg
	else:
		end_reward_lbl.text = ""


func _refresh_hand() -> void:
	if game_manager == null:
		return
	for i in range(4):
		if i >= game_manager.hand.size():
			continue
		var card_id := game_manager.hand[i]
		var card := CardData.get_card(card_id)
		card_portraits[i].texture = CardData.get_portrait(card_id)
		card_cost_lbls[i].text = str(card.get("cost", 0))
		card_name_lbls[i].text = card.get("name", card_id)

	var nxt := game_manager.get_next_card()
	if nxt != "":
		next_portrait.texture = CardData.get_portrait(nxt)
		next_name_lbl.text = "%s (%d)" % [CardData.get_card(nxt).get("name", nxt), CardData.get_card(nxt).get("cost", 0)]


func _refresh_match_info() -> void:
	if game_manager == null:
		return
	player_crown_lbl.text = "Mavi (Sen): %d Taç" % game_manager.player_crowns
	enemy_crown_lbl.text = "Kırmızı (Rakip): %d Taç" % game_manager.enemy_crowns


func _refresh_live_bars() -> void:
	if game_manager == null:
		return
	var secs := maxi(0, ceili(game_manager.match_time))
	var mm := secs / 60
	var ss := secs % 60
	timer_lbl.text = "Süre: %02d:%02d" % [mm, ss]

	if game_manager.overtime:
		double_elixir_lbl.text = "ANİ ÖLÜM • 2x İKSİR!"
		double_elixir_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	elif game_manager.is_double_elixir():
		double_elixir_lbl.text = "2x İKSİR AKTİF!"
		double_elixir_lbl.add_theme_color_override("font_color", Color(0.95, 0.5, 1.0))
	else:
		double_elixir_lbl.text = ""

	elixir_bar.value = game_manager.player_elixir
	elixir_num_lbl.text = "%d / 10" % int(floor(game_manager.player_elixir))

	var p_hp := player_king.hp if is_instance_valid(player_king) else 0
	var e_hp := enemy_king.hp if is_instance_valid(enemy_king) else 0
	king_hp_lbl.text = "Kral Kuleleri\nSen: %d  |  Rakip: %d" % [p_hp, e_hp]

	for i in range(4):
		var affordable := game_manager.can_play_slot(i)
		var is_sel := (game_manager.selected_slot == i)
		var btn := card_buttons[i]
		btn.disabled = not affordable
		if is_sel:
			btn.modulate = Color(1.15, 1.25, 0.75)
			btn.scale = Vector2(1.04, 1.04)
		elif affordable:
			btn.modulate = Color.WHITE
			btn.scale = Vector2.ONE
		else:
			btn.modulate = Color(0.62, 0.62, 0.68)
			btn.scale = Vector2.ONE
