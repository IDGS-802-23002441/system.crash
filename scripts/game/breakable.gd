extends Area2D
## Pared agrietada. Los disparos del jugador la rompen y revelan una puerta
## secreta. Se apoya en el grupo "damageable" para recibir impactos.

signal broken(at: Vector2)

var size: Vector2 = Vector2(46, 150)
var health: int = 4
var _flash: float = 0.0
var _time: float = 0.0


func setup(rect: Rect2) -> void:
	position = rect.position + rect.size * 0.5
	size = rect.size


func _ready() -> void:
	collision_layer = 4
	add_to_group("damageable")
	add_to_group("breakable")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	z_index = 2


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func hit(amount: int) -> void:
	health -= amount
	_flash = 0.12
	if health <= 0:
		broken.emit(global_position)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector2(1.3, 0.2), 0.18)
		tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
		tween.tween_callback(queue_free)
	queue_redraw()


func _draw() -> void:
	var half := size * 0.5
	var base := Color(0.20, 0.20, 0.24) if _flash <= 0.0 else Color(1.0, 0.9, 0.8)
	draw_rect(Rect2(-half, size), base)
	draw_rect(Rect2(-half, size), Color(0.05, 0.05, 0.07), false, 2.0)
	var crack := Color(0.95, 0.35, 0.55, 0.9)
	draw_line(Vector2(-6, -half.y + 8), Vector2(9, -20), crack, 2.0)
	draw_line(Vector2(9, -20), Vector2(-8, 12), crack, 2.0)
	draw_line(Vector2(-8, 12), Vector2(6, half.y - 8), crack, 2.0)
	for i in 3:
		var y := -half.y + 18.0 + i * (size.y - 36.0) * 0.5
		draw_line(Vector2(-half.x, y), Vector2(half.x, y + 8.0),
				Color(0.35, 0.85, 0.55, 0.12), 1.0)
	draw_circle(Vector2(0.0, 0.0), 3.0 + sin(_time * 8.0), crack)
