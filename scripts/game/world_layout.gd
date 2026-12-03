class_name WorldLayout
extends RefCounted
## Plano continuo del edificio. Cuatro sectores unidos sin portales: cada
## sector es una planta de oficina con pasillo central, salas reales y una
## compuerta física al despacho del jefe.

const ZONE_WIDTH := 16000.0
const ZONE_HEIGHT := 3200.0
const FLOOR_Y := 3000.0
const ROOM_CEIL := 1800.0
const CORRIDOR_CEIL := 2500.0
const WALL := 40.0
const DOOR_TOP := 2810.0
const BOSS_INDEX := 8
const SECRET_ROOM := 5
const BOSS_ROOMS_NEEDED := 4

const ROOM_NAMES := {
	0: ["RECEPCIÓN", "OPEN SPACE", "ARCHIVO DE PARCHES", "MERCADO DE DATOS",
			"SALA DE IMPRESIÓN", "NODO DE SERVIDORES", "BAÑOS · PISO 1",
			"SALA DE JUNTAS", "DESPACHO DEL ADMINISTRADOR"],
}

const SETPIECES := {
	0: ["reception", "open_office", "archive", "market", "printing",
			"server", "bathroom", "meeting", "boss_office"],
	1: ["street", "plaza", "cache", "market_city", "subway",
			"rooftop", "traffic", "avenue", "boss_city"],
	2: ["coolant", "cables", "vault", "black_market", "river",
			"server_tower", "core", "fiber", "boss_datacenter"],
	3: ["kernel_edge", "fall", "memory", "last_market", "void",
			"errors", "singularity", "loop", "boss_kernel"],
}

static var _cache: Array = []


static func zones() -> Array:
	if _cache.is_empty():
		_cache = _build()
	return _cache


static func zone(index: int) -> Dictionary:
	var all := zones()
	return all[clampi(index, 0, all.size() - 1)]


static func room(zone_index: int, room_index: int) -> Dictionary:
	var z := zone(zone_index)
	var rooms: Array = z.rooms
	return rooms[clampi(room_index, 0, rooms.size() - 1)]


static func zone_at(x: float) -> int:
	return clampi(int(floor(x / ZONE_WIDTH)), 0, zones().size() - 1)


static func _build() -> Array:
	var result: Array = []
	for w in LevelData.worlds().size():
		result.append(_build_zone(w))
	return result


static func _build_zone(world_index: int) -> Dictionary:
	var world := LevelData.world(world_index)
	var rooms: Array = []
	var corridors: Array = []
	var x := 0.0
	var names: Array = ROOM_NAMES.get(world_index, [])
	var pieces: Array = SETPIECES.get(world_index, SETPIECES[0])
	for i in LevelData.MAIN_ROOMS:
		var width := 1600.0 if i == 0 else (1800.0 if i == BOSS_INDEX else 1400.0)
		var data := LevelData.room(world_index, i)
		var name := String(data.name) if names.is_empty() else String(names[i])
		var rect := Rect2(x, ROOM_CEIL, width, FLOOR_Y - ROOM_CEIL)
		var setpiece := String(pieces[clampi(i, 0, pieces.size() - 1)])
		var room := {
			"index": i,
			"zone": world_index,
			"name": name,
			"type": String(data.type),
			"budget": int(data.budget),
			"kinds": data.kinds,
			"waves": int(data.get("waves", 1)),
			"seed": int(data.seed),
			"decor": String(world.decor),
			"setpiece": setpiece,
			"rect": rect,
			"floor_y": FLOOR_Y,
			"door_left": i > 0 or world_index > 0,
			"door_right": true,
			"boss": i == BOSS_INDEX,
		}
		room["mezzanines"] = _mezzanines(room)
		room["stairs"] = _stairs(room)
		room["props"] = RoomPainter.props_for(room)
		rooms.append(room)
		x += width
		if i < BOSS_INDEX:
			var door_y := DOOR_TOP
			var corridor := {
				"index": corridors.size(),
				"rect": Rect2(x, CORRIDOR_CEIL, 300.0, FLOOR_Y - CORRIDOR_CEIL),
				"door_y": door_y,
				"seed": int(data.seed) + 17,
				"decor": String(world.decor),
			}
			corridors.append(corridor)
			x += 300.0
	var end_corridor := {
		"index": corridors.size(),
		"rect": Rect2(x, CORRIDOR_CEIL, ZONE_WIDTH - x, FLOOR_Y - CORRIDOR_CEIL),
		"door_y": DOOR_TOP,
		"seed": 991,
		"decor": String(world.decor),
	}
	corridors.append(end_corridor)
	for c in corridors.size():
		corridors[c]["left_room"] = String(rooms[c].name)
		corridors[c]["right_room"] = String(rooms[c + 1].name) if c + 1 < rooms.size() else "SIGUIENTE SECTOR"
	return {
		"index": world_index,
		"world": world,
		"rooms": rooms,
		"corridors": corridors,
		"offset": Vector2(world_index * ZONE_WIDTH, 0.0),
		"boss_gate": Rect2(rooms[BOSS_INDEX].rect.position.x - WALL, DOOR_TOP,
				WALL, FLOOR_Y - DOOR_TOP),
		"zone_gate": Rect2(ZONE_WIDTH - WALL, DOOR_TOP, WALL, FLOOR_Y - DOOR_TOP),
	}


