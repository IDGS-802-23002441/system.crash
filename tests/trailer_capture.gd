extends Node
## Captura de gameplay para el tráiler. Ejecutar con Movie Maker:
## godot --path . --write-movie <ruta>.avi --fixed-fps 60 res://tests/trailer_capture.tscn

const WORLD := preload("res://scenes/game/world.tscn")
const FPS := 60

var world: Node2D
var player: Player
var hud: Node
var _frame: int = 0
var _quitting: bool = false


func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.profile.difficulty = 0
	GameState.start_run()
	GameState.add_score(12480)
	world = WORLD.instantiate()
	add_child(world)
	await get_tree().process_frame
	player = world.get("_player")
	hud = world.get("hud")
	player.collision_layer = 0
	player.set("_invuln", 0.0)
	GameState.max_hearts = 10
	GameState.hearts = 10
	hud.call("show_message", "", 0.01)
	_run()


func _process(_delta: float) -> void:
	_frame += 1
	_update_aim()


func _run() -> void:
	await _wait(120)
	await _reception(300)
	await _combat(0, 1, 330)
	await _combat(1, 1, 300)
	await _combat(2, 1, 300)
	await _combat(3, 1, 300)
	await _boss(3, 390)
	Input.action_release("shoot")
	await _wait(30)
	get_tree().quit()


func _reception(frames: int) -> void:
	var start := _frame
	await _move(1, 80, 20, -1)
	await _move(-1, 70, 30, -1)
	await _move(1, 60, 14, 30)
	await _move(-1, 46, -1, -1, 10)
	await _wait(frames - (_frame - start))


func _combat(zone: int, room: int, frames: int) -> void:
	var start := _frame
	_teleport(zone, room)
	Input.action_press("shoot")
	await _wait(12)
	await _move(1, 58, 12, 34)
	await _move(-1, 66, 24, -1)
	await _move(1, 78, 18, 50, 30)
	await _move(-1, 52, 28, -1)
	await _wait(frames - (_frame - start))
	Input.action_release("move_right")
	Input.action_release("move_left")


func _boss(zone: int, frames: int) -> void:
	var start := _frame
	var state: Dictionary = _zone(zone)
	state.boss_gate_open = true
	state.rooms[8].spawned = false
	var rect: Rect2 = state.rooms[8].data.rect
	var offset: Vector2 = state.plan.offset
	_move_player_to(Vector2(rect.position.x + offset.x + 150.0, 2970.0))
	Input.action_press("shoot")
	await _wait(14)
	await _move(1, 50, 16, -1)
	await _move(-1, 64, 22, 40)
	await _move(1, 76, 18, 50)
	await _move(-1, 64, 26, -1)
	await _move(1, 58, 14, 30)
	await _wait(frames - (_frame - start))
	Input.action_release("move_right")
	Input.action_release("move_left")


func _teleport(zone: int, room: int) -> void:
	var state: Dictionary = _zone(zone)
	var rect: Rect2 = state.rooms[room].data.rect
	var offset: Vector2 = state.plan.offset
	_move_player_to(Vector2(rect.position.x + offset.x + 150.0, 2970.0))


func _zone(index: int) -> Dictionary:
	var zones: Dictionary = world.get("_zones")
	if not zones.has(index):
		world.call("_build_zone", index)
		zones = world.get("_zones")
	return zones[index]


func _move_player_to(at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	var cam := player.get_node_or_null("Camera2D")
	if cam != null:
		cam.call("reset_smoothing")
	world.call("_update_location", true)


func _move(direction: float, frames: int, jump_at: int = -1, dash_at: int = -1,
		crouch_at: int = -1) -> void:
	var action := "move_right" if direction > 0.0 else "move_left"
	Input.action_press(action)
	for f in frames:
		if f == jump_at:
			Input.action_press("jump")
		if f == jump_at + 10:
			Input.action_release("jump")
		if f == dash_at:
			Input.action_press("dash")
		if f == dash_at + 3:
			Input.action_release("dash")
		if f == crouch_at:
			Input.action_press("crouch")
		if f == crouch_at + 20:
			Input.action_release("crouch")
		await get_tree().process_frame
	Input.action_release(action)


func _update_aim() -> void:
	var target := _nearest_target()
	var point: Vector2
	if target != null:
		point = target.global_position + Vector2(0.0, -40.0)
	else:
		var facing: float = signf(player.velocity.x)
		if is_zero_approx(facing):
			facing = 1.0
		point = player.global_position + Vector2(facing * 300.0, -90.0)
	var screen := get_viewport().get_canvas_transform() * point
	var event := InputEventMouseMotion.new()
	event.position = screen
	event.global_position = screen
	Input.parse_input_event(event)


func _nearest_target() -> Node2D:
	var closest: Node2D = null
	var best := 1600.0
	for group in ["boss", "enemies"]:
		for enemy in get_tree().get_nodes_in_group(group):
			if not is_instance_valid(enemy):
				continue
			var distance := player.global_position.distance_to(enemy.global_position)
			if distance < best:
				best = distance
				closest = enemy
	return closest


func _wait(frames: int) -> void:
	for i in maxi(frames, 0):
		await get_tree().process_frame
