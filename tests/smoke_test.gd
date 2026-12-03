extends Node
## Prueba automática del juego completo. Se ejecuta con:
## godot --headless --path . res://tests/smoke_test.tscn

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	_test_game_state()
	_test_shop_transactions()
	_test_bugs()
	_test_characters_and_weapons()
	_test_level_data()
	_test_room_generation()
	_test_player_assets()
	_test_scene_loading()
	_test_media_assets()
	_test_scripts()
	print("---------------------------------------------")
	print("PRUEBAS: %d comprobaciones, %d fallos" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("OK   ", label)
	else:
		_failures += 1
		print("FALLO ", label)


func _reset_state() -> void:
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.start_run()


func _test_game_state() -> void:
	_reset_state()
	_check(GameState.score == 0, "la partida inicia con puntaje 0")
	_check(GameState.hearts == 5 and GameState.max_hearts == 5, "la partida inicia con 5 corazones")
	_check(GameState.data_fragments == 0, "la partida inicia sin fragmentos")
	GameState.add_score(250)
	_check(GameState.score == 250, "add_score suma puntaje")
	GameState.add_score(-100)
	_check(GameState.score == 150, "el puntaje nunca queda negativo")
	GameState.add_data(2)
	_check(GameState.data_fragments == 2, "add_data suma fragmentos")
	GameState.damage_player(1)
	_check(GameState.hearts == 4, "damage_player descuenta un corazón")
	GameState.heal(1)
	_check(GameState.hearts == 5, "heal recupera un corazón")
	GameState.set_shield(true)
	GameState.damage_player(1)
	_check(GameState.hearts == 5 and not GameState.shield_ready, "el escudo absorbe un golpe")
	_check(GameState.bugs.is_empty(), "la partida inicia sin malware")
	_check(GameState.grant_bug(&"aimbot") == &"aimbot", "se absorbe un malware")
	_check(GameState.has_bug(&"aimbot"), "el malware queda activo")
	_reset_state()
	_check(GameState.bugs.is_empty(), "reiniciar la partida borra el malware")


func _test_shop_transactions() -> void:
	_reset_state()
	GameState.add_data(4)
	_check(GameState.can_buy(&"damage"), "con 4 fragmentos se puede comprar daño")
	_check(GameState.purchase(&"damage"), "la compra de daño se ejecuta")
	_check(GameState.damage_level == 1, "la mejora de daño sube a nivel 1")
	_check(GameState.data_fragments == 0, "la compra descuenta los fragmentos")
	_check(not GameState.purchase(&"firerate"), "sin fragmentos la compra se rechaza")
	GameState.add_data(20)
	_check(GameState.bullet_damage() >= 2, "el daño de bala refleja la mejora")
	var base_cd := GameState.fire_cooldown()
	_check(GameState.purchase(&"firerate"), "la compra de cadencia se ejecuta")
	_check(GameState.fire_cooldown() < base_cd, "la cadencia mejora al comprar overclock")
	GameState.damage_player(1)
	_check(GameState.purchase(&"life"), "la compra de vida se ejecuta")
	_check(GameState.hearts == 5, "la compra de vida cura un corazón")


func _test_bugs() -> void:
	_reset_state()
	for id: StringName in GameState.BUGS.keys():
		_check(GameState.BUGS[id].has("name"), "el bug %s tiene nombre" % id)
	_check(GameState.BUGS.size() >= 10, "hay al menos 10 bugs")
	GameState.grant_bug(&"pierce")
	_check(GameState.bullet_pierce() >= 1, "inyección SQL añade perforación")
	GameState.grant_bug(&"shield")
	GameState.set_shield(true)
	_check(GameState.shield_ready, "sandbox activa el escudo")


func _test_characters_and_weapons() -> void:
	_check(GameState.CHARACTERS.size() == 6, "hay 6 personajes")
	_check(GameState.WEAPONS.size() == 4, "hay 4 armas")
	for id: StringName in GameState.CHARACTERS.keys():
		var c: Dictionary = GameState.CHARACTERS[id]
		_check(int(c.hearts) >= 2, "el personaje %s tiene al menos 2 corazones" % id)
	for id: StringName in GameState.WEAPONS.keys():
		var w: Dictionary = GameState.WEAPONS[id]
		_check(float(w.cooldown) > 0.0 and int(w.damage) > 0, "el arma %s hace daño" % id)


func _test_level_data() -> void:
	var worlds := LevelData.worlds()
	_check(worlds.size() == 4, "el juego contiene 4 mundos")
	for i in worlds.size():
		var world: Dictionary = worlds[i]
		_check(world.rooms.size() == LevelData.MAIN_ROOMS + 1, "mundo %d: 9 salas + secreta" % (i + 1))
		var tipos := {}
		for j in world.rooms.size():
			var room: Dictionary = world.rooms[j]
			tipos[room.type] = true
			var view := Rect2(Vector2.ZERO, room.size)
			_check(room.size.x >= 1400.0 and room.size.y >= 900.0,
					"mundo %d sala %d: tamaño de sala válido" % [i + 1, j + 1])
			_check(view.has_point(room.size * 0.5), "mundo %d sala %d: dentro del mapa" % [i + 1, j + 1])
		for tipo in ["combat", "treasure", "shop", "secret", "boss"]:
			_check(tipos.has(tipo), "mundo %d: contiene sala tipo %s" % [i + 1, tipo])
		_check(world.has("boss_kind") and not String(world.boss_kind).is_empty(),
				"mundo %d: define jefe" % (i + 1))


func _test_room_generation() -> void:
	for i in LevelData.worlds().size():
		var world := LevelData.world(i)
		for j in world.rooms.size():
			var room: Dictionary = world.rooms[j]
			var gen := RoomGen.build(room, world)
			var view := Rect2(Vector2.ZERO, room.size)
			_check(view.has_point(gen.spawn), "mundo %d sala %d: spawn dentro" % [i + 1, j + 1])
			_check(view.has_point(gen.exit), "mundo %d sala %d: salida dentro" % [i + 1, j + 1])
			_check(gen.platforms.size() >= 5, "mundo %d sala %d: plataformas suficientes" % [i + 1, j + 1])
			if String(room.type) == "combat":
				_check(gen.enemies.size() == int(room.budget),
						"mundo %d sala %d: presupuesto de enemigos exacto" % [i + 1, j + 1])
			if String(room.type) == "boss":
				_check(gen.has("boss_pos"), "mundo %d: posición del jefe" % (i + 1))
			if bool(room.secret):
				_check(gen.has_crack, "mundo %d: grieta secreta generada" % (i + 1))


func _test_player_assets() -> void:
	GameState.profile.character = "programador"
	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var player: Player = player_scene.instantiate()
	var sprite: AnimatedSprite2D = player.get_node("Sprite")
	var names: PackedStringArray = sprite.sprite_frames.get_animation_names()
	for animation in [&"idle", &"run", &"jump", &"death", &"shoot", &"dash",
			&"wall_slide", &"wall_jump", &"run_shoot", &"crouch_idle", &"shoot_crouch_diag"]:
		_check(names.has(animation), "el jugador tiene la animación %s" % animation)
	_check(player.has_node("Camera2D"), "el jugador tiene cámara")
	player.free()
	for char_id in ["sysadmin", "daemon", "null", "root", "glitch"]:
		var path := "res://art/player_clean/%s_frames.tres" % char_id
		_check(ResourceLoader.exists(path), "existe el sprite del personaje %s" % char_id)
		var frames = load(path)
		_check(frames != null and frames.has_animation(&"run"),
				"el sprite de %s tiene animación run" % char_id)


func _test_scene_loading() -> void:
	for path in [
		"res://scenes/game/bullet.tscn",
		"res://scenes/game/enemy.tscn",
		"res://scenes/game/boss.tscn",
		"res://scenes/game/pickup.tscn",
		"res://scenes/game/portal.tscn",
		"res://scenes/game/hazard.tscn",
		"res://scenes/game/moving_platform.tscn",
		"res://scenes/game/breakable.tscn",
		"res://scenes/game/shop_item.tscn",
		"res://scenes/game/pedestal.tscn",
		"res://scenes/game/prologue.tscn",
		"res://scenes/game/arena.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/end_screen.tscn",
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/intro.tscn",
		"res://scenes/ui/cutscene.tscn",
		"res://scenes/ui/dialogue_box.tscn",
	]:
		_check(ResourceLoader.exists(path), "existe la escena %s" % path)


func _test_scripts() -> void:
	var scripts := []
	for folder in ["res://scripts/autoload", "res://scripts/game", "res://scripts/player", "res://scripts/ui"]:
		var dir := DirAccess.open(folder)
		if dir == null:
			continue
		for file in dir.get_files():
			if file.ends_with(".gd"):
				scripts.append(folder + "/" + file)
	for path in scripts:
		var script = load(path)
		_check(script != null, "el script %s carga sin errores" % path)


func _test_media_assets() -> void:
	for name in ["intro", "city", "world2", "world3", "ending_good", "ending_secret"]:
		_check(ResourceLoader.exists("res://art/cinematics/%s.ogv" % name),
				"existe la cinemática %s.ogv" % name)
	for name in ["menu", "world1", "world2", "world3", "boss"]:
		_check(ResourceLoader.exists("res://audio/music/%s.ogg" % name),
				"existe la música %s.ogg" % name)
	for path in ["res://art/bg/office.png", "res://art/bg/datacenter.png",
			"res://art/bg/kernel.png", "res://art/bg/menu.png"]:
		_check(ResourceLoader.exists(path), "existe el fondo %s" % path)
