extends Node
## Estado de la partida y del perfil persistente.
## La partida se reinicia al morir (roguelite); el perfil guarda datos
## residuales, personajes, armas y finales desbloqueados.

signal score_changed(value: int)
signal hearts_changed(value: int, maximum: int)
signal data_changed(value: int)
signal upgrades_changed()
signal bugs_changed()
signal shield_changed(ready: bool)
signal room_changed()

const START_LIVES := 3
const START_HEARTS := 5
const MAX_HEARTS := 10
const SAVE_PATH := "user://system_crash.cfg"
const MAX_DAMAGE_LEVEL := 4
const MAX_FIRE_LEVEL := 4
const REGEN_INTERVAL := 8.0

const CHARACTERS := {
	&"programador": {
		"name": "PROGRAMADOR",
		"tag": "build estable",
		"desc": "Equilibrado. 5 de integridad y dash estándar.",
		"hearts": 5,
		"speed": 1.0,
		"damage": 1.0,
		"dash": 1.0,
		"jumps": 1,
		"unlock": 0,
		"accent": Color(0.35, 0.85, 0.55),
	},
	&"sysadmin": {
		"name": "SYSADMIN",
		"tag": "modo paranoico",
		"desc": "7 de integridad, más lenta, dispara igual de fuerte.",
		"hearts": 7,
		"speed": 0.88,
		"damage": 1.0,
		"dash": 1.15,
		"jumps": 1,
		"unlock": 35,
		"accent": Color(0.25, 0.82, 0.92),
	},
	&"daemon": {
		"name": "DAEMON",
		"tag": "proceso en segundo plano",
		"desc": "4 de integridad, muy rápida, doble salto extra y dash corto.",
		"hearts": 4,
		"speed": 1.16,
		"damage": 1.0,
		"dash": 0.55,
		"jumps": 2,
		"unlock": 70,
		"accent": Color(1.0, 0.32, 0.48),
	},
	&"null": {
		"name": "NULL",
		"tag": "referencia inválida",
		"desc": "4 de integridad, +50% de daño, cadencia normal. Riesgo alto.",
		"hearts": 4,
		"speed": 1.04,
		"damage": 1.5,
		"dash": 0.95,
		"jumps": 1,
		"unlock": 110,
		"accent": Color(0.92, 0.94, 0.98),
	},
	&"root": {
		"name": "ROOT",
		"tag": "privilegios totales",
		"desc": "6 de integridad, +25% de daño, dash estable. Supervisor de sistemas.",
		"hearts": 6,
		"speed": 1.0,
		"damage": 1.25,
		"dash": 1.0,
		"jumps": 1,
		"unlock": 150,
		"accent": Color(1.0, 0.78, 0.30),
	},
	&"glitch": {
		"name": "GLITCH",
		"tag": "fallo de render",
		"desc": "4 de integridad, +75% de daño, dash casi instantáneo y triple salto.",
		"hearts": 4,
		"speed": 1.25,
		"damage": 1.75,
		"dash": 0.40,
		"jumps": 2,
		"unlock": 220,
		"accent": Color(1.0, 0.25, 0.72),
	},
}

const WEAPONS := {
	&"teclado": {
		"name": "TECLADO HOLOGRÁFICO",
		"tag": "arma inicial",
		"desc": "Un proyectil preciso. Cadencia media.",
		"pellets": 1,
		"spread": 0.0,
		"cooldown": 0.17,
		"damage": 1,
		"speed": 1950.0,
		"recoil": 55.0,
		"range": 1200.0,
		"min_damage": 0.45,
		"pierce": 0,
		"unlock": 0,
		"color": Color(0.25, 0.82, 0.92),
	},
	&"escopeta": {
		"name": "ESCOPETA DE DATOS",
		"tag": "dispersión",
		"desc": "5 perdigones en abanico. Brutal de cerca.",
		"pellets": 5,
		"spread": 0.20,
		"cooldown": 0.46,
		"damage": 1,
		"speed": 1650.0,
		"recoil": 180.0,
		"range": 850.0,
		"min_damage": 0.25,
		"pierce": 0,
		"unlock": 40,
		"color": Color(1.0, 0.62, 0.25),
	},
	&"smg": {
		"name": "GUSANO SMG",
		"tag": "cadencia",
		"desc": "Ráfaga rápida con dispersión mínima.",
		"pellets": 1,
		"spread": 0.055,
		"cooldown": 0.07,
		"damage": 1,
		"speed": 2250.0,
		"recoil": 38.0,
		"range": 1400.0,
		"min_damage": 0.60,
		"pierce": 0,
		"unlock": 60,
		"color": Color(0.72, 1.0, 0.35),
	},
	&"railgun": {
		"name": "RAILGUN KERNEL",
		"tag": "perforación",
		"desc": "Disparo lento que atraviesa varios enemigos.",
		"pellets": 1,
		"spread": 0.0,
		"cooldown": 0.68,
		"damage": 4,
		"speed": 3200.0,
		"recoil": 240.0,
		"range": 2800.0,
		"min_damage": 0.70,
		"pierce": 3,
		"unlock": 95,
		"color": Color(1.0, 0.32, 0.58),
	},
}

