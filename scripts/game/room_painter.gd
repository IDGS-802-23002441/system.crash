class_name RoomPainter
extends Node2D
## Dibuja una sala como interior real: muro, ventanas, luces, suelo y props
## colocados con criterio. La colisión la construye World a partir de
## props_for(), así el arte y el cuerpo sólido siempre coinciden.

var room: Dictionary = {}
var size: Vector2 = Vector2(1400, 2400)
var accent: Color = Color(0.35, 0.85, 0.55)
var base: Color = Color(0.09, 0.12, 0.14)
var decor: String = "office"
var setpiece: String = "open_office"
var seed: int = 1
var _font: Font
var _props: Array = []


func setup(room_data: Dictionary, theme: Dictionary) -> void:
	room = room_data
	size = (room.rect as Rect2).size
	accent = theme.accent
	base = theme.platform
	decor = String(room.decor)
	setpiece = String(room.setpiece)
	seed = int(room.seed)
	_props = room.get("props", [])
	_font = ThemeDB.fallback_font
	position = (room.rect as Rect2).position
	z_index = 0
	modulate = Color(1.16, 1.16, 1.16, 1.0)


func _draw() -> void:
	_shell()
	_windows()
	_ceiling_glow()
	_mezzanines()
	_stairs()
	for prop: Dictionary in _props:
		_draw_prop(prop)
	_doors()
	_sign()
	_ambient()


func _shell() -> void:
	var w := size.x
	var h := size.y
	var wall := Color(0.13, 0.16, 0.165)
	if decor == "city":
		wall = Color(0.10, 0.11, 0.15)
	elif decor == "datacenter":
		wall = Color(0.075, 0.12, 0.145)
	elif decor == "kernel":
		wall = Color(0.155, 0.075, 0.15)
	draw_rect(Rect2(0, 0, w, h), wall)

	# Paneles verticales, zócalo y pasamanos.
	var step := 220.0
	var x := 0.0
	while x < w:
		draw_rect(Rect2(x, 0, 3, h), Color(0, 0, 0, 0.22))
		draw_rect(Rect2(x + 3, 0, 1, h), Color(1, 1, 1, 0.035))
		draw_rect(Rect2(x + 18, 100, step - 36, h - 380), Color(1, 1, 1, 0.012))
		x += step
	draw_rect(Rect2(0, h - 330, w, 8), Color(base.lightened(0.34), 0.9))
	draw_rect(Rect2(0, h - 322, w, h), Color(0.02, 0.025, 0.028, 0.22))
	# Losa y alfombra: la superficie pisable está exactamente en h.
	draw_rect(Rect2(0, h, w, 100), Color(0.035, 0.045, 0.05))
	draw_rect(Rect2(0, h, w, 6), Color(0.22, 0.28, 0.29))
	draw_rect(Rect2(0, h + 6, w, 8), Color(0.10, 0.13, 0.14))
	draw_rect(Rect2(0, h - 10, w, 10), Color(0.13, 0.17, 0.18))
	for i in int(w / 70.0) + 1:
		draw_line(Vector2(i * 70.0, h - 10), Vector2(i * 70.0, h),
				Color(0.03, 0.045, 0.05, 0.30), 1.0)
	draw_line(Vector2(0, h - 10), Vector2(w, h - 10), Color(0.28, 0.36, 0.37, 0.22), 2.0)
	draw_line(Vector2(0, h), Vector2(w, h), Color(accent, 0.42), 2.0)
	for i in int(w / 160.0) + 1:
		draw_line(Vector2(i * 160.0, h + 12), Vector2(i * 160.0 - 30, h + 92),
				Color(0.01, 0.015, 0.018, 0.35), 2.0)
	# Baño de luz de oficina.
	draw_rect(Rect2(0, h * 0.38, w, h * 0.62), Color(0.22, 0.28, 0.27, 0.065))

	# Techo técnico.
	draw_rect(Rect2(0, 0, w, 58), Color(0.025, 0.032, 0.036))
	draw_rect(Rect2(0, 54, w, 6), Color(0, 0, 0, 0.55))
	for i in int(w / 300.0) + 1:
		var lx := 70.0 + i * 300.0
		draw_rect(Rect2(lx, 18, 150, 9), Color(0.55, 0.68, 0.70, 0.28))
		draw_rect(Rect2(lx + 8, 27, 134, 3), Color(0.85, 1.0, 0.96, 0.35))
		draw_line(Vector2(lx + 75, 30), Vector2(lx + 75, 120), Color(accent, 0.035), 18.0)
	draw_line(Vector2(0, 64), Vector2(w, 64), Color(accent, 0.08), 1.0)

	# Sombra ambiental en esquinas.
	draw_rect(Rect2(0, 58, w, 120), Color(0, 0, 0, 0.16))
	draw_rect(Rect2(0, 0, 70, h), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(w - 70, 0, 70, h), Color(0, 0, 0, 0.22))


func _windows() -> void:
	var w := size.x
	var h := size.y
	if decor == "city":
		_city_storefront(w, h)
		return
	if decor == "datacenter":
		_datacenter_wall(w, h)
		return
	if decor == "kernel":
		_kernel_wall(w, h)
		return
	if setpiece == "bathroom":
		_bathroom_wall(w, h)
		return
	# Ventanales de oficina con ciudad al fondo.
	var count := 2 if w < 1600.0 else 3
	for i in count:
		var x := w * (0.10 + 0.30 * i)
		var y := 470.0
		var ww := 330.0
		var wh := 250.0
		draw_rect(Rect2(x - 8, y - 8, ww + 16, wh + 16), Color(0.02, 0.03, 0.034))
		draw_rect(Rect2(x, y, ww, wh), Color(0.035, 0.06, 0.085))
		draw_rect(Rect2(x, y, ww, wh * 0.55), Color(0.05, 0.09, 0.13, 0.9))
		for b in 8:
			var bx := x + 12.0 + b * (ww - 24.0) / 8.0
			var bh := 40.0 + fmod(float(b * 37 + int(seed)), 90.0)
			draw_rect(Rect2(bx, y + wh - bh - 12, (ww - 24.0) / 10.0, bh),
					Color(0.015, 0.025, 0.04, 0.95))
			for row in 3:
				if (b + row) % 2 == 0:
					draw_rect(Rect2(bx + 4, y + wh - bh - 6 + row * 16, 4, 5),
							Color(1.0, 0.85, 0.45, 0.35))
		for pane in 3:
			draw_line(Vector2(x + pane * ww / 3.0, y), Vector2(x + pane * ww / 3.0, y + wh),
					Color(0.015, 0.02, 0.024), 5.0)
		draw_rect(Rect2(x, y, ww, wh), Color(accent, 0.10), false, 2.0)
		# Persianas.
		for slat in 7:
			draw_line(Vector2(x + 4, y + 14 + slat * 9), Vector2(x + ww - 4, y + 14 + slat * 9),
					Color(0.55, 0.70, 0.72, 0.10), 1.0)
		draw_rect(Rect2(x - 12, y - 12, ww + 24, 7), Color(0.10, 0.13, 0.14))
	if setpiece in ["reception", "open_office", "meeting", "market", "boss_office"]:
		_low_glass(w, h)
	_office_clutter(w, h)


