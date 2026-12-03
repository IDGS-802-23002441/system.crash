extends Node2D
## Mundo abierto continuo. Cuatro sectores del edificio viven en la misma
## escena: se camina de una sala a otra, sin portales ni pantallas de carga.
## Las salas se activan por proximidad y la dificultad se adapta al equipo.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/game/boss.tscn")
const PICKUP_SCENE := preload("res://scenes/game/pickup.tscn")
const BREAKABLE_SCENE := preload("res://scenes/game/breakable.tscn")
const SHOP_ITEM_SCENE := preload("res://scenes/game/shop_item.tscn")
const PEDESTAL_SCENE := preload("res://scenes/game/pedestal.tscn")

const END_SCENE := "res://scenes/ui/end_screen.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const COMBAT_TOTAL := 5

@onready var hud = $HUD
@onready var dialogue = $Dialogue

var _player: Player = null
var _zones: Dictionary = {}
var _current_zone: int = -1
var _current_room: int = -1
var _finished: bool = false
var _time: float = 0.0
var _location_timer: float = 0.0
var _objective_timer: float = 0.0
var _nearest_shop = null
var _last_threat: int = 0
var _size: Vector2 = Vector2(WorldLayout.ZONE_WIDTH, WorldLayout.ZONE_HEIGHT)


func _ready() -> void:
	if not GameState.run_active:
		GameState.start_run()
	GameState.prologue_mode = false
	_size = Vector2(WorldLayout.ZONE_WIDTH * LevelData.worlds().size(), WorldLayout.ZONE_HEIGHT)
	_build_zone(0)
	_spawn_player()
	_connect_hud()
	_update_location(true)
	_refresh_hud()
	hud.fade_in(0.55)
	AudioManager.play_music("world1", -12.0)
	AudioManager.play_ambience("machine_01", -26.0)
	hud.show_message("DIFICULTAD %s · %d JEFE(S) POR SECTOR · LIMPIA 4 SALAS PARA ABRIR EL DESPACHO" % [
		GameState.difficulty_name(), 1 + GameState.extra_bosses()], 5.0)


func _process(delta: float) -> void:
	_time += delta
	if _finished or _player == null or _player.is_dead():
		return
	_location_timer -= delta
	if _location_timer <= 0.0:
		_location_timer = 0.12
		_update_location()
	_check_fall()
	_update_shop_prompt()
	_objective_timer -= delta
	if _objective_timer <= 0.0:
		_objective_timer = 0.8
		_refresh_objective()


func _check_fall() -> void:
	if _player.global_position.y > WorldLayout.ZONE_HEIGHT + 420.0:
		var mortal := GameState.damage_player(1)
		hud.flash_damage()
		AudioManager.sfx("hurt", 0.75)
		if mortal:
			_player.force_die()
			return
		_player.reset_for_respawn(_zone_spawn(_current_zone))
		GameState.add_score(-25)
		hud.show_message("CAÍDA FUERA DE LÍMITE · VUELVES AL ACCESO DEL SECTOR", 2.8)
	var w := _size.x
	if _player.global_position.x < -80.0:
		_player.global_position.x = 40.0
	elif _player.global_position.x > w + 80.0:
		_player.global_position.x = w - 40.0


func room_bounds() -> Rect2:
	return Rect2(Vector2(-240.0, -420.0), Vector2(_size.x + 480.0, WorldLayout.ZONE_HEIGHT + 840.0))


# --- Construcción ------------------------------------------------------

func _build_zone(index: int) -> Dictionary:
	if _zones.has(index):
		return _zones[index]
	var plan := WorldLayout.zone(index)
	var root := Node2D.new()
	root.name = "Zone%d" % index
	root.position = plan.offset
	add_child(root)

	_add_backdrop(root, plan)
	var state := {
		"index": index,
		"plan": plan,
		"root": root,
		"rooms": [],
		"cleared_count": 0,
		"boss_spawned": false,
		"boss_defeated": false,
		"boss_stage": 0,
		"boss_total": 1,
		"boss": null,
		"boss_gate": null,
		"boss_gate_open": false,
		"zone_gate": null,
		"zone_gate_open": false,
		"boss_minions": [],
	}
	for room: Dictionary in plan.rooms:
		state.rooms.append({
			"data": room,
			"cleared": false,
			"spawned": false,
			"alive": 0,
			"total": 0,
			"wave": 1,
			"shop_items": [],
			"doors": [],
		})
	_zones[index] = state

	_add_collision(root, plan)
	_add_painters(root, plan)
	_add_gates(root, state, plan)
	_add_combat_doors(root, state, plan)
	_add_features(root, state, plan)
	return state


