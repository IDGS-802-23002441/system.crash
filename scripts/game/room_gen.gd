class_name RoomGen
extends RefCounted
## Genera la geometría determinista de una sala a partir de su arquetipo.
## Devuelve plataformas, peligros, enemigos, recogidas, portales y muros secretos.

static func build(room_data: Dictionary, world_data: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(room_data.seed) * 7919 + int(world_data.id) * 104729
	var result := {
		"platforms": [],
		"hazards": [],
		"enemies": [],
		"pickups": [],
		"movings": [],
		"crack": Rect2(),
		"spawn": Vector2(120, 200),
		"exit": Vector2(300, 200),
		"has_crack": false,
	}
	match String(room_data.archetype):
		"hall":
			_hall(result, room_data, world_data, rng)
		"shaft":
			_shaft(result, room_data, world_data, rng, false)
		"shaft_down":
			_shaft(result, room_data, world_data, rng, true)
		"pit":
			_pit(result, room_data, world_data, rng)
		"tower":
			_tower(result, room_data, world_data, rng)
		"cross":
			_cross(result, room_data, world_data, rng)
		"fracture":
			_fracture(result, room_data, world_data, rng)
		"boss":
			_boss(result, room_data, world_data, rng)
		_:
			_vault(result, room_data, world_data, rng)
	_scatter(result, room_data, world_data, rng)
	return result


static func _platforms(result: Dictionary) -> Array:
	return result.platforms


static func _p(x: float, y: float, w: float, h: float = 26.0) -> Rect2:
	return Rect2(x, y, w, h)


static func _add(result: Dictionary, rect: Rect2) -> void:
	result.platforms.append(rect)


static func _hazard(result: Dictionary, rect: Rect2, world_data: Dictionary) -> void:
	var kind := "corruption" if int(world_data.id) == 3 else "acid"
	result.hazards.append({"rect": rect, "kind": kind})


static func _hall(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(110, h - 330, 430, 26))
	_add(result, _p(w - 640, h - 330, 530, 26))
	_add(result, _p(w * 0.28, h - 570, 540, 26))
	_add(result, _p(w - 540, h - 810, 430, 26))
	_add(result, _p(160, h - 1050, 470, 26))
	_add(result, _p(w * 0.46, h - 1270, 560, 26))
	_add(result, _p(w - 720, h - 1410, 500, 26))
	_add(result, _p(w * 0.44, h - 520, 150, 26))
	_add(result, _p(w * 0.18, h - 500, 190, 22))
	_add(result, _p(w * 0.52, h - 740, 190, 22))
	_add(result, _p(w * 0.82, h - 500, 190, 22))
	for i in 7:
		_add(result, _p(w * 0.5 - 100.0, h - 250.0 - i * 195.0, 200, 18))
	result.spawn = Vector2(180, h - 120)
	result.exit = Vector2(w - 490, h - 1470)
	var count := int(room.hazards)
	if count > 0:
		_hazard(result, Rect2(w * 0.40, h - 70, w * 0.18, 12), world_data)
	if count > 1:
		_hazard(result, Rect2(w * 0.29, h - 580, 180, 12), world_data)
	if count > 2:
		_hazard(result, Rect2(w - 430, h - 820, 180, 12), world_data)


static func _shaft(result: Dictionary, room: Dictionary, world_data: Dictionary,
		rng: RandomNumberGenerator, down: bool) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(0, 0, 38, h))
	_add(result, _p(w - 38, 0, 38, h))
	for i in 10:
		var y := h - 310.0 - i * 262.0
		var x := 80.0 if i % 2 == 0 else w - 540.0
		_add(result, _p(x, y, 460, 24))
		_add(result, _p(w * 0.5 - 110.0, y - 124.0, 220, 20))
	_add(result, _p(w * 0.5 - 250.0, 96.0, 500, 30))
	result.spawn = Vector2(w * 0.5, h - 120) if not down else Vector2(w * 0.5, 60)
	result.exit = Vector2(w * 0.5, 40) if not down else Vector2(w * 0.5, h - 150)
	if int(room.hazards) > 1:
		_hazard(result, Rect2(60, h - 900, 150, 12), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(w - 210, h - 1500, 150, 12), world_data)


