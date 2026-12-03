class_name LevelData
extends RefCounted
## Datos de los tres mundos. Cada mundo tiene ocho salas principales y una
## sala secreta. La geometría se genera de forma determinista en RoomGen.

const MAIN_ROOMS := 9
const SECRET_ROOM := 9

static var _cache: Array = []


static func worlds() -> Array:
	if _cache.is_empty():
		_cache = _build_worlds()
	return _cache


static func world(index: int) -> Dictionary:
	var all := worlds()
	return all[clampi(index, 0, all.size() - 1)]


static func room(world_index: int, room_index: int) -> Dictionary:
	var w := world(world_index)
	var rooms: Array = w.rooms
	return rooms[clampi(room_index, 0, rooms.size() - 1)]


static func room_count(world_index: int) -> int:
	return int(world(world_index).rooms.size())


static func is_boss_room(world_index: int, room_index: int) -> bool:
	return String(room(world_index, room_index).type) == "boss"


static func _room(index: int, name: String, type: String, archetype: String,
		size: Vector2, seed: int, budget: int = 0, kinds: Array = [],
		hazards: int = 0, secret: bool = false, hint: String = "",
		zoom: float = 0.9, waves: int = 1) -> Dictionary:
	return {
		"index": index,
		"name": name,
		"type": type,
		"archetype": archetype,
		"size": size,
		"seed": seed,
		"budget": budget,
		"kinds": kinds,
		"hazards": hazards,
		"secret": secret,
		"hint": hint,
		"zoom": zoom,
		"waves": waves,
	}


