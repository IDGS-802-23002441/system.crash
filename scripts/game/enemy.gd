class_name Enemy
extends Area2D
## Enemigo flotante con varios arquetipos. Todos comparten salud, tintes y
## proyectiles; el comportamiento cambia según `kind`.
## virus: persigue · centinela: torreta · charger: embiste
## splitter: se divide · sniper: dispara rápido · orbiter: orbita y dispara
## spawner: genera virus y no se mueve.

signal died(at: Vector2, points: int, data_drop: int, kind: String)

const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")
const BURST_SCENE := preload("res://scenes/game/burst.tscn")
const FRAMES := {
	"virus": preload("res://art/sprites/virus/frames.tres"),
	"centinela": preload("res://art/sprites/centinela/frames.tres"),
	"drone": preload("res://art/sprites/dron/frames.tres"),
}
const DATA := {
	"virus": {"sprite": "virus", "hp": 2, "points": 100, "tint": Color(1, 1, 1), "scale": 1.0, "speed": 155.0},
	"centinela": {"sprite": "centinela", "hp": 3, "points": 150, "tint": Color(1, 1, 1), "scale": 1.0, "speed": 0.0},
	"charger": {"sprite": "virus", "hp": 4, "points": 180, "tint": Color(1.0, 0.42, 0.38), "scale": 1.22, "speed": 128.0},
	"splitter": {"sprite": "centinela", "hp": 5, "points": 220, "tint": Color(0.78, 0.45, 1.0), "scale": 1.18, "speed": 92.0},
	"sniper": {"sprite": "centinela", "hp": 3, "points": 190, "tint": Color(0.45, 0.95, 1.0), "scale": 1.08, "speed": 0.0},
	"orbiter": {"sprite": "virus", "hp": 3, "points": 210, "tint": Color(1.0, 0.88, 0.35), "scale": 0.86, "speed": 0.0},
	"spawner": {"sprite": "centinela", "hp": 8, "points": 320, "tint": Color(0.45, 1.0, 0.55), "scale": 1.42, "speed": 0.0},
	"drone": {"sprite": "drone", "hp": 3, "points": 140, "tint": Color.WHITE, "scale": 1.0, "speed": 180.0},
	"rayo": {"sprite": "centinela", "hp": 4, "points": 260, "tint": Color(0.35, 1.0, 1.0), "scale": 1.12, "speed": 0.0},
	"bulwark": {"sprite": "centinela", "hp": 9, "points": 300, "tint": Color(1.0, 0.55, 0.35), "scale": 1.30, "speed": 92.0},
}

@onready var sprite: AnimatedSprite2D = $Sprite

var kind: String = "virus"
var health: int = 2
var max_health: int = 2
var points: int = 100
var target: Player = null

var _base_y: float = 0.0
var _time: float = 0.0
var _shoot_timer: float = 1.0
var _flash: float = 0.0
var _dead: bool = false
var _speed: float = 82.0
var _dash_timer: float = 2.0
var _dash_left: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _telegraph: float = 0.0
var _spawn_timer: float = 2.5
var _orbit_angle: float = 0.0
var _tint: Color = Color.WHITE
var _scale: float = 1.0
var _armor: int = 0
var _elite: bool = false
var _bounds: Rect2 = Rect2()
var _ray_cd: float = 1.6
var _ray_charge: float = 0.0
var _ray_fire: float = 0.0
var _ray_dir: Vector2 = Vector2.RIGHT
var _ray_hit: bool = false
var _ray_charge_total: float = 0.95


