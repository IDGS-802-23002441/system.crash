extends AnimatableBody2D
## Plataforma móvil de las salas verticales. Se mueve en seno sobre un eje.

var size: Vector2 = Vector2(220, 22)
var origin: Vector2 = Vector2.ZERO
var axis: Vector2 = Vector2.RIGHT
var distance: float = 200.0
var speed: float = 1.0
var _time: float = 0.0
var _accent: Color = Color(0.25, 0.82, 0.92)


func setup(at: Vector2, medida: Vector2, direction: Vector2, recorrido: float,
		velocidad: float, accent: Color) -> void:
	origin = at
	position = at
	size = medida
	axis = direction.normalized()
	distance = recorrido
	speed = velocidad
	_accent = accent


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	z_index = 0
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	position = origin + axis * sin(_time * speed) * distance


func _draw() -> void:
	var half := size * 0.5
	draw_rect(Rect2(-half, size), Color(0.06, 0.08, 0.10, 0.95))
	draw_rect(Rect2(-half, size), _accent, false, 2.0)
	draw_line(Vector2(-half.x + 6.0, -half.y + 3.0),
			Vector2(half.x - 6.0, -half.y + 3.0), _accent, 2.0)
	for i in 3:
		var x := -half.x + 20.0 + i * (size.x - 40.0) * 0.5
		draw_circle(Vector2(x, 0.0), 2.0, Color(_accent.r, _accent.g, _accent.b, 0.8))
