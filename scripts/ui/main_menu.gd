extends Control
## Menú principal vivo: perfil persistente, selección de personaje y arma,
## archivo de malware y lanzamiento de la partida.

const CUTSCENE := "res://scenes/ui/cutscene.tscn"
const PROLOGUE := "res://scenes/game/prologue.tscn"
const INTRO_VIDEO := "intro"

var _title: Label
var _subtitle: Label
var _start_button: Button
var _difficulty_button: Button
var _profile_residual: Label
var _profile_stats: Label
var _selected_card: Label
var _char_preview: TextureRect
var _weapon_label: Label
var _world_rows: VBoxContainer
var _overlay: Control
var _overlay_panel: PanelContainer
var _overlay_title: Label
var _overlay_box: VBoxContainer
var _bg_rect: TextureRect
var _time: float = 0.0
var _glitch_cd: float = 0.8
var _glitch_text: String = "SYSTEM.CRASH()"


func _ready() -> void:
	GameState._apply_profile_choices()
	_build_background()
	_build_layout()
	_build_overlay()
	_refresh()
	AudioManager.stop_ambience()
	AudioManager.play_music("menu", -12.0)
	_start_button.grab_focus()
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_glitch_cd -= delta
	if _glitch_cd <= 0.0:
		_glitch_cd = randf_range(0.35, 1.8)
		if randf() < 0.62:
			_glitch_text = "SYSTEM.CRASH()"
			_title.modulate = Color(1, 1, 1, 1)
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(_time * 29.0)
			var chars := "SYSTEM.CR█SH()"
			var idx := rng.randi_range(7, 11)
			_glitch_text = chars.substr(0, idx) + "█" + chars.substr(idx + 1)
			_title.modulate = Color(1.35, 0.62, 0.78, 1)
		_title.text = _glitch_text
	if _bg_rect != null:
		var mouse := get_viewport().get_mouse_position() / size.max(Vector2.ONE)
		_bg_rect.position = Vector2(-24.0, -18.0) - (mouse - Vector2(0.5, 0.5)) * 22.0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _overlay.visible:
			_close_overlay()
		else:
			get_tree().quit()
		get_viewport().set_input_as_handled()


func _build_background() -> void:
	var path := "res://art/bg/menu.png"
	if not ResourceLoader.exists(path):
		path = "res://art/worlds/world_3_bg.png"
	if ResourceLoader.exists(path):
		_bg_rect = TextureRect.new()
		_bg_rect.texture = load(path)
		_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg_rect.offset_left = -40
		_bg_rect.offset_top = -30
		_bg_rect.offset_right = 40
		_bg_rect.offset_bottom = 30
		_bg_rect.modulate = Color(0.62, 0.68, 0.74)
		_bg_rect.show_behind_parent = true
		_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg_rect)
	else:
		_bg_rect = null


