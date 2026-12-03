extends CanvasLayer
## HUD de la partida: corrupción, arma, datos, mapa de sala, objetivo, barra del
## jefe, mensajes, interacción y menú de pausa.

signal pause_menu_requested

@onready var score_label: Label = $Root/ScoreLabel
@onready var lives_label: Label = $Root/LivesLabel
@onready var data_label: Label = $Root/DataLabel
@onready var level_label: Label = $Root/LevelLabel
@onready var objective_label: Label = $Root/ObjectiveLabel
@onready var boss_box: VBoxContainer = $Root/BossBox
@onready var boss_name: Label = $Root/BossBox/BossName
@onready var boss_bar: ProgressBar = $Root/BossBox/BossBar
@onready var message_label: Label = $Root/MessageLabel
@onready var damage_flash: ColorRect = $Root/DamageFlash
@onready var bugs_label: Label = $Root/BugsLabel
@onready var hint_label: Label = $Root/HintLabel
@onready var pause_layer: Control = $Root/PauseLayer
@onready var resume_button: Button = $Root/PauseLayer/Center/Box/Resume
@onready var menu_button: Button = $Root/PauseLayer/Center/Box/Menu
@onready var screen_fx = $Root/ScreenFX

var _message_tween: Tween = null
var _boss_titulo: String = "LA SINGULARIDAD"
var _weapon_label: Label
var _prompt_label: Label
var _map_row: HBoxContainer
var _map_label: Label
var _corruption_bar: ProgressBar
var _fade: ColorRect
var _fade_tween: Tween = null
var _last_hearts: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.score_changed.connect(_on_score_changed)
	GameState.hearts_changed.connect(_on_hearts_changed)
	GameState.data_changed.connect(_on_data_changed)
	GameState.bugs_changed.connect(_update_bugs)
	GameState.shield_changed.connect(_on_shield_changed)
	UiStyle.style_button(resume_button, UiStyle.CYAN)
	UiStyle.style_button(menu_button, UiStyle.RED)
	resume_button.pressed.connect(_toggle_pause)
	menu_button.pressed.connect(_request_menu)
	pause_layer.visible = false
	boss_box.visible = false
	message_label.modulate.a = 0.0
	damage_flash.color = Color(1.0, 0.12, 0.25, 0.0)
	hint_label.text = "A/D mover · ESPACIO saltar · S deslizar (esquiva disparos) · CLIC disparar · SHIFT parpadeo · E interactuar · ESC pausa"
	_build_extra_ui()
	_update_score(GameState.score)
	_on_hearts_changed(GameState.hearts, GameState.max_hearts)
	_update_data(GameState.data_fragments)
	_update_bugs()


func _build_extra_ui() -> void:
	lives_label.add_theme_font_size_override("font_size", 16)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 50
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.012, 0.02, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)

	_corruption_bar = ProgressBar.new()
	_corruption_bar.position = Vector2(190, 57)
	_corruption_bar.size = Vector2(172, 12)
	_corruption_bar.custom_minimum_size = Vector2(172, 12)
	_corruption_bar.max_value = 100.0
	_corruption_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.06, 0.035, 0.06, 0.94)
	bar_bg.border_color = Color(0.85, 0.25, 0.40, 0.85)
	bar_bg.set_border_width_all(1)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(1.0, 0.16, 0.36, 1.0)
	_corruption_bar.add_theme_stylebox_override("background", bar_bg)
	_corruption_bar.add_theme_stylebox_override("fill", bar_fill)
	$Root.add_child(_corruption_bar)

	_weapon_label = Label.new()
	_weapon_label.position = Vector2(28, 84)
	_weapon_label.size = Vector2(420, 24)
	_weapon_label.add_theme_font_size_override("font_size", 14)
	_weapon_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.95))
	_weapon_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	_weapon_label.add_theme_constant_override("outline_size", 3)
	$Root.add_child(_weapon_label)

	_prompt_label = Label.new()
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_label.position = Vector2(-300, -176)
	_prompt_label.size = Vector2(600, 30)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 18)
	_prompt_label.add_theme_color_override("font_color", Color(0.35, 0.9, 0.65))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	_prompt_label.add_theme_constant_override("outline_size", 5)
	_prompt_label.visible = false
	$Root.add_child(_prompt_label)

	_map_label = Label.new()
	_map_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map_label.position = Vector2(-360, 52)
	_map_label.size = Vector2(332, 20)
	_map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_map_label.add_theme_font_size_override("font_size", 12)
	_map_label.add_theme_color_override("font_color", Color(0.55, 0.60, 0.70))
	$Root.add_child(_map_label)

	_map_row = HBoxContainer.new()
	_map_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_map_row.position = Vector2(-360, 76)
	_map_row.size = Vector2(332, 12)
	_map_row.alignment = BoxContainer.ALIGNMENT_END
	_map_row.add_theme_constant_override("separation", 4)
	$Root.add_child(_map_row)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_layer.visible = paused
	if paused:
		resume_button.grab_focus()
	else:
		get_viewport().gui_release_focus()


func _request_menu() -> void:
	get_tree().paused = false
	pause_menu_requested.emit()


func set_level(level_name: String, subtitle: String) -> void:
	level_label.text = "%s  ·  %s" % [level_name, subtitle]


func set_objective(text: String) -> void:
	objective_label.text = text


func set_weapon(weapon_name: String, color: Color) -> void:
	_weapon_label.text = "ARMA: %s" % weapon_name
	_weapon_label.add_theme_color_override("font_color", color)


