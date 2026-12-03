extends Area2D
## Módulo de tienda dentro de una sala. Se compra con E cuando el jugador está
## cerca. La lógica de precios vive en GameState.

signal purchased(text: String)

const DATA := {
	"heal": {"name": "PARCHE VITAL", "desc": "+1 integridad", "cost": 3, "color": Color(1.0, 0.35, 0.5)},
	"damage": {"name": "MEMORIA RAM", "desc": "+1 daño", "cost": 4, "color": Color(0.35, 0.85, 0.55)},
	"firerate": {"name": "OVERCLOCK", "desc": "más cadencia", "cost": 3, "color": Color(0.25, 0.82, 0.92)},
	"bug": {"name": "MALWARE ALEATORIO", "desc": "un bug nuevo", "cost": 7, "color": Color(1.0, 0.75, 0.25)},
	"shield": {"name": "SANDBOX", "desc": "escudo por sala", "cost": 2, "color": Color(0.55, 0.85, 1.0)},
}

var item_id: String = "heal"
var sold: bool = false
var _time: float = 0.0
var _label: Label
var _sprite: Sprite2D


func setup(id: String) -> void:
	item_id = id


func _ready() -> void:
	add_to_group("shop_items")
	collision_layer = 8
	collision_mask = 2
	var info: Dictionary = DATA[item_id]
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 62.0
	shape.shape = circle
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = _orb_texture(info.color)
	_sprite.position = Vector2(0, -78)
	_sprite.scale = Vector2(0.85, 0.85)
	add_child(_sprite)

	_label = Label.new()
	_label.text = "%s\n%s · %d ◈" % [info.name, info.desc, info.cost]
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-120, -46)
	_label.size = Vector2(240, 54)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05))
	_label.add_theme_constant_override("outline_size", 4)
	add_child(_label)
	z_index = 3
	queue_redraw()


func display_name() -> String:
	return String(DATA[item_id].name)


func price() -> int:
	return int(DATA[item_id].cost)


func _process(delta: float) -> void:
	_time += delta
	if _sprite != null:
		_sprite.position.y = -78.0 + sin(_time * 2.6) * 7.0
		_sprite.rotation = sin(_time * 1.3) * 0.15
	queue_redraw()


func buy() -> String:
	if sold:
		return "AGOTADO"
	var info: Dictionary = DATA[item_id]
	if GameState.data_fragments < int(info.cost):
		return "FRAGMENTOS INSUFICIENTES"
	var ok := false
	match item_id:
		"heal":
			ok = GameState.hearts < GameState.max_hearts
			if ok:
				GameState.heal(1)
				GameState.data_fragments -= int(info.cost)
				GameState.data_changed.emit(GameState.data_fragments)
		"damage":
			ok = GameState.damage_level < GameState.MAX_DAMAGE_LEVEL
			if ok:
				GameState.damage_level += 1
				GameState.data_fragments -= int(info.cost)
				GameState.data_changed.emit(GameState.data_fragments)
		"firerate":
			ok = GameState.fire_level < GameState.MAX_FIRE_LEVEL
			if ok:
				GameState.fire_level += 1
				GameState.data_fragments -= int(info.cost)
				GameState.data_changed.emit(GameState.data_fragments)
		"bug":
			ok = GameState.grant_bug() != &""
			if ok:
				GameState.data_fragments -= int(info.cost)
				GameState.data_changed.emit(GameState.data_fragments)
		"shield":
			ok = true
			GameState.set_shield(true)
			GameState.data_fragments -= int(info.cost)
			GameState.data_changed.emit(GameState.data_fragments)
	GameState.upgrades_changed.emit()
	if ok:
		sold = true
		modulate.a = 0.35
		var text := "COMPRADO: %s" % info.name
		purchased.emit(text)
		return text
	return "NO DISPONIBLE"


func _orb_texture(color: Color) -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	return tex


func _draw() -> void:
	draw_rect(Rect2(-54, -18, 108, 30), Color(0.06, 0.08, 0.10))
	draw_rect(Rect2(-54, -18, 108, 30), Color(0.25, 0.82, 0.92, 0.6), false, 2.0)
	draw_line(Vector2(-40, -18), Vector2(40, -18), Color(0.35, 0.85, 0.55, 0.5), 2.0)