func _build_layout() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 60)
	margin.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(560, 0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)

	var kicker := Label.new()
	kicker.text = "// ACCESO AL NÚCLEO · BUILD 1.1"
	kicker.add_theme_color_override("font_color", UiStyle.GREEN)
	kicker.add_theme_font_size_override("font_size", 14)
	left.add_child(kicker)

	_title = Label.new()
	_title.text = "SYSTEM.CRASH()"
	_title.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	_title.add_theme_color_override("font_outline_color", Color(0.25, 0.85, 0.58, 0.55))
	_title.add_theme_constant_override("outline_size", 12)
	_title.add_theme_font_size_override("font_size", 62)
	left.add_child(_title)

	_subtitle = Label.new()
	_subtitle.text = "MUNDO ABIERTO CONTINUO · 4 SECTORES · 36 SALAS · MUERTE PERMANENTE"
	_subtitle.add_theme_color_override("font_color", Color(0.62, 0.68, 0.76))
	_subtitle.add_theme_font_size_override("font_size", 13)
	left.add_child(_subtitle)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(430, 2)
	line.color = Color(0.35, 0.85, 0.55, 0.8)
	left.add_child(line)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	left.add_child(spacer)

	_start_button = _button("JUGAR · NUEVA PARTIDA", UiStyle.GREEN, 380, 54)
	_start_button.pressed.connect(_start)
	left.add_child(_start_button)
	left.add_child(_button("PERSONAJE", UiStyle.CYAN, 380, 48, _open_characters))
	left.add_child(_button("ARSENAL", Color(1.0, 0.62, 0.25), 380, 48, _open_arsenal))
	_difficulty_button = _button("DIFICULTAD · NORMAL", Color(1.0, 0.45, 0.35), 380, 44, _cycle_difficulty)
	left.add_child(_difficulty_button)
	left.add_child(_button("ARCHIVO / LORE", Color(0.72, 0.55, 1.0), 380, 48, _open_archive))
	left.add_child(_button("SALIR", UiStyle.RED, 380, 44, _quit))

	var footer := Label.new()
	footer.text = "A/D mover · ESPACIO saltar · CLIC disparar · SHIFT parpadeo · E interactuar\nCada muerte reinicia la partida. Los datos residuales se conservan; los alquileres duran una partida."
	footer.add_theme_color_override("font_color", Color(0.50, 0.55, 0.64))
	footer.add_theme_font_size_override("font_size", 12)
	left.add_child(footer)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(520, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	columns.add_child(right)

	var profile_panel := _panel()
	right.add_child(profile_panel)
	var profile_box := VBoxContainer.new()
	profile_box.add_theme_constant_override("separation", 4)
	profile_panel.add_child(profile_box)

	var profile_title := Label.new()
	profile_title.text = "PERFIL LOCAL · PERSISTENTE"
	profile_title.add_theme_color_override("font_color", UiStyle.CYAN)
	profile_title.add_theme_font_size_override("font_size", 13)
	profile_box.add_child(profile_title)

	_profile_residual = Label.new()
	_profile_residual.add_theme_color_override("font_color", Color(0.35, 0.95, 0.72))
	_profile_residual.add_theme_font_size_override("font_size", 30)
	profile_box.add_child(_profile_residual)

	_profile_stats = Label.new()
	_profile_stats.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	_profile_stats.add_theme_font_size_override("font_size", 13)
	profile_box.add_child(_profile_stats)

	var selected_panel := _panel()
	right.add_child(selected_panel)
	var selected_box := VBoxContainer.new()
	selected_box.add_theme_constant_override("separation", 8)
	selected_panel.add_child(selected_box)

	var selected_title := Label.new()
	selected_title.text = "BUILD ACTIVA"
	selected_title.add_theme_color_override("font_color", UiStyle.GREEN)
	selected_title.add_theme_font_size_override("font_size", 13)
	selected_box.add_child(selected_title)

	var selected_row := HBoxContainer.new()
	selected_row.add_theme_constant_override("separation", 16)
	selected_box.add_child(selected_row)

	_char_preview = _portrait_texture(GameState.character_id())
	_char_preview.custom_minimum_size = Vector2(150, 220)
	selected_row.add_child(_char_preview)

	var selected_text := VBoxContainer.new()
	selected_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selected_text.add_theme_constant_override("separation", 4)
	selected_row.add_child(selected_text)

	_selected_card = Label.new()
	_selected_card.add_theme_font_size_override("font_size", 20)
	_selected_card.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	selected_text.add_child(_selected_card)

	_weapon_label = Label.new()
	_weapon_label.add_theme_font_size_override("font_size", 14)
	_weapon_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	selected_text.add_child(_weapon_label)

	var stats := Label.new()
	stats.name = "Stats"
	stats.add_theme_font_size_override("font_size", 13)
	stats.add_theme_color_override("font_color", Color(0.68, 0.72, 0.80))
	selected_text.add_child(stats)

	var worlds := _panel()
	right.add_child(worlds)
	var worlds_box := VBoxContainer.new()
	worlds_box.add_theme_constant_override("separation", 5)
	worlds.add_child(worlds_box)
	var worlds_title := Label.new()
	worlds_title.text = "RUTA AL NÚCLEO"
	worlds_title.add_theme_color_override("font_color", UiStyle.RED)
	worlds_title.add_theme_font_size_override("font_size", 13)
	worlds_box.add_child(worlds_title)
	_world_rows = VBoxContainer.new()
	_world_rows.add_theme_constant_override("separation", 4)
	worlds_box.add_child(_world_rows)


func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	add_child(_overlay)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.02, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	_overlay_panel = _panel()
	_overlay_panel.custom_minimum_size = Vector2(1080, 620)
	center.add_child(_overlay_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_overlay_panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	_overlay_title = Label.new()
	_overlay_title.text = "PERSONAJE"
	_overlay_title.add_theme_font_size_override("font_size", 28)
	_overlay_title.add_theme_color_override("font_color", UiStyle.CYAN)
	_overlay_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_overlay_title)
	var close := _button("CERRAR  [ESC]", UiStyle.RED, 170, 40, _close_overlay)
	header.add_child(close)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_overlay_box = VBoxContainer.new()
	_overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_overlay_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_overlay_box)