func _office_clutter(w: float, h: float) -> void:
	if decor != "office" or setpiece == "bathroom":
		return
	# Placa corporativa.
	var lx := w * 0.5 - 130.0
	draw_rect(Rect2(lx, 560, 260, 82), Color(0.04, 0.055, 0.06, 0.92))
	draw_rect(Rect2(lx, 560, 260, 82), Color(accent, 0.35), false, 2.0)
	draw_string(_font, Vector2(lx + 10, 596), "SYSTEM.CRASH()", HORIZONTAL_ALIGNMENT_CENTER,
			240, 20, Color(accent, 0.8))
	draw_string(_font, Vector2(lx + 10, 616), "COMPILANDO PERSONAS DESDE 2026",
			HORIZONTAL_ALIGNMENT_CENTER, 240, 9, Color(0.62, 0.72, 0.70, 0.7))
	# Cuadros y carteles.
	for i in 2:
		var x := w * (0.08 + 0.82 * i)
		var y := 600.0 + i * 30.0
		draw_rect(Rect2(x, y, 170, 120), Color(0.06, 0.08, 0.085))
		draw_rect(Rect2(x + 6, y + 6, 158, 108), Color(0.15, 0.20, 0.20))
		draw_rect(Rect2(x + 16, y + 20, 138, 10), Color(accent, 0.35))
		for row in 3:
			draw_line(Vector2(x + 16, y + 46 + row * 18), Vector2(x + 130 - row * 25, y + 46 + row * 18),
					Color(0.58, 0.70, 0.67, 0.28), 2.0)
	# Estantería de pared con planta.
	var sx := w * 0.66
	draw_rect(Rect2(sx, 710, 240, 12), Color(0.17, 0.20, 0.20))
	draw_rect(Rect2(sx + 10, 686, 18, 24), Color(0.22, 0.16, 0.10))
	for i in 3:
		draw_line(Vector2(sx + 19, 686), Vector2(sx + 8 + i * 10, 660), Color(0.16, 0.42, 0.24), 3.0)
	for i in 4:
		draw_rect(Rect2(sx + 60 + i * 40, 678, 26, 32), Color(
			0.20 + 0.04 * (i % 2), 0.16, 0.22 + 0.03 * i))
	# Rejilla de ventilación y canaleta.
	draw_rect(Rect2(w * 0.28, 560, 170, 54), Color(0.07, 0.09, 0.09))
	for i in 5:
		draw_line(Vector2(w * 0.28 + 8, 568 + i * 9), Vector2(w * 0.28 + 160, 568 + i * 9),
				Color(0.28, 0.33, 0.33, 0.55), 2.0)
	draw_rect(Rect2(0, 748, w, 10), Color(0.05, 0.065, 0.07))
	draw_rect(Rect2(0, 748, w, 2), Color(accent, 0.20))


func _low_glass(w: float, h: float) -> void:
	if h < 900.0:
		return
	var y := h - 380.0
	var wh := 260.0
	draw_rect(Rect2(0, y - 12, w, 12), Color(0.08, 0.11, 0.12))
	draw_rect(Rect2(0, y, w, wh), Color(0.025, 0.045, 0.065))
	draw_rect(Rect2(0, y, w, wh * 0.5), Color(0.04, 0.075, 0.10, 0.8))
	for i in 10:
		var bx := 10.0 + i * (w - 20.0) / 10.0
		var bh := 30.0 + fmod(float(i * 53 + int(seed)), 70.0)
		draw_rect(Rect2(bx, y + wh - bh, (w - 20.0) / 12.0, bh),
				Color(0.01, 0.02, 0.03, 0.9))
		if i % 3 == 0:
			draw_rect(Rect2(bx + 5, y + wh - bh + 10, 5, 5),
					Color(1.0, 0.78, 0.35, 0.45))
	for pane in int(w / 220.0) + 1:
		draw_line(Vector2(pane * 220.0, y), Vector2(pane * 220.0, y + wh),
				Color(0.015, 0.02, 0.025), 5.0)
	draw_rect(Rect2(0, y, w, wh), Color(accent, 0.08), false, 2.0)
	draw_rect(Rect2(0, y + wh, w, 10), Color(0.10, 0.13, 0.13))
	draw_line(Vector2(0, y + 30), Vector2(w, y + 30), Color(0.65, 0.82, 0.80, 0.06), 3.0)


func _bathroom_wall(w: float, h: float) -> void:
	var tile := Color(0.20, 0.27, 0.28)
	for row in int(h / 90.0) + 1:
		for col in int(w / 90.0) + 1:
			var x := col * 90.0
			var y := row * 90.0
			draw_rect(Rect2(x, y, 88, 88), Color(tile.r, tile.g, tile.b, 0.20))
			draw_rect(Rect2(x + 2, y + 2, 84, 82), Color(0.30, 0.38, 0.38, 0.06), false, 1.0)
	draw_rect(Rect2(0, h - 330, w, 10), Color(0.40, 0.46, 0.46, 0.40))
	for i in 3:
		var x := w * (0.18 + 0.28 * i)
		draw_rect(Rect2(x, 150, 220, 120), Color(0.08, 0.12, 0.13))
		draw_rect(Rect2(x + 6, 156, 208, 108), Color(0.30, 0.38, 0.40, 0.45))
		draw_line(Vector2(x + 10, 170), Vector2(x + 200, 170), Color(0.75, 0.85, 0.84, 0.25), 2.0)
	for i in 4:
		var x := 120.0 + i * (w - 240.0) / 4.0
		draw_rect(Rect2(x, h - 250, 50, 16), Color(0.40, 0.46, 0.46, 0.55))
		draw_circle(Vector2(x + 25, h - 242), 7, Color(0.20, 0.24, 0.24))


func _city_storefront(w: float, h: float) -> void:
	# Fachadas a la altura de la cámara: escaparates, toldos y neones.
	for i in 3:
		var x := w * (0.04 + 0.32 * i)
		var top := 760.0
		var bottom := h - 92.0
		draw_rect(Rect2(x, top, 360, bottom - top), Color(0.045, 0.05, 0.075))
		draw_rect(Rect2(x, top, 360, 10), Color(0.13, 0.13, 0.16))
		var neon: Color = [Color(1.0, 0.28, 0.55), Color(0.25, 0.9, 1.0), Color(1.0, 0.65, 0.25)][i]
		# Neón y toldo a la altura de la cámara.
		draw_rect(Rect2(x + 34, top + 20, 292, 34), Color(0.02, 0.025, 0.035, 0.95))
		draw_rect(Rect2(x + 34, top + 20, 292, 34), Color(neon, 0.65), false, 2.0)
		draw_string(_font, Vector2(x + 40, top + 43), "ABIERTO 24H" if i != 1 else "DATOS",
				HORIZONTAL_ALIGNMENT_CENTER, 280, 14, Color(neon, 0.95))
		for awn in 6:
			draw_rect(Rect2(x + 22 + awn * 52, top + 66, 52, 24),
					Color(neon.r * 0.65, neon.g * 0.52, neon.b * 0.65))
		# Escaparate.
		draw_rect(Rect2(x + 22, top + 102, 316, bottom - top - 130), Color(0.02, 0.06, 0.08, 0.92))
		for pane in 2:
			draw_rect(Rect2(x + 30 + pane * 152, top + 112, 140, bottom - top - 150),
					Color(0.045, 0.12, 0.14, 0.75))
			for row in 3:
				draw_line(Vector2(x + 42 + pane * 152, top + 150 + row * 54),
						Vector2(x + 158 + pane * 152 - row * 18, top + 150 + row * 54),
						Color(neon, 0.18), 2.0)
		draw_rect(Rect2(x - 8, bottom, 376, 14), Color(0.07, 0.07, 0.09))
	# Acera y bordillo.
	draw_rect(Rect2(0, h - 92, w, 24), Color(0.10, 0.11, 0.12))
	draw_rect(Rect2(0, h - 68, w, 10), Color(0.055, 0.06, 0.07))
	for i in int(w / 180.0) + 1:
		draw_line(Vector2(i * 180.0, h - 92), Vector2(i * 180.0, h - 68),
				Color(0.02, 0.025, 0.03, 0.6), 2.0)
	draw_line(Vector2(0, h - 68), Vector2(w, h - 68), Color(accent, 0.35), 2.0)


