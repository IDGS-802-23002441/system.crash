extends Node
## Arena del tráiler para jugarla en directo: dios, todos los bugs,
## ritmo acelerado y enemigos extra. Abrir con F5 en el editor o:
## godot --path . res://tests/trailer_play.tscn

const WORLD := preload("res://scenes/game/world.tscn")

var world: Node2D
var player: Player
var _spawn_timer: float = 0.0


func _ready() -> void:
	Engine.time_scale = 1.3
	GameState.profile.character = "programador"
	GameState.profile.weapon = "smg"
	GameState.profile.difficulty = 0
	GameState.start_run()
	GameState.add_score(12480)
	GameState.damage_level = 4
	GameState.fire_level = 4
	GameState.add_max_heart(5)
	for bug: StringName in GameState.BUGS.keys():
		GameState.grant_bug(bug)
	world = WORLD.instantiate()
	add_child(world)
	await get_tree().process_frame
	player = world.get("_player")
	player.collision_layer = 0
	player.set("_invuln", 999999.0)
	_enter_arena()
	var hud = world.get("hud")
	hud.call("show_message",
			"MODO TRÁILER · VIDA INFINITA · TODOS LOS BUGS · DISPARA Y CORRE", 6.0)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	player.set("_invuln", 999999.0)
	if GameState.hearts < GameState.max_hearts:
		GameState.hearts = GameState.max_hearts
		GameState.hearts_changed.emit(GameState.hearts, GameState.max_hearts)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = 2.0
		_keep_pressure()


func _enter_arena() -> void:
	var zones: Dictionary = world.get("_zones")
	if not zones.has(3):
		world.call("_build_zone", 3)
		zones = world.get("_zones")
	var state: Dictionary = zones[3]
	var rect: Rect2 = state.rooms[1].data.rect
	var offset: Vector2 = state.plan.offset
	player.global_position = Vector2(rect.position.x + offset.x + 300.0, 2970.0)
	player.velocity = Vector2.ZERO
	var cam := player.get_node_or_null("Camera2D")
	if cam != null:
		cam.call("reset_smoothing")
	world.call("_update_location", true)


func _keep_pressure() -> void:
	var alive := get_tree().get_nodes_in_group("enemies").size()
	if alive >= 16:
		return
	var kinds := ["virus", "charger", "splitter", "sniper", "orbiter",
			"spawner", "drone", "rayo", "bulwark", "centinela"]
	for i in mini(16 - alive, 6):
		var kind: String = kinds[randi() % kinds.size()]
		var at := player.global_position + Vector2(
				randf_range(-700.0, 700.0), randf_range(-500.0, -80.0))
		world.call("spawn_minion", at, kind)