func setup(enemy_kind: String, at: Vector2, bounds: Rect2 = Rect2(), elite: bool = false) -> void:
	kind = enemy_kind
	if not DATA.has(kind):
		kind = "virus"
	position = at
	_base_y = at.y
	_bounds = bounds
	_elite = elite
	var threat := GameState.threat_level()
	health = int(DATA[kind].hp) + int(threat * 0.8)
	max_health = health
	points = int(DATA[kind].points)
	_speed = float(DATA[kind].speed) * GameState.enemy_speed_mult()
	_tint = DATA[kind].tint
	_scale = float(DATA[kind].scale)
	if kind == "bulwark":
		_armor = 2
	if elite:
		health = int(ceil(health * 1.7))
		max_health = health
		_armor += 1
		points = int(points * 1.5)
		_scale *= 1.12
		_tint = _tint.lerp(Color(1.0, 0.78, 0.28), 0.45)
	_shoot_timer = randf_range(0.7, 1.8)
	_dash_timer = randf_range(1.4, 2.6)
	_orbit_angle = randf() * TAU
	_ray_cd = randf_range(0.8, 1.6)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("damageable")
	body_entered.connect(_on_body_entered)
	sprite.sprite_frames = FRAMES[DATA[kind].sprite]
	sprite.play(&"idle")
	sprite.modulate = _tint
	sprite.scale = Vector2.ONE * _scale
	_find_target()
	scale = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	_telegraph = maxf(_telegraph - delta, 0.0)

	if not is_instance_valid(target) or target.is_dead():
		_find_target()
		if not is_instance_valid(target):
			queue_redraw()
			return

	match kind:
		"virus":
			_chase(delta, 1.0)
		"centinela":
			_turret(delta)
		"charger":
			_charger(delta)
		"splitter":
			_chase(delta, 0.62)
		"sniper":
			_sniper(delta)
		"orbiter":
			_orbiter(delta)
		"spawner":
			_spawner(delta)
		"drone":
			_drone(delta)
		"rayo":
			_rayo(delta)
		"bulwark":
			_bulwark(delta)

	if _bounds.size.x > 1.0:
		var gp := global_position
		gp.x = clampf(gp.x, _bounds.position.x + 26.0, _bounds.end.x - 26.0)
		gp.y = clampf(gp.y, _bounds.position.y + 26.0, _bounds.end.y - 26.0)
		global_position = gp
	sprite.modulate = Color(2.4, 2.4, 2.4) if _flash > 0.0 else _tint
	queue_redraw()


func _chase(delta: float, factor: float) -> void:
	var aim := (target.global_position + Vector2(0.0, -80.0) - global_position).normalized()
	position += aim * _speed * factor * delta
	position.y += sin(_time * 5.0) * 24.0 * delta
	sprite.rotation = _time * 1.8
	if global_position.distance_to(target.global_position + Vector2(0.0, -80.0)) < 42.0:
		target.take_damage()


func _turret(delta: float) -> void:
	position.y = _base_y + sin(_time * 1.7) * 16.0
	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		if global_position.distance_to(target.global_position) < 780.0:
			_shoot_timer = randf_range(0.85, 1.25)
			_aimed_shot(1, 0.0)
		else:
			_shoot_timer = 0.4


func _charger(delta: float) -> void:
	if _dash_left > 0.0:
		_dash_left -= delta
		position += _dash_dir * 1250.0 * GameState.enemy_speed_mult() * delta
		if global_position.distance_to(target.global_position + Vector2(0.0, -80.0)) < 48.0:
			target.take_damage()
		return
	_dash_timer -= delta
	var aim := _lead_aim(1200.0)
	position += aim * _speed * delta
	position.y += sin(_time * 6.0) * 20.0 * delta
	if _dash_timer <= 0.0:
		_dash_timer = randf_range(1.1, 1.8)
		_dash_dir = aim
		_dash_left = 0.38
		_telegraph = 0.5
		AudioManager.sfx("charge", 1.0)


func _sniper(delta: float) -> void:
	var dist := global_position.distance_to(target.global_position)
	var aim := (target.global_position + Vector2(0.0, -80.0) - global_position).normalized()
	if dist < 380.0:
		position -= aim * 135.0 * delta
	elif dist > 560.0:
		position += aim * 120.0 * delta
	position.y += sin(_time * 2.4) * 12.0 * delta
	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_telegraph = 0.35
		_shoot_timer = randf_range(1.05, 1.55)
		# Disparo rápido con aviso visual.
		await get_tree().create_timer(0.35).timeout
		if not _dead and is_instance_valid(target):
			_fast_shot()


func _orbiter(delta: float) -> void:
	_orbit_angle += delta * 1.9 * GameState.enemy_speed_mult()
	var radius := 230.0
	var center := target.global_position + Vector2(0.0, -90.0)
	var desired := center + Vector2.from_angle(_orbit_angle) * radius
	position = position.lerp(desired, minf(delta * 2.2, 1.0))
	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = randf_range(0.85, 1.25)
		_radial_shot(3)


func _spawner(delta: float) -> void:
	position.y = _base_y + sin(_time * 1.3) * 8.0
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = 2.3
		var room_enemies := get_tree().get_nodes_in_group("enemies").size()
		if room_enemies < 18:
			if get_parent().has_method("spawn_minion"):
				get_parent().spawn_minion(global_position + Vector2(randf_range(-40, 40), 40), "virus")
			AudioManager.sfx("spawn", 1.1)


