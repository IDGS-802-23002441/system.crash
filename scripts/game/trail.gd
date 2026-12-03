extends Area2D
## Rastro tóxico de Memory Leak: daña a los enemigos que lo pisan y se apaga.

var _vida: float = 2.4
var _espera: float = 0.0


func _ready() -> void:
	add_to_group("trails")
	collision_layer = 0
	collision_mask = 4
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 16.0
	forma.shape = circulo
	add_child(forma)


func _physics_process(delta: float) -> void:
	_vida -= delta
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.35
		for area in get_overlapping_areas():
			if area.is_in_group("damageable") and area.has_method("hit"):
				area.hit(1)
	queue_redraw()
	if _vida <= 0.0:
		queue_free()


func _draw() -> void:
	var k: float = clampf(_vida / 2.4, 0.0, 1.0)
	draw_circle(Vector2.ZERO, 14.0, Color(0.35, 1.0, 0.45, 0.26 * k))
	draw_circle(Vector2(4.0, -3.0), 6.0, Color(0.62, 1.0, 0.72, 0.34 * k))
	draw_circle(Vector2(-5.0, 4.0), 4.0, Color(0.3, 0.9, 0.4, 0.3 * k))
