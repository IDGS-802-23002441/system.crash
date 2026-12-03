class_name CorridorPainter
extends Node2D
## Pasillo estrecho entre salas: techo técnico, luces, zócalos y señalética.
## Es el conector físico del mundo abierto; no hay portales.

var data: Dictionary = {}
var size: Vector2 = Vector2(300, 500)
var accent: Color = Color(0.35, 0.85, 0.55)
var base: Color = Color(0.09, 0.12, 0.14)
var decor: String = "office"
var _font: Font


func setup(corridor: Dictionary, theme: Dictionary) -> void:
	data = corridor
	size = (data.rect as Rect2).size
	accent = theme.accent
	base = theme.platform
	decor = String(data.get("decor", "office"))
	_font = ThemeDB.fallback_font
	position = (data.rect as Rect2).position
	z_index = 0


func _draw() -> void:
	var w := size.x
	var h := size.y
	var wall := Color(0.085, 0.11, 0.115)
	if decor == "city":
		wall = Color(0.07, 0.08, 0.11)
	elif decor == "datacenter":
		wall = Color(0.05, 0.085, 0.10)
	elif decor == "kernel":
		wall = Color(0.10, 0.05, 0.10)
	# Masa estructural sobre el pasillo: evita el bloque negro entre salas.
	draw_rect(Rect2(0, -1200, w, 1200), Color(0.038, 0.048, 0.052))
	for i in 5:
		draw_line(Vector2(0, -240.0 * i), Vector2(w, -240.0 * i),
				Color(0.015, 0.02, 0.024, 0.55), 4.0)
		draw_line(Vector2(0, -240.0 * i + 4), Vector2(w, -240.0 * i + 4),
				Color(0.14, 0.17, 0.17, 0.12), 1.0)
	for i in 4:
		var sx := i * w / 4.0
		draw_rect(Rect2(sx, -1200, 3, 1200), Color(0, 0, 0, 0.28))
	draw_rect(Rect2(14, -300, 78, 44), Color(0.06, 0.08, 0.08))
	for i in 4:
		draw_line(Vector2(20, -290 + i * 9), Vector2(86, -290 + i * 9),
				Color(0.28, 0.34, 0.34, 0.45), 2.0)
	draw_rect(Rect2(w - 108, -262, 84, 26), Color(0.02, 0.03, 0.03, 0.9))
	draw_string(_font, Vector2(w - 104, -244), "MANT.", HORIZONTAL_ALIGNMENT_CENTER,
			76, 9, Color(0.55, 0.68, 0.64, 0.7))
	for i in 6:
		draw_line(Vector2(i * 50.0, -34), Vector2(i * 50.0 + 25.0, -8),
				Color(1.0, 0.55, 0.12, 0.22), 3.0)
	draw_rect(Rect2(0, 0, w, h), wall)
	for i in 5:
		var y := 60.0 + i * (h - 90.0) / 5.0
		draw_line(Vector2(0, y), Vector2(w, y), Color(0, 0, 0, 0.20), 2.0)
	# Techo técnico y luminarias.
	draw_rect(Rect2(0, 0, w, 46), Color(0.018, 0.024, 0.028))
	draw_rect(Rect2(0, 42, w, 6), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(w * 0.5 - 52, 13, 104, 7), Color(0.75, 0.88, 0.86, 0.45))
	draw_rect(Rect2(w * 0.5 - 46, 20, 92, 3), Color(0.9, 1.0, 0.95, 0.5))
	draw_line(Vector2(w * 0.5, 23), Vector2(w * 0.5, h - 60), Color(accent, 0.09), 120.0)
	draw_rect(Rect2(0, h * 0.4, w, h * 0.6), Color(0.18, 0.23, 0.22, 0.04))
	# Suelo: superficie en h y losa debajo.
	draw_rect(Rect2(0, h, w, 80), Color(0.032, 0.042, 0.047))
	draw_rect(Rect2(0, h, w, 5), Color(0.20, 0.26, 0.27))
	draw_rect(Rect2(0, h - 10, w, 10), Color(base.lightened(0.08)))
	draw_line(Vector2(0, h - 10), Vector2(w, h - 10), Color(accent, 0.35), 2.0)
	for i in 6:
		draw_line(Vector2(0, h + 8 + i * 8), Vector2(w, h + 8 + i * 8), Color(0, 0, 0, 0.16), 1.0)
	# Zócalo y paneles.
	draw_rect(Rect2(0, h - 120, w, 5), Color(base.lightened(0.15), 0.8))
	draw_rect(Rect2(0, h - 116, w, h), Color(0.02, 0.025, 0.028, 0.28))
	_pipe(w, h)
	_doors(w, h)
	_signs(w, h)
	_props(w, h)


