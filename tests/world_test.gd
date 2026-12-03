extends Node2D
## Prueba del mundo abierto: un solo escenario continuo, sin portales,
## dificultad adaptativa y compuertas físicas.

const WORLD := preload("res://scenes/game/world.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")
const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	get_tree().create_timer(35.0).timeout.connect(func() -> void: get_tree().quit(2))
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.start_run()
	var world = WORLD.instantiate()
	add_child(world)
	await _wait(10)
	world.get("_player").set("_invuln", 9999.0)
	GameState.hearts = 20
	GameState.max_hearts = 20

	_check(WorldLayout.zones().size() == 4, "el edificio contiene cuatro sectores")
	_check(WorldLayout.zone(0).rooms.size() == 9, "cada sector tiene nueve salas")
	_check(WorldLayout.zone(0).rooms[0].rect.size.x > 1200.0, "la recepción es una sala grande")
	_check(not _has_portal(world), "el mundo no contiene portales")
	_check(world.get("_zones").has(0), "el sector inicial se construye en la misma escena")
	var state: Dictionary = world.get("_zones")[0]
	_check(get_tree().get_nodes_in_group("enemies").is_empty(), "la recepción es un refugio sin enemigos")
	_check(bool(state.rooms[0].spawned), "la recepción se marca como visitada")
	_check(state.rooms[0].data.props.size() > 6, "la sala genera props de oficina")
	_check(state.rooms[0].data.mezzanines.size() > 0, "la sala tiene entrepiso con colisión")
	var solid = state.root.get_node("Solid")
	var one_way := 0
	for child in solid.get_children():
		if child is CollisionShape2D and child.one_way_collision:
			one_way += 1
	_check(one_way > 5, "los muebles usan colisión de un solo sentido")
	var bullets_ok: bool = await _bullet_passes_wall_and_expires()
	_check(bullets_ok, "las balas atraviesan paredes y se desintegran por alcance")
	await _test_one_way_props(world)
	await _test_crouch_between_props(world)
	await _test_combat_lock(world, state)

	var base_threat: int = GameState.threat_level()
	GameState.damage_level = 3
	GameState.fire_level = 3
	GameState.grant_bug(&"aimbot")
	GameState.add_max_heart(3)
	_check(GameState.threat_level() > base_threat, "las mejoras suben la amenaza adaptativa")
	var saved_difficulty := GameState.difficulty_setting
	GameState.difficulty_setting = 2
	_check(GameState.extra_bosses() == 2, "PESADILLA añade dos jefes extra")
	_check(GameState.enemy_lead() > 0.3, "la dificultad mejora la puntería enemiga")
	_check(GameState.enemy_speed_mult() > 1.2, "la dificultad acelera a los enemigos")
	GameState.difficulty_setting = saved_difficulty

	var enemy = ENEMY_SCENE.instantiate()
	enemy.setup("bulwark", Vector2.ZERO, Rect2(), false)
	add_child(enemy)
	await _wait(2)
	var hp: int = enemy.health
	enemy.hit(1)
	_check(enemy.health == hp - 1, "el blindado reduce el daño pero no es inmune")
	_check(enemy.health > 8, "el blindado aguanta más proyectiles")
	enemy.queue_free()

	for i in [1, 4, 5, 6]:
		world._clear_room(state, i)
	await _wait(3)
	_check(bool(state.boss_gate_open), "cuatro salas limpias abren la compuerta del jefe")
	world._on_boss_defeated(0)
	await _wait(3)
	_check(bool(state.zone_gate_open), "derrotar al jefe abre el paso al siguiente sector")
	_check(world.get("_zones").has(1), "el siguiente sector se construye sin cambiar de escena")

	world.queue_free()
	await _wait(2)
	print("---------------------------------------------")
	print("MUNDO ABIERTO: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("OK   " if condition else "FALLO ") + label)
	if not condition:
		_failures += 1


func _test_crouch_between_props(world: Node) -> void:
	var p: Player = world.get("_player")
	p.global_position = Vector2(2300, 2960)
	p.velocity = Vector2.ZERO
	await _wait(20)
	var forma: CollisionShape2D = p.get_node("CollisionShape2D")
	Input.action_press("crouch")
	await _wait(6)
	_check(forma.shape.height < 100.0, "el jugador se agacha entre muebles")
	Input.action_release("crouch")
	await _wait(10)
	_check(not p.is_crouching() and forma.shape.height > 140.0,
			"el jugador se levanta junto a muebles de un solo sentido")


func _test_combat_lock(world: Node, state: Dictionary) -> void:
	var p: Player = world.get("_player")
	p.global_position = Vector2(2600, 2960)
	p.velocity = Vector2.ZERO
	await _wait(30)
	var rs: Dictionary = state.rooms[1]
	var cerradas := 0
	for door in rs.doors:
		if door.closed:
			cerradas += 1
	_check(cerradas >= 2, "las compuertas de la sala se cierran al entrar")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.hit(999)
	await _wait(30)
	var abiertas := true
	for door in rs.doors:
		if door.closed:
			abiertas = false
	_check(bool(rs.cleared) and abiertas, "limpiar la sala abre las compuertas")


func _test_one_way_props(world: Node) -> void:
	var p: Player = world.get("_player")
	p.global_position = Vector2(400, 2960)
	p.velocity = Vector2.ZERO
	await _wait(2)
	Input.action_press("move_right")
	await _wait(36)
	Input.action_release("move_right")
	_check(p.global_position.x > 620.0, "el jugador atraviesa el lateral de un mueble")
	p.global_position = Vector2(608, 2700)
	p.velocity = Vector2.ZERO
	await _wait(30)
	_check(p.global_position.y < 2950.0, "el jugador aterriza sobre el mueble")


func _bullet_passes_wall_and_expires() -> bool:
	var wall := StaticBody2D.new()
	wall.position = Vector2(620, 380)
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(48, 220)
	shape.shape = box
	shape.one_way_collision = true
	wall.add_child(shape)
	add_child(wall)
	var bullet = BULLET_SCENE.instantiate()
	bullet.setup(Vector2.RIGHT, true, 1, 2100.0, 0, 900.0, 0.5)
	add_child(bullet)
	bullet.global_position = Vector2(430, 380)
	await _wait(10)
	var passed: bool = is_instance_valid(bullet) and not bullet.is_queued_for_deletion() and bullet.global_position.x > 650.0
	await _wait(30)
	var expired: bool = not is_instance_valid(bullet) or bullet.is_queued_for_deletion()
	wall.queue_free()
	return passed and expired


func _has_portal(root: Node) -> bool:
	for child in root.get_children():
		if String(child.name).to_lower().contains("portal"):
			return true
		if _has_portal(child):
			return true
	return false


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
