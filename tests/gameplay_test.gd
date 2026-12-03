extends Node2D
## Pruebas de jugabilidad de armas, personajes, tienda, corazones y flujo.
## godot --headless --path . res://tests/gameplay_test.tscn

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const SHOP_ITEM := preload("res://scenes/game/shop_item.tscn")
const PICKUP_SCENE := preload("res://scenes/game/pickup.tscn")
const PEDESTAL_SCENE := preload("res://scenes/game/pedestal.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")

var _failures: int = 0
var _checks: int = 0
var _player: Player


func _ready() -> void:
	_suelo()
	await _test_character_stats()
	await _test_weapon_patterns()
	await _test_shop_item()
	await _test_heart_pickup()
	await _test_pedestal()
	await _test_drone_explosion()
	await _test_prologue_no_combat()
	_test_room_flow()
	_test_video_resource()
	await _test_all_characters_load()
	print("---------------------------------------------")
	print("JUGABILIDAD: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("OK   " if condition else "FALLO ") + label)
	if not condition:
		_failures += 1


func _test_character_stats() -> void:
	GameState.profile.character = "sysadmin"
	GameState.profile.weapon = "teclado"
	GameState.start_run()
	_check(GameState.hearts == 7, "sysadmin arranca con 7 corazones")
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(4)
	_check(_player.air_jumps == 1, "sysadmin conserva un salto aéreo")
	_check(_player.move_speed < 630.0, "sysadmin es más lenta que el programador")
	_player.queue_free()
	await _wait(2)
	GameState.profile.character = "daemon"
	GameState.start_run()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(4)
	_check(GameState.hearts == 4, "daemon arranca con 4 corazones")
	_check(_player.air_jumps == 2, "daemon tiene doble salto extra")
	_player.queue_free()
	await _wait(2)


func _test_weapon_patterns() -> void:
	GameState.profile.character = "programador"
	GameState.profile.weapon = "escopeta"
	GameState.start_run()
	GameState.grant_bug(&"threads")
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(6)
	Input.action_press("shoot")
	await _wait(2)
	Input.action_release("shoot")
	var bullets := get_tree().get_nodes_in_group("player_bullets")
	_check(bullets.size() == 7, "escopeta + multi-threading dispara 7 proyectiles")
	for bullet in bullets:
		bullet.queue_free()
	await _wait(2)
	_player.queue_free()
	await _wait(2)


func _test_shop_item() -> void:
	GameState.start_run()
	GameState.add_data(10)
	var item = SHOP_ITEM.instantiate()
	item.setup("damage")
	add_child(item)
	await _wait(2)
	var result: String = item.buy()
	_check(result.begins_with("COMPRADO"), "comprar daño confirma la transacción")
	_check(GameState.damage_level == 1, "la tienda sube el daño")
	_check(GameState.data_fragments == 6, "la tienda descuenta 4 fragmentos")
	item.queue_free()
	await _wait(2)


func _test_heart_pickup() -> void:
	GameState.start_run()
	GameState.hearts = 1
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(4)
	var pickup = PICKUP_SCENE.instantiate()
	pickup.kind = "heart"
	pickup.amount = 1
	pickup.position = Vector2(200, 500)
	add_child(pickup)
	await _wait(6)
	_check(GameState.hearts == 2, "un corazón recogido cura al jugador")
	_player.queue_free()
	await _wait(2)


func _test_prologue_no_combat() -> void:
	GameState.start_run()
	GameState.prologue_mode = true
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(4)
	Input.action_press("shoot")
	await _wait(3)
	Input.action_release("shoot")
	_check(get_tree().get_nodes_in_group("player_bullets").is_empty(),
			"el prólogo no permite disparar")
	GameState.prologue_mode = false
	_player.queue_free()
	await _wait(2)


func _test_drone_explosion() -> void:
	GameState.start_run()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(85)
	var antes := GameState.hearts
	var drone = ENEMY_SCENE.instantiate()
	drone.setup("drone", Vector2(260, 500))
	add_child(drone)
	await _wait(2)
	drone.hit(999)
	await _wait(4)
	_check(GameState.hearts < antes, "el dron de datos explota y daña al jugador")
	_player.queue_free()
	await _wait(2)


func _test_pedestal() -> void:
	GameState.start_run()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(200, 560))
	await _wait(4)
	var pedestal = PEDESTAL_SCENE.instantiate()
	pedestal.setup("treasure", Color(0.35, 0.85, 0.55))
	pedestal.position = Vector2(200, 500)
	add_child(pedestal)
	await _wait(6)
	_check(GameState.bugs.size() == 1, "el pedestal entrega un malware al tocarlo")
	_player.queue_free()
	pedestal.queue_free()
	await _wait(2)


func _test_room_flow() -> void:
	GameState.start_run()
	GameState.level_index = 0
	GameState.room_index = 0
	GameState.next_room()
	_check(GameState.room_index == 1, "avanzar de sala incrementa el índice")
	GameState.enter_secret(6)
	_check(GameState.room_index == LevelData.MAIN_ROOMS, "entrar al secreto usa la sala extra")
	GameState.next_room()
	_check(GameState.room_index == 6, "salir del secreto vuelve a la ruta principal")


func _test_all_characters_load() -> void:
	for id: StringName in GameState.CHARACTERS.keys():
		GameState.profile.character = id
		GameState.start_run()
		var player = PLAYER_SCENE.instantiate()
		add_child(player)
		await _wait(2)
		_check(player.get_node("Sprite").sprite_frames.has_animation(&"run"),
				"el personaje %s carga su sprite en juego" % id)
		player.queue_free()
		await _wait(1)
	GameState.profile.character = "programador"
	GameState.start_run()


func _test_video_resource() -> void:
	var video = load("res://art/cinematics/intro.ogv")
	_check(video is VideoStream, "la cinemática intro es un VideoStream")
	_check(video is VideoStreamTheora, "la cinemática usa el códec Theora de Godot")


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


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