func set_room_map(world_index: int, room_index: int, secret_found: bool) -> void:
	for child in _map_row.get_children():
		child.queue_free()
	_map_label.text = "SALA %d/%d%s" % [mini(room_index + 1, LevelData.MAIN_ROOMS),
			LevelData.MAIN_ROOMS, " · SECRETO" if secret_found else ""]
	for i in LevelData.MAIN_ROOMS:
		var box := ColorRect.new()
		box.custom_minimum_size = Vector2(30, 8)
		var current: bool = i == room_index
		var past: bool = i < room_index
		if current:
			box.color = Color(0.35, 0.85, 0.55)
		elif past:
			box.color = Color(0.22, 0.45, 0.32)
		else:
			box.color = Color(0.16, 0.18, 0.22)
		_map_row.add_child(box)
	if secret_found:
		var secret := ColorRect.new()
		secret.custom_minimum_size = Vector2(16, 8)
		secret.color = Color(1.0, 0.42, 0.75)
		_map_row.add_child(secret)


func set_zone_map(zone_index: int, rooms: Array, current_room: int,
		boss_ready: bool, threat: int) -> void:
	for child in _map_row.get_children():
		child.queue_free()
	var total := LevelData.worlds().size()
	_map_label.text = "SECTOR %d/%d · AMENAZA %d%s" % [
		zone_index + 1, total, threat, " · JEFE ABIERTO" if boss_ready else ""]
	for i in LevelData.MAIN_ROOMS:
		var box := ColorRect.new()
		box.custom_minimum_size = Vector2(30, 8)
		var state: Dictionary = rooms[i] if i < rooms.size() else {}
		var is_boss := i == WorldLayout.BOSS_INDEX
		var cleared := bool(state.get("cleared", false))
		if i == current_room:
			box.color = Color(1.0, 0.82, 0.32)
		elif is_boss and boss_ready:
			box.color = Color(1.0, 0.28, 0.35)
		elif cleared:
			box.color = Color(0.30, 0.78, 0.48)
		elif i == 0:
			box.color = Color(0.24, 0.48, 0.72)
		elif is_boss:
			box.color = Color(0.35, 0.12, 0.16)
		else:
			box.color = Color(0.16, 0.18, 0.22)
		_map_row.add_child(box)


func show_prompt(text: String) -> void:
	_prompt_label.text = text
	_prompt_label.visible = true


func hide_prompt() -> void:
	_prompt_label.visible = false


func show_message(text: String, duration: float = 2.8) -> void:
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	message_label.text = text
	message_label.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_interval(duration)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.5)


func flash_damage() -> void:
	damage_flash.color = Color(1.0, 0.12, 0.25, 0.42)
	var tween := create_tween()
	tween.tween_property(damage_flash, "color:a", 0.0, 0.55)


func show_boss(boss_title: String, maximum: int) -> void:
	_boss_titulo = boss_title
	boss_box.visible = true
	boss_name.text = boss_title
	boss_bar.max_value = maximum
	boss_bar.value = maximum


func hide_boss() -> void:
	boss_box.visible = false


func update_boss(current: int, maximum: int) -> void:
	boss_bar.max_value = maximum
	boss_bar.value = current
	boss_name.text = "%s · %d/%d" % [_boss_titulo, current, maximum]


func fade_in(duration: float = 0.4) -> void:
	if _fade == null:
		return
	_fade.color.a = 1.0
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", 0.0, duration)
	await _fade_tween.finished


func fade_out(duration: float = 0.4) -> void:
	if _fade == null:
		return
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", 1.0, duration)
	await _fade_tween.finished


func _on_score_changed(value: int) -> void:
	_update_score(value)


func _on_hearts_changed(value: int, maximum: int) -> void:
	if _last_hearts >= 0 and value > _last_hearts:
		show_message("INTEGRIDAD RESTAURADA +%d" % (value - _last_hearts), 1.2)
	_last_hearts = value
	var ratio := 1.0 - float(value) / maxf(float(maximum), 1.0)
	var pct := int(round(clampf(ratio, 0.0, 1.0) * 100.0))
	lives_label.text = "INTEGRIDAD %d/%d" % [value, maximum]
	lives_label.add_theme_color_override("font_color",
			Color(1.0, 0.30, 0.48) if pct >= 60 else Color(1.0, 0.56, 0.70))
	if _corruption_bar != null:
		_corruption_bar.value = pct
	if screen_fx != null:
		screen_fx.health_ratio = float(value) / maxf(float(maximum), 1.0)


func _on_shield_changed(ready: bool) -> void:
	if ready:
		show_message("SANDBOX ACTIVO · ABSORBE 1 GOLPE", 1.8)


func _update_bugs() -> void:
	if GameState.bugs.is_empty():
		bugs_label.text = "MALWARE: NINGUNO"
		return
	var nombres: Array[String] = []
	for id: StringName in GameState.bugs:
		nombres.append(GameState.BUGS[id].name)
	bugs_label.text = "MALWARE: " + " · ".join(nombres)


func _on_data_changed(value: int) -> void:
	_update_data(value)


func _update_score(value: int) -> void:
	score_label.text = "PUNTAJE  %06d" % value


func _update_data(value: int) -> void:
	data_label.text = "FRAGMENTOS  ◈ %02d" % value
	data_label.modulate = Color(1.6, 1.8, 1.8)
	var tween := create_tween()
	tween.tween_property(data_label, "modulate", Color.WHITE, 0.35)