func _add_backdrop(root: Node2D, plan: Dictionary) -> void:
	# Masa oscura del edificio: tapa el fondo abstracto y deja que el arte
	# interior (muros, ventanas y props) sea el protagonista.
	var bg := Color(0.028, 0.038, 0.044)
	if String(plan.world.decor) == "city":
		bg = Color(0.025, 0.028, 0.05)
	elif String(plan.world.decor) == "datacenter":
		bg = Color(0.018, 0.032, 0.042)
	elif String(plan.world.decor) == "kernel":
		bg = Color(0.04, 0.018, 0.045)
	var block := Polygon2D.new()
	block.polygon = PackedVector2Array([
		Vector2(0, -400), Vector2(WorldLayout.ZONE_WIDTH, -400),
		Vector2(WorldLayout.ZONE_WIDTH, WorldLayout.ZONE_HEIGHT),
		Vector2(0, WorldLayout.ZONE_HEIGHT)])
	block.color = bg
	block.z_index = -100
	root.add_child(block)
	var band := Polygon2D.new()
	band.polygon = PackedVector2Array([
		Vector2(0, WorldLayout.FLOOR_Y), Vector2(WorldLayout.ZONE_WIDTH, WorldLayout.FLOOR_Y),
		Vector2(WorldLayout.ZONE_WIDTH, WorldLayout.ZONE_HEIGHT),
		Vector2(0, WorldLayout.ZONE_HEIGHT)])
	band.color = Color(0.015, 0.02, 0.024)
	band.z_index = -90
	root.add_child(band)


func _add_painters(root: Node2D, plan: Dictionary) -> void:
	for room: Dictionary in plan.rooms:
		var painter := RoomPainter.new()
		painter.setup(room, plan.world.theme)
		root.add_child(painter)
	for corridor: Dictionary in plan.corridors:
		var painter := CorridorPainter.new()
		painter.setup(corridor, plan.world.theme)
		root.add_child(painter)


func _add_gates(root: Node2D, state: Dictionary, plan: Dictionary) -> void:
	var boss_door := SecurityDoor.new()
	boss_door.setup(plan.boss_gate, plan.world.theme.accent, "DESPACHO")
	root.add_child(boss_door)
	state.boss_gate = boss_door

	var next_name := "SALIDA" if plan.index >= LevelData.worlds().size() - 1 else "SECTOR %d" % (plan.index + 2)
	var zone_door := SecurityDoor.new()
	zone_door.setup(plan.zone_gate, plan.world.theme.accent, next_name)
	root.add_child(zone_door)
	state.zone_gate = zone_door


func _add_combat_doors(root: Node2D, state: Dictionary, plan: Dictionary) -> void:
	for i in state.rooms.size():
		var rs: Dictionary = state.rooms[i]
		var room: Dictionary = rs.data
		var r: Rect2 = room.rect
		var is_combat := String(room.type) == "combat" or String(room.type) == "boss"
		if not is_combat or i == 0:
			continue
		if bool(room.door_left):
			var left := CombatDoor.new()
			left.setup(Rect2(r.position.x - WorldLayout.WALL, WorldLayout.DOOR_TOP,
					WorldLayout.WALL, WorldLayout.FLOOR_Y - WorldLayout.DOOR_TOP), plan.world.theme.accent)
			root.add_child(left)
			rs.doors.append(left)
		if bool(room.door_right):
			var right := CombatDoor.new()
			right.setup(Rect2(r.end.x, WorldLayout.DOOR_TOP,
					WorldLayout.WALL, WorldLayout.FLOOR_Y - WorldLayout.DOOR_TOP), plan.world.theme.accent)
			root.add_child(right)
			rs.doors.append(right)


func _close_room_doors(state: Dictionary, index: int) -> void:
	if index < 0 or index >= state.rooms.size():
		return
	if bool(state.rooms[index].get("cleared", false)):
		return
	if index == WorldLayout.BOSS_INDEX and bool(state.boss_defeated):
		return
	for door in state.rooms[index].get("doors", []):
		if is_instance_valid(door):
			door.close()