func _drone(delta: float) -> void:
	var aim := (target.global_position + Vector2(0.0, -80.0) - global_position).normalized()
	position += aim * _speed * delta
	position.y += sin(_time * 9.0) * 30.0 * delta
	sprite.rotation = sin(_time * 7.0) * 0.2
	if global_position.distance_to(target.global_position + Vector2(0.0, -80.0)) < 58.0:
		_die()


func _salvaje() -> bool:
	return target != null and not target.is_dead()


func _rayo(delta: float) -> void:
	position.y = _base_y + sin(_time * 1.4) * 12.0
	sprite.rotation = 0.0
	if not _salvaje():
		return
	var aim := (target.global_position + Vector2(0.0, -78.0) - global_position).normalized()
	if _ray_fire > 0.0:
		_ray_fire -= delta
		_ray_dir = aim
		_hit_beam()
		if _ray_fire <= 0.0:
			_ray_cd = 1.65 if not _elite else 1.15
		return
	if _ray_charge > 0.0:
		_ray_charge -= delta
		_ray_dir = aim
		if _ray_charge <= 0.0:
			_ray_fire = 0.22
			_ray_hit = false
			AudioManager.sfx("laser", 1.0, -3.0)
			var cam = get_viewport().get_camera_2d()
			if cam != null and cam.has_method("shake"):
				cam.shake(5.0)
		return
	_ray_cd -= delta
	if _ray_cd <= 0.0 and global_position.distance_to(target.global_position) < 1250.0:
		_ray_charge_total = 0.95 if not _elite else 0.70
		_ray_charge = _ray_charge_total
		AudioManager.sfx("laser_charge", 1.0, -4.0)


func _hit_beam() -> void:
	if _ray_hit or not _salvaje():
		return
	var end := global_position + _ray_dir * 1600.0
	var query := PhysicsRayQueryParameters2D.create(global_position, end)
	query.collision_mask = 1
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		end = result.position
	var closest := Geometry2D.get_closest_point_to_segment(
			target.global_position + Vector2(0.0, -78.0), global_position, end)
	if closest.distance_to(target.global_position + Vector2(0.0, -78.0)) < 28.0:
		target.take_damage()
		_ray_hit = true


func _bulwark(delta: float) -> void:
	_chase(delta, 0.42)
	sprite.rotation *= 0.86
	if _dash_timer <= 0.0 and global_position.distance_to(target.global_position) < 340.0:
		_dash_timer = 3.2
		_telegraph = 0.4


func _find_target() -> void:
	target = get_tree().get_first_node_in_group("player") as Player


func _lead_aim(projectile_speed: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.RIGHT
	var base := target.global_position + Vector2(0.0, -80.0)
	var t := global_position.distance_to(base) / maxf(projectile_speed, 1.0)
	var lead := target.velocity * t * GameState.enemy_lead()
	return (base + lead - global_position).normalized()


func _aimed_shot(cantidad: int, apertura: float) -> void:
	if not is_instance_valid(target):
		return
	var aim := _lead_aim(540.0)
	for i in cantidad:
		var desvio := (float(i) - float(cantidad - 1) * 0.5) * apertura
		_fire(aim.rotated(desvio), 540.0)
	AudioManager.sfx("enemy_shoot", 1.05)


func _fast_shot() -> void:
	if not is_instance_valid(target):
		return
	var aim := _lead_aim(1000.0)
	_fire(aim, 1000.0)
	AudioManager.sfx("enemy_shoot", 1.3)


func _radial_shot(cantidad: int) -> void:
	for i in cantidad:
		_fire(Vector2.from_angle(TAU * float(i) / float(cantidad) + _time), 430.0)
	AudioManager.sfx("enemy_shoot", 0.9)


func _fire(direction: Vector2, projectile_speed: float) -> void:
	var bullet = BULLET_SCENE.instantiate()
	bullet.setup(direction, false, 1, projectile_speed * GameState.enemy_speed_mult(),
			0, 1000.0, 0.45)
	get_parent().add_child(bullet)
	bullet.global_position = global_position + direction * 30.0


func _on_body_entered(body: Node2D) -> void:
	if _dead or not body is Player:
		return
	if kind == "spawner":
		return
	if kind == "drone":
		_die()
		return
	body.take_damage()


func hit(amount: int) -> void:
	if _dead:
		return
	var dealt := maxi(amount - _armor, 1)
	health -= dealt
	_flash = 0.12
	AudioManager.sfx("hit", 1.0 + randf() * 0.18, -2.0)
	if health <= 0:
		_die()
	queue_redraw()


func _die() -> void:
	_dead = true
	remove_from_group("enemies")
	remove_from_group("damageable")
	set_deferred("monitoring", false)
	if kind == "drone":
		if is_instance_valid(target) and not target.is_dead() 				and global_position.distance_to(target.global_position) < 135.0:
			target.take_damage()
		var boom := BURST_SCENE.instantiate()
		get_parent().add_child(boom)
		boom.global_position = global_position
		boom.scale = Vector2(0.8, 0.8)
		AudioManager.sfx("explosion", 1.35, -4.0)
	died.emit(global_position, points, 1, kind)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ZERO, 0.18)
	tween.tween_callback(queue_free)


