extends Area2D
## Pedestal de tesoro o altar secreto. Al tocarlo entrega un parche, cura o
## datos residuales y avisa a la sala.

signal collected(text: String)

var kind: String = "treasure"
var _used: bool = false
var _time: float = 0.0
var _accent: Color = Color(0.35, 0.85, 0.55)


func setup(p_kind: String, accent: Color) -> void:
	kind = p_kind
	_accent = accent


func _ready() -> void:
	add_to_group("pedestals")
	collision_layer = 8
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 70.0
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	z_index = 3
	var label := Label.new()
	label.text = "ALTAR SECRETO" if kind == "secret" else "PARCHE SIN FIRMAR"
	label.position = Vector2(-150, -150)
	label.size = Vector2(300, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", _accent)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _used or not body is Player:
		return
	_used = true
	var bug: StringName = GameState.grant_bug()
	var text := "MALWARE: %s" % GameState.BUGS[bug].name if bug != &"" else "INTEGRIDAD RESTAURADA"
	if kind == "secret":
		GameState.add_max_heart(1)
		GameState.heal(2)
		GameState.add_residual(12)
		GameState.add_data(5)
		text = "ALTAR ABSORBIDO · +1 INTEGRIDAD · +12 DATOS RESIDUALES"
	else:
		GameState.add_data(2)
	collected.emit(text)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)


func _draw() -> void:
	var pulse := 0.6 + sin(_time * 3.0) * 0.25
	draw_circle(Vector2(0, -70), 26.0, Color(_accent.r, _accent.g, _accent.b, 0.12))
	draw_circle(Vector2(0, -70), 10.0 + pulse * 4.0, Color(_accent.r, _accent.g, _accent.b, 0.75))
	draw_rect(Rect2(-38, -26, 76, 26), Color(0.10, 0.12, 0.15))
	draw_rect(Rect2(-38, -26, 76, 26), _accent, false, 2.0)
	draw_line(Vector2(-26, -10), Vector2(26, -10), Color(_accent.r, _accent.g, _accent.b, 0.4), 1.0)
	for i in 3:
		draw_line(Vector2(-30, -70 + i * 12), Vector2(30, -70 + i * 12),
				Color(_accent.r, _accent.g, _accent.b, 0.10), 1.0)