const BUGS := {
	&"aimbot": {"name": "AIMBOT.EXE", "desc": "Los proyectiles rastrean enemigos", "icon": Color(0.35, 0.85, 0.55)},
	&"ping": {"name": "PING ALTO", "desc": "El dash atraviesa paredes delgadas", "icon": Color(0.25, 0.82, 0.92)},
	&"leak": {"name": "MEMORY LEAK", "desc": "Deja un rastro tóxico que daña", "icon": Color(0.72, 1.0, 0.35)},
	&"texture": {"name": "TEXTURA FALTANTE", "desc": "Gana i-frames periódicos", "icon": Color(1.0, 0.62, 0.85)},
	&"threads": {"name": "MULTI-THREADING", "desc": "+2 proyectiles en abanico", "icon": Color(1.0, 0.82, 0.35)},
	&"overflow": {"name": "STACK OVERFLOW", "desc": "Los impactos explotan en área", "icon": Color(1.0, 0.42, 0.28)},
	&"pierce": {"name": "INYECCIÓN SQL", "desc": "Los proyectiles atraviesan un enemigo extra", "icon": Color(0.62, 0.55, 1.0)},
	&"vampire": {"name": "DRENAJE DE DATOS", "desc": "Cada 10 bajas recupera 1 corazón", "icon": Color(1.0, 0.28, 0.42)},
	&"shield": {"name": "SANDBOX", "desc": "Absorbe un golpe por sala", "icon": Color(0.55, 0.85, 1.0)},
	&"magnet": {"name": "IMÁN DE CACHÉ", "desc": "Atrae fragmentos cercanos", "icon": Color(1.0, 0.78, 0.30)},
}

const DIFFICULTIES := [
	{"name": "NORMAL", "tag": "amenaza estándar", "speed": 1.0, "lead": 0.05, "extra_bosses": 0, "threat": 0},
	{"name": "DIFÍCIL", "tag": "enemigos que anticipan", "speed": 1.15, "lead": 0.28, "extra_bosses": 1, "threat": 1},
	{"name": "PESADILLA", "tag": "tres jefes por sector", "speed": 1.30, "lead": 0.48, "extra_bosses": 2, "threat": 2},
]

const UPGRADES := {
	&"damage": {
		"name": "MEMORIA RAM",
		"desc": "+1 de daño por proyectil",
		"cost": 4,
		"max": MAX_DAMAGE_LEVEL,
	},
	&"firerate": {
		"name": "OVERCLOCK",
		"desc": "18% más cadencia de disparo",
		"cost": 3,
		"max": MAX_FIRE_LEVEL,
	},
	&"life": {
		"name": "PARCHE VITAL",
		"desc": "Cura 1 corazón",
		"cost": 3,
		"max": MAX_HEARTS,
	},
}

const DEFAULT_PROFILE := {
	"residual": 0,
	"characters": ["programador"],
	"weapons": ["teclado"],
	"character": "programador",
	"weapon": "teclado",
	"best_score": 0,
	"best_world": 0,
	"runs": 0,
	"kills": 0,
	"secrets": 0,
	"rooms": 0,
	"endings": [],
	"bugs_seen": [],
	"prologue_seen": false,
	"difficulty": 0,
	"rented_character": "",
	"rented_weapon": "",
}

var score: int = 0
var hearts: int = START_HEARTS
var max_hearts: int = START_HEARTS
var difficulty_setting: int = 0
var run_character: StringName = &""
var run_weapon: StringName = &""
var last_run_character: StringName = &""
var last_run_weapon: StringName = &""
var data_fragments: int = 0
var level_index: int = 0
var room_index: int = 0
var damage_level: int = 0
var fire_level: int = 0
var victory: bool = false
var high_score: int = 0
var bugs: Array[StringName] = []
var kills: int = 0
var rooms_cleared: int = 0
var secrets_found: int = 0
var run_time: float = 0.0
var _regen_timer: float = 0.0
var shield_ready: bool = false
var in_secret: bool = false
var secret_return: int = 0
var run_active: bool = false
var prologue_mode: bool = false
var last_reward: int = 0
var cutscene_video: String = ""
var cutscene_next: String = ""
var secret_done: Dictionary = {}
var profile: Dictionary = DEFAULT_PROFILE.duplicate(true)

