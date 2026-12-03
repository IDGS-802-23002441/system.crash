extends Area2D
## Jefes de mundo con dos fases. El tipo se elige con setup() antes de añadir
## la escena: "task_manager", "firewall" y "singularity".
## Cada jefe tiene un ataque propio y avisa antes de los golpes fuertes.

signal health_changed(current: int, maximum: int)
signal defeated
signal announce(text: String)

const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")
const BURST_SCENE := preload("res://scenes/game/burst.tscn")
const FRAMES := {
	"singularity": preload("res://art/sprites/boss/frames.tres"),
	"task_manager": preload("res://art/sprites/jefe_tareas/frames.tres"),
	"firewall": preload("res://art/sprites/jefe_firewall/frames.tres"),
	"swarm": preload("res://art/sprites/boss/frames.tres"),
}
const DATOS := {
	"singularity": {"vida": 130, "nombre": "LA SINGULARIDAD"},
	"task_manager": {"vida": 70, "nombre": "EL ADMINISTRADOR DE TAREAS"},
	"firewall": {"vida": 90, "nombre": "EL FIREWALL"},
	"swarm": {"vida": 105, "nombre": "EL ENJAMBRE"},
}

@export var max_health: int = 70

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var forma: CollisionShape2D = $CollisionShape2D

var kind: String = "singularity"
var display_name: String = "LA SINGULARIDAD"
var health: int = 70
var target: Player = null

var _time: float = 0.0
var _center_x: float = 576.0
var _base_y: float = 178.0
var _aim_timer: float = 1.4
var _radial_timer: float = 3.2
var _special_timer: float = 6.0
var _flash: float = 0.0
var _dead: bool = false
var _phase: int = 1
var _laser_state: int = 0
var _laser_timer: float = 2.6
var _laser_hit_cd: float = 0.0
var _laser_y: float = 0.0
var _teleport_cd: float = 5.0
var _summon_cd: float = 8.0
var _health_scale: float = 1.0


func setup(boss_kind: String, health_scale: float = 1.0) -> void:
	kind = boss_kind
	_health_scale = health_scale


func _ready() -> void:
	max_health = int(DATOS[kind].vida * _health_scale)
	display_name = DATOS[kind].nombre
	health = max_health
	_center_x = position.x
	_base_y = position.y
	sprite.sprite_frames = FRAMES[kind]
	sprite.play(&"idle")
	if kind == "swarm":
		sprite.modulate = Color(1.0, 0.72, 0.45)
	_ajustar_cuerpo()
	add_to_group("damageable")
	add_to_group("boss")
	body_entered.connect(_on_body_entered)
	target = get_tree().get_first_node_in_group("player") as Player
	health_changed.emit(health, max_health)


func _ajustar_cuerpo() -> void:
	match kind:
		"task_manager":
			var circulo := CircleShape2D.new()
			circulo.radius = 62.0
			forma.shape = circulo
		"firewall":
			var caja := RectangleShape2D.new()
			caja.size = Vector2(76.0, 224.0)
			forma.shape = caja
		"swarm":
			var circulo := CircleShape2D.new()
			circulo.radius = 66.0
			forma.shape = circulo
		_:
			var circulo := CircleShape2D.new()
			circulo.radius = 70.0
			forma.shape = circulo


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	_laser_hit_cd = maxf(_laser_hit_cd - delta, 0.0)
	sprite.modulate = Color(1.8, 1.4, 1.5) if _flash > 0.0 else (
			Color(1.0, 0.72, 0.45) if kind == "swarm" else Color.WHITE)
	if kind != "firewall":
		sprite.rotation = sin(_time * 0.8) * 0.035
		var pulso := 1.0 + sin(_time * 2.2) * 0.025
		sprite.scale = Vector2(pulso, pulso)

	var nueva_fase := 2 if health <= max_health / 2 else 1
	if nueva_fase != _phase:
		_phase = nueva_fase
		announce.emit("%s · FASE 2" % display_name)
		AudioManager.sfx("phase", 0.9)

	match kind:
		"task_manager":
			_mover_tareas(delta)
		"firewall":
			_mover_firewall(delta)
		"swarm":
			_mover_enjambre(delta)
		_:
			_mover_singularidad(delta)
	queue_redraw()


