extends Area2D
## Fragmento de datos o corazón. Suma puntaje/moneda, cura o atrae al jugador
## si tiene el bug de imán.

signal collected(amount: int)

var amount: int = 1
var kind: String = "data"
var _time: float = 0.0
var _magnet: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	add_to_group("pickups")
	body_entered.connect(_on_body_entered)
	_time = randf() * TAU
	if kind == "heart":
		sprite.modulate = Color(1.0, 0.42, 0.58)
	_sacar_de_solido()


func _sacar_de_solido() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	query.collide_with_areas = true
	query.collide_with_bodies = true
	for i in 22:
		query.transform = Transform2D(0.0, global_position)
		if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return
		global_position.y -= 16.0


func _physics_process(delta: float) -> void:
	_time += delta
	sprite.position.y = sin(_time * 3.0) * 5.0
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var radio := 300.0 if GameState.has_bug(&"magnet") else 135.0
	if not _magnet and player != null:
		if global_position.distance_to(player.global_position) < radio:
			_magnet = true
	if _magnet and player != null:
		global_position = global_position.move_toward(
				player.global_position + Vector2(0.0, -70.0), 430.0 * delta)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	if kind == "heart":
		GameState.heal(amount)
		GameState.add_score(20)
	else:
		GameState.add_data(amount)
		GameState.add_score(25)
	AudioManager.sfx("pickup", 1.1)
	collected.emit(amount)
	queue_free()
