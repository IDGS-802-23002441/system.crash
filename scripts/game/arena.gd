extends Node2D
## Sala de juego. Construye la geometría de RoomGen, instancia jugador,
## enemigos, tienda, tesoro, altar secreto y jefe. Controla el ciclo de la sala.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCENE := preload("res://scenes/game/enemy.tscn")
const BOSS_SCENE := preload("res://scenes/game/boss.tscn")
const PICKUP_SCENE := preload("res://scenes/game/pickup.tscn")
const PORTAL_SCENE := preload("res://scenes/game/portal.tscn")
const HAZARD_SCENE := preload("res://scenes/game/hazard.tscn")
const MOVING_SCENE := preload("res://scenes/game/moving_platform.tscn")
const BREAKABLE_SCENE := preload("res://scenes/game/breakable.tscn")
const SHOP_ITEM_SCENE := preload("res://scenes/game/shop_item.tscn")
const PEDESTAL_SCENE := preload("res://scenes/game/pedestal.tscn")

const END_SCENE := "res://scenes/ui/end_screen.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const CUTSCENE_SCENE := "res://scenes/ui/cutscene.tscn"

@onready var hud = $HUD
@onready var dialogue = $Dialogue

var _world: Dictionary = {}
var _room: Dictionary = {}
var _gen: Dictionary = {}
var _theme: Dictionary = {}
var _decor: String = "office"
var _setpiece: String = "reception"
var _size: Vector2 = Vector2(2400, 1500)
var _player: Player = null
var _portal = null
var _secret_portal = null
var _boss = null
var _remaining: int = 0
var _initial_enemies: int = 0
var _finished: bool = false
var _portal_open: bool = false
var _exit: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _glitches: Array[Rect2] = []
var _bg_rect: TextureRect = null
var _bg_base: Vector2 = Vector2.ZERO
var _shop_items: Array = []
var _nearest_shop = null
var _message_cd: float = 0.0
var _room_cleared: bool = false
var _wave: int = 1
var _waves: int = 1
var _crack_broken: bool = false


func _ready() -> void:
	if not GameState.run_active:
		GameState.start_run()
	GameState.room_index = clampi(GameState.room_index, 0, LevelData.room_count(GameState.level_index) - 1)
	_world = GameState.world()
	_room = GameState.current_room()
	_theme = _world.theme
	_decor = String(_world.decor)
	_setpiece = _detect_setpiece()
	_size = _room.size
	_waves = maxi(int(_room.get("waves", 1)), 1)
	_wave = 1
	_gen = RoomGen.build(_room, _world)
	_exit = _gen.exit
	_build_layers()
	_build_background()
	_build_glitches()
	_build_world()
	_spawn_player()
	_spawn_enemies()
	_spawn_pickups()
	_spawn_room_feature()
	_connect_hud()
	_configure_hud()
	_build_room_flow()
	if String(_room.type) == "boss":
		_boss_intro()
	AudioManager.play_music("boss" if String(_room.type) == "boss" else String(_world.get("music", "world1")), -11.0)
	AudioManager.play_ambience(_ambience_name(), -25.0)
	hud.fade_in(0.45)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_message_cd = maxf(_message_cd - delta, 0.0)
	if _bg_rect != null:
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			var center := cam.get_screen_center_position()
			var parallax := (-center * 0.014).clamp(Vector2(-34, -28), Vector2(34, 28))
			_bg_rect.position = _bg_base + parallax
	_update_shop_prompt()
	_check_fall()
	queue_redraw()


func _check_fall() -> void:
	if _finished or _player == null or _player.is_dead():
		return
	if _player.global_position.y > _size.y + 140.0:
		_recover_from_fall()
	elif _player.global_position.x < -40.0:
		_player.global_position.x = 20.0
	elif _player.global_position.x > _size.x + 40.0:
		_player.global_position.x = _size.x - 20.0


func _recover_from_fall() -> void:
	var mortal := GameState.damage_player(1)
	hud.flash_damage()
	AudioManager.sfx("hurt", 0.7)
	if mortal:
		_player.force_die()
		return
	_player.reset_for_respawn(_gen.spawn)
	GameState.add_score(-25)
	hud.show_message("CAÍDA FUERA DE LÍMITE · REAPARECES EN LA ENTRADA", 2.6)


func _ambience_name() -> String:
	if String(_room.type) == "boss":
		return "ambient_03"
	if _decor == "city":
		if _setpiece == "subway":
			return "machine_08"
		if _setpiece == "plaza":
			return "ambient_01"
		return "noise_02"
	match _setpiece:
		"coolant":
			return "water_flowing"
		"server":
			return "machine_06"
		"printer":
			return "machine_08"
		"void":
			return "weird_02"
		"roof":
			return "noise_02"
		"reception":
			return "machine_01"
		_:
			return "ambient_01"


func _boss_intro() -> void:
	await get_tree().process_frame
	var boss := String(_world.boss_kind)
	var art_layer: CanvasLayer = null
	var art_rect: TextureRect = null
	hud.visible = false
	if boss == "swarm":
		art_layer = CanvasLayer.new()
		art_layer.layer = 5
		add_child(art_layer)
		var art := TextureRect.new()
		art.texture = load("res://art/bosses/swarm.png")
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.modulate = Color(0.95, 0.95, 1.0)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_layer.add_child(art)
		art_rect = art
	var lines: Array = []
	match boss:
		"task_manager":
			lines = [
				{"speaker": "SISTEMA", "text": "El Administrador de Tareas lleva años cerrando procesos. Hoy quiere cerrar el tuyo."},
				{"speaker": "PROGRAMADOR", "text": "Que lo intente. Ya estoy cansado de reiniciar."},
				{"speaker": "SISTEMA", "text": "Ese es el problema. No puedes reiniciarte para siempre."},
			]
		"swarm":
			lines = [
				{"speaker": "SISTEMA", "text": "La ciudad no está en llamas. Está siendo indexada."},
				{"speaker": "PROGRAMADOR", "text": "No son robots. Son órdenes con hélices."},
				{"speaker": "SISTEMA", "text": "Exacto. Y todas te están buscando."},
			]
		"firewall":
			lines = [
				{"speaker": "SISTEMA", "text": "ACCESO DENEGADO. El Firewall no negocia con humanos."},
				{"speaker": "PROGRAMADOR", "text": "No vine a negociar. Vine a abrir un puerto."},
				{"speaker": "SISTEMA", "text": "Entonces arderás en el intento."},
			]
		_:
			lines = [
				{"speaker": "SISTEMA", "text": "Estás corrompiendo mi código. Eso es ineficiente."},
				{"speaker": "PROGRAMADOR", "text": "Entonces apágate y dejamos de discutir."},
				{"speaker": "SISTEMA", "text": "El Núcleo te espera. Yo también."},
			]
	await dialogue.show_lines(lines)
	hud.visible = true
	if art_layer != null and art_rect != null:
		var out := create_tween()
		out.tween_property(art_rect, "modulate:a", 0.0, 0.35)
		out.tween_callback(art_layer.queue_free)