func _open_room_doors(state: Dictionary, index: int) -> void:
	if index < 0 or index >= state.rooms.size():
		return
	for door in state.rooms[index].get("doors", []):
		if is_instance_valid(door):
			door.open()


func _add_features(root: Node2D, state: Dictionary, plan: Dictionary) -> void:
	for i in state.rooms.size():
		var rs: Dictionary = state.rooms[i]
		var room: Dictionary = rs.data
		var r: Rect2 = room.rect
		match String(room.type):
			"shop":
				_build_shop(root, rs, r, plan.world.theme)
			"treasure":
				_build_pedestal(root, rs, r, plan.world.theme, "treasure", i, false)
		if i == WorldLayout.SECRET_ROOM and not GameState.secret_done.has(plan.index):
			_build_crack(root, rs, r, plan)


func _build_shop(root: Node2D, rs: Dictionary, r: Rect2, theme: Dictionary) -> void:
	var items := ["heal", "damage", "firerate", "bug", "shield"]
	for i in items.size():
		var item = SHOP_ITEM_SCENE.instantiate()
		item.setup(items[i])
		item.position = Vector2(r.position.x + r.size.x * (0.22 + 0.14 * i), r.end.y - 145.0)
		item.purchased.connect(_on_shop_purchased)
		root.add_child(item)
		rs.shop_items.append(item)


func _build_pedestal(root: Node2D, rs: Dictionary, r: Rect2, theme: Dictionary,
		kind: String, room_index: int, add_score: bool) -> void:
	var pedestal = PEDESTAL_SCENE.instantiate()
	pedestal.setup(kind, theme.accent)
	pedestal.position = Vector2(r.get_center().x, r.end.y - 105.0)
	pedestal.collected.connect(_on_pedestal_collected.bind(rs.data.zone, room_index))
	root.add_child(pedestal)
	if add_score:
		GameState.add_score(500)


func _build_crack(root: Node2D, rs: Dictionary, r: Rect2, plan: Dictionary) -> void:
	var rect := Rect2(r.position.x + r.size.x * 0.78 - 23.0, r.end.y - 315.0, 46.0, 150.0)
	var crack = BREAKABLE_SCENE.instantiate()
	crack.setup(rect)
	crack.broken.connect(_on_crack_broken.bind(plan.index))
	root.add_child(crack)


func _add_collision(root: Node2D, plan: Dictionary) -> void:
	var body := StaticBody2D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("world")
	root.add_child(body)
	_solid(body, Rect2(0.0, WorldLayout.FLOOR_Y, WorldLayout.ZONE_WIDTH, 120.0))
	for room: Dictionary in plan.rooms:
		var r: Rect2 = room.rect
		var top := r.position.y - WorldLayout.WALL
		_solid(body, Rect2(r.position.x - WorldLayout.WALL, top,
				r.size.x + WorldLayout.WALL * 2.0, WorldLayout.WALL))
		_wall(body, r.position.x - WorldLayout.WALL, top, WorldLayout.FLOOR_Y,
				bool(room.door_left))
		_wall(body, r.end.x, top, WorldLayout.FLOOR_Y, bool(room.door_right))
		for m: Rect2 in room.get("mezzanines", []):
			_solid(body, m)
		for s: Rect2 in room.get("stairs", []):
			_solid(body, s)
		for prop: Dictionary in room.get("props", []):
			if not bool(prop.solid):
				continue
			var pr: Rect2 = prop.rect
			_one_way(body, Rect2(r.position + pr.position, pr.size))
	for corridor: Dictionary in plan.corridors:
		var cr: Rect2 = corridor.rect
		_solid(body, Rect2(cr.position.x, cr.position.y - WorldLayout.WALL,
				cr.size.x, WorldLayout.WALL))
	# Pared del fondo del sector, con hueco para la compuerta.
	var end_wall_x := WorldLayout.ZONE_WIDTH - WorldLayout.WALL
	_wall(body, end_wall_x, WorldLayout.ROOM_CEIL - WorldLayout.WALL,
			WorldLayout.FLOOR_Y, true)


func _solid(body: StaticBody2D, rect: Rect2) -> void:
	if rect.size.x <= 0.5 or rect.size.y <= 0.5:
		return
	var shape := CollisionShape2D.new()
	shape.position = rect.get_center()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)


