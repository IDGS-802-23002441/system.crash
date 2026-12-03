extends Node
## Prueba de flujo de salas: combate, jefe, muerte, tienda, tesoro y secreto.
## godot --headless --path . res://tests/flow_test.tscn

const ARENA := preload("res://scenes/game/arena.tscn")

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	await _test_clear_room()
	await _test_boss_room()
	await _test_death()
	await _test_shop()
	await _test_treasure()
	await _test_secret_door()
	await _test_secret_room()
	await _test_wave_room()
	await _test_fall_recovery()
	await _test_city_room()
	await _test_city_boss()
	print("---------------------------------------------")
	print("FLUJO: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn_arena(world_index: int, room_index: int):
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.start_run()
	GameState.level_index = world_index
	GameState.room_index = room_index
	var arena = ARENA.instantiate()
	add_child(arena)
	await _wait(8)
	return arena


func _test_clear_room() -> void:
	var arena = await _spawn_arena(0, 0)
	var room := LevelData.room(0, 0)
	var enemies := get_tree().get_nodes_in_group("enemies")
	_check(enemies.size() == int(room.budget), "la sala instancia todos sus enemigos")
	_check(arena.get("_portal") == null, "el portal está cerrado al entrar")
	for enemy in enemies:
		enemy.hit(999)
	await _wait(10)
	_check(arena.get("_remaining") == 0, "al morir los enemigos la sala queda limpia")
	_check(arena.get("_portal") != null, "la sala limpia abre el portal")
	_check(GameState.score > 0, "eliminar enemigos suma puntaje")
	_check(GameState.data_fragments >= 2, "limpiar la sala recompensa fragmentos")
	arena.queue_free()
	await _wait(3)


func _test_boss_room() -> void:
	var arena = await _spawn_arena(0, 8)
	var boss = arena.get("_boss")
	_check(boss != null, "la sala de jefe instancia al Administrador")
	_check(arena.get("_remaining") == 1, "el jefe cuenta como objetivo")
	boss.hit(99999)
	await _wait(10)
	_check(arena.get("_remaining") == 0, "derrotar al jefe limpia la sala")
	_check(arena.get("_portal") != null, "derrotar al jefe abre el portal")
	arena.queue_free()
	await _wait(3)


func _test_death() -> void:
	var arena = await _spawn_arena(0, 0)
	var player = arena.get_node("Player")
	arena.set("_finished", true)
	await _wait(90)
	GameState.hearts = 1
	player.take_damage()
	await _wait(3)
	_check(GameState.hearts == 0, "el último golpe deja cero corazones")
	_check(player.is_dead(), "el jugador muere al quedarse sin corazones")
	arena.queue_free()
	await _wait(3)


func _test_shop() -> void:
	var arena = await _spawn_arena(0, 3)
	_check(arena.get("_shop_items").size() == 5, "la tienda instancia 5 módulos")
	_check(get_tree().get_nodes_in_group("enemies").is_empty(), "la tienda es una sala segura")
	await _wait(2)
	_check(arena.get("_portal") != null, "la tienda tiene salida abierta")
	GameState.add_data(10)
	var target = null
	for item in get_tree().get_nodes_in_group("shop_items"):
		if item.item_id == "damage":
			target = item
	if target != null:
		arena.get_node("Player").global_position = target.global_position + Vector2(0, -70)
		await _wait(2)
		Input.action_press("interact")
		await _wait(3)
		Input.action_release("interact")
		_check(GameState.damage_level == 1, "la tecla E compra el módulo de daño")
		_check(GameState.data_fragments == 6, "la compra por E descuenta fragmentos")
	arena.queue_free()
	await _wait(3)


func _test_treasure() -> void:
	var arena = await _spawn_arena(0, 2)
	await _wait(2)
	_check(arena.get("_portal") == null, "el tesoro empieza con la salida cerrada")
	_check(not get_tree().get_nodes_in_group("pedestals").is_empty(), "el tesoro tiene pedestal")
	arena._on_pedestal_collected("prueba")
	await _wait(2)
	_check(arena.get("_portal") != null, "recoger el pedestal abre la salida")
	arena.queue_free()
	await _wait(3)


func _test_secret_door() -> void:
	var arena = await _spawn_arena(0, 5)
	_check(not get_tree().get_nodes_in_group("breakable").is_empty(), "la sala secreta tiene grieta")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.hit(999)
	await _wait(12)
	arena._on_crack_broken(Vector2(400, 400))
	await _wait(3)
	_check(arena.get("_secret_portal") != null, "romper la grieta con la sala limpia abre el portal secreto")
	arena.queue_free()
	await _wait(3)


func _test_secret_room() -> void:
	var arena = await _spawn_arena(0, 9)
	await _wait(2)
	_check(GameState.is_secret_room(), "la sala secreta se marca como tal")
	_check(not get_tree().get_nodes_in_group("pedestals").is_empty(), "el altar secreto está presente")
	_check(arena.get("_portal") != null, "la sala secreta tiene salida")
	arena.queue_free()
	await _wait(3)


func _test_wave_room() -> void:
	var arena = await _spawn_arena(0, 6)
	_check(int(LevelData.room(0, 6).get("waves", 1)) == 2, "la azotea tiene dos oleadas")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.hit(999)
	await _wait(14)
	_check(arena.get("_wave") == 2, "limpiar la primera oleada lanza la segunda")
	_check(arena.get("_remaining") > 0, "la segunda oleada añade procesos")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.hit(999)
	await _wait(14)
	_check(arena.get("_portal") != null, "limpiar ambas oleadas abre el portal")
	arena.queue_free()
	await _wait(3)


func _test_city_room() -> void:
	var arena = await _spawn_arena(1, 0)
	var room := LevelData.room(1, 0)
	_check(String(LevelData.world(1).name).contains("CIUDAD"), "el segundo mundo es la ciudad")
	_check(get_tree().get_nodes_in_group("enemies").size() == int(room.budget),
			"la avenida instancia sus procesos")
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.hit(999)
	await _wait(12)
	_check(arena.get("_portal") != null, "limpiar la avenida abre la salida")
	arena.queue_free()
	await _wait(3)


func _test_city_boss() -> void:
	var arena = await _spawn_arena(1, 8)
	var boss = arena.get("_boss")
	_check(boss != null and boss.kind == "swarm", "la ciudad tiene al Enjambre")
	boss.hit(99999)
	await _wait(12)
	_check(arena.get("_portal") != null, "derrotar al Enjambre abre la salida")
	arena.queue_free()
	await _wait(3)


func _test_fall_recovery() -> void:
	var arena = await _spawn_arena(2, 4)
	var player = arena.get_node("Player")
	GameState.hearts = 3
	player.global_position = Vector2(400, arena.get("_size").y + 300)
	await _wait(4)
	_check(GameState.hearts == 2, "caer fuera del mapa cuesta 1 corazón")
	_check(not player.is_dead(), "caer fuera del mapa no mata al instante")
	_check(player.global_position.distance_to(arena.get("_gen").spawn) < 120.0,
			"caer fuera del mapa devuelve al spawn")
	arena.set("_finished", false)
	GameState.hearts = 1
	player.reset_for_respawn(arena.get("_gen").spawn)
	player.global_position = Vector2(400, arena.get("_size").y + 300)
	await _wait(4)
	_check(GameState.hearts == 0 and player.is_dead(),
			"caer sin corazones termina la partida")
	arena.set("_finished", true)
	arena.queue_free()
	await _wait(3)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("OK   ", label)
	else:
		_failures += 1
		print("FALLO ", label)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
