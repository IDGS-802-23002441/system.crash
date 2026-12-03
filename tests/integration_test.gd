extends Node2D
## Prueba de integración de colisiones y reglas del beta:
## bala→enemigo, jugador→fragmento, trampa→jugador y portal→jugador.
## godot --headless --path . res://tests/integration_test.tscn

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")
const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")
const PICKUP_SCENE := preload("res://scenes/game/pickup.tscn")
const HAZARD_SCENE := preload("res://scenes/game/hazard.tscn")
const PORTAL_SCENE := preload("res://scenes/game/portal.tscn")

var _player: Player
var _failures: int = 0
var _checks: int = 0
var _portal_entered: bool = false


func _ready() -> void:
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.profile.difficulty = 0
	GameState.difficulty_setting = 0
	GameState.start_run()
	GameState.add_data(0)
	_build_floor()
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector2(200, 540)
	add_child(_player)
	await _wait(12)

	await _test_bullet_enemy()
	await _test_pickup()
	await _test_hazard()
	await _test_portal()
	await _test_enemy_contact()

	print("---------------------------------------------")
	print("INTEGRACIÓN: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _build_floor() -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(576, 600)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(1152, 48)
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _test_bullet_enemy() -> void:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup("virus", Vector2(600, 300))
	enemy.set_physics_process(false)
	add_child(enemy)
	var target_health := enemy.health

	var bullet = BULLET_SCENE.instantiate()
	bullet.setup(Vector2.RIGHT, true, 1)
	bullet.position = enemy.position + Vector2(-90, 0)
	add_child(bullet)
	await _wait(8)
	_check(enemy.health == target_health - 1, "una bala del jugador daña al enemigo")

	bullet = BULLET_SCENE.instantiate()
	bullet.setup(Vector2.RIGHT, true, 1)
	bullet.position = enemy.position + Vector2(-90, 0)
	add_child(bullet)
	await _wait(20)
	_check(not is_instance_valid(enemy) or enemy.is_queued_for_deletion(),
			"el segundo impacto elimina al enemigo")


func _test_pickup() -> void:
	var data_before := GameState.data_fragments
	var pickup = PICKUP_SCENE.instantiate()
	pickup.amount = 1
	pickup.position = _player.position + Vector2(0, -60)
	add_child(pickup)
	await _wait(4)
	_check(GameState.data_fragments == data_before + 1, "el jugador recoge un fragmento")
	_check(not is_instance_valid(pickup), "el fragmento desaparece al recogerse")


func _test_hazard() -> void:
	_check(not _player.is_dead(), "el jugador está vivo antes de la trampa")
	GameState.hearts = 1
	var hazard = HAZARD_SCENE.instantiate()
	hazard.setup(Rect2(_player.position + Vector2(-40, -20), Vector2(80, 30)), "acid")
	add_child(hazard)
	await _wait(4)
	_check(_player.is_dead(), "la trampa daña al jugador")
	_check(GameState.hearts == 0, "la trampa consume el último corazón")
	hazard.queue_free()
	await _wait(2)
	_player.reset_for_respawn(Vector2(200, 540))
	await _wait(2)


func _test_portal() -> void:
	_check(not _player.is_dead(), "el jugador revive tras la trampa")
	_portal_entered = false
	var portal = PORTAL_SCENE.instantiate()
	portal.position = _player.position + Vector2(0, -50)
	portal.entered.connect(func() -> void: _portal_entered = true)
	add_child(portal)
	await _wait(4)
	_check(_portal_entered, "el portal detecta al jugador")
	portal.queue_free()
	await _wait(2)


func _test_enemy_contact() -> void:
	GameState.hearts = 1
	_player.reset_for_respawn(Vector2(200, 540))
	# El respawn concede 1.3 s de invulnerabilidad; se espera a que termine.
	await _wait(85)
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.setup("virus", _player.position + Vector2(0, -60))
	enemy.set_physics_process(false)
	add_child(enemy)
	await _wait(4)
	_check(_player.is_dead(), "el contacto con un enemigo daña al jugador")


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
