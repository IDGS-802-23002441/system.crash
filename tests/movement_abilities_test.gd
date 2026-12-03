extends Node2D
## Comprueba deslizamiento, salto de pared y doble salto con la física real
## del jugador. godot --headless --path . res://tests/movement_abilities_test.tscn

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

var _player: Player
var _fallos: int = 0
var _comprobaciones: int = 0


func _ready() -> void:
	_suelo()
	_pared()
	_player = PLAYER_SCENE.instantiate()
	add_child(_player)
	_player.reset_for_respawn(Vector2(465, 430))

	Input.action_press("move_right")
	await _esperar(10)
	var desliza: bool = _player.is_on_wall() and not _player.is_on_floor()
	_check(desliza, "el jugador toca la pared en el aire")
	_check(_player.velocity.y <= _player.wall_slide_speed + 20.0,
			"la caída se frena al deslizar por la pared")

	Input.action_press("jump")
	await _esperar(2)
	Input.action_release("jump")
	_check(_player.velocity.x < 0.0, "el salto de pared empuja lejos de la pared")
	_check(_player.velocity.y < 0.0, "el salto de pared impulsa hacia arriba")

	Input.action_release("move_right")

	# Doble salto desde el suelo.
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(30)
	_check(_player.is_on_floor(), "el jugador está en el suelo")
	Input.action_press("jump")
	await _esperar(2)
	Input.action_release("jump")
	await _esperar(16)
	_check(_player.velocity.y > 0.0, "el primer salto ya está cayendo")
	Input.action_press("jump")
	await _esperar(2)
	Input.action_release("jump")
	_check(_player.velocity.y < 0.0, "el doble salto vuelve a impulsar")

	# Agacharse y levantarse.
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(30)
	var forma: CollisionShape2D = _player.get_node("CollisionShape2D")
	Input.action_press("crouch")
	await _esperar(4)
	_check(forma.shape.height < 100.0, "agacharse reduce la altura")
	_check(_player.get_node("Sprite").animation == &"crouch_idle",
			"se reproduce la animación crouch_idle")
	Input.action_release("crouch")
	await _esperar(4)
	_check(forma.shape.height > 140.0, "soltar agacharse levanta al jugador")

	# Dash parpadeo: recorre distancia y atraviesa huecos.
	_player.reset_for_respawn(Vector2(200, 560))
	await _esperar(20)
	var antes := _player.global_position.x
	Input.action_press("move_right")
	Input.action_press("dash")
	await _esperar(3)
	Input.action_release("dash")
	Input.action_release("move_right")
	var avance := _player.global_position.x - antes
	_check(avance > 150.0, "el dash parpadea al menos 150 px")

	print("---------------------------------------------")
	print("HABILIDADES: %d comprobaciones, %d fallos" % [_comprobaciones, _fallos])
	get_tree().quit(1 if _fallos > 0 else 0)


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


func _pared() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.position = Vector2(520, 375)
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var caja := RectangleShape2D.new()
	caja.size = Vector2(40, 550)
	forma.shape = caja
	cuerpo.add_child(forma)
	add_child(cuerpo)