func _one_way(body: StaticBody2D, rect: Rect2) -> void:
	if rect.size.x <= 0.5 or rect.size.y <= 0.5:
		return
	var shape := CollisionShape2D.new()
	shape.position = rect.get_center()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.one_way_collision = true
	shape.one_way_collision_margin = 8.0
	body.add_child(shape)


func _wall(body: StaticBody2D, x: float, top: float, bottom: float, has_door: bool) -> void:
	if has_door:
		var gap: float = WorldLayout.DOOR_TOP
		if gap > top:
			_solid(body, Rect2(x, top, WorldLayout.WALL, gap - top))
	else:
		_solid(body, Rect2(x, top, WorldLayout.WALL, bottom - top))


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.z_index = 4
	_player.died.connect(_on_player_died)
	_player.hurt.connect(_on_player_hurt)
	add_child(_player)
	_player.reset_for_respawn(_zone_spawn(0))
	var camara = _player.get_node_or_null("Camera2D")
	if camara != null:
		var top := WorldLayout.ROOM_CEIL - 80.0
		var bottom := WorldLayout.FLOOR_Y + 70.0
		camara.configurar(Rect2(Vector2(-40.0, top),
				Vector2(_size.x + 80.0, bottom - top)), 0.82)


func _zone_spawn(index: int) -> Vector2:
	return Vector2(float(maxi(index, 0)) * WorldLayout.ZONE_WIDTH + 320.0, WorldLayout.FLOOR_Y)


# --- Localización y HUD ------------------------------------------------

func _update_location(force: bool = false) -> void:
	if _player == null:
		return
	var p := _player.global_position
	var z: int = WorldLayout.zone_at(p.x)
	if not _zones.has(z):
		_build_zone(z)
	if z != _current_zone or force:
		_current_zone = z
		_current_room = -1
		GameState.level_index = z
		GameState.room_index = 0
		_last_threat = GameState.threat_level()
		_refresh_hud()
		AudioManager.play_music(_zone_music(z), -12.0)
		AudioManager.play_ambience(_zone_ambience(z), -26.0)
		if not force:
			hud.show_message("%s · SECTOR %d/%d" % [String(LevelData.world(z).name), z + 1,
					LevelData.worlds().size()], 3.0)
		# Prepara el sector siguiente antes de cruzar la compuerta.
		if z + 1 < LevelData.worlds().size():
			if p.x > (z + 1) * WorldLayout.ZONE_WIDTH - 3600.0:
				_build_zone(z + 1)
	var state: Dictionary = _zones[z]
	var room_index := _room_at(state, p)
	if room_index != _current_room or force:
		_current_room = room_index
		if room_index >= 0:
			GameState.room_index = room_index
			_activate_room(state, room_index)
		_refresh_hud()
	if p.x > (z + 1) * WorldLayout.ZONE_WIDTH - 2600.0 and z + 1 < LevelData.worlds().size():
		_build_zone(z + 1)


func _room_at(state: Dictionary, p: Vector2) -> int:
	var plan: Dictionary = state.plan
	var offset: Vector2 = plan.offset
	for i in state.rooms.size():
		var r: Rect2 = state.rooms[i].data.rect
		var global_r := Rect2(r.position + offset, r.size)
		if p.x >= global_r.position.x and p.x <= global_r.end.x \
				and p.y >= global_r.position.y - 100.0 and p.y <= global_r.end.y + 90.0:
			return i
	return -1


func _refresh_hud() -> void:
	if _current_zone < 0 or not _zones.has(_current_zone):
		return
	var state: Dictionary = _zones[_current_zone]
	var world := LevelData.world(_current_zone)
	var room_label := "PASILLO"
	if _current_room >= 0:
		room_label = String(state.rooms[_current_room].data.name)
	var title := "%s · SECTOR %d/%d" % [String(world.name), _current_zone + 1,
			LevelData.worlds().size()]
	hud.set_level(title, room_label)
	hud.set_weapon(String(GameState.weapon().name), GameState.weapon().color)
	hud.set_zone_map(_current_zone, state.rooms, _current_room,
			bool(state.boss_gate_open), GameState.threat_level())
	_refresh_objective()


