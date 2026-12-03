class_name PlatformArt
extends Node2D
## Dibuja una plataforma como estructura sólida: losa texturizada por mundo,
## canto, sombra, ménsulas, patas hasta el suelo y props. Solo visual; la
## colisión la pone el StaticBody2D del arena.

const EXTRA := 34.0

var rect: Rect2 = Rect2()
var style: String = "office"
var accent: Color = Color(0.35, 0.85, 0.55)
var base: Color = Color(0.13, 0.18, 0.19)
var floor_gap: float = 0.0
var seed: int = 0
var _slab: Texture2D = null


func setup(r: Rect2, world_style: String, accent_color: Color, base_color: Color,
		gap: float, room_seed: int) -> void:
	rect = r
	style = world_style
	accent = accent_color
	base = base_color
	floor_gap = gap
	seed = room_seed
	var path := "res://art/worlds/slab_%s.png" % style
	if ResourceLoader.exists(path):
		_slab = load(path)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var w := rect.size.x
	var h := rect.size.y
	var left := -w * 0.5
	var top := -h * 0.5
	var body_h := h + EXTRA

	if floor_gap > 36.0 and floor_gap < 240.0 and w >= 220.0:
		_draw_supports(w, top + h, body_h)

	draw_rect(Rect2(left + 9.0, top + 12.0, w, body_h), Color(0.0, 0.0, 0.0, 0.38))

	if _slab != null:
		draw_texture_rect(_slab, Rect2(left, top, w, body_h), true)
	else:
		draw_rect(Rect2(left, top, w, body_h), base.darkened(0.15))
		draw_rect(Rect2(left, top, w, 6.0), base.lightened(0.22))

	_details(w, h, left, top, body_h)
	_draw_corners(w, h, left, top, body_h)
	_draw_brackets(w, h, left, top)
	_draw_props(w, h, left, top)


func _details(w: float, h: float, left: float, top: float, body_h: float) -> void:
	match style:
		"city":
			var k := 0
			while k < int(w / 90.0):
				var cx := left + 40.0 + k * 90.0
				var sag := 10.0 + fmod(float(k * 31 + seed), 16.0)
				draw_polyline(PackedVector2Array([
					Vector2(cx, top + body_h), Vector2(cx + 14.0, top + body_h + sag),
					Vector2(cx + 30.0, top + body_h + sag * 0.55)]),
					Color(0.05, 0.06, 0.09, 0.9), 2.0)
				k += 1
			draw_line(Vector2(left + 6.0, top + 3.0), Vector2(left + w - 6.0, top + 3.0),
					Color(accent, 0.35), 1.0)
		"datacenter":
			draw_rect(Rect2(left + 10.0, top + body_h - 7.0, w - 20.0, 3.0),
					Color(0.10, 0.18, 0.22, 0.95))
			var k := 0
			while k < int(w / 110.0):
				draw_line(Vector2(left + 30.0 + k * 110.0, top + body_h - 4.0),
						Vector2(left + 34.0 + k * 110.0, top + body_h + 12.0),
						Color(0.14, 0.30, 0.34, 0.8), 2.0)
				k += 1
		"kernel":
			var i := 0
			while i < int(w / 120.0) + 1:
				var x := left + 30.0 + i * 120.0
				draw_line(Vector2(x, top + 9.0), Vector2(x + 22.0, top + 9.0),
						Color(accent, 0.6), 1.0)
				draw_circle(Vector2(x + 22.0, top + 9.0), 1.6, Color(accent, 0.8))
				i += 1
		_:
			draw_rect(Rect2(left + 14.0, top + body_h - 9.0, w - 28.0, 4.0),
					Color(0.26, 0.30, 0.29, 0.9))
			draw_circle(Vector2(left + 24.0, top + body_h - 7.0), 3.5,
					Color(0.36, 0.42, 0.40))

	# Canto inferior con luz de acento.
	draw_rect(Rect2(left, top + body_h - 3.0, w, 3.0), Color(accent, 0.32))


func _draw_corners(w: float, h: float, left: float, top: float, body_h: float) -> void:
	draw_rect(Rect2(left, top, 7.0, body_h), Color(0.0, 0.0, 0.0, 0.45))
	draw_rect(Rect2(left + w - 7.0, top, 7.0, body_h), Color(0.0, 0.0, 0.0, 0.45))
	draw_line(Vector2(left + 7.0, top + 1.5), Vector2(left + w - 7.0, top + 1.5),
			Color(accent, 0.30), 1.0)