func _datacenter_wall(w: float, h: float) -> void:
	for i in 5:
		var x := 70.0 + i * (w - 140.0) / 5.0
		draw_rect(Rect2(x, 90, 170, h - 220), Color(0.025, 0.045, 0.06, 0.8))
		draw_rect(Rect2(x, 90, 170, h - 220), Color(accent, 0.10), false, 2.0)
		for row in 12:
			var y := 120.0 + row * (h - 260.0) / 12.0
			draw_rect(Rect2(x + 12, y, 146, 4), Color(accent, 0.12))
			if (row + i) % 3 == 0:
				draw_circle(Vector2(x + 22, y + 2), 2.2, Color(0.4, 1.0, 0.75, 0.85))
	for i in 4:
		var x := 140.0 + i * (w - 280.0) / 4.0
		draw_polyline(PackedVector2Array([
			Vector2(x, 60), Vector2(x + 50, h * 0.3), Vector2(x - 40, h * 0.7),
			Vector2(x + 20, h - 80)]), Color(accent, 0.07), 7.0)


func _kernel_wall(w: float, h: float) -> void:
	for i in 6:
		var x := 80.0 + i * (w - 160.0) / 6.0
		var y := 90.0 + fmod(i * 173.0, 300.0)
		var r := Rect2(x, y, 190.0, 130.0)
		draw_rect(r, Color(0.08, 0.02, 0.09, 0.85))
		draw_rect(r, Color(accent, 0.25), false, 2.0)
		for row in 3:
			draw_line(Vector2(r.position.x + 14, r.position.y + 22 + row * 22),
					Vector2(r.end.x - 18 - row * 24, r.position.y + 22 + row * 22),
					Color(accent, 0.28), 2.0)
		for j in 3:
			draw_circle(Vector2(r.end.x - 14, r.position.y + 12 + j * 14), 2.0,
					Color(1.0, 0.3, 0.45, 0.7))
	for i in 5:
		var x := 90.0 + i * (w - 180.0) / 5.0
		var y := 470.0 + fmod(i * 137.0, 260.0)
		var r := Rect2(x, y, 180.0, 150.0)
		draw_rect(r, Color(0.09, 0.025, 0.10, 0.9))
		draw_rect(r, Color(accent, 0.30), false, 2.0)
		for row in 4:
			draw_line(Vector2(r.position.x + 12, r.position.y + 20 + row * 28),
					Vector2(r.end.x - 16 - (row % 2) * 24, r.position.y + 20 + row * 28),
					Color(accent, 0.32), 2.0)
	for i in 4:
		var x := 120.0 + i * (w - 240.0) / 4.0
		draw_line(Vector2(x, 50), Vector2(x + 40, h - 60), Color(accent, 0.08), 10.0)


func _ceiling_glow() -> void:
	var w := size.x
	for i in int(w / 300.0) + 1:
		var x := 70.0 + i * 300.0
		var pts := PackedVector2Array([
			Vector2(x + 30, 32), Vector2(x + 120, 32),
			Vector2(x + 240, size.y - 50), Vector2(x - 100, size.y - 50)])
		draw_colored_polygon(pts, Color(0.68, 0.86, 0.84, 0.045))
		draw_circle(Vector2(x + 75, 30), 26.0, Color(0.85, 1.0, 0.95, 0.045))


func _mezzanines() -> void:
	for m: Rect2 in room.get("mezzanines", []):
		var r := Rect2(m.position - (room.rect as Rect2).position, m.size)
		draw_rect(Rect2(r.position.x - 4, r.position.y + r.size.y, r.size.x + 8, 10),
				Color(0.02, 0.025, 0.03, 0.6))
		draw_rect(r, Color(0.10, 0.14, 0.15))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5), Color(accent, 0.45))
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y),
				Color(0.02, 0.025, 0.03), 3.0)
		var x := r.position.x + 20.0
		while x < r.end.x - 20.0:
			draw_line(Vector2(x, r.position.y + 8), Vector2(x, r.end.y),
					Color(0.055, 0.075, 0.08), 2.0)
			x += 90.0
		# Barandilla.
		draw_line(Vector2(r.position.x, r.position.y - 64), Vector2(r.end.x, r.position.y - 64),
				Color(0.35, 0.50, 0.53, 0.7), 2.0)
		x = r.position.x + 8.0
		while x < r.end.x:
			draw_line(Vector2(x, r.position.y - 64), Vector2(x, r.position.y),
					Color(0.30, 0.45, 0.48, 0.55), 1.0)
			x += 54.0


func _stairs() -> void:
	for s: Rect2 in room.get("stairs", []):
		var r := Rect2(s.position - (room.rect as Rect2).position, s.size)
		draw_rect(r, Color(0.10, 0.13, 0.14))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), Color(accent, 0.35))
		draw_rect(Rect2(r.position.x, r.position.y + 4, r.size.x, 18),
				Color(0.06, 0.08, 0.09, 0.85))
		draw_line(Vector2(r.position.x + 3, r.position.y + 4),
				Vector2(r.position.x + 3, r.end.y + 26), Color(0.02, 0.03, 0.035), 2.0)


func _proof(t: float) -> String:
	return "%02d" % int(t)


func _sign() -> void:
	var w := size.x
	var title := String(room.name)
	var label_size := 24
	var width := minf(w - 160.0, 760.0)
	var x := w * 0.5 - width * 0.5
	draw_rect(Rect2(x, 74, width, 42), Color(0.015, 0.02, 0.025, 0.92))
	draw_rect(Rect2(x, 74, width, 42), Color(accent, 0.55), false, 2.0)
	draw_rect(Rect2(x + 10, 84, 6, 22), Color(accent, 0.75))
	draw_string(_font, Vector2(x + 30, 102), title, HORIZONTAL_ALIGNMENT_LEFT,
			width - 50, label_size, Color(0.82, 0.92, 0.88))
	draw_string(_font, Vector2(x + 30, 110), "SECTOR %s · %s" % [
			_proof(room.zone + 1), String(room.type).to_upper()],
			HORIZONTAL_ALIGNMENT_LEFT, width - 50, 10, Color(accent, 0.55))


func _doors() -> void:
	var w := size.x
	var h := size.y
	if bool(room.get("door_left", true)):
		_door_frame(Vector2(0, h), -1.0)
	if bool(room.get("door_right", true)):
		_door_frame(Vector2(w, h), 1.0)


func _door_frame(at: Vector2, side: float) -> void:
	var top := at.y - 198.0
	var x := at.x - 12.0 * side
	draw_rect(Rect2(x - 10, top - 16, 20, 224), Color(0.075, 0.10, 0.105))
	draw_rect(Rect2(x - 12, top - 18, 24, 12), Color(accent, 0.55))
	draw_rect(Rect2(x - 7, top, 14, 198), Color(0.02, 0.028, 0.032, 0.9))
	draw_line(Vector2(x - 9, top), Vector2(x - 9, at.y), Color(0.16, 0.22, 0.22), 2.0)
	draw_circle(Vector2(x - side * 3, top + 20), 3.0, Color(0.35, 1.0, 0.55, 0.85))
	draw_rect(Rect2(at.x - 70, at.y - 7, 140, 7), Color(accent, 0.18))


