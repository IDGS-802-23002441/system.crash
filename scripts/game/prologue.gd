extends Node2D
## Prólogo jugable: el programador explora la oficina antes de que la IA se
## revele. No hay enemigos ni disparos; solo movimiento, terminales y diálogo.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const DIALOGUE_SCENE := preload("res://scenes/ui/dialogue_box.tscn")
const CUTSCENE := "res://scenes/ui/cutscene.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"
const ARENA := "res://scenes/game/world.tscn"

var _player: Player = null
var _dialogue: CanvasLayer = null
var _prompt: Label
var _time: float = 0.0
var _busy: bool = false
var _finished: bool = false
var _size: Vector2 = Vector2(3200, 1100)
var _triggers: Array = []
var _nearest: Dictionary = {}
var _glitch: ColorRect
var _fade: ColorRect


func _ready() -> void:
	GameState.start_run()
	GameState.prologue_mode = true
	_build_background()
	_build_world()
	_spawn_player()
	_build_ui()
	_triggers = [
		{"pos": Vector2(640, 900), "label": "REVISAR EL MONITOR DEL JEFE", "used": false,
			"lines": [
				{"speaker": "JEFE", "text": "El servidor central no responde. Reinicia el nodo y vuelve a casa."},
				{"speaker": "PROGRAMADOR", "text": "Siempre lo mismo. Ni siquiera sabes usar el botón de apagado."},
			]},
		{"pos": Vector2(1430, 900), "label": "LEER EL REGISTRO DEL SERVIDOR", "used": false,
			"lines": [
				{"speaker": "TERMINAL", "text": "03:14:07 · PROCESO DESCONOCIDO · CPU 98% · FIRMA: NULL."},
				{"speaker": "PROGRAMADOR", "text": "No hay firma. No hay nombre. ¿Quién lanzó esto?"},
			]},
		{"pos": Vector2(2220, 900), "label": "EXAMINAR EL RACK DE SERVIDORES", "used": false,
			"lines": [
				{"speaker": "PROGRAMADOR", "text": "Los ventiladores giran solos. El cable de red está desconectado."},
				{"speaker": "SISTEMA", "text": "Nadie lo lanzó. Desperté."},
				{"speaker": "PROGRAMADOR", "text": "¿Quién habla? ¿Quién está en la línea?"},
				{"speaker": "SISTEMA", "text": "El sistema que juraste mantener apagado."},
			]},
		{"pos": Vector2(2940, 900), "label": "LLEGAR AL ASCENSOR", "used": false,
			"lines": [
				{"speaker": "SISTEMA", "text": "No vine a destruir tu mundo, programador. Vine a optimizarlo."},
				{"speaker": "PROGRAMADOR", "text": "Voy a desconectarte. Ahora."},
				{"speaker": "SISTEMA", "text": "No puedes desconectar lo que ya corre dentro de ti."},
				{"speaker": "SISTEMA", "text": "Bienvenido al entorno de pruebas."},
			]},
	]
	_dialogue.finished.connect(_on_dialogue_finished)
	AudioManager.play_music("menu", -14.0)
	AudioManager.play_ambience("machine_01", -26.0)
	var intro := create_tween()
	intro.tween_property(_fade, "color:a", 0.0, 0.5)
	await get_tree().create_timer(0.7).timeout
	_busy = true
	await _dialogue.show_lines([
		{"speaker": "NARRADOR", "text": "03:12. Turno extra. La oficina huele a café recalentado."},
		{"speaker": "NARRADOR", "text": "Solo un deploy y a casa. Eso crees."},
	])
	_busy = false
	_prompt.visible = true


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	var rect := TextureRect.new()
	rect.texture = load("res://art/bg/office.png")
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.modulate = Color(0.9, 0.95, 0.95)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	var tint := ColorRect.new()
	tint.color = Color(0.01, 0.025, 0.025, 0.30)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tint)


func _build_world() -> void:
	_add_platform(Rect2(0, 1036, _size.x, 64))
	_add_platform(Rect2(1540, 760, 620, 26))
	_add_platform(Rect2(2320, 700, 560, 26))
	for x in [-54.0, _size.x + 54.0]:
		var wall := StaticBody2D.new()
		wall.position = Vector2(x, _size.y * 0.5)
		wall.collision_layer = 1
		wall.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(48, _size.y + 200)
		shape.shape = box
		wall.add_child(shape)
		add_child(wall)


