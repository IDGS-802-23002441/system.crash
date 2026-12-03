extends Control
## Pantalla final: resumen de la partida, datos residuales ganados y acceso a
## un nuevo intento o al menú para gastar desbloqueos.

const MENU := "res://scenes/ui/main_menu.tscn"
const ARENA := "res://scenes/game/world.tscn"

var _reward: int = 0
var _victory: bool = false
var _time: float = 0.0
var _title: Label
var _retry: Button


func _ready() -> void:
	_victory = GameState.victory
	if GameState.run_active:
		_reward = GameState.finish_run(_victory)
	else:
		_reward = GameState.last_reward
	_build()
	AudioManager.stop_ambience()
	AudioManager.play_music("menu", -13.0)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _title != null:
		_title.modulate = Color(1, 1, 1, 1) if randf() > 0.08 else Color(1.4, 0.5, 0.7, 1)
	queue_redraw()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 100)
	margin.add_theme_constant_override("margin_right", 100)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)

	var kicker := Label.new()
	kicker.text = "// RESULTADO DE EJECUCIÓN"
	kicker.add_theme_color_override("font_color", UiStyle.CYAN)
	kicker.add_theme_font_size_override("font_size", 14)
	box.add_child(kicker)

	_title = Label.new()
	_title.text = "SISTEMA RESTAURADO" if _victory else "PROCESO TERMINADO"
	_title.add_theme_font_size_override("font_size", 58)
	_title.add_theme_color_override("font_color", UiStyle.GREEN if _victory else UiStyle.RED)
	_title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	_title.add_theme_constant_override("outline_size", 8)
	box.add_child(_title)

	var subtitle := Label.new()
	if _victory:
		var secret: bool = GameState.bugs.size() >= 6
		subtitle.text = "Inyectaste el kill-switch. " + ("El malware te convirtió en el nuevo sistema operativo." if secret else "Despiertas en la oficina, con la taza aún caliente.")
	else:
		subtitle.text = "Tus datos se corrompieron en el mundo %d. La IA sigue ejecutándose." % (GameState.level_index + 1)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.78, 0.86))
	subtitle.add_theme_font_size_override("font_size", 16)
	box.add_child(subtitle)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(700, 2)
	line.color = Color(UiStyle.GREEN.r, UiStyle.GREEN.g, UiStyle.GREEN.b, 0.7) if _victory else Color(UiStyle.RED.r, UiStyle.RED.g, UiStyle.RED.b, 0.7)
	box.add_child(line)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	box.add_child(spacer)

	var stats_panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.92)
	style.border_color = Color(0.2, 0.35, 0.32, 0.8)
	style.set_border_width_all(1)
	style.set_content_margin_all(18)
	stats_panel.add_theme_stylebox_override("panel", style)
	stats_panel.custom_minimum_size = Vector2(760, 0)
	box.add_child(stats_panel)

	var stats := GridContainer.new()
	stats.columns = 4
	stats.add_theme_constant_override("h_separation", 26)
	stats.add_theme_constant_override("v_separation", 8)
	stats_panel.add_child(stats)
	_stat(stats, "PUNTAJE", "%06d" % GameState.score)
	_stat(stats, "RÉCORD", "%06d" % int(GameState.profile.get("best_score", 0)))
	_stat(stats, "CORRUPCIÓN", "%d%%" % int(round((1.0 - float(GameState.hearts) / maxf(float(GameState.max_hearts), 1.0)) * 100.0)))
	_stat(stats, "MUNDO", "%d/4" % (GameState.level_index + 1))
	_stat(stats, "SALAS LIMPIAS", "%d" % GameState.rooms_cleared)
	_stat(stats, "BAJAS", "%d" % GameState.kills)
	_stat(stats, "SECRETOS", "%d" % GameState.secrets_found)
	_stat(stats, "TIEMPO", _format_time(GameState.run_time))
	_stat(stats, "MALWARE", "%d" % GameState.bugs.size())
	_stat(stats, "ARMA", GameState.last_weapon_name())
	_stat(stats, "PERSONAJE", GameState.last_character_name())
	_stat(stats, "FINAL", "SECRETO" if _victory and GameState.bugs.size() >= 6 else ("BUENO" if _victory else "—"))

	var reward := Label.new()
	reward.text = "◈ +%d DATOS RESIDUALES  ·  PERFIL: %d" % [_reward, int(GameState.profile.get("residual", 0))]
	reward.add_theme_font_size_override("font_size", 22)
	reward.add_theme_color_override("font_color", Color(0.35, 0.95, 0.72))
	box.add_child(reward)

	var hint := Label.new()
	hint.text = "Los datos residuales alquilan PERSONAJE y ARMA para la siguiente partida. Al morir, el alquiler se consume."
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	box.add_child(hint)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 10)
	box.add_child(spacer2)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_retry = Button.new()
	_retry.text = "NUEVO INTENTO"
	_retry.custom_minimum_size = Vector2(250, 52)
	UiStyle.style_button(_retry, UiStyle.GREEN)
	_retry.pressed.connect(_retry_run)
	row.add_child(_retry)
	var menu := Button.new()
	menu.text = "MENÚ / DESBLOQUEOS"
	menu.custom_minimum_size = Vector2(250, 52)
	UiStyle.style_button(menu, UiStyle.CYAN)
	menu.pressed.connect(_menu)
	row.add_child(menu)
	var quit := Button.new()
	quit.text = "SALIR"
	quit.custom_minimum_size = Vector2(160, 52)
	UiStyle.style_button(quit, UiStyle.RED)
	quit.pressed.connect(func() -> void: get_tree().quit())
	row.add_child(quit)

	var footer := Label.new()
	footer.text = "SYSTEM.CRASH() · cada muerte es una nueva ejecución"
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.42, 0.47, 0.56))
	box.add_child(footer)
	_retry.grab_focus()


func _stat(grid: GridContainer, label: String, value: String) -> void:
	var name_label := Label.new()
	name_label.text = label
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	grid.add_child(name_label)
	var value_label := Label.new()
	value_label.text = value
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	grid.add_child(value_label)


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]


func _retry_run() -> void:
	GameState.start_run()
	get_tree().change_scene_to_file(ARENA)


func _menu() -> void:
	get_tree().change_scene_to_file(MENU)


func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.015, 0.022, 0.032, 1))
	var accent := UiStyle.GREEN if _victory else UiStyle.RED
	var step := 48.0
	var x := 0.0
	while x <= view.x:
		draw_line(Vector2(x, 0), Vector2(x, view.y), Color(0.07, 0.10, 0.13), 1.0)
		x += step
	var y := 0.0
	while y <= view.y:
		draw_line(Vector2(0, y), Vector2(view.x, y), Color(0.07, 0.10, 0.13), 1.0)
		y += step
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_time * 10.0)
	for i in 9:
		var width := rng.randf_range(40.0, 280.0)
		var rect := Rect2(rng.randf_range(0.0, view.x - width),
				rng.randf_range(0.0, view.y), width, rng.randf_range(1.0, 3.0))
		draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.10))
	var y2 := 0.0
	while y2 <= view.y:
		draw_line(Vector2(0, y2), Vector2(view.x, y2), Color(0, 0, 0, 0.14), 1.0)
		y2 += 4.0