func _detect_setpiece() -> String:
	var n := String(_room.name).to_upper()
	if _decor == "city":
		if n.contains("AVENIDA") or n.contains("BULEVAR"):
			return "street"
		if n.contains("PLAZA"):
			return "plaza"
		if n.contains("ESTACIÓN"):
			return "subway"
		if n.contains("AZOTEA"):
			return "rooftop"
		if n.contains("NODO") or n.contains("TRÁFICO"):
			return "traffic"
		if n.contains("MERCADO"):
			return "shop"
		if n.contains("SEÑAL"):
			return "signal"
		return "street"
	if n.contains("RECEPCIÓN"):
		return "reception"
	if n.contains("IMPRESIÓN"):
		return "printer"
	if n.contains("JUNTAS"):
		return "meeting"
	if n.contains("SERVIDORES") or n.contains("TRÁFICO") or n.contains("MÁQUINAS"):
		return "server"
	if n.contains("REFRIGERANTE") or n.contains("POZO"):
		return "coolant"
	if n.contains("VACÍO") or n.contains("BUCLE") or n.contains("KERNEL") or n.contains("ERRORES") or n.contains("CAÍDA") or n.contains("NÚCLEO"):
		return "void"
	if n.contains("AZOTEA"):
		return "roof"
	if n.contains("PASILLO"):
		return "corridor"
	if n.contains("MERCADO"):
		return "shop"
	if n.contains("DESPACHO"):
		return "meeting"
	if n.contains("ARCHIVO") or n.contains("CÁMARA") or n.contains("HABITACIÓN"):
		return "vault"
	return "corridor"


func _build_layers() -> void:
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.z_index = 3
	add_child(enemies)
	var props := Node2D.new()
	props.name = "Props"
	props.z_index = 2
	add_child(props)
	var fx := Node2D.new()
	fx.name = "FX"
	fx.z_index = 6
	add_child(fx)


func _build_background() -> void:
	var path := "res://art/bg/%s.png" % String(_world.bg)
	if not ResourceLoader.exists(path):
		path = "res://art/worlds/world_%d_bg.png" % int(_world.id)
	if not ResourceLoader.exists(path) and String(_world.bg) == "city":
		path = "res://art/bg/city.png"
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path)
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	if texture != null:
		_bg_rect = TextureRect.new()
		_bg_rect.texture = texture
		_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bg_rect.offset_left = -48.0
		_bg_rect.offset_top = -40.0
		_bg_rect.offset_right = 48.0
		_bg_rect.offset_bottom = 40.0
		_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg_rect.modulate = Color(0.95, 1.0, 1.02)
		layer.add_child(_bg_rect)
		_bg_base = Vector2(-28, -22)
		_bg_rect.position = _bg_base
	else:
		var rect := ColorRect.new()
		rect.color = _theme.bg
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(rect)
	var tint := ColorRect.new()
	tint.color = Color(_theme.bg.r, _theme.bg.g, _theme.bg.b, 0.30)
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tint)


func _build_glitches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_room.seed) * 7919
	for i in 34:
		var width := rng.randf_range(24.0, 240.0)
		var height := rng.randf_range(1.0, 4.0)
		_glitches.append(Rect2(
			rng.randf_range(0.0, _size.x - width),
			rng.randf_range(80.0, _size.y - 80.0),
			width, height))


func _build_world() -> void:
	for rect: Rect2 in _gen.platforms:
		_add_platform(rect)
	for hazard_data: Dictionary in _gen.hazards:
		var hazard = HAZARD_SCENE.instantiate()
		hazard.setup(hazard_data.rect, hazard_data.kind)
		hazard.z_index = 1
		add_child(hazard)
	for data: Dictionary in _gen.movings:
		var moving = MOVING_SCENE.instantiate()
		moving.setup(data.rect.position, data.rect.size, data.axis, data.distance,
				data.speed, _theme.accent)
		moving.z_index = 1
		add_child(moving)
	_add_bounds()
	if bool(_gen.get("has_crack", false)) and not GameState.secret_done.has(GameState.level_index):
		var crack = BREAKABLE_SCENE.instantiate()
		crack.setup(_gen.crack)
		crack.broken.connect(_on_crack_broken)
		add_child(crack)


func room_bounds() -> Rect2:
	return Rect2(Vector2(70.0, 70.0), _size - Vector2(140.0, 140.0))


func _add_platform(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 1
	body.collision_mask = 0
	body.z_index = 0
	body.add_to_group("world")
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)

	var visual := PlatformArt.new()
	var floor_top := _size.y - 64.0
	visual.setup(rect, String(_decor), _theme.accent, _theme.platform,
			maxf(floor_top - rect.end.y, 0.0), int(_room.seed))
	body.add_child(visual)
	add_child(body)


