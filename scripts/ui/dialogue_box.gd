extends CanvasLayer
## Caja de diálogo modal con efecto de máquina de escribir. Pausa el árbol
## mientras está visible; ESPACIO/ENTER/CLIC revela o avanza.

signal finished

var _root: Control
var _speaker: Label
var _text: Label
var _hint: Label
var _typing: bool = false
var _skip: bool = false
var _advance: bool = false
var _active: bool = false


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.02, 0.28)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 70
	panel.offset_right = -70
	panel.offset_top = -230
	panel.offset_bottom = -38
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.04, 0.05, 0.96)
	style.border_color = Color(0.35, 0.85, 0.55, 0.7)
	style.set_border_width_all(2)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 18)
	_speaker.add_theme_color_override("font_color", Color(0.35, 0.85, 0.55))
	_speaker.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03))
	_speaker.add_theme_constant_override("outline_size", 4)
	box.add_child(_speaker)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 25)
	_text.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	_text.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.03))
	_text.add_theme_constant_override("outline_size", 3)
	_text.custom_minimum_size = Vector2(0, 92)
	box.add_child(_text)

	_hint = Label.new()
	_hint.text = "[ESPACIO / CLIC]"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	box.add_child(_hint)


func show_lines(lines: Array, pause_tree: bool = true) -> void:
	if _active:
		return
	_active = true
	visible = true
	if pause_tree:
		get_tree().paused = true
	for line in lines:
		var speaker := String(line.get("speaker", "SISTEMA"))
		var full := String(line.get("text", ""))
		_speaker.text = speaker
		match speaker:
			"PROGRAMADOR":
				_speaker.add_theme_color_override("font_color", Color(0.35, 0.85, 0.55))
			"SISTEMA":
				_speaker.add_theme_color_override("font_color", Color(1.0, 0.32, 0.48))
			"JEFE":
				_speaker.add_theme_color_override("font_color", Color(0.25, 0.82, 0.92))
			_:
				_speaker.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
		_text.text = ""
		_typing = true
		_skip = false
		var index := 0
		while index < full.length():
			if _skip:
				_text.text = full
				break
			index += 1
			_text.text = full.substr(0, index)
			await get_tree().create_timer(0.016, true, false, true).timeout
		_typing = false
		_advance = false
		while not _advance:
			await get_tree().process_frame
	visible = false
	_active = false
	if pause_tree:
		get_tree().paused = false
	finished.emit()


func _exit_tree() -> void:
	if get_tree() != null:
		get_tree().paused = false
	_active = false


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		return
	var advance := event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if not advance:
		return
	if _typing:
		_skip = true
	else:
		_advance = true
	get_viewport().set_input_as_handled()
