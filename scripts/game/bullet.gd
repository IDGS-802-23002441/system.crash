extends Area2D
## Proyectil con colisión robusta por subpasos. Atraviesa muros y muebles,
## pierde daño con la distancia y se desintegra al llegar a su alcance.

var velocity: Vector2 = Vector2.ZERO
var friendly: bool = true
var damage: int = 1
var pierce: int = 0
var speed: float = 1050.0
var max_range: float = 1200.0
var min_damage: float = 0.45
var _traveled: float = 0.0
var _life: float = 2.4
var _spent: bool = false
var _hit: Array = []

const FRAMES_JUGADOR := preload("res://art/sprites/bala_jugador/frames.tres")
const FRAMES_ENEMIGA := preload("res://art/sprites/bala_enemiga/frames.tres")
const BURST_SCENE := preload("res://scenes/game/burst.tscn")

@onready var sprite: AnimatedSprite2D = $Sprite


func setup(direction: Vector2, is_friendly: bool, amount: int = 1,
		p_speed: float = 1050.0, p_pierce: int = 0, p_range: float = 1200.0,
		p_min_damage: float = 0.45) -> void:
	friendly = is_friendly
	damage = amount
	speed = p_speed
	pierce = p_pierce
	max_range = maxf(p_range, 120.0)
	min_damage = clampf(p_min_damage, 0.05, 1.0)
	velocity = direction.normalized() * speed
	collision_layer = 16 if friendly else 32
	collision_mask = 4 if friendly else 2
	if friendly:
		add_to_group("player_bullets")
	else:
		add_to_group("enemy_bullets")


func _ready() -> void:
	sprite.sprite_frames = FRAMES_JUGADOR if friendly else FRAMES_ENEMIGA
	sprite.rotation = velocity.angle()
	sprite.play(&"fly")
	if not friendly:
		_life = 4.0


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if friendly and GameState.has_bug(&"aimbot"):
		_guiar(delta)
	var travel := velocity * delta
	var steps := clampi(int(ceil(travel.length() / 9.0)), 1, 8)
	var step := travel / float(steps)
	for i in steps:
		global_position += step
		_traveled += step.length()
		if _traveled >= max_range:
			_dissolve()
			return
		sprite.modulate.a = clampf(1.0 - _traveled / max_range * 0.72, 0.22, 1.0)
		if _probe():
			return
	sprite.rotation = velocity.angle()


func _guiar(delta: float) -> void:
	var objetivo: Node2D = null
	var distancia: float = 340.0
	for nodo in get_tree().get_nodes_in_group("damageable"):
		if nodo is Node2D:
			var d: float = global_position.distance_to(nodo.global_position)
			if d < distancia:
				distancia = d
				objetivo = nodo
	if objetivo == null:
		return
	var deseado := (objetivo.global_position - global_position).normalized()
	var diferencia := velocity.angle_to(deseado)
	var giro: float = 5.5 * delta
	velocity = velocity.rotated(clampf(diferencia, -giro, giro))


func _probe() -> bool:
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 4 if friendly else 2
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hits := get_world_2d().direct_space_state.intersect_shape(query, 10)

	# Solo importan los objetivos: ambos bandos atraviesan muros y muebles.
	for result in hits:
		var collider = result.get("collider")
		if collider == null or _hit.has(collider):
			continue
		if friendly and collider.is_in_group("damageable") and collider.has_method("hit"):
			var falloff := clampf(_traveled / max_range, 0.0, 1.0)
			var dealt := maxi(1, int(round(float(damage) * lerpf(1.0, min_damage, falloff))))
			collider.hit(dealt)
			_hit.append(collider)
			_spark()
			if GameState.has_bug(&"overflow"):
				_explode(collider)
			if pierce > 0:
				pierce -= 1
				continue
			_spent = true
			queue_free()
			return true
		if not friendly and collider is Player:
			collider.take_damage()
			_spent = true
			queue_free()
			return true

	return false


func _dissolve() -> void:
	var chispa := BURST_SCENE.instantiate()
	chispa.global_position = global_position
	chispa.scale = Vector2(0.18, 0.18)
	chispa.modulate = Color(0.55, 0.85, 1.0, 0.55)
	get_parent().add_child.call_deferred(chispa)
	_spent = true
	queue_free()


func _spark() -> void:
	var chispa := BURST_SCENE.instantiate()
	chispa.global_position = global_position
	chispa.scale = Vector2(0.32, 0.32)
	chispa.modulate = Color(1.0, 0.72, 0.35, 0.85)
	get_parent().add_child.call_deferred(chispa)
	var cam = get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.shake(2.2)


func _explode(excepto: Node) -> void:
	for nodo in get_tree().get_nodes_in_group("damageable"):
		if nodo == excepto or not nodo is Node2D:
			continue
		if global_position.distance_to(nodo.global_position) <= 92.0:
			nodo.hit(damage)
	var destello := BURST_SCENE.instantiate()
	destello.global_position = global_position
	get_parent().add_child.call_deferred(destello)