func _add_bounds() -> void:
	# Paredes invisibles laterales: evitan salir del mapa incluso con dash.
	for x in [-54.0, _size.x + 54.0]:
		var body := StaticBody2D.new()
		body.position = Vector2(x, _size.y * 0.5)
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(48, _size.y + 320)
		shape.shape = box
		body.add_child(shape)
		add_child(body)


func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.z_index = 4
	_player.died.connect(_on_player_died)
	_player.hurt.connect(_on_player_hurt)
	add_child(_player)
	_player.reset_for_respawn(_gen.spawn)
	var camara = _player.get_node_or_null("Camera2D")
	if camara != null:
		camara.configurar(Rect2(Vector2(-160, -120), _size + Vector2(320, 240)), float(_room.zoom))


func _spawn_enemies() -> void:
	_initial_enemies = _gen.enemies.size()
	_remaining = _initial_enemies
	for data: Dictionary in _gen.enemies:
		_spawn_enemy(String(data.kind), data.pos, true, false)
	if String(_room.type) == "boss":
		_remaining += 1
		_boss = BOSS_SCENE.instantiate()
		_boss.setup(String(_world.boss_kind))
		_boss.position = _gen.get("boss_pos", Vector2(_size.x * 0.5, _size.y * 0.3))
		_boss.z_index = 3
		add_child(_boss)
		_boss.health_changed.connect(_on_boss_health_changed)
		_boss.defeated.connect(_on_boss_defeated)
		_boss.announce.connect(_on_boss_announce)
		hud.show_boss(_boss.display_name, _boss.max_health)
		_on_boss_health_changed(_boss.health, _boss.max_health)


func _spawn_enemy(kind: String, at: Vector2, counted: bool, minion: bool) -> void:
	var enemy = ENEMY_SCENE.instantiate()
	enemy.setup(kind, at)
	enemy.z_index = 3
	enemy.died.connect(_on_enemy_died)
	var parent := get_node_or_null("Enemies")
	if parent == null:
		parent = self
	parent.add_child(enemy)
	if counted:
		_remaining = maxi(_remaining, 0)
	if minion:
		_remaining += 1


func spawn_minion(at: Vector2, kind: String = "virus") -> void:
	_spawn_enemy(kind, at, false, true)
	_refresh_objective()


func _spawn_pickups() -> void:
	for at: Vector2 in _gen.pickups:
		_spawn_pickup(at, 1, "data")
	if String(_room.type) == "combat" and _gen.enemies.size() >= 5:
		var heart_at: Vector2 = _gen.pickups[_gen.pickups.size() - 1] if not _gen.pickups.is_empty() else _gen.spawn
		_spawn_pickup(heart_at + Vector2(40, 0), 1, "heart")


func _spawn_pickup(at: Vector2, amount: int, kind: String = "data") -> void:
	var pickup = PICKUP_SCENE.instantiate()
	pickup.amount = amount
	pickup.kind = kind
	pickup.position = at
	pickup.z_index = 2
	get_node("Props").add_child.call_deferred(pickup)


func _spawn_room_feature() -> void:
	match String(_room.type):
		"shop":
			_build_shop()
		"treasure":
			_build_pedestal("treasure")
		"secret":
			_build_pedestal("secret")


func _build_shop() -> void:
	var items := ["heal", "damage", "firerate", "bug", "shield"]
	var total := items.size()
	for i in total:
		var item = SHOP_ITEM_SCENE.instantiate()
		item.setup(items[i])
		item.position = Vector2(_size.x * (0.24 + 0.155 * i), _size.y - 120)
		item.purchased.connect(_on_shop_purchased)
		get_node("Props").add_child(item)
		_shop_items.append(item)
	hud.show_message("MERCADER DE DATOS · pulsa E junto a un módulo", 4.0)


func _build_pedestal(kind: String) -> void:
	var pedestal = PEDESTAL_SCENE.instantiate()
	pedestal.setup(kind, _theme.accent)
	pedestal.position = Vector2(_size.x * 0.5, _size.y - 100)
	pedestal.collected.connect(_on_pedestal_collected)
	get_node("Props").add_child(pedestal)


func _build_room_flow() -> void:
	match String(_room.type):
		"combat":
			_remaining = _initial_enemies
			if _remaining <= 0:
				_open_portal("main")
			else:
				_refresh_objective()
		"boss":
			hud.set_objective("ELIMINA AL JEFE")
		"shop":
			hud.set_objective("TIENDA · PULSA E PARA COMPRAR")
			_open_portal("shop")
		"treasure":
			hud.set_objective("TOCA EL PEDESTAL")
		"secret":
			hud.set_objective("ABSORBE EL ALTAR Y VUELVE")
			_open_portal("main")


func _configure_hud() -> void:
	var title := "%s · SALA %d/%d" % [_world.name, mini(GameState.room_index + 1, LevelData.MAIN_ROOMS), LevelData.MAIN_ROOMS]
	if GameState.is_secret_room():
		title = "%s · SALA SECRETA" % String(_world.name)
	hud.set_level(title, String(_room.name))
	hud.set_room_map(GameState.level_index, GameState.room_index,
			GameState.secret_done.has(GameState.level_index) or GameState.is_secret_room())
	hud.set_weapon(String(GameState.weapon().name), GameState.weapon().color)
	hud.show_message(String(_room.hint), 4.2)


func _connect_hud() -> void:
	hud.pause_menu_requested.connect(_go_to_menu)


func _on_player_hurt() -> void:
	hud.flash_damage()
	if _player != null:
		var cam = _player.get_node_or_null("Camera2D")
		if cam != null and cam.has_method("shake"):
			cam.shake(8.0)


func _on_enemy_died(at: Vector2, points: int, drop: int, kind: String) -> void:
	_remaining = maxi(_remaining - 1, 0)
	GameState.add_score(points)
	GameState.register_kill()
	_spawn_pickup(at, drop, "data")
	if kind == "splitter":
		for i in 2:
			_spawn_enemy("virus", at + Vector2(randf_range(-46, 46), randf_range(-36, 36)), false, true)
	if randf() < 0.08:
		_spawn_pickup(at + Vector2(24, 0), 1, "heart")
	_refresh_objective()