func _refresh_objective() -> void:
	if _current_zone < 0 or not _zones.has(_current_zone):
		return
	var state: Dictionary = _zones[_current_zone]
	if bool(state.boss_defeated):
		if _current_zone >= LevelData.worlds().size() - 1:
			hud.set_objective("NÚCLEO ESTABILIZADO")
		else:
			hud.set_objective("SECTOR COMPILADO · AVANZA AL SIGUIENTE")
		return
	if bool(state.boss_gate_open):
		if _current_room == WorldLayout.BOSS_INDEX:
			hud.set_objective("ELIMINA AL JEFE")
		else:
			hud.set_objective("DESPACHO ABIERTO · AMENAZA %d" % GameState.threat_level())
		return
	var cleared := mini(int(state.cleared_count), COMBAT_TOTAL)
	hud.set_objective("SALAS LIMPIAS %d/%d · AMENAZA %d · FALTAN %d" % [
		cleared, COMBAT_TOTAL, GameState.threat_level(),
		maxi(WorldLayout.BOSS_ROOMS_NEEDED - cleared, 0)])


func _zone_music(index: int) -> String:
	return String(LevelData.world(index).get("music", "world1"))


func _zone_ambience(index: int) -> String:
	match String(LevelData.world(index).decor):
		"city":
			return "noise_02"
		"datacenter":
			return "machine_06"
		"kernel":
			return "weird_02"
		_:
			return "machine_01"


# --- Salas, enemigos y dificultad --------------------------------------

func _activate_room(state: Dictionary, index: int) -> void:
	if index < 0 or index >= state.rooms.size():
		return
	var rs: Dictionary = state.rooms[index]
	var room: Dictionary = rs.data
	if bool(room.boss):
		if bool(state.boss_gate_open) and not bool(rs.spawned):
			rs.spawned = true
			_spawn_boss(state)
		return
	if String(room.type) != "combat":
		return
	if bool(rs.spawned):
		return
	rs.spawned = true
	# La primera sala de cada sector es un refugio: se puede leer el HUD y
	# retroceder sin que los procesos entren al pasillo.
	if index == 0:
		return
	state.rooms[index].wave = 1
	_spawn_wave(state, index, 1)
	if not rs.doors.is_empty():
		_close_room_doors(state, index)
		hud.show_message("SALA BLOQUEADA · ELIMINA A TODOS", 1.8)
	var threat := GameState.threat_level()
	if threat > _last_threat:
		_last_threat = threat
		hud.show_message("AMENAZA ADAPTATIVA %d · REFUERZOS DETECTADOS" % threat, 3.0)
	else:
		AudioManager.sfx("phase", 0.85)


func _spawn_wave(state: Dictionary, index: int, wave: int) -> void:
	var rs: Dictionary = state.rooms[index]
	var room: Dictionary = rs.data
	var r: Rect2 = room.rect
	var threat := GameState.threat_level()
	var budget := int(room.budget)
	var count := budget + clampi(int(threat / 2.0), 0, 6)
	if wave > 1:
		count = maxi(3, int(ceil(budget * 0.55)) + clampi(int(threat / 3.0), 0, 4))
	if index == 0 and wave == 1:
		count = maxi(3, count - 3)
	count = clampi(count, 2, 22)
	var kinds: Array = (room.kinds as Array).duplicate()
	if threat >= 3 and not kinds.has("rayo"):
		kinds.append("rayo")
	if threat >= 5 and not kinds.has("bulwark"):
		kinds.append("bulwark")
	if threat >= 8:
		kinds.append("bulwark")
		kinds.append("rayo")
	if kinds.is_empty():
		kinds = ["virus", "centinela"]
	var local_bounds := Rect2(r.position.x + 70.0, r.position.y + 90.0,
			r.size.x - 140.0, r.size.y - 170.0)
	var global_bounds := Rect2(local_bounds.position + state.plan.offset, local_bounds.size)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(room.seed) * 37 + wave * 911 + int(state.index) * 7919
	var elite_chance := clampf(0.05 + threat * 0.025 + (wave - 1) * 0.03, 0.0, 0.36)
	for i in count:
		var pos := Vector2(
			rng.randf_range(local_bounds.position.x, local_bounds.end.x),
			rng.randf_range(local_bounds.position.y + 70.0, local_bounds.end.y - 30.0))
		if _player != null and _current_zone == int(state.index):
			var plan: Dictionary = state.plan
			var global_pos: Vector2 = pos + plan.offset
			if global_pos.distance_to(_player.global_position) < 280.0:
				pos.x = clampf(pos.x + rng.randf_range(320.0, 620.0),
						local_bounds.position.x, local_bounds.end.x)
		var kind := String(kinds[rng.randi_range(0, kinds.size() - 1)])
		var elite := rng.randf() < elite_chance
		_spawn_enemy(state, index, pos, global_bounds, kind, elite)
	rs.alive = count
	rs.total = count
	rs.wave = wave
	if wave > 1:
		hud.show_message("OLEADA %d/%d · REFUERZOS" % [wave, int(room.waves)], 2.6)
		AudioManager.sfx("phase", 1.1)