var lives: int:
	get:
		return hearts
	set(value):
		hearts = value
		hearts_changed.emit(hearts, max_hearts)


func _ready() -> void:
	_load_profile()
	_apply_profile_choices()


func _process(delta: float) -> void:
	if run_active and not get_tree().paused:
		run_time += delta
		if hearts > 0 and hearts < max_hearts:
			_regen_timer += delta
			if _regen_timer >= REGEN_INTERVAL:
				_regen_timer = 0.0
				heal(1)
		else:
			_regen_timer = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_profile()


func character_id() -> StringName:
	var id: StringName = run_character if run_active and run_character != &"" else StringName(profile.get("character", "programador"))
	if not CHARACTERS.has(id):
		id = &"programador"
	return id


func weapon_id() -> StringName:
	var id: StringName = run_weapon if run_active and run_weapon != &"" else StringName(profile.get("weapon", "teclado"))
	if not WEAPONS.has(id):
		id = &"teclado"
	return id


func character() -> Dictionary:
	return CHARACTERS[character_id()]


func weapon() -> Dictionary:
	return WEAPONS[weapon_id()]


func start_run() -> void:
	run_character = StringName(profile.get("character", "programador"))
	run_weapon = StringName(profile.get("weapon", "teclado"))
	if not CHARACTERS.has(run_character):
		run_character = &"programador"
	if not WEAPONS.has(run_weapon):
		run_weapon = &"teclado"
	run_active = true
	difficulty_setting = clampi(int(profile.get("difficulty", 0)), 0, DIFFICULTIES.size() - 1)
	var c := character()
	max_hearts = int(c.hearts)
	hearts = max_hearts
	score = 0
	data_fragments = 0
	level_index = 0
	room_index = 0
	damage_level = 0
	fire_level = 0
	victory = false
	bugs.clear()
	kills = 0
	rooms_cleared = 0
	secrets_found = 0
	run_time = 0.0
	shield_ready = false
	in_secret = false
	secret_return = 0
	secret_done.clear()
	last_reward = 0
	_regen_timer = 0.0
	prologue_mode = false
	score_changed.emit(score)
	hearts_changed.emit(hearts, max_hearts)
	data_changed.emit(data_fragments)
	upgrades_changed.emit()
	bugs_changed.emit()
	shield_changed.emit(shield_ready)
	room_changed.emit()


func add_score(amount: int) -> void:
	score = maxi(score + amount, 0)
	score_changed.emit(score)


func add_data(amount: int) -> void:
	data_fragments = maxi(data_fragments + amount, 0)
	data_changed.emit(data_fragments)


func add_residual(amount: int) -> void:
	profile.residual = maxi(int(profile.get("residual", 0)) + amount, 0)
	save_profile()


func damage_player(amount: int = 1) -> bool:
	_regen_timer = 0.0
	if shield_ready:
		shield_ready = false
		shield_changed.emit(false)
		return false
	hearts = maxi(hearts - amount, 0)
	hearts_changed.emit(hearts, max_hearts)
	return hearts <= 0


func lose_life() -> int:
	damage_player(1)
	return hearts


func heal(amount: int = 1) -> void:
	var antes := hearts
	hearts = mini(hearts + amount, max_hearts)
	if hearts != antes:
		hearts_changed.emit(hearts, max_hearts)


func add_max_heart(amount: int = 1) -> void:
	max_hearts = mini(max_hearts + amount, MAX_HEARTS)
	hearts = mini(hearts + amount, max_hearts)
	hearts_changed.emit(hearts, max_hearts)


func set_shield(ready: bool) -> void:
	shield_ready = ready
	shield_changed.emit(ready)


func register_kill() -> void:
	kills += 1
	if has_bug(&"vampire") and kills % 10 == 0:
		heal(1)


func register_room_clear() -> void:
	rooms_cleared += 1
	if has_bug(&"shield"):
		set_shield(true)


func difficulty() -> int:
	return level_index


func difficulty_info() -> Dictionary:
	return DIFFICULTIES[clampi(difficulty_setting, 0, DIFFICULTIES.size() - 1)]


func difficulty_name() -> String:
	return String(difficulty_info().name)