func _on_boss_health_changed(current: int, maximum: int) -> void:
	hud.update_boss(current, maximum)


func _on_boss_announce(text: String) -> void:
	hud.show_message(text, 2.6)


func _on_boss_defeated() -> void:
	_remaining = maxi(_remaining - 1, 0)
	GameState.add_score(1500)
	GameState.register_kill()
	var center: Vector2 = _boss.global_position if _boss != null else _exit
	for i in 4:
		_spawn_pickup(center + Vector2.from_angle(TAU * i / 4.0) * 70.0, 1, "data")
	var bug: StringName = GameState.grant_bug()
	if bug != &"":
		hud.show_message("MALWARE ABSORBIDO: %s" % GameState.BUGS[bug].name, 3.2)
	hud.hide_boss()
	_refresh_objective()


func _refresh_objective() -> void:
	if _remaining > 0:
		var texto := "PROCESOS RESTANTES: %d" % _remaining
		if _waves > 1:
			texto = "OLEADA %d/%d · PROCESOS: %d" % [_wave, _waves, _remaining]
		hud.set_objective(texto)
		return
	if _room.type == "combat" and _wave < _waves:
		_wave += 1
		hud.show_message("OLEADA %d/%d · REFUERZOS DETECTADOS" % [_wave, _waves], 2.4)
		AudioManager.sfx("phase", 1.2)
		_spawn_wave()
		_refresh_objective()
		return
	if _room.type == "combat" or _room.type == "boss":
		_open_portal("main")
		if _room.type == "combat" and _crack_broken:
			_open_portal("secret", _gen.crack.position + _gen.crack.size * 0.5 + Vector2(0, 20))


func _spawn_wave() -> void:
	var kinds: Array = _room.kinds
	var budget := int(_room.budget)
	var count := maxi(3, int(ceil(budget * 0.6)))
	var platforms: Array = _gen.platforms
	var candidates: Array = []
	for rect: Rect2 in platforms:
		if rect.size.x >= 140.0 and rect.position.y > 100.0 and rect.size.y < 200.0:
			candidates.append(rect)
	if candidates.is_empty():
		candidates.append(platforms[0])
	for i in count:
		var rect: Rect2 = candidates[randi() % candidates.size()]
		var x := rect.position.x + 60.0 + randf() * maxf(rect.size.x - 120.0, 1.0)
		var y := rect.position.y - 52.0
		var kind := String(kinds[randi() % kinds.size()]) if not kinds.is_empty() else "virus"
		if _player != null and Vector2(x, y).distance_to(_player.global_position) < 260.0:
			x = clampf(x + 320.0, 80.0, _size.x - 80.0)
		_spawn_enemy(kind, Vector2(x, y), false, true)


func _open_portal(variant: String, at: Vector2 = Vector2.INF) -> void:
	if variant == "main" and _portal_open:
		return
	if variant == "secret" and _secret_portal != null:
		return
	var punto := _exit if at == Vector2.INF else at
	var portal = PORTAL_SCENE.instantiate()
	portal.setup(variant)
	portal.position = punto
	portal.z_index = 5
	if variant == "secret":
		portal.entered.connect(_on_secret_portal_entered)
		_secret_portal = portal
	else:
		portal.entered.connect(_on_portal_entered)
		_portal = portal
		_portal_open = true
	add_child.call_deferred(portal)
	AudioManager.sfx("portal", 1.0)
	if _room.type == "combat" and not _room_cleared:
		_room_cleared = true
		GameState.register_room_clear()
		GameState.add_score(150)
		GameState.add_data(2)
		hud.show_message("SALA COMPILADA · +150 PTS · +2 DATOS", 3.0)
		hud.set_objective("PORTAL ABIERTO")
	elif _room.type == "boss":
		hud.set_objective("PUERTA AL SIGUIENTE MUNDO")
		hud.show_message("JEFE ELIMINADO · PUERTA ABIERTA", 3.0)
	elif _room.type == "treasure":
		hud.set_objective("PORTAL ABIERTO")
	elif _room.type == "secret":
		hud.set_objective("VUELVE A LA RUTA PRINCIPAL")


func _on_pedestal_collected(text: String) -> void:
	hud.show_message(text, 3.4)
	GameState.add_score(250)
	if _room.type == "treasure":
		_open_portal("main")
	elif _room.type == "secret":
		GameState.add_score(500)


func _on_shop_purchased(text: String) -> void:
	hud.show_message(text, 2.4)
	AudioManager.sfx("buy", 1.0)


func _update_shop_prompt() -> void:
	if _room.type != "shop":
		return
	var nearest = null
	var best := 150.0
	for item in _shop_items:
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


func _on_crack_broken(at: Vector2) -> void:
	_crack_broken = true
	GameState.add_score(200)
	if _remaining <= 0:
		hud.show_message("PUERTA SECRETA ABIERTA", 3.0)
		_open_portal("secret", at + Vector2(0, 20))
	else:
		hud.show_message("PARED ROTA · LA PUERTA SECRETA ESPERA A QUE LIMPIES LA SALA", 3.6)


func _on_secret_portal_entered() -> void:
	if _finished:
		return
	_finished = true
	hud.show_message("ACCEDIENDO A UNA SALA NO INDEXADA", 2.2)
	await hud.fade_out(0.35)
	GameState.enter_secret(GameState.room_index + 1)
	get_tree().change_scene_to_file("res://scenes/game/arena.tscn")


func _on_portal_entered() -> void:
	if _finished:
		return
	_finished = true
	if _room.type == "boss":
		_finish_boss_room()
		return
	hud.show_message("COMPILANDO SIGUIENTE SALA", 1.2)
	await hud.fade_out(0.28)
	GameState.next_room()
	get_tree().change_scene_to_file("res://scenes/game/arena.tscn")