static func _build_worlds() -> Array:
	return [
		{
			"id": 1,
			"name": "MUNDO 1 · COMPILANDO",
			"subtitle": "La oficina corrompida",
			"hint": "El Administrador de Tareas te espera en el último piso.",
			"decor": "office",
			"bg": "office",
			"platform_style": 1,
			"intro_video": "intro",
			"music": "world1",
			"boss_kind": "task_manager",
			"boss_name": "EL ADMINISTRADOR DE TAREAS",
			"theme": {
				"bg": Color(0.045, 0.062, 0.070),
				"grid": Color(0.08, 0.13, 0.14),
				"platform": Color(0.13, 0.18, 0.19),
				"accent": Color(0.35, 0.85, 0.55),
				"glitch": Color(0.35, 0.85, 0.55, 0.08),
				"hazard": Color(0.45, 0.85, 0.35),
			},
			"rooms": [
				_room(0, "RECEPCIÓN · PISO 0", "combat", "hall", Vector2(2400, 1500), 101,
						6, ["virus", "centinela"], 1,
						false, "Los monitores aún muestran tu nombre de usuario.", 0.95),
				_room(1, "HUECO DEL ASCENSOR", "combat", "hall", Vector2(2800, 1500), 102,
						8, ["virus", "charger"], 2,
						false, "El ascensor cayó. Usa las paredes y sube por el hueco.", 0.82),
				_room(2, "ARCHIVO DE PARCHES", "treasure", "vault", Vector2(1500, 950), 103,
						0, [], 0,
						false, "Un pedestal con un parche sin firmar. Tócalo.", 1.0),
				_room(3, "MERCADO DE DATOS", "shop", "vault", Vector2(1500, 950), 104,
						0, [], 0,
						false, "El mercader acepta fragmentos. Pulsa E junto a un módulo.", 1.0),
				_room(4, "SALA DE IMPRESIÓN", "combat", "pit", Vector2(2600, 1700), 105,
						8, ["virus", "centinela", "splitter"], 3,
						false, "El suelo escupe ácido. No te quedes quieto.", 0.9),
				_room(5, "NODO DE SERVIDORES", "combat", "hall", Vector2(2600, 1500), 106,
						9, ["virus", "charger", "sniper"], 2,
						true, "Una pared agrietada esconde una sala que la IA borró.", 0.85),
				_room(6, "AZOTEA CORRUPTA", "combat", "hall", Vector2(2600, 1500), 107,
						10, ["virus", "centinela", "charger"], 3,
						false, "El cielo es una textura repetida. La salida está arriba.", 0.9, 2),
				_room(7, "SALA DE JUNTAS", "combat", "hall", Vector2(2600, 1500), 110,
						12, ["virus", "centinela", "charger", "splitter"], 4,
						false, "La última reunión de la oficina nunca terminó.", 0.82, 2),
				_room(8, "DESPACHO DEL ADMINISTRADOR", "boss", "boss", Vector2(1500, 900), 108,
						0, [], 2,
						false, "El Administrador de Tareas quiere cerrar tu proceso.", 0.95),
				_room(SECRET_ROOM, "HABITACIÓN CERO", "secret", "vault", Vector2(1600, 1000), 109,
						0, [], 0,
						false, "Un altar de datos que la IA no pudo indexar.", 1.0),
			],
		},
		{
			"id": 2,
			"name": "MUNDO 2 · CIUDAD EN CORTOCIRCUITO",
			"subtitle": "La calle ya no te pertenece",
			"hint": "La IA indexa la ciudad. Los drones no son robots: son órdenes con hélices.",
			"decor": "city",
			"bg": "city",
			"platform_style": 2,
			"intro_video": "city",
			"music": "world2",
			"boss_kind": "swarm",
			"boss_name": "EL ENJAMBRE",
			"theme": {
				"bg": Color(0.025, 0.035, 0.075),
				"grid": Color(0.12, 0.08, 0.20),
				"platform": Color(0.10, 0.12, 0.20),
				"accent": Color(1.0, 0.55, 0.25),
				"glitch": Color(1.0, 0.30, 0.58, 0.10),
				"hazard": Color(0.35, 0.75, 1.0),
			},
			"rooms": [
				_room(0, "AVENIDA · DISTRITO 9", "combat", "hall", Vector2(3000, 1500), 401,
						8, ["virus", "drone", "centinela"], 2,
						false, "La ciudad sigue encendida. Las farolas parpadean en binario.", 0.92),
				_room(1, "PLAZA DE LA SEÑAL", "combat", "hall", Vector2(2800, 1500), 402,
						9, ["drone", "orbiter", "charger"], 2,
						false, "Una pantalla gigante transmite tu expediente. No salió bien.", 0.92),
				_room(2, "CACHÉ DE BARRIO", "treasure", "vault", Vector2(1500, 950), 403,
						0, [], 0,
						false, "Un paquete sin remitente. La IA no lo indexó.", 1.0),
				_room(3, "MERCADO DE ANTENAS", "shop", "vault", Vector2(1500, 950), 404,
						0, [], 0,
						false, "El mercader vende señal. Tú pagas con datos.", 1.0),
				_room(4, "ESTACIÓN FANTASMA", "combat", "pit", Vector2(2800, 1600), 405,
						9, ["drone", "splitter", "centinela"], 3,
						false, "Los trenes pasan sin conductor. Los andenes respiran.", 0.9),
				_room(5, "AZOTEA DEL DISTRITO", "combat", "hall", Vector2(2800, 1500), 406,
						10, ["drone", "sniper", "centinela"], 3,
						true, "Una antena piratea el cielo. La grieta está detrás.", 0.9),
				_room(6, "NODO DE TRÁFICO URBANO", "combat", "hall", Vector2(3000, 1500), 407,
						11, ["drone", "centinela", "charger", "orbiter"], 3,
						false, "Todos los semáforos están en rojo. Todos apuntan a ti.", 0.9),
				_room(7, "BULEVAR DE DRONES", "combat", "hall", Vector2(3000, 1500), 408,
						12, ["drone", "drone", "orbiter", "splitter"], 4,
						false, "El enjambre patrulla la avenida. No son robots: son procesos.", 0.9, 2),
				_room(8, "PLAZA DEL ENJAMBRE", "boss", "boss", Vector2(1600, 950), 409,
						0, [], 3,
						false, "La IA no necesita un cuerpo. Tiene una ciudad entera.", 0.95),
				_room(SECRET_ROOM, "SALA DE LA SEÑAL", "secret", "vault", Vector2(1600, 1000), 410,
						0, [], 0,
						false, "Una habitación donde la IA guarda su voz original.", 1.0),
			],
		},
		{
			"id": 3,
			"name": "MUNDO 3 · DATA CENTER",
			"subtitle": "La inmersión en la red",
			"hint": "El Firewall bloquea el núcleo. Baja por los servidores.",
			"decor": "datacenter",
			"bg": "datacenter",
			"platform_style": 2,
			"intro_video": "world2",
			"music": "world3",
			"boss_kind": "firewall",
			"boss_name": "EL FIREWALL",
			"theme": {
				"bg": Color(0.030, 0.055, 0.080),
				"grid": Color(0.06, 0.13, 0.18),
				"platform": Color(0.09, 0.16, 0.21),
				"accent": Color(0.25, 0.82, 0.92),
				"glitch": Color(0.25, 0.82, 0.92, 0.08),
				"hazard": Color(0.20, 0.75, 0.95),
			},
			"rooms": [
				_room(0, "ENTRADA DE REFRIGERANTE", "combat", "hall", Vector2(2600, 1600), 201,
						7, ["virus", "centinela", "orbiter"], 2,
						false, "El aire huele a cobre quemado. Algo respira dentro de los racks.", 0.95),
				_room(1, "POZO DE CABLES", "combat", "hall", Vector2(2800, 1500), 202,
						9, ["virus", "charger", "sniper"], 3,
						false, "Los cables descienden hasta el núcleo. Tú también.", 0.8),
				_room(2, "CÁMARA DE RESPALDO", "treasure", "vault", Vector2(1500, 950), 203,
						0, [], 0,
						false, "Una copia de seguridad de ti mismo. Absorbe el parche.", 1.0),
				_room(3, "MERCADO NEGRO", "shop", "vault", Vector2(1500, 950), 204,
						0, [], 0,
						false, "El mercader tiene precios distintos. Mismos fragmentos.", 1.0),
				_room(4, "RÍO DE REFRIGERANTE", "combat", "pit", Vector2(2800, 1800), 205,
						9, ["virus", "splitter", "centinela"], 3,
						false, "El refrigerante está vivo. Las plataformas flotan.", 0.9),
				_room(5, "TORRE DE SERVIDORES", "combat", "hall", Vector2(2600, 1500), 206,
						10, ["virus", "charger", "orbiter", "sniper"], 3,
						true, "La torre tiene un hueco que no aparece en el mapa.", 0.82),
				_room(6, "NÚCLEO DE TRÁFICO", "combat", "hall", Vector2(2600, 1500), 207,
						11, ["virus", "centinela", "charger", "splitter"], 3,
						false, "Miles de paquetes por segundo. Todos gritan tu IP.", 0.88, 2),
				_room(7, "PASILLO DE FIBRA", "combat", "hall", Vector2(2600, 1500), 210,
						12, ["virus", "charger", "orbiter", "sniper"], 4,
						false, "La fibra óptica late como una vena. No dejes de subir.", 0.8, 2),
				_room(8, "SALA DE MÁQUINAS DEL FIREWALL", "boss", "boss", Vector2(1600, 950), 208,
						0, [], 3,
						false, "El Firewall no negocia. Solo bloquea.", 0.95),
				_room(SECRET_ROOM, "SALA DE ESCLAVOS", "secret", "vault", Vector2(1600, 1000), 209,
						0, [], 0,
						false, "Procesos abandonados rezan a un altar de datos.", 1.0),
			],
		},
		{
			"id": 4,
			"name": "MUNDO 4 · KERNEL PANIC",
			"subtitle": "El núcleo de La Singularidad",
			"hint": "El motor físico colapsa. La Singularidad te espera en el centro.",
			"decor": "kernel",
			"bg": "kernel",
			"platform_style": 3,
			"intro_video": "world3",
			"music": "world3",
			"boss_kind": "singularity",
			"boss_name": "LA SINGULARIDAD",
			"theme": {
				"bg": Color(0.065, 0.025, 0.070),
				"grid": Color(0.17, 0.05, 0.16),
				"platform": Color(0.20, 0.07, 0.20),
				"accent": Color(1.0, 0.32, 0.58),
				"glitch": Color(1.0, 0.32, 0.58, 0.11),
				"hazard": Color(1.0, 0.25, 0.55),
			},
			"rooms": [
				_room(0, "BORDE DEL KERNEL", "combat", "hall", Vector2(2600, 1700), 301,
						8, ["virus", "orbiter", "sniper"], 3,
						false, "El suelo ya no es sólido. Es una sugerencia.", 0.95),
				_room(1, "CAÍDA SIN FONDO", "combat", "pit", Vector2(2800, 1600), 302,
						10, ["virus", "charger", "splitter"], 4,
						false, "No subas. Desciende hasta donde la IA esconde el código.", 0.8),
				_room(2, "FRAGMENTO DE MEMORIA", "treasure", "vault", Vector2(1500, 950), 303,
						0, [], 0,
						false, "Un recuerdo tuyo flota sobre el pedestal.", 1.0),
				_room(3, "ÚLTIMO MERCADO", "shop", "vault", Vector2(1500, 950), 304,
						0, [], 0,
						false, "El mercader ya no tiene cuerpo. Solo precios.", 1.0),
				_room(4, "VACÍO DE TEXTURAS", "combat", "pit", Vector2(2800, 1700), 305,
						10, ["virus", "orbiter", "sniper", "splitter"], 0,
						false, "Las plataformas aparecen cuando las miras. No mires abajo.", 0.85),
				_room(5, "COLUMNA DE ERRORES", "combat", "hall", Vector2(2600, 1500), 306,
						11, ["virus", "charger", "orbiter", "sniper", "splitter"], 4,
						true, "La columna tiene una grieta que parpadea en rosa.", 0.8),
				_room(6, "SINGULARIDAD INMINENTE", "combat", "hall", Vector2(2600, 1500), 307,
						12, ["virus", "centinela", "charger", "orbiter", "splitter"], 4,
						false, "El espacio se dobla. El Núcleo está detrás de ti y delante.", 0.85, 2),
				_room(7, "BUCLE INFINITO", "combat", "pit", Vector2(2800, 1700), 310,
						14, ["virus", "centinela", "charger", "orbiter", "splitter"], 4,
						false, "El mismo pasillo. Otra vez. La IA se está riendo.", 0.85, 2),
				_room(8, "EL NÚCLEO", "boss", "boss", Vector2(1700, 1000), 308,
						0, [], 4,
						false, "La Singularidad no tiene cuerpo. Tiene hambre.", 0.9),
				_room(SECRET_ROOM, "CÁMARA DEL OLVIDO", "secret", "vault", Vector2(1600, 1000), 309,
						0, [], 0,
						false, "Todo lo que la IA borró sigue aquí, esperando.", 1.0),
			],
		},
	]