func cycle_difficulty() -> void:
	difficulty_setting = (difficulty_setting + 1) % DIFFICULTIES.size()
	profile.difficulty = difficulty_setting
	save_profile()


func enemy_speed_mult() -> float:
	return float(difficulty_info().speed)


func enemy_lead() -> float:
	return clampf(float(difficulty_info().lead) + threat_level() * 0.012, 0.0, 0.75)


func extra_bosses() -> int:
	return int(difficulty_info().extra_bosses)


func last_character_name() -> String:
	var id: StringName = last_run_character if last_run_character != &"" else character_id()
	return String(CHARACTERS.get(id, CHARACTERS[&"programador"]).name)


func last_weapon_name() -> String:
	var id: StringName = last_run_weapon if last_run_weapon != &"" else weapon_id()
	return String(WEAPONS.get(id, WEAPONS[&"teclado"]).name)


func power_level() -> int:
	var power := damage_level * 2 + fire_level * 2 + bugs.size() * 2
	power += int(round((float(character().damage) - 1.0) * 3.0))
	power += maxi(max_hearts - START_HEARTS, 0)
	match weapon_id():
		&"escopeta", &"smg":
			power += 1
		&"railgun":
			power += 2
	return power


func threat_level() -> int:
	var difficulty_bonus := int(difficulty_info().threat) * 2
	return clampi(1 + level_index + int(floor(power_level() / 2.0)) + difficulty_bonus, 1, 18)


func bullet_damage() -> int:
	var w := weapon()
	var c := character()
	var base: float = float(w.damage) + float(damage_level)
	base *= float(c.damage)
	return maxi(int(round(base)), 1)


func fire_cooldown() -> float:
	var w := weapon()
	return float(w.cooldown) * 0.88 * pow(0.82, fire_level)


func bullet_pierce() -> int:
	var w := weapon()
	return int(w.pierce) + (1 if has_bug(&"pierce") else 0)


func upgrade_level(kind: StringName) -> int:
	match kind:
		&"damage":
			return damage_level
		&"firerate":
			return fire_level
		&"life":
			return hearts
	return 0


func can_buy(kind: StringName) -> bool:
	var info: Dictionary = UPGRADES.get(kind, {})
	if info.is_empty():
		return false
	if kind == &"life":
		return hearts < max_hearts and data_fragments >= info.cost
	return upgrade_level(kind) < info.max and data_fragments >= info.cost


func purchase(kind: StringName) -> bool:
	if not can_buy(kind):
		return false
	var info: Dictionary = UPGRADES[kind]
	data_fragments -= info.cost
	match kind:
		&"damage":
			damage_level += 1
		&"firerate":
			fire_level += 1
		&"life":
			heal(1)
	data_changed.emit(data_fragments)
	upgrades_changed.emit()
	return true


func has_bug(id: StringName) -> bool:
	return bugs.has(id)


func grant_bug(id: StringName = &"") -> StringName:
	var libres: Array = []
	for clave: StringName in BUGS.keys():
		if not bugs.has(clave):
			libres.append(clave)
	if libres.is_empty():
		heal(1)
		return &""
	var elegido: StringName = id
	if elegido == &"" or bugs.has(elegido) or not BUGS.has(elegido):
		elegido = libres[randi() % libres.size()]
	bugs.append(elegido)
	var vistos: Array = profile.get("bugs_seen", []) if profile.get("bugs_seen", []) is Array else []
	if not vistos.has(String(elegido)):
		vistos.append(String(elegido))
		profile.bugs_seen = vistos
		save_profile()
	bugs_changed.emit()
	return elegido


func world() -> Dictionary:
	return LevelData.world(level_index)


func current_room() -> Dictionary:
	return LevelData.room(level_index, room_index)


func is_secret_room() -> bool:
	return room_index >= LevelData.MAIN_ROOMS


func next_room() -> void:
	if is_secret_room():
		room_index = secret_return
		in_secret = false
	else:
		room_index += 1
	room_changed.emit()


func enter_secret(return_to: int) -> void:
	in_secret = true
	secret_return = return_to
	secret_done[level_index] = true
	room_index = LevelData.MAIN_ROOMS
	secrets_found += 1
	profile.secrets = int(profile.get("secrets", 0)) + 1
	save_profile()
	room_changed.emit()


func advance_world() -> void:
	level_index = mini(level_index + 1, LevelData.worlds().size() - 1)
	room_index = 0
	in_secret = false
	room_changed.emit()


func profile_ending(id: String) -> void:
	var endings: Array = profile.get("endings", []) if profile.get("endings", []) is Array else []
	if not endings.has(id):
		endings.append(id)
		profile.endings = endings
		save_profile()