func _finish_boss_room() -> void:
	GameState.save_record()
	if GameState.level_index >= LevelData.worlds().size() - 1:
		var ending_id := "secret" if GameState.bugs.size() >= 6 else "good"
		GameState.victory = true
		GameState.profile_ending(ending_id)
		GameState.finish_run(true)
		GameState.cutscene_video = "ending_" + ending_id
		GameState.cutscene_next = END_SCENE
		GameState.advance_world()
		await hud.fade_out(0.5)
		get_tree().paused = false
		get_tree().change_scene_to_file(CUTSCENE_SCENE)
		return
	GameState.advance_world()
	var video := String(GameState.world().get("intro_video", "world2"))
	GameState.cutscene_video = video
	GameState.cutscene_next = "res://scenes/game/arena.tscn"
	await hud.fade_out(0.5)
	get_tree().change_scene_to_file(CUTSCENE_SCENE)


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


func _go_to_menu() -> void:
	get_tree().paused = false
	if GameState.run_active:
		GameState.finish_run(false)
	get_tree().change_scene_to_file(MENU_SCENE)


func _draw() -> void:
	_draw_decor()
	_draw_ambient()
	_draw_exit()
	for rect in _glitches:
		var alpha := 0.03 + 0.02 * sin(_time * 2.0 + rect.position.x)
		draw_rect(rect, Color(_theme.glitch.r, _theme.glitch.g, _theme.glitch.b, alpha))
		if randf() < 0.06:
			draw_rect(Rect2(rect.position.x + 20.0, rect.position.y - 2.0,
					rect.size.x * 0.6, 2.0), Color(_theme.accent.r, _theme.accent.g, _theme.accent.b, 0.16))


func _draw_decor() -> void:
	match _decor:
		"office":
			_draw_office()
		"datacenter":
			_draw_datacenter()
		"city":
			_draw_city()
		_:
			_draw_kernel()
	_draw_setpiece()


func _draw_city() -> void:
	var w := _size.x
	var h := _size.y
	var accent: Color = _theme.accent
	# Lluvia y cables sobre la calle.
	for i in 140:
		var x := fmod(i * 181.0 + _time * 22.0, w)
		var y := fmod(i * 97.0 + _time * 180.0, h)
		draw_line(Vector2(x, y), Vector2(x - 1, y + 13), Color(0.55, 0.80, 0.95, 0.12), 1.0)
	for i in 7:
		var x := i * w / 6.0
		draw_line(Vector2(x, 0), Vector2(x + 30, h * 0.38), Color(0.02, 0.04, 0.08, 0.8), 2.0)
		draw_line(Vector2(x + 30, h * 0.38), Vector2(x - 40, h * 0.65), Color(0.02, 0.04, 0.08, 0.6), 1.0)
	# Reflejos de neón en el suelo.
	for i in 14:
		var x := fmod(i * 233.0, w)
		draw_rect(Rect2(x, h - 90, 2, 60), Color(accent.r, accent.g, accent.b, 0.10))
	# Vallas publicitarias.
	for i in 5:
		var x := w * (0.1 + 0.18 * i)
		var y := h * (0.16 + 0.08 * (i % 2))
		draw_rect(Rect2(x, y, 160, 78), Color(0.04, 0.03, 0.08, 0.9))
		draw_rect(Rect2(x, y, 160, 78), Color(1.0, 0.35, 0.65, 0.38), false, 2.0)
		for row in 3:
			draw_line(Vector2(x + 12, y + 18 + row * 16), Vector2(x + 130 - row * 22, y + 18 + row * 16),
					Color(1.0, 0.45, 0.72, 0.35), 2.0)


