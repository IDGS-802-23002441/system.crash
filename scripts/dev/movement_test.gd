extends Node2D
## Sala de prueba de movimiento: flechas / A-D para correr, salto en el suelo
## con Espacio, Arriba o Z. R reinicia la sala, ESC cierra el juego.

const BG := Color(0.07, 0.08, 0.11)
const GRID := Color(0.12, 0.13, 0.17)
const TEXT := Color(0.92, 0.94, 0.98)
const DIM := Color(0.55, 0.60, 0.70)

@onready var player: Player = $Player


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_R:
		get_tree().reload_current_scene()
	elif event.keycode == KEY_ESCAPE:
		get_tree().quit()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view: Rect2 = get_viewport_rect()
	draw_rect(view, BG)

	var step: float = 64.0
	var x: float = 0.0
	while x <= view.size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, view.size.y), GRID, 1.0)
		x += step
	var y: float = 0.0
	while y <= view.size.y:
		draw_line(Vector2(0.0, y), Vector2(view.size.x, y), GRID, 1.0)
		y += step

	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(24.0, 38.0), "System.crash() — sala de prueba de movimiento",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, TEXT)
	draw_string(font, Vector2(24.0, 64.0),
			"← → / A D correr     ESPACIO / ↑ / Z saltar     R reiniciar     ESC salir",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, DIM)

	# Depuración: velocidad y estado, útil mientras se ajusta el feel.
	draw_string(font, Vector2(view.size.x - 250.0, 38.0),
			"vx %d   vy %d   %s" % [
				roundi(player.velocity.x), roundi(player.velocity.y),
				"suelo" if player.is_on_floor() else "aire"],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, DIM)