func _pipe(w: float, h: float) -> void:
	var color := Color(0.12, 0.16, 0.17)
	draw_rect(Rect2(10, 58, w - 20, 12), color)
	draw_rect(Rect2(10, 58, w - 20, 3), Color(accent, 0.20))
	for i in 3:
		var x := 40.0 + i * (w - 80.0) / 3.0
		draw_circle(Vector2(x, 64), 5.0, Color(0.22, 0.26, 0.27))
	if decor == "datacenter":
		draw_rect(Rect2(18, 82, w - 36, 28), Color(0.035, 0.06, 0.07))
		for i in 5:
			draw_line(Vector2(26 + i * 48, 88), Vector2(26 + i * 48, 104), Color(accent, 0.25), 2.0)


func _doors(w: float, h: float) -> void:
	for lado in 2:
		var x := 0.0 if lado == 0 else w
		var dir := 1.0 if lado == 0 else -1.0
		var top := h - 198.0
		draw_rect(Rect2(x - 10, top - 18, 20, 220), Color(0.08, 0.10, 0.11))
		draw_rect(Rect2(x - 12, top - 18, 24, 10), Color(accent, 0.55))
		draw_rect(Rect2(x - 6, top, 12, 198), Color(0.015, 0.02, 0.024, 0.9))
		draw_circle(Vector2(x - dir * 4, top + 22), 3.0, Color(0.4, 1.0, 0.55, 0.9))
		draw_rect(Rect2(x - 60, h - 8, 120, 8), Color(accent, 0.16))


func _signs(w: float, h: float) -> void:
	var left := String(data.get("left_room", "SALA"))
	var right := String(data.get("right_room", "SALIDA"))
	_plaque(Vector2(18, 82), 150, 38, left)
	_plaque(Vector2(w - 168, 82), 150, 38, right)
	# Letrero de salida sobre cada puerta.
	for x in [18.0, w - 78.0]:
		draw_rect(Rect2(x, h - 246, 60, 20), Color(0.02, 0.10, 0.04, 0.9))
		draw_rect(Rect2(x, h - 246, 60, 20), Color(0.3, 1.0, 0.5, 0.45), false, 1.0)
		draw_string(_font, Vector2(x, h - 232), "SALIDA", HORIZONTAL_ALIGNMENT_CENTER,
				60, 9, Color(0.45, 1.0, 0.6, 0.9))


func _plaque(at: Vector2, w: float, h: float, text: String) -> void:
	draw_rect(Rect2(at, Vector2(w, h)), Color(0.015, 0.02, 0.024, 0.92))
	draw_rect(Rect2(at, Vector2(w, h)), Color(accent, 0.30), false, 1.0)
	var label := text.substr(0, 18)
	draw_string(_font, Vector2(at.x + 8, at.y + h * 0.66), label,
			HORIZONTAL_ALIGNMENT_CENTER, w - 16, 10, Color(0.70, 0.80, 0.78))


func _props(w: float, h: float) -> void:
	# Extintor y cámara en cada pasillo.
	var ex := 34.0 if w > 260.0 else 20.0
	draw_rect(Rect2(ex, h - 178, 18, 46), Color(0.55, 0.08, 0.08))
	draw_rect(Rect2(ex + 4, h - 186, 10, 10), Color(0.30, 0.32, 0.32))
	draw_circle(Vector2(w - 34, 70), 8, Color(0.10, 0.12, 0.13))
	draw_rect(Rect2(w - 44, 74, 20, 8), Color(0.06, 0.08, 0.09))
	draw_circle(Vector2(w - 44, 78), 3.0, Color(0.8, 0.15, 0.15, 0.9))
	# Banco y planta si hay espacio.
	if w >= 280.0:
		draw_rect(Rect2(w * 0.44, h - 82, 70, 10), Color(0.18, 0.14, 0.10))
		draw_rect(Rect2(w * 0.44 + 6, h - 72, 8, 36), Color(0.10, 0.10, 0.10))
		draw_rect(Rect2(w * 0.44 + 56, h - 72, 8, 36), Color(0.10, 0.10, 0.10))
		draw_rect(Rect2(w * 0.18, h - 54, 22, 18), Color(0.16, 0.10, 0.07))
		for i in 4:
			var a := -PI * 0.5 + (i - 1.5) * 0.5
			draw_line(Vector2(w * 0.18 + 11, h - 54),
					Vector2(w * 0.18 + 11 + cos(a) * 34, h - 54 + sin(a) * 34),
					Color(0.10, 0.34, 0.18), 4.0)
	# Cartel de normas.
	draw_rect(Rect2(w * 0.5 - 44, 112, 88, 64), Color(0.04, 0.05, 0.055))
	draw_rect(Rect2(w * 0.5 - 44, 112, 88, 64), Color(accent, 0.22), false, 1.0)
	for i in 4:
		draw_line(Vector2(w * 0.5 - 34, 128 + i * 11), Vector2(w * 0.5 + 30, 128 + i * 11),
				Color(0.6, 0.7, 0.68, 0.25), 1.0)