func _ambient() -> void:
	var w := size.x
	var h := size.y
	if decor == "datacenter":
		for i in 24:
			var x := fmod(i * 173.0 + 31.0, w)
			var y := fmod(i * 97.0, h)
			draw_line(Vector2(x, y), Vector2(x, y + 18.0), Color(accent, 0.10), 1.0)
	elif decor == "kernel":
		for i in 12:
			var x := fmod(i * 233.0 + 60.0, w)
			var y := fmod(i * 151.0, h)
			draw_rect(Rect2(x, y, 30.0 + fmod(i * 17.0, 70.0), 2.0), Color(accent, 0.10))
	else:
		for i in 18:
			var x := fmod(i * 197.0 + 31.0, w)
			var y := fmod(i * 113.0, h)
			draw_circle(Vector2(x, y), 1.2, Color(0.8, 0.9, 0.8, 0.08))
	# Cableado y bandejas cerca del techo.
	for i in 3:
		var x := w * (0.18 + 0.3 * i)
		draw_polyline(PackedVector2Array([
			Vector2(x, 58), Vector2(x + 40, 180), Vector2(x - 20, 420),
			Vector2(x + 20, h - 80)]), Color(0.02, 0.03, 0.035, 0.55), 3.0)


# --- Props -------------------------------------------------------------

static func props_for(room: Dictionary) -> Array:
	var r: Rect2 = room.rect
	var w := r.size.x
	var h := r.size.y
	var kind := String(room.setpiece)
	var decor := String(room.decor)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(room.seed) * 7919 + int(room.zone) * 104729
	var out: Array = []
	var floor_y := h
	var left_door := bool(room.get("door_left", true))
	var right_door := bool(room.get("door_right", true))

	# Props de pared comunes.
	out.append(_wall("clock", w * 0.5 - 26.0, 140.0, 52.0, 52.0))
	out.append(_wall("exit_sign", w - 180.0 if right_door else w * 0.82, 150.0, 96.0, 34.0))
	out.append(_wall("fire_alarm", 36.0 if not left_door else 84.0, 188.0, 26.0, 40.0))

	match decor:
		"city":
			_city_props(out, kind, w, h, rng)
		"datacenter":
			_dc_props(out, kind, w, h, rng)
		"kernel":
			_kernel_props(out, kind, w, h, rng)
		_:
			_office_props(out, kind, w, h, rng)

	# Props de la mezzanine.
	var mezz: Array = room.get("mezzanines", [])
	for m: Rect2 in mezz:
		var my := m.position.y - r.position.y
		var mx := m.position.x - r.position.x
		var mw := m.size.x
		if decor == "office" or decor == "city":
			out.append(_floor("desk", mx + mw * 0.28, my, 210, 86, true))
			out.append(_wall("monitor", mx + mw * 0.28 - 32, my - 88, 64, 52))
			out.append(_floor("chair", mx + mw * 0.48, my, 58, 72, false))
		elif decor == "datacenter":
			out.append(_floor("rack", mx + mw * 0.3, my, 120, 250, true))
			out.append(_floor("rack", mx + mw * 0.58, my, 120, 250, true))

	# Plantas cerca de las puertas.
	if left_door:
		out.append(_floor("plant", 110.0, floor_y, 70, 120, false))
	if right_door:
		out.append(_floor("plant", w - 110.0, floor_y, 70, 120, false))
	out.sort_custom(func(a, b): return _sort(a) < _sort(b))
	return out


static func _sort(p: Dictionary) -> float:
	var r: Rect2 = p.rect
	if String(p.layer) == "wall":
		return -1000.0 + r.position.y
	return r.end.y + r.position.x * 0.01


static func _prop(kind: String, rect: Rect2, solid: bool, layer: String = "floor") -> Dictionary:
	return {"kind": kind, "rect": rect, "solid": solid, "layer": layer}


static func _floor(kind: String, cx: float, floor_y: float, w: float, h: float,
		solid: bool) -> Dictionary:
	return _prop(kind, Rect2(cx - w * 0.5, floor_y - h, w, h), solid)


static func _wall(kind: String, x: float, y: float, w: float, h: float) -> Dictionary:
	return _prop(kind, Rect2(x, y, w, h), false, "wall")


static func _office_props(out: Array, kind: String, w: float, h: float,
		rng: RandomNumberGenerator) -> void:
	match kind:
		"reception":
			out.append(_floor("reception_counter", w * 0.38, h, 360, 118, true))
			out.append(_wall("monitor", w * 0.38 - 100.0, h - 176.0, 68, 54))
			out.append(_floor("sofa", w * 0.70, h, 230, 96, true))
			out.append(_floor("coffee_table", w * 0.70, h, 120, 46, true))
			out.append(_floor("turnstile", w - 300.0, h, 110, 142, true))
			out.append(_floor("vending_machine", w * 0.08, h, 92, 220, true))
			out.append(_wall("logo", w * 0.44 - 110.0, 210.0, 220, 90))
		"open_office":
			for i in 4:
				var x := w * (0.14 + 0.24 * i)
				out.append(_floor("desk", x, h, 250, 92, true))
				out.append(_wall("monitor", x - 44.0, h - 150.0, 88, 58))
				out.append(_floor("chair", x + 4.0, h, 62, 76, false))
				out.append(_floor("filing_cabinet", x + 150.0, h, 72, 150, true))
			out.append(_wall("whiteboard", w * 0.23, 240.0, 360, 190))
			out.append(_floor("water_cooler", w * 0.92, h, 58, 140, true))
			out.append(_floor("printer_small", w * 0.06, h, 100, 92, true))
		"archive":
			for i in 4:
				var x := w * (0.13 + 0.24 * i)
				out.append(_floor("shelf", x, h, 210, 330, true))
				out.append(_floor("box", x - 80.0, h, 52, 46, false))
			out.append(_floor("ladder", w * 0.86, h, 60, 300, false))
			out.append(_wall("whiteboard", w * 0.3, 270.0, 300, 160))
		"market":
			for i in 3:
				var x := w * (0.12 + 0.3 * i)
				out.append(_floor("counter", x, h, 240, 104, true))
				out.append(_floor("shelf", x, h - 104, 210, 160, false))
			out.append(_floor("vending_machine", w * 0.88, h, 96, 230, true))
			out.append(_floor("fridge", w * 0.07, h, 100, 210, true))
		"printing":
			out.append(_floor("copier", w * 0.22, h, 300, 190, true))
			out.append(_floor("conveyor", w * 0.58, h, 430, 74, true))
			out.append(_floor("box", w * 0.12, h, 58, 50, false))
			out.append(_floor("box", w * 0.80, h, 64, 54, false))
			out.append(_floor("printer_small", w * 0.86, h, 96, 88, true))
		"server":
			for i in 4:
				var x := w * (0.10 + 0.19 * i)
				out.append(_floor("rack", x, h, 150, 320, true))
			out.append(_floor("ac_unit", w * 0.86, h, 170, 96, true))
			out.append(_wall("cable_tray", 40.0, 260.0, w - 80.0, 52))
			out.append(_floor("terminal", w * 0.09, h, 116, 120, true))
		"bathroom":
			for i in 3:
				var x := w * (0.18 + 0.22 * i)
				out.append(_floor("stall_partition", x, h, 14, 300, true))
				out.append(_floor("toilet", x + 94.0, h, 68, 78, true))
			out.append(_floor("sink", w * 0.74, h - 104, 84, 34, false))
			out.append(_wall("mirror", w * 0.70, 160.0, 120, 100))
			out.append(_wall("hand_dryer", w * 0.86, 300.0, 44, 60))
			out.append(_floor("wet_sign", w * 0.58, h, 50, 90, false))
			out.append(_floor("trash", w * 0.92, h, 50, 76, true))
		"kitchen":
			out.append(_floor("counter", w * 0.24, h, 520, 104, true))
			out.append(_floor("fridge", w * 0.07, h, 105, 220, true))
			out.append(_floor("coffee_machine", w * 0.31, h - 104, 54, 52, false))
			out.append(_floor("microwave", w * 0.42, h - 104, 66, 44, false))
			out.append(_floor("dining_table", w * 0.66, h, 310, 100, true))
			for i in 4:
				out.append(_floor("chair", w * 0.57 + i * 58.0, h, 50, 70, false))
			out.append(_floor("water_cooler", w * 0.92, h, 58, 140, true))
			out.append(_floor("sink", w * 0.11, h - 104, 74, 30, false))
		"meeting":
			out.append(_floor("meeting_table", w * 0.5, h, 620, 122, true))
			for i in 3:
				out.append(_floor("chair", w * 0.5 - 190.0 + i * 190.0, h, 58, 72, false))
				out.append(_floor("chair", w * 0.5 - 190.0 + i * 190.0, h - 122, 58, 72, false))
			out.append(_wall("projector_screen", w * 0.5 - 240.0, 200.0, 480, 240))
			out.append(_wall("whiteboard", w * 0.1, 300.0, 280, 170))
			out.append(_floor("plant", w * 0.9, h, 90, 150, false))
		"boss_office":
			out.append(_floor("boss_desk", w * 0.58, h, 460, 132, true))
			out.append(_floor("boss_chair", w * 0.58, h, 92, 132, false))
			out.append(_floor("bookshelf", w * 0.10, h, 260, 300, true))
			out.append(_floor("safe", w * 0.24, h, 96, 112, true))
			out.append(_floor("sofa", w * 0.84, h, 230, 96, true))
			out.append(_wall("logo", w * 0.52 - 130.0, 190.0, 260, 110))
		_:
			out.append(_floor("desk", w * 0.35, h, 250, 92, true))
			out.append(_wall("monitor", w * 0.35 - 44.0, h - 150.0, 88, 58))
			out.append(_floor("shelf", w * 0.7, h, 200, 300, true))


