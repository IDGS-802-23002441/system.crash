class_name CombatDoor
extends Node2D
## Puerta de combate reversible. Se cierra al entrar a una sala con enemigos
## y se abre al limpiarla. Bloquea al jugador, no a las balas.

var size: Vector2 = Vector2(40, 190)
var accent: Color = Color(0.35, 0.85, 0.55)
var closed: bool = false
var _body: StaticBody2D
var _shape: CollisionShape2D
var _time: float = 0.0


func setup(rect: Rect2, color: Color) -> void:
	position = rect.get_center()
	size = rect.size
	accent = color


func _ready() -> void:
	z_index = 3
	_body = StaticBody2D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.disabled = true
	_body.add_child(_shape)
	add_child(_body)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if closed:
		queue_redraw()


func close() -> void:
	if closed:
		return
	closed = true
	_shape.set_deferred("disabled", false)
	AudioManager.sfx("phase", 0.9, -5.0)
	queue_redraw()


func open() -> void:
	if not closed:
		return
	closed = false
	_shape.set_deferred("disabled", true)
	AudioManager.sfx("unlock", 0.8, -6.0)
	queue_redraw()


func _draw() -> void:
	var half := size * 0.5
	if not closed:
		draw_rect(Rect2(-half, size), Color(accent.r, accent.g, accent.b, 0.06))
		draw_line(Vector2(-half.x, -half.y), Vector2(-half.x, half.y), Color(accent, 0.22), 2.0)
		draw_line(Vector2(half.x, -half.y), Vector2(half.x, half.y), Color(accent, 0.22), 2.0)
		return
	draw_rect(Rect2(-half, size), Color(0.035, 0.045, 0.055, 0.98))
	draw_rect(Rect2(-half, size), Color(1.0, 0.22, 0.26, 0.85), false, 2.0)
	for i in 5:
		var y := -half.y + 18.0 + i * 36.0
		draw_rect(Rect2(-half.x + 4, y, size.x - 8, 6), Color(0.08, 0.10, 0.12))
		var pulse := 0.35 + 0.35 * sin(_time * 8.0 + i)
		draw_line(Vector2(-half.x + 6, y + 3), Vector2(half.x - 6, y + 3),
				Color(1.0, 0.18, 0.22, pulse), 2.0)
	draw_circle(Vector2(0, 0), 5.0 + sin(_time * 8.0) * 1.5, Color(1.0, 0.25, 0.28, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(-half.x, half.y - 8), "LOCK",
			HORIZONTAL_ALIGNMENT_CENTER, size.x, 7, Color(1.0, 0.45, 0.45, 0.85))