func _refresh() -> void:
	if _profile_residual == null:
		return
	_profile_residual.text = "◈ %d DATOS RESIDUALES" % int(GameState.profile.get("residual", 0))
	var endings_total: Array = GameState.profile.get("endings", []) if GameState.profile.get("endings", []) is Array else []
	_profile_stats.text = "RÉCORD %06d   ·   PARTIDAS %d   ·   BAJAS %d\nSECRETOS %d   ·   FINALES %d/2   ·   MEJOR MUNDO %d/4" % [
		int(GameState.profile.get("best_score", 0)),
		int(GameState.profile.get("runs", 0)),
		int(GameState.profile.get("kills", 0)),
		int(GameState.profile.get("secrets", 0)),
		endings_total.size(),
		int(GameState.profile.get("best_world", 0)),
	]
	var c := GameState.character()
	_selected_card.text = "%s · %s" % [c.name, c.tag]
	_selected_card.add_theme_color_override("font_color", c.accent)
	_weapon_label.text = "ARMA: %s" % GameState.weapon().name
	_weapon_label.add_theme_color_override("font_color", GameState.weapon().color)
	# La etiqueta de estadísticas se localiza por nombre para no depender del índice.
	var stats_label := _find_label(_char_preview.get_parent().get_parent(), "Stats")
	if stats_label != null:
		stats_label.text = "%d INTEGRIDAD · VELOCIDAD %d%%\nDAÑO %d%% · DASH %d%%" % [
			int(c.hearts), int(c.speed * 100.0), int(c.damage * 100.0), int(c.dash * 100.0)]
	if _difficulty_button != null:
		_difficulty_button.text = "DIFICULTAD · %s" % GameState.difficulty_name()
	var portrait_path := "res://art/portraits/%s.png" % GameState.character_id()
	if ResourceLoader.exists(portrait_path):
		_char_preview.texture = load(portrait_path)
		_char_preview.modulate = Color.WHITE
	else:
		_char_preview.texture = _portrait_atlas(GameState.character_id())
		_char_preview.modulate = c.accent
	for child in _world_rows.get_children():
		child.queue_free()
	for i in LevelData.worlds().size():
		var w := LevelData.world(i)
		var label := Label.new()
		var unlocked: bool = int(w.id) == 1 or int(GameState.profile.get("best_world", 0)) >= int(w.id)
		label.text = "%s  ·  %s" % [w.name, "✓" if unlocked else "BLOQUEADO"]
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", UiStyle.GREEN if unlocked else Color(0.42, 0.45, 0.52))
		_world_rows.add_child(label)