func finish_run(won: bool) -> int:
	victory = won
	last_run_character = run_character
	last_run_weapon = run_weapon
	run_active = false
	var chars: Array = profile.get("characters", []) if profile.get("characters", []) is Array else []
	var arms: Array = profile.get("weapons", []) if profile.get("weapons", []) is Array else []
	if run_character != &"" and not chars.has(String(run_character)):
		profile.character = "programador"
	if run_weapon != &"" and not arms.has(String(run_weapon)):
		profile.weapon = "teclado"
	profile.rented_character = ""
	profile.rented_weapon = ""
	var bonus := int(score / 80.0) + int(kills / 12.0) + secrets_found * 8
	if won:
		bonus += 45
	bonus = maxi(bonus, 5)
	last_reward = bonus
	profile.residual = int(profile.get("residual", 0)) + bonus
	profile.runs = int(profile.get("runs", 0)) + 1
	profile.kills = int(profile.get("kills", 0)) + kills
	profile.rooms = int(profile.get("rooms", 0)) + rooms_cleared
	profile.best_score = maxi(int(profile.get("best_score", 0)), score)
	profile.best_world = maxi(int(profile.get("best_world", 0)), level_index + 1)
	if won:
		profile_ending("good" if bugs.size() < 6 else "secret")
	save_profile()
	run_character = &""
	run_weapon = &""
	high_score = int(profile.best_score)
	return bonus


func unlock_character(id: StringName) -> bool:
	if not CHARACTERS.has(id):
		return false
	var chars: Array = profile.get("characters", []) if profile.get("characters", []) is Array else []
	if chars.has(String(id)):
		profile.character = String(id)
		save_profile()
		return true
	var cost := int(CHARACTERS[id].unlock)
	if int(profile.residual) < cost:
		return false
	profile.residual = int(profile.residual) - cost
	profile.character = String(id)
	profile.rented_character = String(id)
	save_profile()
	return true


func unlock_weapon(id: StringName) -> bool:
	if not WEAPONS.has(id):
		return false
	var arms: Array = profile.get("weapons", []) if profile.get("weapons", []) is Array else []
	if arms.has(String(id)):
		profile.weapon = String(id)
		save_profile()
		return true
	var cost := int(WEAPONS[id].unlock)
	if int(profile.residual) < cost:
		return false
	profile.residual = int(profile.residual) - cost
	profile.weapon = String(id)
	profile.rented_weapon = String(id)
	save_profile()
	return true


func is_character_unlocked(id: StringName) -> bool:
	var chars = profile.get("characters", [])
	if chars is Array and chars.has(String(id)):
		return true
	return String(profile.get("rented_character", "")) == String(id)


func is_weapon_unlocked(id: StringName) -> bool:
	var arms = profile.get("weapons", [])
	if arms is Array and arms.has(String(id)):
		return true
	return String(profile.get("rented_weapon", "")) == String(id)


func select_character(id: StringName) -> void:
	if is_character_unlocked(id):
		profile.character = String(id)
		save_profile()


func select_weapon(id: StringName) -> void:
	if is_weapon_unlocked(id):
		profile.weapon = String(id)
		save_profile()


func save_profile() -> void:
	var config := ConfigFile.new()
	for key in profile:
		config.set_value("profile", key, profile[key])
	config.save(SAVE_PATH)
	high_score = int(profile.get("best_score", 0))


func _load_profile() -> void:
	profile = DEFAULT_PROFILE.duplicate(true)
	profile.characters = ["programador"]
	profile.weapons = ["teclado"]
	profile.endings = []
	profile.bugs_seen = []
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	for key in DEFAULT_PROFILE:
		var value = config.get_value("profile", key, profile.get(key))
		if value is Array:
			profile[key] = Array(value)
		else:
			profile[key] = value
	var chars: Array = profile.get("characters", []) if profile.get("characters", []) is Array else []
	if not chars.has("programador"):
		chars.append("programador")
		profile.characters = chars
	var arms: Array = profile.get("weapons", []) if profile.get("weapons", []) is Array else []
	if not arms.has("teclado"):
		arms.append("teclado")
		profile.weapons = arms
	difficulty_setting = clampi(int(profile.get("difficulty", 0)), 0, DIFFICULTIES.size() - 1)
	high_score = int(profile.get("best_score", 0))


func _apply_profile_choices() -> void:
	if not is_character_unlocked(character_id()):
		profile.character = "programador"
	if not is_weapon_unlocked(weapon_id()):
		profile.weapon = "teclado"


func save_record() -> void:
	save_profile()