func _draw_brackets(w: float, h: float, left: float, top: float) -> void:
	var dark := Color(0.02, 0.025, 0.03, 0.85)
	if floor_gap >= 240.0:
		for lado in [-1.0, 1.0]:
			var x := left + 12.0 if lado < 0.0 else left + w - 12.0
			draw_line(Vector2(x, top + h), Vector2(x + lado * 54.0, top + h + 62.0), dark, 5.0)
			draw_line(Vector2(x, top + h), Vector2(x + lado * 26.0, top + h + 30.0), dark, 3.0)
	else:
		var depth := 18.0
		var wide := 16.0
		draw_rect(Rect2(left + 6.0, top + h, wide, depth), dark)
		draw_rect(Rect2(left + 6.0, top + h + depth, wide + 10.0, 5.0), dark)
		draw_rect(Rect2(left + w - 6.0 - wide, top + h, wide, depth), dark)
		draw_rect(Rect2(left + w - 6.0 - wide - 10.0, top + h + depth, wide + 10.0, 5.0), dark)
	if w > 380.0:
		draw_rect(Rect2(left + w * 0.5 - 7.0, top + h, 14.0, 12.0), dark)


func _draw_supports(w: float, top_bottom: float, body_h: float) -> void:
	var pillar := Color(0.03, 0.04, 0.05, 0.9)
	var height := floor_gap
	var xs := [w * 0.16 - w * 0.5, w * 0.84 - w * 0.5]
	if w > 700.0:
		xs.append(0.0)
	for px: float in xs:
		draw_rect(Rect2(px - 5.0, top_bottom + body_h, 10.0, height), pillar)
		draw_rect(Rect2(px - 12.0, top_bottom + body_h + height - 6.0, 24.0, 6.0), pillar)
		draw_line(Vector2(px - 5.0, top_bottom + body_h + 10.0),
				Vector2(px + 5.0, top_bottom + body_h + height - 10.0),
				Color(accent, 0.12), 2.0)
	if w > 420.0 and xs.size() == 2:
		draw_line(Vector2(xs[0], top_bottom + body_h + height * 0.5),
				Vector2(xs[1], top_bottom + body_h + height * 0.5), pillar, 4.0)


func _draw_props(w: float, h: float, left: float, top: float) -> void:
	var count := int(w / 380.0)
	var i := 0
	while i < count:
		var x := left + 110.0 + fmod(float(i * 211 + seed), maxf(w - 220.0, 1.0))
		_prop(x, top, i)
		i += 1


func _prop(x: float, top: float, index: int) -> void:
	var dark := Color(0.03, 0.035, 0.045, 0.92)
	match style:
		"city":
			draw_rect(Rect2(x, top - 34.0, 58.0, 34.0), dark)
			draw_rect(Rect2(x + 6.0, top - 28.0, 46.0, 14.0), Color(0.10, 0.13, 0.18, 1.0))
			draw_circle(Vector2(x + 47.0, top - 12.0), 3.0, Color(0.3, 0.9, 0.8, 0.7))
		"datacenter":
			draw_rect(Rect2(x, top - 62.0, 42.0, 62.0), dark)
			var row := 0
			while row < 4:
				draw_rect(Rect2(x + 5.0, top - 54.0 + row * 13.0, 32.0, 5.0),
						Color(accent, 0.35 if (row + index) % 2 == 0 else 0.12))
				row += 1
		"kernel":
			var pts := PackedVector2Array([
				Vector2(x, top), Vector2(x + 18.0, top - 30.0), Vector2(x + 40.0, top - 12.0),
				Vector2(x + 26.0, top)])
			draw_colored_polygon(pts, Color(accent, 0.18))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]),
					Color(accent, 0.45), 1.0)
		_:
			draw_rect(Rect2(x, top - 26.0, 96.0, 16.0), dark)
			draw_rect(Rect2(x + 6.0, top - 22.0, 4.0, 24.0), dark)
			draw_rect(Rect2(x + 86.0, top - 22.0, 4.0, 24.0), dark)
			draw_rect(Rect2(x + 22.0, top - 54.0, 34.0, 28.0), Color(0.04, 0.05, 0.06, 0.95))
			draw_rect(Rect2(x + 25.0, top - 51.0, 28.0, 20.0), Color(accent, 0.22))