func _mover_singularidad(delta: float) -> void:
	_teleport_cd -= delta
	if _teleport_cd <= 0.0:
		_teleport_cd = 5.5 if _phase == 1 else 3.6
		position.x = _center_x + randf_range(-420.0, 420.0)
		position.y = _base_y + randf_range(-80.0, 80.0)
		_spawn_burst()
	else:
		position.x = _center_x + sin(_time * 0.55) * 290.0
		position.y = _base_y + sin(_time * 1.2) * 18.0
	if not _puede_atacar():
		return

	_aim_timer -= delta
	_radial_timer -= delta
	if _aim_timer <= 0.0:
		_aim_timer = 0.9 if _phase == 2 else 1.35
		_rafaga_dirigida(5 if _phase == 2 else 3, 0.14)
	if _radial_timer <= 0.0:
		_radial_timer = 2.4 if _phase == 2 else 3.5
		_anillo(18 if _phase == 2 else 12)
	if _phase == 2:
		_special_timer -= delta
		if _special_timer <= 0.0:
			_special_timer = 2.8
			_espiral(3)


func _mover_tareas(delta: float) -> void:
	position.x = _center_x + sin(_time * 0.6) * 300.0
	position.y = _base_y + sin(_time * 1.4) * 12.0
	if not _puede_atacar():
		return

	_aim_timer -= delta
	_radial_timer -= delta
	_summon_cd -= delta
	if _aim_timer <= 0.0:
		_aim_timer = 0.85 if _phase == 2 else 1.35
		_rafaga_dirigida(3, 0.22)
	if _radial_timer <= 0.0:
		_radial_timer = 3.0 if _phase == 2 else 4.6
		_anillo(10 if _phase == 2 else 8)
	if _summon_cd <= 0.0:
		_summon_cd = 7.0 if _phase == 2 else 10.0
		_summon(2 if _phase == 2 else 1)


func _mover_enjambre(delta: float) -> void:
	position.x = _center_x + sin(_time * 0.8) * 360.0
	position.y = _base_y + sin(_time * 2.0) * 34.0
	if not _puede_atacar():
		return
	_aim_timer -= delta
	_radial_timer -= delta
	_summon_cd -= delta
	if _aim_timer <= 0.0:
		_aim_timer = 0.7 if _phase == 2 else 1.0
		_rafaga_dirigida(5 if _phase == 2 else 4, 0.16)
	if _radial_timer <= 0.0:
		_radial_timer = 2.4 if _phase == 2 else 3.4
		_anillo(12 if _phase == 2 else 9)
	if _summon_cd <= 0.0:
		_summon_cd = 1.8 if _phase == 2 else 2.8
		_summon(2 if _phase == 2 else 1)


func _mover_firewall(delta: float) -> void:
	var limite := 1100.0
	if get_parent() != null and get_parent().get("_size") != null:
		limite = maxf(600.0, float(get_parent()._size.x) - 240.0)
	position.x = clampf(_center_x + sin(_time * 0.34) * 330.0, 240.0, limite)
	position.y = _base_y + sin(_time * 0.9) * 6.0
	if not _puede_atacar():
		return

	_aim_timer -= delta
	_radial_timer -= delta
	if _aim_timer <= 0.0:
		_aim_timer = 0.85 if _phase == 2 else 1.25
		_rafaga_dirigida(5 if _phase == 2 else 4, 0.18)
	if _radial_timer <= 0.0:
		_radial_timer = 2.6 if _phase == 2 else 3.5
		_cortina()
	_laser_timer -= delta
	if _laser_state == 0 and _laser_timer <= 0.0:
		_laser_state = 1
		_laser_timer = 0.75
		if is_instance_valid(target):
			_laser_y = target.global_position.y - 74.0
		else:
			_laser_y = global_position.y
		AudioManager.sfx("laser_charge", 0.8)
	elif _laser_state == 1 and _laser_timer <= 0.0:
		_laser_state = 2
		_laser_timer = 0.55
		AudioManager.sfx("laser", 0.7)
	elif _laser_state == 2 and _laser_timer <= 0.0:
		_laser_state = 0
		_laser_timer = 3.8 if _phase == 2 else 5.2
	if _laser_state == 2 and _laser_hit_cd <= 0.0 and is_instance_valid(target):
		if absf(target.global_position.y - 74.0 - _laser_y) < 52.0:
			target.take_damage()
			_laser_hit_cd = 0.5