func _draw_setpiece() -> void:
	var accent: Color = _theme.accent
	var w := _size.x
	var h := _size.y
	match _setpiece:
		"street":
			draw_rect(Rect2(0, h - 84, w, 20), Color(0.04, 0.06, 0.10, 0.9))
			for i in 9:
				var x := 80.0 + i * (w - 160.0) / 9.0
				draw_rect(Rect2(x, h - 210, 16, 126), Color(0.06, 0.08, 0.12, 0.95))
				draw_circle(Vector2(x + 8, h - 218), 15, Color(accent.r, accent.g, accent.b, 0.35))
				draw_line(Vector2(x + 8, h - 218), Vector2(x + 8, h - 232), Color(accent.r, accent.g, accent.b, 0.8), 3.0)
			for i in 3:
				var x := w * (0.18 + 0.3 * i)
				draw_rect(Rect2(x, h - 150, 190, 54), Color(0.05, 0.06, 0.11, 1.0))
				draw_rect(Rect2(x + 18, h - 184, 90, 38), Color(0.06, 0.12, 0.15, 0.9))
				draw_circle(Vector2(x + 38, h - 98), 12, Color(0.02, 0.02, 0.04, 1))
				draw_circle(Vector2(x + 152, h - 98), 12, Color(0.02, 0.02, 0.04, 1))
		"plaza":
			draw_circle(Vector2(w * 0.5, h - 170), 110, Color(0.04, 0.07, 0.11, 1))
			draw_circle(Vector2(w * 0.5, h - 170), 70, Color(0.05, 0.13, 0.16, 0.8))
			draw_circle(Vector2(w * 0.5, h - 170), 22, Color(accent.r, accent.g, accent.b, 0.35))
			for i in 5:
				var x := w * (0.18 + 0.16 * i)
				draw_rect(Rect2(x, h - 120, 110, 40), Color(0.05, 0.07, 0.10, 0.9))
			draw_rect(Rect2(w * 0.5 - 170, 130, 340, 190), Color(0.02, 0.04, 0.08, 0.9))
			draw_rect(Rect2(w * 0.5 - 170, 130, 340, 190), Color(1.0, 0.3, 0.65, 0.3), false, 2.0)
		"subway":
			for i in 5:
				var x := i * w / 4.0
				draw_rect(Rect2(x, 80, w / 8.0, h - 160), Color(0.02, 0.04, 0.06, 0.7))
			draw_rect(Rect2(0, h - 250, w, 20), Color(0.08, 0.09, 0.12, 1.0))
			for i in 18:
				draw_line(Vector2(i * w / 18.0, h - 250), Vector2(i * w / 18.0 - 80, h - 210),
						Color(0.15, 0.22, 0.28, 0.5), 2.0)
		"rooftop":
			for i in 7:
				var x := w * (0.08 + 0.14 * i)
				draw_rect(Rect2(x, h - 250, 130, 100), Color(0.04, 0.06, 0.10, 0.95))
				draw_rect(Rect2(x + 16, h - 234, 98, 10), Color(accent.r, accent.g, accent.b, 0.3))
			draw_line(Vector2(w * 0.8, h - 250), Vector2(w * 0.8, 110), Color(accent.r, accent.g, accent.b, 0.5), 4.0)
			draw_circle(Vector2(w * 0.8, 104), 6, Color(1.0, 0.3, 0.35, 0.9))
		"traffic":
			for i in 5:
				var x := w * (0.12 + 0.19 * i)
				draw_rect(Rect2(x, h - 260, 14, 190), Color(0.06, 0.08, 0.12, 1.0))
				draw_circle(Vector2(x + 7, h - 270), 13, Color(0.03, 0.04, 0.07, 1))
				draw_circle(Vector2(x + 7, h - 286), 5, [Color(1,0.2,0.3,0.9), Color(1,0.8,0.2,0.9), Color(0.3,1,0.5,0.9)][i % 3])
		"signal":
			draw_line(Vector2(w * 0.5, h - 300), Vector2(w * 0.5, 90), Color(accent.r, accent.g, accent.b, 0.6), 5.0)
			for r in [26, 48, 70]:
				draw_circle(Vector2(w * 0.5, 100), r, Color(1.0, 0.4, 0.65, 0.10))
			draw_circle(Vector2(w * 0.5, 100), 8, Color(1.0, 0.4, 0.65, 0.9))
		"reception":
			draw_rect(Rect2(w * 0.12, h - 300, 360, 170), Color(0.07, 0.12, 0.12, 0.96))
			draw_rect(Rect2(w * 0.12, h - 300, 360, 170), Color(accent.r, accent.g, accent.b, 0.22), false, 2.0)
			draw_rect(Rect2(w * 0.12 + 30, h - 270, 120, 60), Color(0.02, 0.05, 0.05, 1))
			draw_line(Vector2(w * 0.12 + 42, h - 250), Vector2(w * 0.12 + 138, h - 250), Color(accent.r, accent.g, accent.b, 0.35), 2.0)
			for i in 3:
				draw_rect(Rect2(w * 0.62 + i * 120, h - 230, 70, 100), Color(0.05, 0.08, 0.07, 0.9))
				draw_line(Vector2(w * 0.62 + i * 120 + 8, h - 205), Vector2(w * 0.62 + i * 120 + 62, h - 205), Color(accent.r, accent.g, accent.b, 0.25), 1.0)
			draw_circle(Vector2(w * 0.08, h - 140), 26, Color(0.08, 0.2, 0.12, 0.8))
			draw_line(Vector2(w * 0.08, h - 140), Vector2(w * 0.08, h - 190), Color(0.1, 0.4, 0.2, 0.8), 3.0)
		"printer":
			var belt_y := h - 170.0
			draw_rect(Rect2(120, belt_y, w - 240, 42), Color(0.08, 0.13, 0.14, 0.98))
			draw_rect(Rect2(120, belt_y, w - 240, 42), Color(accent.r, accent.g, accent.b, 0.2), false, 2.0)
			for i in 8:
				var x := 160 + fmod(i * 190 + _time * 34.0, w - 360)
				draw_rect(Rect2(x, belt_y - 24, 74, 24), Color(0.18, 0.24, 0.24, 0.98))
				draw_line(Vector2(x + 8, belt_y - 18), Vector2(x + 64, belt_y - 18), Color(accent.r, accent.g, accent.b, 0.4), 2.0)
			for i in 3:
				var x := w * 0.1 + i * 42
				draw_rect(Rect2(x, h - 120, 32, 60), Color(0.06, 0.09, 0.1, 0.9))
		"meeting":
			draw_rect(Rect2(w * 0.5 - 260, h - 190, 520, 46), Color(0.13, 0.11, 0.09, 0.98))
			draw_rect(Rect2(w * 0.5 - 260, h - 145, 520, 30), Color(0.06, 0.06, 0.07, 1))
			for i in 5:
				var x := w * 0.5 - 200 + i * 100
				draw_rect(Rect2(x - 18, h - 250, 36, 60), Color(0.10, 0.08, 0.07, 0.95))
			draw_rect(Rect2(w * 0.5 - 190, 140, 380, 190), Color(0.02, 0.04, 0.05, 0.9))
			draw_rect(Rect2(w * 0.5 - 190, 140, 380, 190), Color(accent.r, accent.g, accent.b, 0.18), false, 2.0)
			draw_line(Vector2(w * 0.5 - 150, 190), Vector2(w * 0.5 + 130, 190), Color(accent.r, accent.g, accent.b, 0.25), 2.0)
		"server":
			for i in 6:
				var x := 80 + i * (w - 160) / 6.0
				draw_rect(Rect2(x, 120, 120, h - 260), Color(0.05, 0.10, 0.13, 0.88))
				for row in 7:
					var y := 150 + row * (h - 330) / 7.0
					draw_rect(Rect2(x + 10, y, 100, 4), Color(accent.r, accent.g, accent.b, 0.28))
					if (row + i) % 2 == 0:
						draw_circle(Vector2(x + 18, y + 2), 2.0, Color(0.4, 1.0, 0.7, 0.8))
		"coolant":
			var cx := w * 0.82
			var cy := h * 0.34
			draw_circle(Vector2(cx, cy), 120, Color(0.04, 0.08, 0.10, 0.95))
			draw_circle(Vector2(cx, cy), 120, Color(accent.r, accent.g, accent.b, 0.25), false, 3.0)
			for i in 6:
				var a := _time * 2.4 + i * TAU / 6.0
				draw_line(Vector2(cx, cy), Vector2(cx + cos(a) * 104, cy + sin(a) * 104),
						Color(accent.r, accent.g, accent.b, 0.52), 7.0)
			draw_circle(Vector2(cx, cy), 18, Color(0.1, 0.2, 0.22, 1))
			for i in 4:
				var y := h * 0.18 + i * 78
				draw_line(Vector2(0, y), Vector2(w * 0.45, y + 30), Color(accent.r, accent.g, accent.b, 0.24), 10.0)
		"void":
			for i in 6:
				var x := w * (0.12 + 0.14 * i)
				var y := h * 0.18 + fmod(i * 97.0, h * 0.45)
				draw_rect(Rect2(x, y, 130, 74), Color(0.07, 0.02, 0.10, 0.9))
				draw_rect(Rect2(x, y, 130, 74), Color(accent.r, accent.g, accent.b, 0.2), false, 2.0)
				for row in 3:
					draw_line(Vector2(x + 12, y + 18 + row * 14), Vector2(x + 104 - row * 18, y + 18 + row * 14),
							Color(accent.r, accent.g, accent.b, 0.3), 2.0)
		"roof":
			for i in 8:
				var x := i * w / 7.0
				var bh := 90 + fmod(i * 71.0, 190.0)
				draw_rect(Rect2(x, h - 200 - bh, w / 9.0, bh), Color(0.02, 0.035, 0.04, 0.9))
				for row in 3:
					draw_rect(Rect2(x + 12, h - 190 - bh + row * 30, 10, 8), Color(accent.r, accent.g, accent.b, 0.25))
			draw_line(Vector2(w * 0.8, h - 360), Vector2(w * 0.8, 100), Color(accent.r, accent.g, accent.b, 0.5), 4.0)
			draw_circle(Vector2(w * 0.8, 96), 7, Color(1.0, 0.3, 0.35, 0.9))
		"corridor":
			for i in 4:
				var x := w * (0.12 + 0.2 * i)
				draw_rect(Rect2(x, h - 320, 90, 220), Color(0.06, 0.10, 0.12, 0.95))
				draw_rect(Rect2(x, h - 320, 90, 220), Color(accent.r, accent.g, accent.b, 0.2), false, 2.0)
				draw_circle(Vector2(x + 72, h - 210), 4, Color(accent.r, accent.g, accent.b, 0.8))
		"shop":
			for i in 4:
				var x := w * (0.12 + 0.2 * i)
				draw_rect(Rect2(x, h - 400, 130, 270), Color(0.06, 0.10, 0.12, 0.92))
				for row in 4:
					draw_line(Vector2(x + 10, h - 370 + row * 50), Vector2(x + 120, h - 370 + row * 50),
							Color(accent.r, accent.g, accent.b, 0.16), 2.0)
		"vault":
			for i in 3:
				var x := w * (0.2 + 0.3 * i)
				draw_rect(Rect2(x, h - 360, 150, 260), Color(0.06, 0.10, 0.13, 0.95))
				draw_rect(Rect2(x + 20, h - 330, 110, 170), Color(0.06, 0.14, 0.16, 0.5))
				draw_circle(Vector2(x + 75, h - 245), 32, Color(accent.r, accent.g, accent.b, 0.10))