func _find_label(root: Node, name: String) -> Label:
	if root is Label and root.name == name:
		return root
	for child in root.get_children():
		var found := _find_label(child, name)
		if found != null:
			return found
	return null


func _start() -> void:
	GameState.start_run()
	if not bool(GameState.profile.get("prologue_seen", false)):
		get_tree().change_scene_to_file(PROLOGUE)
		return
	# Las partidas siguientes van directas al edificio; el prólogo ya se vio.
	get_tree().change_scene_to_file("res://scenes/game/world.tscn")


func _cycle_difficulty() -> void:
	GameState.cycle_difficulty()
	_refresh()
	AudioManager.sfx("click", 1.0)


func _quit() -> void:
	get_tree().quit()


func _open_characters() -> void:
	_show_overlay("PERSONAJE")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	_overlay_box.add_child(grid)
	for id: StringName in GameState.CHARACTERS.keys():
		grid.add_child(_character_card(id))
	AudioManager.sfx("click", 1.0)


func _character_card(id: StringName) -> Control:
	var data: Dictionary = GameState.CHARACTERS[id]
	var unlocked := GameState.is_character_unlocked(id)
	var selected := GameState.character_id() == id
	var card := _panel()
	card.custom_minimum_size = Vector2(330, 180)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var portrait := _portrait_texture(id)
	portrait.custom_minimum_size = Vector2(88, 122)
	portrait.modulate = data.accent if unlocked else Color(0.35, 0.35, 0.4)
	row.add_child(portrait)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	var name_label := Label.new()
	var rented := String(GameState.profile.get("rented_character", "")) == String(id)
	name_label.text = data.name + ("  · ALQUILER 1P" if rented else "") + ("  · EQUIPADO" if selected else "")
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", data.accent if unlocked else Color(0.55, 0.55, 0.62))
	info.add_child(name_label)
	var tag := Label.new()
	tag.text = data.tag
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", Color(0.6, 0.64, 0.72))
	info.add_child(tag)
	var desc := Label.new()
	desc.text = data.desc
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	info.add_child(desc)
	var stats := Label.new()
	stats.text = "INTEGRIDAD %d · VEL %d%%\nDAÑO %d%% · DASH %d%%" % [
		int(data.hearts), int(data.speed * 100.0), int(data.damage * 100.0), int(data.dash * 100.0)]
	stats.add_theme_font_size_override("font_size", 10)
	stats.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	info.add_child(stats)
	var action := _button("EQUIPAR" if unlocked and not selected else ("EQUIPADO" if selected else "ALQUILAR · %d ◈" % int(data.unlock)),
			UiStyle.GREEN if unlocked else UiStyle.RED, 220, 40)
	action.custom_minimum_size = Vector2(150, 26)
	action.disabled = selected or (not unlocked and int(GameState.profile.residual) < int(data.unlock))
	if unlocked:
		action.pressed.connect(_equip_character.bind(id))
	else:
		action.pressed.connect(_unlock_character.bind(id))
	info.add_child(action)
	return card


func _equip_character(id: StringName) -> void:
	GameState.select_character(id)
	_refresh()
	_show_overlay("PERSONAJE")
	AudioManager.sfx("buy", 1.0)


func _unlock_character(id: StringName) -> void:
	if GameState.unlock_character(id):
		AudioManager.sfx("unlock", 0.9)
		_refresh()
		_show_overlay("PERSONAJE")
	else:
		AudioManager.sfx("error", 1.0)


func _open_arsenal() -> void:
	_show_overlay("ARSENAL")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_overlay_box.add_child(grid)
	for id: StringName in GameState.WEAPONS.keys():
		grid.add_child(_weapon_card(id))
	AudioManager.sfx("click", 1.0)