func _spawn_enemy(state: Dictionary, room_index: int, at_local: Vector2,
		bounds_global: Rect2, kind: String, elite: bool):
	var plan: Dictionary = state.plan
	var enemy = ENEMY_SCENE.instantiate()
	enemy.setup(kind, at_local, bounds_global, elite)
	enemy.z_index = 3
	state.root.add_child.call_deferred(enemy)
	enemy.died.connect(_on_enemy_died.bind(int(state.index), room_index))
	return enemy


func _global_bounds(state: Dictionary, room_index: int) -> Rect2:
	var r: Rect2 = state.rooms[room_index].data.rect
	var offset: Vector2 = state.plan.offset
	return Rect2(r.position + offset + Vector2(70.0, 90.0),
			r.size - Vector2(140.0, 170.0))


func _on_enemy_died(at: Vector2, points: int, drop: int, kind: String,
		zone_index: int, room_index: int) -> void:
	if not _zones.has(zone_index):
		return
	var state: Dictionary = _zones[zone_index]
	if room_index < 0 or room_index >= state.rooms.size():
		return
	var rs: Dictionary = state.rooms[room_index]
	rs.alive = maxi(int(rs.alive) - 1, 0)
	GameState.add_score(points)
	GameState.register_kill()
	_spawn_pickup(at, drop, "data")
	if kind == "splitter":
		for i in 2:
			var minion_pos := at + Vector2(randf_range(-46, 46), randf_range(-36, 36))
			var local_at: Vector2 = state.root.to_local(minion_pos)
			_spawn_enemy(state, room_index, local_at,
					_global_bounds(state, room_index), "virus", false)
			rs.alive += 1
	if randf() < 0.08:
		_spawn_pickup(at + Vector2(24, 0), 1, "heart")
	if int(rs.alive) <= 0:
		var room: Dictionary = rs.data
		if int(rs.wave) < maxi(int(room.waves), 1):
			_spawn_wave(state, room_index, int(rs.wave) + 1)
		else:
			_clear_room(state, room_index)
	_refresh_hud()


func _clear_room(state: Dictionary, room_index: int) -> void:
	var rs: Dictionary = state.rooms[room_index]
	if bool(rs.cleared):
		return
	rs.cleared = true
	state.cleared_count = int(state.cleared_count) + 1
	GameState.register_room_clear()
	GameState.add_score(150)
	GameState.add_data(2)
	_open_room_doors(state, room_index)
	AudioManager.sfx("unlock", 1.0)
	hud.show_message("SALA COMPILADA · +150 PTS · +2 DATOS", 3.0)
	if int(state.cleared_count) >= WorldLayout.BOSS_ROOMS_NEEDED and not bool(state.boss_gate_open):
		state.boss_gate_open = true
		if is_instance_valid(state.boss_gate):
			state.boss_gate.open()
		hud.show_message("COMPUERTA DEL DESPACHO ABIERTA · 4 SALAS LIMPIAS", 4.0)
	_refresh_hud()