func _draw_office() -> void:
	var w := _size.x
	var h := _size.y
	var accent: Color = _theme.accent
	# Muro con zócalo y paneles grandes.
	draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.05, 0.05, 0.55))
	var x := 0.0
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, h), Color(0.10, 0.15, 0.15, 0.35), 2.0)
		x += 240.0
	draw_rect(Rect2(0, h * 0.58, w, 8.0), Color(0.10, 0.14, 0.13, 0.75))
	draw_rect(Rect2(0, h * 0.58 + 8.0, w, h), Color(0.05, 0.075, 0.07, 0.35))
	# Columnas estructurales.
	x = 120.0
	while x < w:
		draw_rect(Rect2(x, 0, 46, h), Color(0.035, 0.05, 0.05, 0.9))
		draw_line(Vector2(x + 46, 0), Vector2(x + 46, h), Color(accent, 0.10), 2.0)
		draw_rect(Rect2(x - 8, 0, 62, 14), Color(0.05, 0.07, 0.07, 0.95))
		x += 520.0
	# Ventanas con persianas y luz fría.
	var vista := 0
	while vista < 3:
		var vx := w * (0.14 + 0.33 * vista)
		draw_rect(Rect2(vx, 110, 300, 190), Color(0.10, 0.16, 0.20, 0.55))
		draw_rect(Rect2(vx, 110, 300, 190), Color(0.30, 0.55, 0.65, 0.20), false, 2.0)
		var fila := 0
		while fila < 7:
			draw_line(Vector2(vx + 6, 124 + fila * 24), Vector2(vx + 294, 124 + fila * 24),
					Color(0.35, 0.55, 0.60, 0.10), 1.0)
			fila += 1
		vista += 1
	# Lámparas de techo.
	var lx := 180.0
	while lx < w:
		draw_rect(Rect2(lx, 26, 150, 8), Color(accent, 0.18))
		draw_rect(Rect2(lx + 30, 34, 90, 4), Color(0.85, 1.0, 0.92, 0.22))
		lx += 520.0
	# Cables y bandejas.
	var i := 0
	while i < 5:
		var cx := 180.0 + i * (w - 360.0) / 5.0
		draw_polyline(PackedVector2Array([
			Vector2(cx, 0), Vector2(cx + 40, h * 0.34), Vector2(cx - 30, h * 0.62),
			Vector2(cx + 10, h * 0.8)]), Color(accent, 0.05), 3.0)
		i += 1