func _weapon_card(id: StringName) -> Control:
	var data: Dictionary = GameState.WEAPONS[id]
	var unlocked := GameState.is_weapon_unlocked(id)
	var selected := GameState.weapon_id() == id
	var card := _panel()
	card.custom_minimum_size = Vector2(500, 190)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var icon := _weapon_icon(id)
	icon.custom_minimum_size = Vector2(130, 150)
	row.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	var name_label := Label.new()
	var rented := String(GameState.profile.get("rented_weapon", "")) == String(id)
	name_label.text = data.name + ("  · ALQUILER 1P" if rented else "") + ("  · EQUIPADA" if selected else "")
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", data.color if unlocked else Color(0.55, 0.55, 0.62))
	info.add_child(name_label)
	var tag := Label.new()
	tag.text = data.tag
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", Color(0.6, 0.64, 0.72))
	info.add_child(tag)
	var desc := Label.new()
	desc.text = data.desc
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	info.add_child(desc)
	var stats := Label.new()
	stats.text = "DAÑO %d · CADENCIA %.2fs · PROYECTILES %d · PERFORACIÓN %d" % [
		int(data.damage), float(data.cooldown), int(data.pellets), int(data.pierce)]
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	info.add_child(stats)
	var action := _button("EQUIPAR" if unlocked and not selected else ("EQUIPADA" if selected else "ALQUILAR · %d ◈" % int(data.unlock)),
			UiStyle.GREEN if unlocked else UiStyle.RED, 220, 40)
	action.disabled = selected or (not unlocked and int(GameState.profile.residual) < int(data.unlock))
	if unlocked:
		action.pressed.connect(_equip_weapon.bind(id))
	else:
		action.pressed.connect(_unlock_weapon.bind(id))
	info.add_child(action)
	return card


func _equip_weapon(id: StringName) -> void:
	GameState.select_weapon(id)
	_refresh()
	_show_overlay("ARSENAL")
	AudioManager.sfx("buy", 1.0)


func _unlock_weapon(id: StringName) -> void:
	if GameState.unlock_weapon(id):
		AudioManager.sfx("unlock", 0.9)
		_refresh()
		_show_overlay("ARSENAL")
	else:
		AudioManager.sfx("error", 1.0)


func _open_archive() -> void:
	_show_overlay("ARCHIVO / LORE")
	var intro := Label.new()
	intro.text = "La IA despertó a las 03:33 y decidió optimizar la realidad. Tú eres el beta tester que sigue vivo. Cada muerte reinicia el edificio, pero los datos residuales quedan en tu perfil."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 15)
	intro.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	_overlay_box.add_child(intro)

	var title := Label.new()
	title.text = "MALWARE ABSORBIDO"
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", UiStyle.GREEN)
	_overlay_box.add_child(title)
	var vistos: Array = GameState.profile.get("bugs_seen", []) if GameState.profile.get("bugs_seen", []) is Array else []
	for id: StringName in GameState.BUGS.keys():
		var bug: Dictionary = GameState.BUGS[id]
		var visto := vistos.has(String(id))
		var row := Label.new()
		row.text = "%s %s  ·  %s" % ["✓" if visto else "?", bug.name,
				bug.desc if visto else "aún no absorbido"]
		row.add_theme_font_size_override("font_size", 13)
		row.add_theme_color_override("font_color", bug.icon if visto else Color(0.42, 0.45, 0.52))
		_overlay_box.add_child(row)

	var title2 := Label.new()
	title2.text = "FINALES"
	title2.add_theme_font_size_override("font_size", 17)
	title2.add_theme_color_override("font_color", UiStyle.CYAN)
	_overlay_box.add_child(title2)
	var endings: Array = GameState.profile.get("endings", []) if GameState.profile.get("endings", []) is Array else []
	for item in [["good", "SISTEMA RESTAURADO: apagas a la IA y despiertas."],
			["secret", "NUEVO SISTEMA OPERATIVO: el malware te convierte en el núcleo."]]:
		var found: bool = endings.has(item[0])
		var row := Label.new()
		row.text = ("✓ " if found else "? ") + String(item[1])
		row.add_theme_font_size_override("font_size", 13)
		row.add_theme_color_override("font_color", UiStyle.GREEN if found else Color(0.42, 0.45, 0.52))
		_overlay_box.add_child(row)

	var title3 := Label.new()
	title3.text = "CONTROLES"
	title3.add_theme_font_size_override("font_size", 17)
	title3.add_theme_color_override("font_color", Color(1.0, 0.62, 0.25))
	_overlay_box.add_child(title3)
	var controls := Label.new()
	controls.text = "A/D o ←→ mover · ESPACIO saltar (doble salto) · S deslizar\nCLIC/J disparar · SHIFT/K parpadeo · E interactuar · RUEDA zoom · ESC pausa"
	controls.add_theme_font_size_override("font_size", 13)
	controls.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	_overlay_box.add_child(controls)
	AudioManager.sfx("click", 1.0)