static func _city_props(out: Array, kind: String, w: float, h: float,
		rng: RandomNumberGenerator) -> void:
	match kind:
		"market_city", "cache", "market", "shop":
			for i in 3:
				var x := w * (0.13 + 0.3 * i)
				out.append(_floor("stall", x, h, 240, 160, true))
				out.append(_floor("crate", x - 130.0, h, 62, 58, false))
		"subway":
			for i in 4:
				var x := w * (0.08 + 0.24 * i)
				out.append(_floor("pillar", x, h, 46, h - 120.0, true))
			out.append(_floor("turnstile", w * 0.5, h, 110, 142, true))
			out.append(_floor("bench", w * 0.78, h, 200, 70, true))
			out.append(_wall("station_sign", w * 0.5 - 160.0, 220.0, 320, 60))
		"rooftop":
			for i in 3:
				out.append(_floor("ac_unit", w * (0.16 + 0.27 * i), h, 200, 110, true))
			out.append(_floor("water_tank", w * 0.84, h, 180, 240, true))
			out.append(_wall("antenna", w * 0.92, 70.0, 30, 340))
		"traffic":
			for i in 3:
				out.append(_floor("signal", w * (0.18 + 0.3 * i), h, 40, 250, true))
			out.append(_wall("billboard", w * 0.3, 210.0, 360, 190))
		"plaza":
			out.append(_floor("fountain", w * 0.5, h, 380, 150, true))
			out.append(_floor("bench", w * 0.18, h, 220, 70, true))
			out.append(_floor("bench", w * 0.82, h, 220, 70, true))
			out.append(_wall("billboard", w * 0.66, 180.0, 300, 180))
		_:
			out.append(_floor("car", w * 0.38, h, 320, 120, true))
			out.append(_floor("bench", w * 0.76, h, 200, 70, true))
			out.append(_floor("trash", w * 0.16, h, 54, 78, true))
			out.append(_floor("hydrant", w * 0.08, h, 42, 74, true))
			out.append(_floor("lamp_post", w * 0.55, h, 26, 300, true))
			out.append(_wall("neon_sign", w * 0.69, 220.0, 230, 80))


static func _dc_props(out: Array, kind: String, w: float, h: float,
		rng: RandomNumberGenerator) -> void:
	match kind:
		"coolant", "river", "cables", "fiber":
			for i in 3:
				var x := w * (0.16 + 0.28 * i)
				out.append(_floor("pipe_tank", x, h, 160, 260, true))
			out.append(_wall("pipe", 50.0, 180.0, w - 100.0, 44))
			out.append(_floor("valve", w * 0.82, h, 90, 160, true))
		"vault":
			for i in 3:
				var x := w * (0.14 + 0.3 * i)
				out.append(_floor("cabinet", x, h, 160, 240, true))
			out.append(_floor("terminal", w * 0.86, h, 116, 130, true))
		"server_tower", "core":
			for i in 4:
				var x := w * (0.08 + 0.18 * i)
				out.append(_floor("rack", x, h, 130, 360, true))
			out.append(_floor("core_machine", w * 0.5, h, 260, 360, true))
			out.append(_wall("cable_tray", 40.0, 220.0, w - 80.0, 56))
		"black_market":
			for i in 3:
				var x := w * (0.14 + 0.3 * i)
				out.append(_floor("counter", x, h, 230, 104, true))
			out.append(_floor("vending_machine", w * 0.9, h, 90, 220, true))
		_:
			for i in 4:
				var x := w * (0.1 + 0.2 * i)
				out.append(_floor("rack", x, h, 140, 320, true))
			out.append(_wall("cable_tray", 40.0, 240.0, w - 80.0, 52))
			out.append(_floor("ac_unit", w * 0.88, h, 160, 92, true))


static func _kernel_props(out: Array, kind: String, w: float, h: float,
		rng: RandomNumberGenerator) -> void:
	for i in 3:
		var x := w * (0.18 + 0.3 * i)
		var y := 260.0 + fmod(float(i * 173 + int(rng.seed)), 700.0)
		out.append(_wall("glitch_panel", x, y, 180, 130))
	match kind:
		"last_market":
			for i in 3:
				var x := w * (0.16 + 0.28 * i)
				out.append(_floor("counter", x, h, 220, 100, true))
			out.append(_wall("neon_sign", w * 0.6, 230.0, 220, 90))
		"singularity", "core", "boss_kernel":
			out.append(_floor("core_machine", w * 0.5, h, 300, 420, true))
			out.append(_floor("monolith", w * 0.18, h, 100, 340, true))
			out.append(_floor("monolith", w * 0.82, h, 100, 340, true))
		"memory", "errors", "loop":
			out.append(_floor("terminal", w * 0.2, h, 120, 130, true))
			out.append(_floor("terminal", w * 0.8, h, 120, 130, true))
			out.append(_wall("memory_shard", w * 0.72, 260.0, 90, 160))
		_:
			out.append(_floor("monolith", w * 0.22, h, 96, 320, true))
			out.append(_floor("monolith", w * 0.78, h, 96, 320, true))
			out.append(_wall("memory_shard", w * 0.5, 240.0, 90, 160))


