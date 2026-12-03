class_name SecurityDoor
extends Node2D
## Compuerta física de seguridad. Bloquea el paso con cuerpo estático y se
## abre cuando el mundo lo decide. No es un portal ni cambia de escena.

var size: Vector2 = Vector2(40, 190)
var accent: Color = Color(0.35, 0.85, 0.55)
var label: String = "BLOQUEADO"
var open_state: bool = false
var _body: StaticBody2D
var _time: float = 0.0


func setup(rect: Rect2, color: Color, text: String) -> void:
	position = rect.get_center()
	size = rect.size
	accent = color
	label = text


func _ready() -> void:
	z_index = 3
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	_body.add_child(shape)
	add_child(_body)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func is_open() -> bool:
	return open_state


func open() -> void:
	if open_state:
		return
	open_state = true
	if _body != null:
		_body.queue_free()
	AudioManager.sfx("unlock", 1.0)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.45)
	tween.parallel().tween_property(self, "position:y", position.y - 120.0, 0.45)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var half := size * 0.5
	var rect := Rect2(-half, size)
	draw_rect(rect, Color(0.08, 0.10, 0.11))
	draw_rect(rect, Color(1.0, 0.18, 0.22, 0.75), false, 2.0)
	for i in 4:
		var y := -half.y + 26.0 + i * 42.0
		draw_rect(Rect2(-half.x + 4, y, size.x - 8, 8), Color(0.02, 0.02, 0.025, 0.8))
		draw_line(Vector2(-half.x + 6, y), Vector2(half.x - 6, y), Color(accent, 0.20), 1.0)
	# Marcas de peligro.
	for i in 3:
		var y := -half.y + 14.0 + i * 62.0
		draw_line(Vector2(-half.x, y), Vector2(half.x, y + 18), Color(1.0, 0.55, 0.18, 0.35), 4.0)
	# Cerradura y piloto.
	var pulse := 0.55 + sin(_time * 6.0) * 0.3
	draw_circle(Vector2(0, -half.y + 20), 4.0, Color(1.0, 0.20, 0.28, pulse))
	draw_circle(Vector2(0, -half.y + 20), 9.0, Color(1.0, 0.20, 0.28, 0.10))
	draw_string(ThemeDB.fallback_font, Vector2(-half.x, half.y - 12), label,
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(1.0, 0.45, 0.45, 0.85))
