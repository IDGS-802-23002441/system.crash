extends Camera2D
## Cámara contextual: acerca al agacharse, aleja al saltar o hacer dash y
## acompaña el movimiento con un leve desplazamiento. Sin zoom manual.

@export var zoom_min: float = 0.55
@export var zoom_max: float = 1.18
@export var base_zoom: float = 0.82
@export var zoom_speed: float = 6.0
@export var look_ahead: float = 0.055

var _base: float = 0.82
var _objetivo: float = 0.82
var _shake: float = 0.0
var _kick: Vector2 = Vector2.ZERO
var _look: Vector2 = Vector2.ZERO


func configurar(limites: Rect2, zoom_inicial: float = 0.82) -> void:
	limit_left = int(limites.position.x)
	limit_top = int(limites.position.y)
	limit_right = int(limites.end.x)
	limit_bottom = int(limites.end.y)
	base_zoom = clampf(zoom_inicial, zoom_min, zoom_max)
	_base = base_zoom
	_objetivo = _base
	zoom = Vector2(_base, _base)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func kick(direction: Vector2, amount: float) -> void:
	_kick = -direction.normalized() * clampf(amount, 0.0, 18.0)


func _process(delta: float) -> void:
	var player := get_parent() as Player
	if player != null and not player.is_dead():
		_context_zoom(player)
	_context_look(player, delta)
	_kick = _kick.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))
	var zoom_actual := lerpf(zoom.x, _objetivo, minf(1.0, delta * zoom_speed))
	zoom = Vector2(zoom_actual, zoom_actual)
	var shake_offset := Vector2.ZERO
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 26.0, 0.0)
		shake_offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	offset = _look + _kick + shake_offset


func _context_zoom(player: Player) -> void:
	var target := _base
	if player.is_dashing():
		target = _base - 0.10
	elif not player.is_on_floor():
		target = _base - 0.065
		if player.velocity.y > 500.0:
			target = _base - 0.04
	elif player.is_crouching():
		target = _base + 0.075
	elif player.is_firing():
		target = _base + 0.012
	if GameState.weapon_id() == &"railgun":
		target -= 0.10
	elif GameState.weapon_id() == &"smg":
		target -= 0.045
	elif GameState.weapon_id() == &"escopeta":
		target += 0.012
	_objetivo = clampf(target, zoom_min, zoom_max)


func _context_look(player: Player, delta: float) -> void:
	if player == null or player.is_dead():
		_look = _look.lerp(Vector2.ZERO, minf(1.0, delta * 5.0))
		return
	var desired := Vector2(
		clampf(player.velocity.x * look_ahead, -34.0, 34.0),
		clampf(-player.velocity.y * 0.028, -30.0, 26.0))
	_look = _look.lerp(desired, minf(1.0, delta * 5.5))