func _draw_prop(prop: Dictionary) -> void:
	var r: Rect2 = prop.rect
	match String(prop.kind):
		"desk":
			_shadow(r)
			draw_rect(r, Color(0.16, 0.18, 0.20))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5), Color(0.28, 0.31, 0.32))
			for leg in 2:
				draw_rect(Rect2(r.position.x + 12 + leg * (r.size.x - 34), r.end.y - 34, 10, 34),
						Color(0.06, 0.07, 0.08))
			draw_rect(Rect2(r.position.x + r.size.x * 0.55, r.position.y + 12, r.size.x * 0.3, 12),
					Color(0.08, 0.10, 0.11))
		"boss_desk":
			_shadow(r)
			draw_rect(r, Color(0.12, 0.09, 0.07))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 7), Color(0.28, 0.20, 0.12))
			draw_rect(Rect2(r.position.x + 20, r.position.y + 18, r.size.x - 40, 22), Color(0.07, 0.05, 0.04))
			draw_circle(Vector2(r.position.x + 44, r.position.y + 30), 8, Color(accent, 0.45))
		"reception_counter", "counter":
			_shadow(r)
			draw_rect(r, Color(0.10, 0.15, 0.15))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 8), Color(0.32, 0.42, 0.40))
			draw_rect(Rect2(r.position.x + 12, r.position.y + 16, r.size.x - 24, r.size.y - 28),
					Color(0.045, 0.07, 0.07))
			draw_line(Vector2(r.position.x + 20, r.end.y - 12), Vector2(r.end.x - 20, r.end.y - 12),
					Color(accent, 0.35), 2.0)
		"monitor", "terminal":
			_shadow(r)
			draw_rect(r, Color(0.03, 0.04, 0.05))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y - 12),
					Color(0.04, 0.12, 0.13))
			for row in 4:
				draw_line(Vector2(r.position.x + 9, r.position.y + 12 + row * (r.size.y - 26) / 4.0),
						Vector2(r.end.x - 12 - row * 5, r.position.y + 12 + row * (r.size.y - 26) / 4.0),
						Color(accent, 0.4), 2.0)
			draw_rect(Rect2(r.position.x + r.size.x * 0.35, r.end.y - 8, r.size.x * 0.3, 6),
					Color(0.12, 0.14, 0.15))
		"chair", "boss_chair":
			_shadow(r)
			draw_rect(Rect2(r.position.x + 8, r.position.y + r.size.y * 0.45, r.size.x - 16, r.size.y * 0.32),
					Color(0.10, 0.12, 0.13))
			draw_rect(Rect2(r.position.x + 4, r.position.y, r.size.x - 8, r.size.y * 0.55),
					Color(0.12, 0.14, 0.15))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.end.y - 8), 5,
					Color(0.05, 0.06, 0.07))
		"filing_cabinet", "cabinet":
			_shadow(r)
			draw_rect(r, Color(0.14, 0.16, 0.18))
			for i in 3:
				var y := r.position.y + 8 + i * (r.size.y - 16) / 3.0
				draw_rect(Rect2(r.position.x + 6, y, r.size.x - 12, (r.size.y - 20) / 3.0),
						Color(0.08, 0.10, 0.11))
				draw_line(Vector2(r.position.x + r.size.x * 0.5 - 10, y + 8),
						Vector2(r.position.x + r.size.x * 0.5 + 10, y + 8),
						Color(0.35, 0.40, 0.42), 2.0)
		"shelf", "bookshelf":
			_shadow(r)
			draw_rect(r, Color(0.09, 0.08, 0.07))
			for i in 4:
				var y := r.position.y + 18 + i * (r.size.y - 30) / 4.0
				draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y),
						Color(0.25, 0.20, 0.15), 3.0)
				for b in 4:
					draw_rect(Rect2(r.position.x + 12 + b * (r.size.x - 24) / 4.0, y - 22,
							(r.size.x - 30) / 5.0, 20), Color(
							0.2 + 0.05 * (b % 2), 0.13, 0.12 + 0.03 * (i % 3)))
		"box", "crate":
			_shadow(r)
			draw_rect(r, Color(0.20, 0.16, 0.11))
			draw_rect(r, Color(0.06, 0.05, 0.04), false, 2.0)
			draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.end.y),
					Color(0.30, 0.24, 0.16), 2.0)
		"ladder":
			draw_rect(Rect2(r.position.x, r.position.y, 5, r.size.y), Color(0.32, 0.34, 0.34))
			draw_rect(Rect2(r.end.x - 5, r.position.y, 5, r.size.y), Color(0.32, 0.34, 0.34))
			for i in 8:
				var y := r.position.y + 14 + i * (r.size.y - 20) / 8.0
				draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.30, 0.32, 0.32), 3.0)
		"water_cooler":
			_shadow(r)
			draw_rect(Rect2(r.position.x, r.position.y + 40, r.size.x, r.size.y - 40), Color(0.16, 0.19, 0.20))
			draw_rect(Rect2(r.position.x + 8, r.position.y, r.size.x - 16, 44), Color(0.05, 0.20, 0.28, 0.8))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 70), 5,
					Color(0.55, 0.85, 1.0, 0.8))
		"plant":
			_shadow(r)
			draw_rect(Rect2(r.position.x + r.size.x * 0.25, r.end.y - r.size.y * 0.25,
					r.size.x * 0.5, r.size.y * 0.25), Color(0.16, 0.10, 0.07))
			for i in 5:
				var a := -PI * 0.5 + (i - 2) * 0.45
				var len := r.size.y * 0.55
				draw_line(Vector2(r.position.x + r.size.x * 0.5, r.end.y - r.size.y * 0.2),
						Vector2(r.position.x + r.size.x * 0.5 + cos(a) * len,
								r.end.y - r.size.y * 0.2 + sin(a) * len),
						Color(0.12, 0.38, 0.22), 6.0)
			for i in 4:
				draw_circle(Vector2(r.position.x + r.size.x * (0.35 + 0.1 * i),
						r.position.y + 16 + i * 9), 12, Color(0.10, 0.32, 0.18, 0.9))
		"sofa":
			_shadow(r)
			draw_rect(r, Color(0.13, 0.15, 0.18))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 4, r.size.x - 16, r.size.y * 0.55),
					Color(0.16, 0.19, 0.23))
			draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.5, r.size.x, r.size.y * 0.5),
					Color(0.10, 0.12, 0.15))
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 8),
					Vector2(r.position.x + r.size.x * 0.5, r.end.y - 8), Color(0.06, 0.08, 0.1), 2.0)
		"coffee_table":
			_shadow(r)
			draw_rect(r, Color(0.12, 0.10, 0.08))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5), Color(0.24, 0.19, 0.14))
		"turnstile":
			_shadow(r)
			draw_rect(Rect2(r.position.x, r.end.y - 24, r.size.x, 24), Color(0.18, 0.20, 0.22))
			draw_rect(Rect2(r.position.x + 12, r.position.y, 16, r.size.y - 20), Color(0.26, 0.29, 0.31))
			for i in 3:
				draw_line(Vector2(r.position.x + 30, r.position.y + 24 + i * 32),
						Vector2(r.end.x - 8, r.position.y + 10 + i * 32),
						Color(0.30, 0.33, 0.35), 5.0)
		"vending_machine":
			_shadow(r)
			draw_rect(r, Color(0.05, 0.08, 0.10))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, r.size.y * 0.6),
					Color(accent.r * 0.25, accent.g * 0.4, accent.b * 0.5, 0.65))
			for i in 3:
				draw_rect(Rect2(r.position.x + 16, r.position.y + 20 + i * 28, r.size.x - 32, 12),
						Color(accent, 0.35))
			draw_rect(Rect2(r.position.x + r.size.x * 0.35, r.end.y - 44, r.size.x * 0.3, 10),
					Color(0.08, 0.09, 0.10))
		"fridge":
			_shadow(r)
			draw_rect(r, Color(0.18, 0.21, 0.22))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), Color(0.04, 0.06, 0.07), false, 2.0)
			draw_line(Vector2(r.position.x + 10, r.position.y + r.size.y * 0.42),
					Vector2(r.end.x - 10, r.position.y + r.size.y * 0.42), Color(0.08, 0.10, 0.11), 3.0)
			draw_rect(Rect2(r.end.x - 18, r.position.y + 30, 6, r.size.y * 0.55), Color(0.35, 0.38, 0.39))
		"coffee_machine":
			_shadow(r)
			draw_rect(r, Color(0.08, 0.09, 0.10))
			draw_rect(Rect2(r.position.x + 6, r.position.y + 8, r.size.x - 12, r.size.y * 0.45),
					Color(0.04, 0.13, 0.15))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 18), 4, Color(accent, 0.8))
		"microwave":
			_shadow(r)
			draw_rect(r, Color(0.12, 0.14, 0.15))
			draw_rect(Rect2(r.position.x + 5, r.position.y + 5, r.size.x - 10, r.size.y - 10),
					Color(0.05, 0.08, 0.09))
		"dining_table", "meeting_table":
			_shadow(r)
			draw_rect(r, Color(0.16, 0.14, 0.12))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 7), Color(0.30, 0.25, 0.19))
			for i in 2:
				draw_rect(Rect2(r.position.x + 30 + i * (r.size.x - 60), r.end.y - 40, 12, 40),
						Color(0.06, 0.06, 0.06))
		"sink":
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), Color(0.25, 0.28, 0.29))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 6, r.size.x - 16, r.size.y - 12),
					Color(0.10, 0.13, 0.14))
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y),
					Vector2(r.position.x + r.size.x * 0.5, r.position.y - 16), Color(0.4, 0.44, 0.45), 3.0)
		"stall_partition":
			draw_rect(r, Color(0.14, 0.18, 0.19))
			draw_rect(Rect2(r.position.x + 2, r.position.y, 3, r.size.y), Color(0.32, 0.38, 0.38))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 8), Color(0.10, 0.13, 0.14))
		"toilet":
			draw_rect(Rect2(r.position.x + 8, r.position.y, r.size.x - 16, 28),
					Color(0.45, 0.50, 0.50))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 24, r.size.x - 8, 22),
					Color(0.32, 0.38, 0.38))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 40),
					14, Color(0.55, 0.60, 0.60))
			draw_rect(Rect2(r.position.x + r.size.x * 0.5 - 4, r.position.y + 56, 8, 18),
					Color(0.28, 0.32, 0.32))
		"mirror":
			draw_rect(r, Color(0.06, 0.09, 0.10))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y - 8),
					Color(0.35, 0.48, 0.52, 0.45))
			draw_line(Vector2(r.position.x + 12, r.position.y + 16),
					Vector2(r.end.x - 22, r.end.y - 22), Color(0.80, 0.92, 0.92, 0.35), 3.0)
		"hand_dryer":
			draw_rect(r, Color(0.38, 0.42, 0.42))
			draw_rect(Rect2(r.position.x + 4, r.end.y - 18, r.size.x - 8, 8),
					Color(0.12, 0.14, 0.14))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.32),
					4, Color(0.6, 0.9, 0.9, 0.7))
		"wet_sign":
			draw_rect(r, Color(0.90, 0.72, 0.10))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y - 8),
					Color(0.10, 0.09, 0.03))
			for i in 3:
				draw_line(Vector2(r.position.x + 10, r.position.y + 22 + i * 20),
						Vector2(r.end.x - 10, r.position.y + 14 + i * 20),
						Color(0.95, 0.78, 0.15, 0.8), 3.0)
		"copier":
			_shadow(r)
			draw_rect(r, Color(0.13, 0.16, 0.18))
			draw_rect(Rect2(r.position.x + 10, r.position.y + 8, r.size.x - 20, 50), Color(0.06, 0.09, 0.10))
			draw_rect(Rect2(r.position.x + 14, r.position.y + 70, r.size.x - 28, r.size.y - 82),
					Color(0.19, 0.22, 0.23))
			draw_line(Vector2(r.position.x + 20, r.end.y - 34), Vector2(r.end.x - 20, r.end.y - 34),
					Color(accent, 0.4), 3.0)
		"conveyor":
			_shadow(r)
			draw_rect(r, Color(0.08, 0.10, 0.11))
			for i in 10:
				draw_circle(Vector2(r.position.x + 20 + i * (r.size.x - 30) / 10.0, r.position.y + 12),
						8, Color(0.16, 0.18, 0.19))
			draw_line(Vector2(r.position.x, r.position.y + 24), Vector2(r.end.x, r.position.y + 24),
					Color(accent, 0.22), 2.0)
		"printer_small":
			_shadow(r)
			draw_rect(r, Color(0.14, 0.16, 0.17))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, 28), Color(0.05, 0.08, 0.09))
			draw_rect(Rect2(r.position.x + 14, r.position.y + 46, r.size.x - 28, 16), Color(0.22, 0.24, 0.24))
		"rack":
			_shadow(r)
			draw_rect(r, Color(0.04, 0.06, 0.07))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), Color(0.10, 0.16, 0.18), false, 2.0)
			for i in 8:
				var y := r.position.y + 12 + i * (r.size.y - 24) / 8.0
				draw_rect(Rect2(r.position.x + 10, y, r.size.x - 20, 8), Color(0.07, 0.10, 0.11))
				for j in 2:
					draw_circle(Vector2(r.position.x + 18 + j * 12, y + 4), 2.0,
							Color(accent, 0.85) if (i + j) % 3 == 0 else Color(0.2, 0.4, 0.4, 0.5))
		"ac_unit":
			_shadow(r)
			draw_rect(r, Color(0.16, 0.19, 0.20))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 8, r.size.x - 16, r.size.y - 16),
					Color(0.06, 0.09, 0.10))
			for i in 5:
				draw_line(Vector2(r.position.x + 16, r.position.y + 16 + i * 9),
						Vector2(r.end.x - 16, r.position.y + 16 + i * 9), Color(accent, 0.18), 1.0)
		"cable_tray":
			draw_rect(r, Color(0.07, 0.09, 0.10))
			for i in 8:
				draw_line(Vector2(r.position.x + i * r.size.x / 8.0, r.position.y),
						Vector2(r.position.x + i * r.size.x / 8.0, r.end.y),
						Color(0.14, 0.18, 0.19), 2.0)
			for i in 3:
				draw_line(Vector2(r.position.x, r.position.y + 12 + i * 12),
						Vector2(r.end.x, r.position.y + 12 + i * 12), Color(accent, 0.16), 1.0)
		"pipe_tank":
			_shadow(r)
			draw_rect(r, Color(0.12, 0.16, 0.18))
			draw_rect(Rect2(r.position.x + 10, r.position.y + 10, r.size.x - 20, r.size.y - 30),
					Color(0.08, 0.13, 0.15))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.35), 26,
					Color(accent, 0.12))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.35), 12,
					Color(accent, 0.55))
		"pipe":
			draw_rect(r, Color(0.12, 0.16, 0.18))
			draw_line(Vector2(r.position.x, r.position.y + 10), Vector2(r.end.x, r.position.y + 10),
					Color(accent, 0.22), 3.0)
			draw_line(Vector2(r.position.x, r.end.y - 10), Vector2(r.end.x, r.end.y - 10),
					Color(0.04, 0.06, 0.07), 2.0)
		"valve":
			_shadow(r)
			draw_rect(r, Color(0.16, 0.20, 0.21))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 30), 22,
					Color(0.25, 0.30, 0.31))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 30), 10,
					Color(accent, 0.55))
		"bench":
			_shadow(r)
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 12), Color(0.20, 0.16, 0.11))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 12, r.size.x - 16, 10), Color(0.12, 0.10, 0.08))
			for i in 2:
				draw_rect(Rect2(r.position.x + 16 + i * (r.size.x - 32), r.end.y - 30, 8, 30),
						Color(0.10, 0.10, 0.10))
		"car":
			_shadow(r)
			draw_rect(Rect2(r.position.x + 20, r.position.y + 36, r.size.x - 40, 46), Color(0.10, 0.12, 0.16))
			draw_rect(Rect2(r.position.x + 64, r.position.y + 8, r.size.x - 128, 44), Color(0.07, 0.09, 0.12))
			draw_rect(Rect2(r.position.x + 76, r.position.y + 14, r.size.x - 152, 28), Color(0.05, 0.12, 0.16))
			for i in 2:
				draw_circle(Vector2(r.position.x + 78 + i * (r.size.x - 156), r.end.y - 18), 18,
						Color(0.03, 0.03, 0.04))
			draw_rect(Rect2(r.position.x + 28, r.position.y + 62, 20, 8), Color(1.0, 0.75, 0.3, 0.8))
		"stall":
			_shadow(r)
			draw_rect(r, Color(0.14, 0.10, 0.08))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 30), Color(accent.r * 0.4, accent.g * 0.3, accent.b * 0.3))
			for i in 3:
				draw_line(Vector2(r.position.x + 10, r.position.y + 46 + i * 26),
						Vector2(r.end.x - 10, r.position.y + 46 + i * 26), Color(0.30, 0.25, 0.18), 2.0)
		"pillar":
			_shadow(r)
			draw_rect(r, Color(0.10, 0.13, 0.14))
			draw_rect(Rect2(r.position.x + 4, r.position.y, r.size.x - 8, r.size.y), Color(0.06, 0.08, 0.09))
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y),
					Vector2(r.position.x + r.size.x * 0.5, r.end.y), Color(accent, 0.12), 2.0)
		"fountain":
			_shadow(r)
			draw_rect(Rect2(r.position.x, r.position.y + 40, r.size.x, r.size.y - 40), Color(0.10, 0.13, 0.14))
			draw_rect(Rect2(r.position.x + 14, r.position.y + 14, r.size.x - 28, 34), Color(0.05, 0.16, 0.20))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 30), 10,
					Color(accent, 0.5))
		"signal":
			_shadow(r)
			draw_rect(r, Color(0.06, 0.08, 0.09))
			for i in 3:
				draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 22 + i * 30), 9,
						Color(1.0, 0.25, 0.25, 0.85) if i == 0 else Color(0.15, 0.18, 0.18))
		"lamp_post":
			_shadow(r)
			draw_rect(r, Color(0.10, 0.12, 0.12))
			draw_rect(Rect2(r.position.x + 8, r.position.y + 26, r.size.x - 16, 6),
					Color(accent, 0.5))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 18), 12,
					Color(1.0, 0.8, 0.4, 0.15))
		"hydrant":
			_shadow(r)
			draw_rect(r, Color(0.35, 0.10, 0.10))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 10), 10,
					Color(0.50, 0.14, 0.12))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 20, r.size.x - 8, 6),
					Color(0.50, 0.14, 0.12))
		"trash":
			_shadow(r)
			draw_rect(r, Color(0.10, 0.12, 0.12))
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 8), Color(0.18, 0.20, 0.20))
		"blackboard", "whiteboard":
			draw_rect(r, Color(0.05, 0.07, 0.08))
			draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y - 8),
					Color(0.78, 0.82, 0.80))
			for i in 5:
				draw_line(Vector2(r.position.x + 18, r.position.y + 24 + i * 22),
						Vector2(r.end.x - 30 - (i % 3) * 30, r.position.y + 24 + i * 22),
						Color(0.18, 0.28, 0.26, 0.45), 2.0)
		"projector_screen":
			draw_rect(r, Color(0.04, 0.05, 0.06))
			draw_rect(Rect2(r.position.x + 6, r.position.y + 6, r.size.x - 12, r.size.y - 12),
					Color(0.10, 0.15, 0.18))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.45),
					34, Color(accent, 0.18))
		"clock":
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5),
					22, Color(0.02, 0.03, 0.035))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5),
					18, Color(0.55, 0.65, 0.65))
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5),
					Vector2(r.position.x + r.size.x * 0.5, r.position.y + 12), Color(0.05, 0.05, 0.05), 2.0)
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5),
					Vector2(r.position.x + r.size.x * 0.5 + 10, r.position.y + r.size.y * 0.5 + 6),
					Color(0.05, 0.05, 0.05), 2.0)
		"exit_sign", "station_sign", "neon_sign", "billboard":
			var c := Color(0.1, 0.85, 0.4, 0.9) if String(prop.kind) == "exit_sign" else Color(accent, 0.85)
			draw_rect(r, Color(0.02, 0.03, 0.035))
			draw_rect(r, c, false, 2.0)
			draw_string(_font, Vector2(r.position.x + 12, r.position.y + r.size.y * 0.64),
					"SALIDA" if String(prop.kind) == "exit_sign" else "DATOS",
					HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 24, int(r.size.y * 0.24), c)
		"fire_alarm":
			draw_rect(r, Color(0.35, 0.06, 0.06))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 8), 4,
					Color(1.0, 0.3, 0.3, 0.8))
		"logo":
			draw_rect(r, Color(0.03, 0.05, 0.05))
			draw_rect(r, Color(accent, 0.5), false, 2.0)
			draw_string(_font, Vector2(r.position.x, r.position.y + r.size.y * 0.6),
					"SYSTEM.CRASH()", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color(accent, 0.8))
		"antenna", "water_tank":
			draw_line(Vector2(r.position.x + r.size.x * 0.5, r.end.y),
					Vector2(r.position.x + r.size.x * 0.5, r.position.y), Color(0.25, 0.28, 0.29), 4.0)
			for i in 3:
				draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + 20 + i * 30),
						8, Color(1.0, 0.3, 0.3, 0.25))
		"core_machine":
			_shadow(r)
			draw_rect(Rect2(r.position.x, r.position.y + 40, r.size.x, r.size.y - 40),
					Color(0.06, 0.08, 0.10))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.42),
					r.size.x * 0.34, Color(accent, 0.12))
			draw_circle(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.42),
					r.size.x * 0.18, Color(accent, 0.55))
			for i in 4:
				draw_line(Vector2(r.position.x + 20, r.end.y - 30 - i * 14),
						Vector2(r.end.x - 20, r.end.y - 30 - i * 14), Color(accent, 0.18), 2.0)
		"monolith":
			_shadow(r)
			draw_rect(r, Color(0.06, 0.03, 0.07))
			draw_rect(r, Color(accent, 0.28), false, 2.0)
			for i in 5:
				draw_line(Vector2(r.position.x + 10, r.position.y + 20 + i * 40),
						Vector2(r.end.x - 10 - (i % 2) * 16, r.position.y + 20 + i * 40),
						Color(accent, 0.25), 2.0)
		"glitch_panel", "memory_shard":
			draw_rect(r, Color(0.07, 0.02, 0.09, 0.9))
			draw_rect(r, Color(accent, 0.35), false, 2.0)
			for i in 4:
				draw_line(Vector2(r.position.x + 8, r.position.y + 16 + i * 24),
						Vector2(r.end.x - 12 - (i % 3) * 16, r.position.y + 16 + i * 24),
						Color(accent, 0.4), 2.0)
		_:
			_shadow(r)
			draw_rect(r, Color(0.12, 0.14, 0.15))


func _shadow(r: Rect2) -> void:
	draw_rect(Rect2(r.position.x + 6, r.end.y - 2, r.size.x, 8), Color(0, 0, 0, 0.35))