func _spawn_boss(state: Dictionary, secondary: bool = false) -> void:
	if bool(state.boss_spawned) and not secondary:
		return
	state.boss_spawned = true
	if not secondary:
		state.boss_stage = 0
		state.boss_total = 1 + GameState.extra_bosses()
		if not state.rooms[WorldLayout.BOSS_INDEX].doors.is_empty():
			_close_room_doors(state, WorldLayout.BOSS_INDEX)
	var room: Dictionary = state.rooms[WorldLayout.BOSS_INDEX].data
	var plan: Dictionary = state.plan
	var kind := String(plan.world.boss_kind)
	if secondary:
		kind = _extra_boss_kind(state)
	var scale := 1.0 + GameState.threat_level() * 0.10
	if secondary:
		scale = 0.82 + GameState.threat_level() * 0.08
	var boss = BOSS_SCENE.instantiate()
	boss.setup(kind, scale)
	var local_center: Vector2 = (room.rect as Rect2).get_center()
	boss.position = Vector2(local_center.x, (room.rect as Rect2).end.y - 620.0) + plan.offset
	boss.z_index = 3
	add_child(boss)
	state.boss = boss
	boss.health_changed.connect(_on_boss_health_changed)
	boss.defeated.connect(_on_boss_defeated.bind(int(state.index)))
	boss.announce.connect(_on_boss_announce)
	var stage := int(state.boss_stage) + 1
	var total := int(state.boss_total)
	hud.show_boss("%s · JEFE %d/%d" % [boss.display_name, stage, total], boss.max_health)
	_on_boss_health_changed(boss.health, boss.max_health)
	AudioManager.play_music("boss", -10.0)
	hud.show_message("%s · JEFE %d/%d · AMENAZA %d" % [
		boss.display_name, stage, total, GameState.threat_level()], 3.0)


func _extra_boss_kind(state: Dictionary) -> String:
	var order := ["task_manager", "swarm", "firewall", "singularity"]
	var primary := String(state.plan.world.boss_kind)
	var extras: Array = []
	for k in order:
		if k != primary:
			extras.append(k)
	return String(extras[(int(state.boss_stage) - 1) % extras.size()])


func _on_boss_health_changed(current: int, maximum: int) -> void:
	hud.update_boss(current, maximum)


func _on_boss_announce(text: String) -> void:
	hud.show_message(text, 2.8)


func _on_boss_defeated(zone_index: int) -> void:
	if not _zones.has(zone_index):
		return
	var state: Dictionary = _zones[zone_index]
	if bool(state.boss_defeated):
		return
	state.boss_stage = int(state.boss_stage) + 1
	GameState.add_score(1500)
	GameState.register_kill()
	var center := _player.global_position if _player != null else Vector2.ZERO
	for i in 4:
		_spawn_pickup(center + Vector2.from_angle(TAU * i / 4.0) * 80.0, 1, "data")
	var bug: StringName = GameState.grant_bug()
	if bug != &"":
		hud.show_message("MALWARE ABSORBIDO: %s" % GameState.BUGS[bug].name, 3.4)
	hud.hide_boss()
	for minion in state.boss_minions:
		if is_instance_valid(minion):
			minion.queue_free()
	state.boss_minions.clear()
	if int(state.boss_stage) < int(state.boss_total):
		hud.show_message("JEFE %d/%d DERROTADO · PREPARA EL SIGUIENTE" % [
			state.boss_stage, state.boss_total], 2.6)
		get_tree().create_timer(1.1).timeout.connect(_spawn_boss.bind(state, true))
		return
	state.boss_defeated = true
	_open_room_doors(state, WorldLayout.BOSS_INDEX)
	AudioManager.play_music(_zone_music(zone_index), -12.0)
	if zone_index >= LevelData.worlds().size() - 1:
		_finish_victory()
		return
	state.zone_gate_open = true
	if is_instance_valid(state.zone_gate):
		state.zone_gate.open()
	call_deferred("_build_zone", zone_index + 1)
	hud.show_message("JEFE ELIMINADO · SECTOR %d ABIERTO · SIGUE A LA DERECHA" % (zone_index + 2), 4.0)
	_refresh_hud()


func spawn_minion(at: Vector2, kind: String = "virus") -> void:
	if _current_zone < 0 or not _zones.has(_current_zone):
		return
	var state: Dictionary = _zones[_current_zone]
	var boss_room: Rect2 = state.rooms[WorldLayout.BOSS_INDEX].data.rect
	var bounds := Rect2(boss_room.position + state.plan.offset + Vector2(70.0, 90.0),
			boss_room.size - Vector2(140.0, 170.0))
	var enemy = ENEMY_SCENE.instantiate()
	enemy.setup(kind, at, bounds, false)
	enemy.z_index = 3
	add_child.call_deferred(enemy)
	enemy.died.connect(_on_minion_died)
	state.boss_minions.append(enemy)