func _draw_datacenter() -> void:
	var w := _size.x
	var h := _size.y
	var accent: Color = _theme.accent
	for i in 7:
		var x := 60.0 + i * (w - 120.0) / 7.0
		draw_rect(Rect2(x, 120, 150, h - 220), Color(0.025, 0.045, 0.06, 0.75))
		draw_rect(Rect2(x, 120, 150, h - 220), Color(accent.r, accent.g, accent.b, 0.08), false, 2.0)
		for row in 12:
			var y := 150.0 + row * (h - 300.0) / 12.0
			draw_rect(Rect2(x + 12, y, 126, 6), Color(accent.r, accent.g, accent.b, 0.10))
			if (row + i) % 3 == 0:
				draw_circle(Vector2(x + 22, y + 3), 2.0, Color(0.4, 1.0, 0.7, 0.8))
	for i in 5:
		var x := 200.0 + i * (w - 400.0) / 5.0
		var cable := PackedVector2Array([
			Vector2(x, -40), Vector2(x + 80, h * 0.3), Vector2(x - 80, h * 0.7),
			Vector2(x + 40, h + 40)])
		draw_polyline(cable, Color(accent.r, accent.g, accent.b, 0.06), 6.0)
		var cable2 := PackedVector2Array([
			Vector2(x + 20, -40), Vector2(x - 60, h * 0.35), Vector2(x + 90, h * 0.65),
			Vector2(x - 10, h + 40)])
		draw_polyline(cable2, Color(accent.r, accent.g, accent.b, 0.05), 4.0)


func _draw_kernel() -> void:
	var w := _size.x
	var h := _size.y
	var accent: Color = _theme.accent
	var center := Vector2(w * 0.5, h * 0.42)
	for i in 14:
		var angle := TAU * float(i) / 14.0
		var start := center + Vector2.from_angle(angle) * 120.0
		var end := center + Vector2.from_angle(angle) * maxf(w, h)
		draw_line(start, end, Color(accent.r, accent.g, accent.b, 0.055), 1.0)
	for i in 8:
		var y := 100.0 + i * (h - 200.0) / 8.0
		draw_line(Vector2(0, y), Vector2(w, y), Color(accent.r, accent.g, accent.b, 0.035), 1.0)
	for i in 7:
		var x := 120.0 + i * (w - 240.0) / 7.0
		var y := 160.0 + fmod(i * 271.0, h - 320.0)
		var shard := PackedVector2Array([
			Vector2(x, y), Vector2(x + 70, y - 40), Vector2(x + 130, y + 20),
			Vector2(x + 60, y + 80)])
		draw_colored_polygon(shard, Color(accent.r, accent.g, accent.b, 0.055))
		draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[0]]),
				Color(accent.r, accent.g, accent.b, 0.16), 1.0)
	for i in 6:
		var x := fmod(i * 431.0 + _time * 18.0, w)
		draw_line(Vector2(x, 0), Vector2(x + 2, h * 0.35), Color(accent.r, accent.g, accent.b, 0.05), 2.0)


func _draw_ambient() -> void:
	var accent: Color = _theme.accent
	if _decor == "datacenter":
		for i in 28:
			var x := fmod(i * 173.0 + 31.0, _size.x)
			var y := fmod(i * 97.0 + _time * 90.0, _size.y)
			draw_line(Vector2(x, y), Vector2(x, y + 18.0),
					Color(accent.r, accent.g, accent.b, 0.12), 1.0)
	elif _decor == "kernel":
		for i in 16:
			var x := fmod(i * 233.0 + _time * 60.0, _size.x)
			var y := fmod(i * 151.0 + _time * 40.0, _size.y)
			draw_rect(Rect2(x, y, 30.0 + fmod(i * 17.0, 80.0), 2.0),
					Color(accent.r, accent.g, accent.b, 0.10))
	else:
		for i in 24:
			var x := fmod(i * 197.0 + sin(_time * 0.2 + i) * 30.0, _size.x)
			var y := fmod(i * 113.0 + _time * 14.0, _size.y)
			draw_circle(Vector2(x, y), 1.2, Color(0.8, 0.9, 0.8, 0.10))
	if _room.type == "shop":
		_draw_shopkeeper()
	if _room.type == "boss" and _boss != null and not _boss._dead:
		var pulse := 0.03 + sin(_time * 2.0) * 0.015
		draw_rect(Rect2(Vector2.ZERO, _size), Color(1.0, 0.1, 0.2, pulse))


func _draw_shopkeeper() -> void:
	var x := _size.x * 0.5
	var y := _size.y - 250.0
	var accent: Color = _theme.accent
	draw_circle(Vector2(x, y), 90.0, Color(accent.r, accent.g, accent.b, 0.06))
	draw_circle(Vector2(x, y - 20), 34.0, Color(accent.r, accent.g, accent.b, 0.12))
	draw_rect(Rect2(x - 44, y + 18, 88, 80), Color(accent.r, accent.g, accent.b, 0.08))
	for i in 3:
		draw_line(Vector2(x - 60, y + 40 + i * 18), Vector2(x + 60, y + 40 + i * 18),
				Color(accent.r, accent.g, accent.b, 0.16), 1.0)
	draw_circle(Vector2(x - 12, y - 24), 3.0, Color(1, 0.4, 0.4, 0.9))
	draw_circle(Vector2(x + 12, y - 24), 3.0, Color(1, 0.4, 0.4, 0.9))


func _draw_exit() -> void:
	var accent: Color = _theme.accent
	var base := _exit
	draw_rect(Rect2(base - Vector2(42, 88), Vector2(84, 96)), Color(0.03, 0.04, 0.05, 0.85))
	draw_rect(Rect2(base - Vector2(42, 88), Vector2(84, 96)),
			Color(accent.r, accent.g, accent.b, 0.55), false, 2.0)
	if _portal_open:
		draw_circle(base - Vector2(0, 40), 30.0 + sin(_time * 4.0) * 4.0,
				Color(accent.r, accent.g, accent.b, 0.10))
	else:
		for i in 4:
			draw_line(base + Vector2(-30, -70 + i * 18), base + Vector2(30, -70 + i * 18),
					Color(0.5, 0.5, 0.55, 0.35), 2.0)