static func _pit(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w * 0.34, 64))
	_add(result, _p(w * 0.66, h - 64, w * 0.34, 64))
	_add(result, _p(w * 0.20, h - 320, 360, 24))
	_add(result, _p(w * 0.44, h - 560, 420, 24))
	_add(result, _p(w * 0.68, h - 800, 380, 24))
	_add(result, _p(w * 0.36, h - 1040, 480, 24))
	_add(result, _p(w * 0.12, h - 1240, 330, 24))
	_add(result, _p(w * 0.72, h - 1340, 330, 24))
	result.spawn = Vector2(180, h - 120)
	result.exit = Vector2(w - 130, h - 130)
	_hazard(result, Rect2(w * 0.34, h - 100, w * 0.32, 100), world_data)
	if int(room.hazards) > 1:
		_hazard(result, Rect2(w * 0.45, h - 570, 220, 12), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(w * 0.69, h - 810, 180, 12), world_data)


static func _tower(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(w * 0.36, h - 470, w * 0.20, 406))
	_add(result, _p(w * 0.36, h - 1040, w * 0.20, 360))
	_add(result, _p(120, h - 320, 370, 24))
	_add(result, _p(w - 490, h - 560, 370, 24))
	_add(result, _p(150, h - 800, 350, 24))
	_add(result, _p(w - 520, h - 1040, 380, 24))
	_add(result, _p(130, h - 1300, 390, 24))
	_add(result, _p(w - 480, h - 1540, 360, 24))
	_add(result, _p(w * 0.42, h - 1800, 360, 24))
	_add(result, _p(180, h - 2080, 390, 24))
	_add(result, _p(w - 500, h - 2360, 360, 24))
	_add(result, _p(w * 0.32, h - 2650, 440, 28))
	_add(result, _p(w * 0.5 - 260, 100, 520, 30))
	for i in 12:
		var y := h - 470.0 - i * 265.0
		if y < 180.0:
			break
		_add(result, _p(w * 0.5 - 110.0, y - 130.0, 220, 20))
	result.spawn = Vector2(190, h - 120)
	result.exit = Vector2(w * 0.5, 40)
	result.movings.append({"rect": Rect2(w * 0.2, h - 1500, 220, 22), "axis": Vector2(1, 0), "distance": 420.0, "speed": 1.1})
	result.movings.append({"rect": Rect2(w - 400, h - 2000, 220, 22), "axis": Vector2(0, 1), "distance": 260.0, "speed": 0.8})
	_hazard(result, Rect2(w * 0.55, h - 70, 220, 12), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(w - 330, h - 1050, 180, 12), world_data)
	if int(room.hazards) > 3:
		_hazard(result, Rect2(210, h - 2090, 190, 12), world_data)


static func _cross(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(w * 0.5 - 250, h * 0.62, 500, 28))
	_add(result, _p(w * 0.5 - 150, h * 0.42, 300, 26))
	_add(result, _p(w * 0.5 - 210, h * 0.22, 420, 28))
	_add(result, _p(100, h * 0.55, 380, 24))
	_add(result, _p(w - 480, h * 0.55, 380, 24))
	_add(result, _p(170, h * 0.34, 330, 24))
	_add(result, _p(w - 500, h * 0.34, 330, 24))
	_add(result, _p(w * 0.26, h * 0.18, 280, 24))
	_add(result, _p(w * 0.66, h * 0.18, 280, 24))
	for i in 8:
		_add(result, _p(w * 0.5 - 110.0, h - 260.0 - i * 230.0, 220, 18))
	result.spawn = Vector2(180, h - 120)
	result.exit = Vector2(w * 0.5, h * 0.16 - 40)
	_hazard(result, Rect2(w * 0.5 - 150, h * 0.63 - 10, 300, 10), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(140, h * 0.56 - 10, 220, 10), world_data)
	if int(room.hazards) > 3:
		_hazard(result, Rect2(w - 440, h * 0.56 - 10, 220, 10), world_data)


static func _fracture(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(90, h - 300, 420, 26))
	_add(result, _p(w * 0.34, h - 540, 330, 24))
	_add(result, _p(w * 0.58, h - 780, 380, 24))
	_add(result, _p(w * 0.24, h - 1020, 300, 22))
	_add(result, _p(w * 0.55, h - 1260, 340, 24))
	_add(result, _p(w * 0.30, h - 1500, 300, 22))
	_add(result, _p(w * 0.62, h - 1740, 330, 24))
	_add(result, _p(w * 0.36, h - 1980, 320, 22))
	_add(result, _p(w * 0.58, h - 2220, 340, 24))
	_add(result, _p(w * 0.30, h - 2460, 340, 22))
	_add(result, _p(w * 0.5 - 260, 110, 520, 30))
	for i in 11:
		_add(result, _p(w * 0.5 - 110.0, h - 280.0 - i * 250.0, 220, 18))
	result.spawn = Vector2(200, h - 360)
	result.exit = Vector2(w * 0.5, 44)
	_hazard(result, Rect2(0, h - 120, w, 120), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(w * 0.6, h - 790, 150, 10), world_data)
	if int(room.hazards) > 3:
		_hazard(result, Rect2(w * 0.3, h - 1510, 140, 10), world_data)


