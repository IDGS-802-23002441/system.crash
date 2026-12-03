extends Node2D
## Destello de la explosión de Stack Overflow. Vive 0,3 s y se autodestruye.

var _tiempo: float = 0.0


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()
	if _tiempo > 0.3:
		queue_free()


func _draw() -> void:
	var avance: float = _tiempo / 0.3
	var radio: float = 12.0 + avance * 88.0
	draw_circle(Vector2.ZERO, radio, Color(1.0, 0.55, 0.2, 0.35 * (1.0 - avance)))
	draw_arc(Vector2.ZERO, radio, 0.0, TAU, 24,
			Color(1.0, 0.82, 0.4, 0.85 * (1.0 - avance)), 3.0)
	draw_circle(Vector2.ZERO, 8.0 * (1.0 - avance), Color(1.0, 0.95, 0.7, 0.9 * (1.0 - avance)))