func _draw() -> void:
	if kind == "rayo" and is_instance_valid(target) and not target.is_dead():
		if _ray_charge > 0.0:
			# Mira láser estilo Halo: parpadeo corto, línea fina y punto rojo.
			var end := _beam_end_local()
			var blink := 0.5 + 0.5 * sin(_time * 42.0)
			var visible := int(_time * 18.0) % 3 != 0
			if visible:
				draw_line(Vector2.ZERO, end, Color(1.0, 0.08, 0.12, 0.28 + 0.60 * blink), 2.0)
				draw_line(Vector2.ZERO, end, Color(1.0, 0.2, 0.25, 0.10 * blink), 6.0)
			var player_local := target.global_position + Vector2(0.0, -78.0) - global_position
			var closest := Geometry2D.get_closest_point_to_segment(player_local, Vector2.ZERO, end)
			if closest.distance_to(player_local) < 46.0 and player_local.length() <= end.length() + 46.0:
				draw_circle(player_local, 4.0 + 3.0 * blink, Color(1.0, 0.18, 0.22, 0.95))
				draw_circle(player_local, 12.0 + 6.0 * blink, Color(1.0, 0.18, 0.22, 0.07 * blink))
			draw_circle(Vector2.ZERO, 22.0 + 5.0 * blink, Color(1.0, 0.15, 0.2, 0.08))
		elif _ray_fire > 0.0:
			var end := _beam_end_local()
			var flicker := 0.68 + 0.32 * sin(_time * 55.0)
			draw_line(Vector2.ZERO, end, Color(1.0, 0.15, 0.20, 0.55), 22.0)
			draw_line(Vector2.ZERO, end, Color(1.0, 0.55, 0.60, 0.95 * flicker), 8.0)
			draw_line(Vector2.ZERO, end, Color(1.0, 0.98, 0.98, 0.98), 2.5)
			draw_circle(Vector2.ZERO, 34.0 * flicker, Color(1.0, 0.2, 0.25, 0.12))


	if _telegraph > 0.0 and is_instance_valid(target) and not target.is_dead():
		var aim := (target.global_position + Vector2(0.0, -80.0) - global_position).normalized()
		var color := Color(1.0, 0.65, 0.25, 0.55) if kind != "sniper" else Color(0.35, 0.95, 1.0, 0.65)
		draw_line(Vector2.ZERO, aim * 90.0, color, 2.0)
		draw_circle(aim * 90.0, 4.0, color)

	if _armor > 0:
		var ring := 0.22 + sin(_time * 4.0) * 0.06
		draw_arc(Vector2.ZERO, 38.0 + _scale * 8.0, -1.2, 1.2,
				18, Color(0.55, 0.85, 1.0, ring + 0.25), 3.0)

	var pips := mini(max_health, 12)
	var pip := Color(1.0, 0.45, 0.55)
	for i in pips:
		var filled: bool = float(i) / float(pips) < float(health) / float(max_health)
		draw_rect(Rect2(-pips * 5.0 + i * 10.0, -42.0, 7.0, 3.0),
				pip if filled else Color(0.25, 0.22, 0.28))


func _beam_end_local() -> Vector2:
	var end := global_position + _ray_dir * 1600.0
	var query := PhysicsRayQueryParameters2D.create(global_position, end)
	query.collision_mask = 1
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		end = result.position
	return end - global_position