func _puede_atacar() -> bool:
	return is_instance_valid(target) and not target.is_dead()


func _lead_aim(projectile_speed: float) -> Vector2:
	if not _puede_atacar():
		return Vector2.RIGHT
	var base := target.global_position + Vector2(0.0, -80.0)
	var t := global_position.distance_to(base) / maxf(projectile_speed, 1.0)
	return (base + target.velocity * t * GameState.enemy_lead() - global_position).normalized()


func _rafaga_dirigida(cantidad: int, apertura: float) -> void:
	if not _puede_atacar():
		return
	var aim := _lead_aim(540.0)
	for i in cantidad:
		var desvio := (float(i) - float(cantidad - 1) * 0.5) * apertura
		_fire(aim.rotated(desvio), 360.0)
	AudioManager.sfx("enemy_shoot", 0.9)


func _anillo(cantidad: int) -> void:
	for i in cantidad:
		_fire(Vector2.from_angle(TAU * float(i) / float(cantidad) + _time * 0.3), 310.0)
	AudioManager.sfx("enemy_shoot", 0.8)


func _espiral(cantidad: int) -> void:
	for i in cantidad:
		_fire(Vector2.from_angle(_time * 3.2 + TAU * float(i) / float(cantidad)), 290.0)


func _cortina() -> void:
	if not _puede_atacar():
		return
	var hacia := signf(target.global_position.x - global_position.x)
	for altura in [-100.0, 0.0, 100.0]:
		var origen := global_position + Vector2(0.0, altura)
		_disparar_desde(origen, Vector2(hacia, 0.0), 380.0)


func _summon(cantidad: int) -> void:
	var parent := get_parent()
	if parent == null or not parent.has_method("spawn_minion"):
		return
	for i in cantidad:
		var minion_kind := "drone" if kind == "swarm" else "virus"
		parent.spawn_minion(global_position + Vector2(randf_range(-160, 160), 90), minion_kind)


func _fire(direction: Vector2, projectile_speed: float) -> void:
	_disparar_desde(global_position + direction * 58.0, direction, projectile_speed)


func _disparar_desde(origen: Vector2, direction: Vector2, projectile_speed: float) -> void:
	var bullet = BULLET_SCENE.instantiate()
	bullet.setup(direction, false, 1, projectile_speed * GameState.enemy_speed_mult(),
			0, 1500.0, 0.50)
	get_parent().add_child(bullet)
	bullet.global_position = origen


func _on_body_entered(body: Node2D) -> void:
	if _dead or not body is Player:
		return
	body.take_damage()


func hit(amount: int) -> void:
	if _dead:
		return
	health = maxi(health - amount, 0)
	_flash = 0.14
	health_changed.emit(health, max_health)
	AudioManager.sfx("hit", 0.82, -1.0)
	if health <= 0:
		_die()


func _die() -> void:
	_dead = true
	remove_from_group("damageable")
	set_deferred("monitoring", false)
	defeated.emit()
	for i in 5:
		_spawn_burst()
	AudioManager.sfx("explosion", 0.8)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.6, 1.6), 0.25)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)


func _spawn_burst() -> void:
	var destello := BURST_SCENE.instantiate()
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(destello)
	destello.global_position = global_position + Vector2(randf_range(-70, 70), randf_range(-70, 70))


func _draw() -> void:
	if kind == "firewall" and _laser_state > 0:
		var y := _laser_y - global_position.y
		var color := Color(1.0, 0.25, 0.35, 0.22)
		if _laser_state == 1:
			color.a = 0.28 + sin(_time * 30.0) * 0.12
			draw_line(Vector2(-2000.0, y), Vector2(4000.0, y), color, 2.0)
		else:
			color = Color(1.0, 0.35, 0.45, 0.85)
			draw_line(Vector2(-2000.0, y), Vector2(4000.0, y), color, 15.0)
			draw_line(Vector2(-2000.0, y), Vector2(4000.0, y), Color(1, 1, 1, 0.8), 4.0)