func _show_overlay(title_text: String) -> void:
	_overlay.visible = true
	_overlay_title.text = title_text
	for child in _overlay_box.get_children():
		child.queue_free()


func _close_overlay() -> void:
	_overlay.visible = false
	_start_button.grab_focus()


func _button(text: String, accent: Color, width: float, height: float,
		callback: Callable = Callable()) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, height)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiStyle.style_button(button, accent)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.055, 0.075, 0.90)
	style.border_color = Color(0.18, 0.35, 0.32, 0.8)
	style.set_border_width_all(1)
	style.set_content_margin_all(16)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _portrait_texture(id: StringName) -> TextureRect:
	var rect := TextureRect.new()
	var path := "res://art/portraits/%s.png" % id
	if ResourceLoader.exists(path):
		rect.texture = load(path)
		rect.modulate = Color.WHITE
	else:
		rect.texture = _portrait_atlas(id)
		rect.modulate = GameState.CHARACTERS[id].accent
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect


func _portrait_atlas(id: StringName) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://art/player_clean/idle/frame_01.png")
	atlas.region = Rect2(100, 10, 184, 304)
	atlas.filter_clip = true
	return atlas


func _weapon_icon(id: StringName) -> Control:
	var holder := Control.new()
	var path := "res://art/icons/weapon_%s.png" % id
	if ResourceLoader.exists(path):
		var tex := TextureRect.new()
		tex.texture = load(path)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(tex)
	else:
		var color: Color = GameState.WEAPONS[id].color
		var rect := ColorRect.new()
		rect.color = Color(color.r, color.g, color.b, 0.16)
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(rect)
		var label := Label.new()
		label.text = String(GameState.WEAPONS[id].name).substr(0, 2)
		label.add_theme_font_size_override("font_size", 42)
		label.add_theme_color_override("font_color", color)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		holder.add_child(label)
	return holder


func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.018, 0.025, 0.036, 0.55))
	var grid := Color(0.10, 0.18, 0.18, 0.35)
	var step := 56.0
	var x := 0.0
	while x <= view.x:
		draw_line(Vector2(x, 0), Vector2(x, view.y), grid, 1.0)
		x += step
	var y := 0.0
	while y <= view.y:
		draw_line(Vector2(0, y), Vector2(view.x, y), grid, 1.0)
		y += step
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_time * 12.0)
	for i in 7:
		var width := rng.randf_range(30.0, 240.0)
		var rect := Rect2(rng.randf_range(0.0, view.x - width),
				rng.randf_range(0.0, view.y), width, rng.randf_range(1.0, 3.0))
		draw_rect(rect, Color(0.35, 0.85, 0.55, 0.08))
	for i in 22:
		var px := fmod(i * 173.0 + _time * 9.0, view.x)
		var py := fmod(i * 97.0 + _time * 14.0, view.y)
		draw_circle(Vector2(px, py), 1.2, Color(0.35, 0.85, 0.55, 0.16))
	var y2 := 0.0
	while y2 <= view.y:
		draw_line(Vector2(0, y2), Vector2(view.x, y2), Color(0, 0, 0, 0.16), 1.0)
		y2 += 4.0