static func _boss(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(110, h - 270, 430, 24))
	_add(result, _p(w - 540, h - 270, 430, 24))
	_add(result, _p(w * 0.5 - 300, h - 480, 600, 26))
	_add(result, _p(90, h - 700, 300, 22))
	_add(result, _p(w - 390, h - 700, 300, 22))
	result.spawn = Vector2(190, h - 120)
	result.exit = Vector2(w - 150, h - 130)
	result.boss_pos = Vector2(w * 0.5, h * 0.60)
	if int(room.hazards) > 1:
		_hazard(result, Rect2(w * 0.24, h - 70, 180, 12), world_data)
	if int(room.hazards) > 2:
		_hazard(result, Rect2(w * 0.70, h - 70, 180, 12), world_data)


static func _vault(result: Dictionary, room: Dictionary, world_data: Dictionary, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = room.size
	var w := size.x
	var h := size.y
	_add(result, _p(0, h - 64, w, 64))
	_add(result, _p(0, 0, 36, h))
	_add(result, _p(w - 36, 0, 36, h))
	_add(result, _p(w * 0.18, h - 300, 340, 26))
	_add(result, _p(w * 0.62, h - 300, 360, 26))
	_add(result, _p(w * 0.5 - 220, h - 470, 440, 26))
	result.spawn = Vector2(180, h - 120)
	result.exit = Vector2(w - 110, h - 130)


static func _scatter(result: Dictionary, room: Dictionary, world_data: Dictionary,
		rng: RandomNumberGenerator) -> void:
	var platforms: Array = result.platforms
	var spawn: Vector2 = result.spawn
	var budget := int(room.budget)
	var kinds: Array = room.kinds
	var candidates: Array = []
	for i in platforms.size():
		var r: Rect2 = platforms[i]
		if r.size.x < 120.0:
			continue
		if r.size.y > 200.0:
			continue
		if r.position.y < 80.0:
			continue
		candidates.append(i)
	if candidates.is_empty():
		return
	if budget > 0:
		for i in budget:
			var idx: int = candidates[clampi(i, 0, candidates.size() - 1)]
			var r: Rect2 = platforms[idx]
			var x := r.position.x + 50.0 + rng.randf() * maxf(r.size.x - 100.0, 1.0)
			var y := r.position.y - 52.0
			var tries := 0
			while Vector2(x, y).distance_to(spawn) < 280.0 and tries < 12:
				idx = candidates[(idx + 1) % candidates.size()]
				r = platforms[idx]
				x = r.position.x + 50.0 + rng.randf() * maxf(r.size.x - 100.0, 1.0)
				y = r.position.y - 52.0
				tries += 1
			var kind: String = String(kinds[rng.randi_range(0, kinds.size() - 1)]) if not kinds.is_empty() else "virus"
			result.enemies.append({"kind": kind, "pos": Vector2(x, y)})
	if String(room.type) == "combat":
		var pickups := 2 + int(ceil(budget / 2.0))
		for i in pickups:
			var r: Rect2 = platforms[rng.randi_range(0, platforms.size() - 1)]
			if r.size.x < 80.0 or r.position.y < 80.0:
				r = platforms[0]
			var px := r.position.x + 40.0 + rng.randf() * maxf(r.size.x - 80.0, 1.0)
			result.pickups.append(Vector2(px, r.position.y - 40.0))
	if bool(room.secret):
		var anchor: Rect2 = platforms[clampi(platforms.size() / 2, 0, platforms.size() - 1)]
		var cx: float = clampf(anchor.position.x + anchor.size.x - 120.0, 100.0, room.size.x - 160.0)
		var cy: float = clampf(anchor.position.y - 190.0, 200.0, room.size.y - 400.0)
		result.crack = Rect2(cx, cy, 46.0, 150.0)
		result.has_crack = true
		_add(result, _p(cx - 70.0, cy + 150.0, 260.0, 22))