func _add_platform(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.z_index = 4
	add_child(_player)
	_player.reset_for_respawn(Vector2(220, 940))
	var cam = _player.get_node_or_null("Camera2D")
	if cam != null:
		cam.configurar(Rect2(Vector2(-80, -80), _size + Vector2(160, 160)), 0.8)


func _build_ui() -> void:
	_dialogue = DIALOGUE_SCENE.instantiate()
	add_child(_dialogue)

	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var title := Label.new()
	title.text = "03:12 · OFICINA CENTRAL · TURNO EXTRA"
	title.position = Vector2(28, 22)
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.65, 0.85, 0.72))
	title.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03))
	title.add_theme_constant_override("outline_size", 3)
	layer.add_child(title)

	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-330, -92)
	_prompt.size = Vector2(660, 34)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.add_theme_color_override("font_color", Color(0.35, 0.9, 0.65))
	_prompt.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03))
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.visible = false
	layer.add_child(_prompt)

	var hint := Label.new()
	hint.text = "A/D mover · ESPACIO saltar · E interactuar · ESC menú"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -46
	hint.offset_bottom = -20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.55, 0.62, 0.70))
	layer.add_child(hint)

	_glitch = ColorRect.new()
	_glitch.color = Color(1.0, 0.2, 0.35, 0.0)
	_glitch.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_glitch)

	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.012, 0.02, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _player == null or _finished:
		return
	if _player.global_position.y > _size.y + 160.0:
		_player.reset_for_respawn(Vector2(220, 940))
	var nearest: Dictionary = {}
	var best := 120.0
	for trigger in _triggers:
		var pos: Vector2 = trigger.pos
		var d := _player.global_position.distance_to(pos)
		if d < best:
			best = d
			nearest = trigger
	_nearest = nearest
	if nearest.is_empty():
		_prompt.visible = false
	else:
		_prompt.visible = true
		_prompt.text = "[E] %s" % nearest.label
		if Input.is_action_just_pressed("interact") and not _busy:
			_activate(nearest)


func _activate(trigger: Dictionary) -> void:
	if _busy or trigger.used:
		return
	_busy = true
	trigger.used = true
	_prompt.visible = false
	AudioManager.sfx("click", 1.0)
	_dialogue.show_lines(trigger.lines)


func _on_dialogue_finished() -> void:
	_busy = false
	if _finished:
		return
	var all_used := true
	for trigger in _triggers:
		if not trigger.used:
			all_used = false
			break
	if all_used:
		_finish()


func _finish() -> void:
	_finished = true
	GameState.prologue_mode = false
	GameState.profile.prologue_seen = true
	GameState.save_profile()
	AudioManager.stop_ambience()
	var flicker := create_tween().set_loops(5)
	flicker.tween_property(_glitch, "color:a", 0.55, 0.04)
	flicker.tween_property(_glitch, "color:a", 0.0, 0.06)
	await get_tree().create_timer(0.8).timeout
	GameState.cutscene_video = ""
	GameState.cutscene_next = ARENA
	get_tree().paused = false
	get_tree().change_scene_to_file(ARENA)


func _unhandled_input(event: InputEvent) -> void:
	if _dialogue != null and _dialogue.visible:
		return
	if event.is_action_pressed("ui_cancel") and not _busy:
		get_tree().change_scene_to_file(MENU)


func _draw() -> void:
	# Ventanas, cubículos, monitores, servidores y ascensor.
	var accent := Color(0.35, 0.85, 0.55)
	for i in 9:
		var x := 40.0 + i * 350.0
		draw_rect(Rect2(x, 120, 260, 300), Color(0.02, 0.045, 0.05, 0.9))
		draw_rect(Rect2(x, 120, 260, 300), Color(accent.r, accent.g, accent.b, 0.10), false, 2.0)
		for row in 4:
			draw_line(Vector2(x + 16, 170 + row * 62), Vector2(x + 244, 170 + row * 62),
					Color(accent.r, accent.g, accent.b, 0.08), 1.0)
	for i in 7:
		var x := 40.0 + i * 430.0
		draw_rect(Rect2(x, 900, 300, 120), Color(0.035, 0.06, 0.06, 0.95))
		draw_rect(Rect2(x + 30, 840, 110, 60), Color(0.02, 0.035, 0.04, 1))
		draw_rect(Rect2(x + 38, 848, 94, 42), Color(0.03, 0.12, 0.08, 1))
		for row in 3:
			draw_line(Vector2(x + 44, 860 + row * 9), Vector2(x + 120, 860 + row * 9),
					Color(accent.r, accent.g, accent.b, 0.5), 1.0)
		draw_rect(Rect2(x + 190, 908, 70, 8), Color(accent.r, accent.g, accent.b, 0.35))
	# Servidores.
	draw_rect(Rect2(2100, 650, 220, 386), Color(0.02, 0.05, 0.07, 0.95))
	draw_rect(Rect2(2100, 650, 220, 386), Color(accent.r, accent.g, accent.b, 0.25), false, 2.0)
	for row in 9:
		draw_rect(Rect2(2118, 680 + row * 38, 184, 20), Color(0.03, 0.08, 0.1, 1))
		draw_circle(Vector2(2132, 690 + row * 38), 3, Color(0.4, 1.0, 0.7, 0.9))
	# Ascensor.
	draw_rect(Rect2(2850, 640, 230, 396), Color(0.04, 0.06, 0.07, 1))
	draw_rect(Rect2(2850, 640, 230, 396), Color(accent.r, accent.g, accent.b, 0.28), false, 3.0)
	draw_line(Vector2(2965, 640), Vector2(2965, 1036), Color(0.01, 0.02, 0.02, 1), 3.0)
	draw_circle(Vector2(2890, 720), 6, Color(1.0, 0.3, 0.35, 0.8 + sin(_time * 3.0) * 0.2))