static func _mezzanines(room: Dictionary) -> Array:
	var r: Rect2 = room.rect
	var floor_y := float(room.floor_y)
	var result: Array = []
	match String(room.setpiece):
		"open_office":
			result.append(Rect2(r.position.x + r.size.x * 0.16, floor_y - 380.0,
					r.size.x * 0.66, 26.0))
			result.append(Rect2(r.position.x + r.size.x * 0.48, floor_y - 800.0,
					r.size.x * 0.44, 26.0))
		"archive", "vault", "cache":
			result.append(Rect2(r.position.x + r.size.x * 0.18, floor_y - 380.0,
					r.size.x * 0.64, 26.0))
			result.append(Rect2(r.position.x + r.size.x * 0.52, floor_y - 800.0,
					r.size.x * 0.34, 26.0))
		"printing":
			result.append(Rect2(r.position.x + r.size.x * 0.14, floor_y - 380.0,
					r.size.x * 0.70, 26.0))
		"server", "server_tower", "core", "fiber", "cables":
			result.append(Rect2(r.position.x + r.size.x * 0.08, floor_y - 380.0,
					r.size.x * 0.80, 26.0))
			result.append(Rect2(r.position.x + r.size.x * 0.18, floor_y - 800.0,
					r.size.x * 0.62, 26.0))
		"boss_office", "boss_city", "boss_datacenter", "boss_kernel":
			result.append(Rect2(r.position.x + 120.0, floor_y - 380.0, 520.0, 26.0))
			result.append(Rect2(r.end.x - 640.0, floor_y - 380.0, 520.0, 26.0))
		"bathroom":
			result.append(Rect2(r.position.x + r.size.x * 0.52, floor_y - 380.0,
					r.size.x * 0.40, 26.0))
		"reception", "market", "kitchen", "meeting", "shop":
			result.append(Rect2(r.position.x + r.size.x * 0.56, floor_y - 380.0,
					r.size.x * 0.38, 26.0))
		"subway":
			result.append(Rect2(r.position.x + r.size.x * 0.2, floor_y - 380.0, 700.0, 26.0))
		"rooftop", "traffic", "street", "plaza", "avenue":
			result.append(Rect2(r.position.x + r.size.x * 0.55, floor_y - 380.0, 460.0, 26.0))
		_:
			result.append(Rect2(r.position.x + r.size.x * 0.50, floor_y - 380.0,
					r.size.x * 0.44, 26.0))
	return result


static func _stairs(room: Dictionary) -> Array:
	# Las terrazas se alcanzan con el doble salto; sin escaleras que bloqueen
	# el paso entre las dos puertas de la sala.
	return []