func _on_minion_died(at: Vector2, points: int, drop: int, kind: String) -> void:
	GameState.add_score(points)
	GameState.register_kill()
	_spawn_pickup(at, drop, "data")


func _spawn_pickup(at: Vector2, amount: int, kind: String = "data") -> void:
	var pickup = PICKUP_SCENE.instantiate()
	pickup.amount = amount
	pickup.kind = kind
	pickup.position = at
	pickup.z_index = 2
	add_child.call_deferred(pickup)


# --- Tienda y cadáveres ------------------------------------------------

func _update_shop_prompt() -> void:
	if _current_zone < 0 or _current_room < 0 or not _zones.has(_current_zone):
		return
	var state: Dictionary = _zones[_current_zone]
	var rs: Dictionary = state.rooms[_current_room]
	if String(rs.data.type) != "shop":
		_nearest_shop = null
		hud.hide_prompt()
		return
	var nearest = null
	var best := 165.0
	for item in rs.shop_items:
		if not is_instance_valid(item) or item.sold:
			continue
		if _player == null or _player.is_dead():
			continue
		var d: float = _player.global_position.distance_to(item.global_position)
		if d < best:
			best = d
			nearest = item
	_nearest_shop = nearest
	if nearest != null:
		hud.show_prompt("[E] %s · %d ◈" % [nearest.display_name(), nearest.price()])
	else:
		hud.hide_prompt()
	if nearest != null and Input.is_action_just_pressed("interact"):
		var resultado: String = nearest.buy()
		if not resultado.begins_with("COMPRADO"):
			hud.show_message(resultado, 1.8)
		AudioManager.sfx("click", 1.0)


func _on_shop_purchased(text: String) -> void:
	hud.show_message(text, 2.4)
	AudioManager.sfx("buy", 1.0)


func _on_pedestal_collected(text: String, zone_index: int, room_index: int) -> void:
	hud.show_message(text, 3.4)
	GameState.add_score(250)
	if room_index == WorldLayout.SECRET_ROOM:
		GameState.add_score(500)


func _on_crack_broken(at: Vector2, zone_index: int) -> void:
	if not _zones.has(zone_index):
		return
	var state: Dictionary = _zones[zone_index]
	if GameState.secret_done.has(zone_index):
		return
	GameState.secret_done[zone_index] = true
	GameState.secrets_found += 1
	GameState.add_score(200)
	var local_x: float = at.x - state.plan.offset.x
	var room: Dictionary = state.rooms[WorldLayout.SECRET_ROOM].data
	var r: Rect2 = room.rect
	var pedestal = PEDESTAL_SCENE.instantiate()
	pedestal.setup("secret", state.plan.world.theme.accent)
	pedestal.position = Vector2(local_x, r.end.y - 105.0)
	pedestal.collected.connect(_on_pedestal_collected.bind(zone_index, WorldLayout.SECRET_ROOM))
	state.root.add_child.call_deferred(pedestal)
	AudioManager.sfx("unlock", 1.1)
	hud.show_message("CACHÉ OCULTA REVELADA · ALTAR DE DATOS", 3.2)


# --- Fin de partida ----------------------------------------------------

func _on_player_hurt() -> void:
	hud.flash_damage()
	if _player != null:
		var cam = _player.get_node_or_null("Camera2D")
		if cam != null and cam.has_method("shake"):
			cam.shake(9.0)


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	hud.flash_damage()
	await get_tree().create_timer(1.35).timeout
	if not is_inside_tree():
		return
	await hud.fade_out(0.35)
	GameState.finish_run(false)
	get_tree().paused = false
	get_tree().change_scene_to_file(END_SCENE)


func _finish_victory() -> void:
	if _finished:
		return
	_finished = true
	hud.show_message("NÚCLEO ESTABILIZADO · SISTEMA RESTAURADO", 2.4)
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	await hud.fade_out(0.6)
	GameState.victory = true
	GameState.finish_run(true)
	get_tree().paused = false
	get_tree().change_scene_to_file(END_SCENE)


func _connect_hud() -> void:
	hud.pause_menu_requested.connect(_go_to_menu)


func _go_to_menu() -> void:
	get_tree().paused = false
	if GameState.run_active:
		GameState.finish_run(false)
	get_tree().change_scene_to_file(MENU_SCENE)
