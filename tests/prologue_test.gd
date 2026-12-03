extends Node
## Prueba del prólogo: sin enemigos, sin disparos, diálogo y primer terminal.
## godot --headless --path . res://tests/prologue_test.tscn

const PROLOGUE := preload("res://scenes/game/prologue.tscn")

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	GameState.profile.prologue_seen = false
	GameState.start_run()
	var prologue = PROLOGUE.instantiate()
	add_child(prologue)
	await _wait(8)
	_check(prologue.get("_player") != null, "el prólogo instancia al programador")
	_check(get_tree().get_nodes_in_group("enemies").is_empty(), "el prólogo no tiene enemigos")
	await _advance(2)
	_check(prologue.get("_busy") == false, "el diálogo de entrada se puede avanzar")
	_check(prologue.get("_player").global_position.y < 1100.0, "el jugador está en la oficina")
	var player = prologue.get("_player")
	player.global_position = Vector2(640, 900)
	await _wait(4)
	await _press("interact")
	await _wait(4)
	_check(prologue.get("_busy") == true, "el terminal abre un diálogo")
	await _advance(2)
	_check(prologue.get("_triggers")[0].used, "el terminal del jefe queda marcado")
	prologue.queue_free()
	await _wait(2)
	print("---------------------------------------------")
	print("PRÓLOGO: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _advance(lines: int) -> void:
	for i in lines:
		await _press("ui_accept")
		await _wait(2)
		await _press("ui_accept")
		await _wait(3)


func _press(action: String) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await _wait(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(1)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	_checks += 1
	print(("OK   " if condition else "FALLO ") + label)
	if not condition:
		_failures += 1
