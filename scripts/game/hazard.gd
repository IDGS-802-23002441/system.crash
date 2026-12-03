extends Area2D
## Trampa estática (refrigerante o corrupción). Daña mientras el jugador
## permanezca dentro, respetando los i-frames de Player.

const FRAMES := {
	"acid": [
		preload("res://art/sprites/trampa_acido/idle_01.png"),
		preload("res://art/sprites/trampa_acido/idle_02.png"),
		preload("res://art/sprites/trampa_acido/idle_03.png"),
		preload("res://art/sprites/trampa_acido/idle_04.png"),
	],
	"corruption": [
		preload("res://art/sprites/trampa_corrupcion/idle_01.png"),
		preload("res://art/sprites/trampa_corrupcion/idle_02.png"),
		preload("res://art/sprites/trampa_corrupcion/idle_03.png"),
		preload("res://art/sprites/trampa_corrupcion/idle_04.png"),
	],
}

var size: Vector2 = Vector2(200.0, 18.0)
var kind: String = "acid"

var _time: float = 0.0
var _texturas: Array = []
var _sprite: Sprite2D


func setup(rect: Rect2, hazard_kind: String) -> void:
	position = rect.position + rect.size * 0.5
	size = rect.size
	kind = hazard_kind


func _ready() -> void:
	add_to_group("hazards")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	add_child(shape)
	body_entered.connect(_on_body_entered)

	_texturas = FRAMES[kind]
	_sprite = Sprite2D.new()
	_sprite.texture = _texturas[0]
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0.0, 0.0, size.x, size.y)
	_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = false
	_sprite.position = -size * 0.5
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_time += delta
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage()
	_sprite.texture = _texturas[int(_time * 6.0) % _texturas.size()]


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		body.take_damage()
