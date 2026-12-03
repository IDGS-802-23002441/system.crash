extends Node2D
## Comprueba los seis bugs documentados con la física y las balas reales.
## godot --headless --path . res://tests/bugs_test.tscn

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")
const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")

var _player: Player
var _fallos: int = 0
var _comprobaciones: int = 0


func _ready() -> void:
	_suelo()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(10)

	await _test_hilos()
	await _test_aimbot()
	await _test_overflow()
	await _test_rastro()
	await _test_ping()
	await _test_textura()

	print("---------------------------------------------")
	print("MALWARE: %d comprobaciones, %d fallos" % [_comprobaciones, _fallos])
	get_tree().quit(1 if _fallos > 0 else 0)


func _test_hilos() -> void:
	GameState.start_run()
	GameState.grant_bug(&"threads")
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(6)
	Input.action_press("shoot")
	await _esperar(2)
	Input.action_release("shoot")
	_check(get_tree().get_nodes_in_group("player_bullets").size() == 3,
			"multi-threading dispara 3 proyectiles")
	_limpiar("player_bullets")
	await _esperar(2)


func _test_aimbot() -> void:
	GameState.start_run()
	GameState.grant_bug(&"aimbot")
	var enemigo: Enemy = ENEMY_SCENE.instantiate()
	enemigo.setup("virus", Vector2(600, 250))
	enemigo.set_physics_process(false)
	add_child(enemigo)
	var vida := enemigo.health

	var bala = BULLET_SCENE.instantiate()
	bala.setup(Vector2.RIGHT, true, 1)
	bala.position = Vector2(400, 300)
	add_child(bala)
	await _esperar(45)
	_check(enemigo.health < vida, "aimbot desvía el proyectil hacia el enemigo")
	_limpiar("player_bullets")
	_limpiar("enemies")
	await _esperar(2)


func _test_overflow() -> void:
	GameState.start_run()
	GameState.grant_bug(&"overflow")
	var uno: Enemy = ENEMY_SCENE.instantiate()
	uno.setup("virus", Vector2(600, 300))
	uno.set_physics_process(false)
	add_child(uno)
	var dos: Enemy = ENEMY_SCENE.instantiate()
	dos.setup("virus", Vector2(650, 340))
	dos.set_physics_process(false)
	add_child(dos)

	var bala = BULLET_SCENE.instantiate()
	bala.setup(Vector2.RIGHT, true, 1)
	bala.position = Vector2(500, 300)
	add_child(bala)
	await _esperar(25)
	_check(dos.health < dos.max_health, "stack overflow daña en área al segundo enemigo")
	_limpiar("player_bullets")
	_limpiar("enemies")
	await _esperar(2)


func _test_rastro() -> void:
	GameState.start_run()
	GameState.grant_bug(&"leak")
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(6)
	Input.action_press("move_right")
	await _esperar(22)
	Input.action_release("move_right")
	_check(get_tree().get_nodes_in_group("trails").size() > 0,
			"memory leak deja un rastro al moverse")
	_limpiar("trails")
	await _esperar(2)


func _test_ping() -> void:
	GameState.start_run()
	GameState.grant_bug(&"ping")
	var pared := StaticBody2D.new()
	pared.position = Vector2(340, 450)
	pared.collision_layer = 1
	pared.collision_mask = 0
	var forma := CollisionShape2D.new()
	var caja := RectangleShape2D.new()
	caja.size = Vector2(24, 300)
	forma.shape = caja
	pared.add_child(forma)
	add_child(pared)

	_player.reset_for_respawn(Vector2(280, 560))
	await _esperar(6)
	Input.action_press("move_right")
	await _esperar(2)
	Input.action_press("dash")
	await _esperar(2)
	Input.action_release("dash")
	Input.action_release("move_right")
	_check(_player.global_position.x > 340.0,
			"ping alto teletransporta el dash a través de la pared")
	await _esperar(2)


func _test_textura() -> void:
	GameState.start_run()
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(90)
	GameState.grant_bug(&"texture")
	await _esperar(3)
	_player.take_damage()
	_check(not _player.is_dead(), "textura faltante concede invulnerabilidad breve")


func _limpiar(grupo: String) -> void:
	for nodo in get_tree().get_nodes_in_group(grupo):
		nodo.queue_free()


func _esperar(fotogramas: int) -> void:
	for _i in fotogramas:
		await get_tree().physics_frame


func _check(condicion: bool, texto: String) -> void:
	_comprobaciones += 1
	print(("OK   " if condicion else "FALLO ") + texto)
	if not condicion:
		_fallos += 1


func _suelo() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.position = Vector2(576, 620)
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var caja := RectangleShape2D.new()
	caja.size = Vector2(1152, 40)
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)
