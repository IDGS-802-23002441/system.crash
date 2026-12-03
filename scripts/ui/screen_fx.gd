extends Control
## Efectos de pantalla: viñeta, scanlines y aviso rojo de vida baja.
## Se dibuja sobre el HUD pero debajo del menú de pausa.

var health_ratio: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameState.hearts_changed.connect(_on_hearts_changed)
	_on_hearts_changed(GameState.hearts, GameState.max_hearts)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_hearts_changed(value: int, maximum: int) -> void:
	health_ratio = float(value) / maxf(float(maximum), 1.0)


func _draw() -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var edge := 110.0
	for i in 6:
		var alpha := 0.020 + i * 0.012
		var grow := i * 8.0
		draw_rect(Rect2(0, 0, view.x, edge - grow), Color(0, 0, 0, alpha))
		draw_rect(Rect2(0, view.y - edge + grow, view.x, edge - grow), Color(0, 0, 0, alpha))
		draw_rect(Rect2(0, 0, edge - grow, view.y), Color(0, 0, 0, alpha))
		draw_rect(Rect2(view.x - edge + grow, 0, edge - grow, view.y), Color(0, 0, 0, alpha))
	var y := 0.0
	while y < view.y:
		draw_line(Vector2(0, y), Vector2(view.x, y), Color(0, 0, 0, 0.10), 1.0)
		y += 4.0
	if health_ratio <= 0.34:
		var pulse := 0.10 + sin(_time * 5.0) * 0.06
		draw_rect(Rect2(0, 0, view.x, view.y), Color(0.9, 0.1, 0.2, pulse * 0.22))
		draw_rect(Rect2(0, 0, view.x, view.y), Color(0.9, 0.1, 0.2, pulse), false, 8.0)
