class_name Player
extends CharacterBody2D
## Controlador del jugador: correr, salto variable con coyote time + buffer,
## doble salto, deslizamiento y salto de pared, dash con invulnerabilidad y
## disparo en 360° hacia el ratón. Las estadísticas vienen del personaje y el
## arma equipados en GameState.

signal died
signal hurt

const BULLET_SCENE := preload("res://scenes/game/bullet.tscn")
const TRAIL_SCENE := preload("res://scenes/game/trail.tscn")
const DEFAULT_FRAMES := preload("res://art/player_clean/player_frames.tres")

@export_group("Movimiento horizontal")
@export var move_speed: float = 630.0
@export var ground_accel: float = 5000.0
@export var ground_decel: float = 5400.0
@export var air_accel: float = 4300.0

@export_group("Salto")
@export var jump_velocity: float = -1060.0
@export var gravity: float = 2350.0
@export var max_fall_speed: float = 1700.0
@export_range(0.0, 1.0, 0.05) var jump_cut: float = 0.45
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.14

@export_group("Paredes")
@export var wall_slide_speed: float = 310.0
@export var wall_jump_push: float = 590.0
@export var wall_jump_velocity: float = -1000.0
@export var wall_jump_lock: float = 0.14
@export var wall_coyote_time: float = 0.10
@export var air_jumps: int = 1

@export_group("Agacharse")
@export var crouch_speed: float = 245.0
@export var crouch_height: float = 90.0
@export var slide_speed: float = 960.0
@export var slide_time: float = 0.34

@export_group("Combate")
@export var dash_speed: float = 2150.0
@export var dash_time: float = 0.12
@export var dash_cooldown: float = 0.42
@export var invuln_time: float = 1.30

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var collision: CollisionShape2D = $CollisionShape2D

var _coyote: float = 0.0
var _buffer: float = 0.0
var _shoot_cooldown: float = 0.0
var _dash_left: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: float = 1.0
var _invuln: float = 0.0
var _dead: bool = false
var _facing: float = 1.0
var _air_jumps_left: int = 0
var _wall_lock: float = 0.0
var _wall_jump_dir: float = 1.0
var _wall_coyote: float = 0.0
var _wall_normal: Vector2 = Vector2.ZERO
var _firing: bool = false
var _crouching: bool = false
var _slide_left: float = 0.0
var _standing_shape: CapsuleShape2D
var _crouch_shape: CapsuleShape2D
var _stand_pos: Vector2 = Vector2(0.0, -74.0)
var _crouch_pos: Vector2 = Vector2(0.0, -45.0)
var _leak_timer: float = 0.0
var _texture_timer: float = 0.0
var _aim: Vector2 = Vector2.RIGHT
var _muzzle: Vector2 = Vector2.ZERO
var _muzzle_line: Line2D
var _weapon_sprite: Sprite2D
var _weapon_scale: float = 1.0
var _shake: float = 0.0
var _flash_time: float = 0.0
var _flash_aim: Vector2 = Vector2.RIGHT
var _last_recoil: float = 0.0


func _ready() -> void:
	add_to_group("player")
	var c := GameState.character()
	move_speed *= float(c.speed)
	dash_cooldown *= float(c.dash)
	air_jumps = int(c.jumps)
	var frames_path := "res://art/player_clean/%s_frames.tres" % GameState.character_id()
	if ResourceLoader.exists(frames_path):
		sprite.sprite_frames = load(frames_path)
	else:
		sprite.sprite_frames = DEFAULT_FRAMES
	sprite.modulate = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/player/corruption.gdshader")
	sprite.material = mat

	collision.shape = collision.shape.duplicate()
	_standing_shape = collision.shape as CapsuleShape2D
	_crouch_shape = _standing_shape.duplicate() as CapsuleShape2D
	_crouch_shape.height = crouch_height
	_crouch_pos = Vector2(0.0, -crouch_height * 0.5)

	_muzzle_line = Line2D.new()
	_muzzle_line.width = 3.0
	_muzzle_line.default_color = GameState.weapon().color
	_muzzle_line.z_index = 1
	_muzzle_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_muzzle_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_muzzle_line)

	var weapon_path := "res://art/icons/weapon_%s.png" % GameState.weapon_id()
	if ResourceLoader.exists(weapon_path):
		_weapon_sprite = Sprite2D.new()
		_weapon_sprite.texture = load(weapon_path)
		_weapon_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_weapon_sprite.z_index = 2
		_weapon_scale = 72.0 / maxf(float(_weapon_sprite.texture.get_width()), 1.0)
		_weapon_sprite.scale = Vector2(_weapon_scale, _weapon_scale)
		add_child(_weapon_sprite)


func _process(delta: float) -> void:
	if _dead:
		return
	sprite.modulate.a = 0.35 if _invuln > 0.0 and int(Time.get_ticks_msec() / 80) % 2 == 0 else 1.0
	_shake = maxf(_shake - delta, 0.0)
	_flash_time = maxf(_flash_time - delta, 0.0)
	_last_recoil = maxf(_last_recoil - delta * 900.0, 0.0)
	var mat := sprite.material as ShaderMaterial
	if mat != null:
		var ratio := 1.0 - float(GameState.hearts) / maxf(float(GameState.max_hearts), 1.0)
		mat.set_shader_parameter("corruption", clampf(ratio, 0.0, 1.0))
	queue_redraw()
	if _muzzle_line != null:
		_muzzle_line.default_color = GameState.weapon().color


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_invuln = maxf(_invuln - delta, 0.0)
	_shoot_cooldown = maxf(_shoot_cooldown - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_wall_lock = maxf(_wall_lock - delta, 0.0)
	_texture_timer = maxf(_texture_timer - delta, 0.0)
	if GameState.has_bug(&"texture") and _texture_timer <= 0.0:
		_texture_timer = 5.0
		_invuln = maxf(_invuln, 0.9)

	var direction: float = Input.get_axis(&"move_left", &"move_right")
	_update_facing(direction)

	var quiere_agacharse: bool = is_on_floor() and Input.is_action_pressed(&"crouch")
	if quiere_agacharse and not _crouching:
		_agacharse()
	elif not quiere_agacharse and _crouching:
		_intentar_levantarse()

	if _dash_left > 0.0:
		_dash_left -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		move_and_slide()
		_update_animation(direction)
		return

	if Input.is_action_just_pressed(&"dash") and _dash_cd <= 0.0:
		_start_dash(direction)

	if is_on_floor():
		_coyote = coyote_time
		_air_jumps_left = air_jumps
		_wall_coyote = 0.0
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
		_coyote = maxf(_coyote - delta, 0.0)
		if is_on_wall():
			_wall_coyote = wall_coyote_time
			_wall_normal = get_wall_normal()
		else:
			_wall_coyote = maxf(_wall_coyote - delta, 0.0)

	var sliding := _is_wall_sliding()
	if sliding:
		velocity.y = minf(velocity.y, wall_slide_speed)
		_air_jumps_left = air_jumps

	if Input.is_action_just_pressed(&"jump"):
		_buffer = jump_buffer_time
	else:
		_buffer = maxf(_buffer - delta, 0.0)

	if _buffer > 0.0 and _crouching:
		if _puede_pararse():
			_levantarse()
		else:
			_buffer = 0.0

	if _buffer > 0.0:
		if _coyote > 0.0:
			_jump()
		elif _wall_coyote > 0.0:
			_wall_jump(_wall_normal)
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			_jump(0.92)

	if Input.is_action_just_released(&"jump") and velocity.y < 0.0:
		velocity.y *= jump_cut

	if _slide_left > 0.0:
		_slide_left = maxf(_slide_left - delta, 0.0)
		velocity.x = move_toward(velocity.x, signf(velocity.x) * crouch_speed, 1000.0 * delta)
	elif _wall_lock <= 0.0:
		var accel: float = air_accel
		if is_on_floor():
			accel = ground_accel if not is_zero_approx(direction) else ground_decel
		var rapidez: float = crouch_speed if _crouching else move_speed
		velocity.x = move_toward(velocity.x, direction * rapidez, accel * delta)

	_handle_shooting()
	move_and_slide()
	_actualizar_rastro(delta)
	_update_animation(direction)
	_update_aim_line()
	_update_weapon()


func _agacharse() -> void:
	_crouching = true
	collision.shape = _crouch_shape
	collision.position = _crouch_pos
	if is_on_floor() and absf(velocity.x) > 120.0:
		_slide_left = slide_time
		velocity.x = clampf(velocity.x * 1.9, -slide_speed, slide_speed)
		_spawn_ghost()
		_sacudir(3.0)
		AudioManager.sfx("dash", 1.4)


func _levantarse() -> void:
	_crouching = false
	collision.shape = _standing_shape
	collision.position = _stand_pos


func _intentar_levantarse() -> void:
	if _puede_pararse():
		_levantarse()


func _puede_pararse() -> bool:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = _standing_shape
	# La cápsula de pie toca el suelo; subirla unos píxeles evita que el
	# propio suelo bloquee el levantarse.
	consulta.transform = Transform2D(0.0, global_position + _stand_pos + Vector2(0.0, -10.0))
	consulta.collision_mask = 1
	consulta.exclude = [get_rid()]
	for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(consulta, 12):
		var collider: Object = hit.get("collider")
		if collider is Node:
			var formas: Array = (collider as Node).get_children()
			var indice: int = int(hit.get("shape"))
			if indice >= 0 and indice < formas.size():
				var forma: Node = formas[indice] as Node
				if forma is CollisionShape2D and (forma as CollisionShape2D).one_way_collision:
					continue
		return false
	return true


func _jump(factor: float = 1.0) -> void:
	velocity.y = jump_velocity * factor
	_buffer = 0.0
	_coyote = 0.0
	AudioManager.sfx("jump", 1.15)


func _wall_jump(normal: Vector2) -> void:
	if is_zero_approx(normal.x):
		normal = Vector2(-_facing, 0.0)
	_wall_jump_dir = signf(normal.x)
	velocity = Vector2(_wall_jump_dir * wall_jump_push, wall_jump_velocity)
	_wall_lock = wall_jump_lock
	_facing = _wall_jump_dir
	sprite.flip_h = _facing < 0.0
	_buffer = 0.0
	_coyote = 0.0
	_wall_coyote = 0.0
	_air_jumps_left = air_jumps
	AudioManager.sfx("jump", 1.0)


func _is_wall_sliding() -> bool:
	return not is_on_floor() and is_on_wall() and velocity.y > 0.0


func _start_dash(direction: float) -> void:
	var hacia: float = direction if not is_zero_approx(direction) else _facing
	if _teletransportar(Vector2(hacia, 0.0)):
		return
	_dash_dir = hacia
	_facing = _dash_dir
	sprite.flip_h = _facing < 0.0
	_dash_left = dash_time
	_dash_cd = dash_cooldown
	_invuln = maxf(_invuln, dash_time + 0.08)
	_spawn_ghost()
	AudioManager.sfx("dash", 0.9)


func _teletransportar(dir: Vector2) -> bool:
	var inicio := global_position
	var mejor := inicio
	var bloqueos: int = 0
	var atravesar := GameState.has_bug(&"ping")
	var bloqueado := false
	for distancia in range(36, 301, 12):
		var punto := inicio + dir * float(distancia)
		if get_parent().has_method("room_bounds"):
			punto = punto.clamp(get_parent().room_bounds().position, get_parent().room_bounds().end)
		if _posicion_libre(punto):
			if bloqueado and not atravesar:
				break
			mejor = punto
			if atravesar:
				bloqueos = 0
		else:
			bloqueado = true
			if not atravesar:
				break
			bloqueos += 1
			if bloqueos > 6:
				break
	if mejor.distance_to(inicio) < 36.0:
		return false
	for i in 3:
		var paso := float(i + 1) / 4.0
		_spawn_ghost_en(inicio.lerp(mejor, paso))
	global_position = mejor
	_dash_dir = signf(dir.x) if not is_zero_approx(dir.x) else _facing
	_facing = _dash_dir
	sprite.flip_h = _facing < 0.0
	_dash_cd = dash_cooldown
	_invuln = maxf(_invuln, 0.3)
	_sacudir(5.0)
	AudioManager.sfx("dash", 1.25)
	return true


func _posicion_libre(punto: Vector2) -> bool:
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = collision.shape
	consulta.transform = Transform2D(0.0, punto + collision.position)
	consulta.collision_mask = 1
	consulta.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty()


func _spawn_ghost() -> void:
	_spawn_ghost_en(global_position)


func _spawn_ghost_en(at: Vector2) -> void:
	if sprite.sprite_frames == null or sprite.animation == &"":
		return
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = texture
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.scale
	ghost.offset = sprite.offset
	ghost.global_position = at
	ghost.modulate = Color(0.25, 0.9, 1.0, 0.45)
	ghost.z_index = 3
	get_parent().add_child(ghost)
	var tween := create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tween.tween_callback(ghost.queue_free)


func _actualizar_rastro(delta: float) -> void:
	if not GameState.has_bug(&"leak") or absf(velocity.x) < 40.0:
		_leak_timer = 0.0
		return
	_leak_timer -= delta
	if _leak_timer <= 0.0:
		_leak_timer = 0.18
		var rastro = TRAIL_SCENE.instantiate()
		rastro.global_position = global_position + Vector2(0.0, -10.0)
		get_parent().add_child(rastro)


func _handle_shooting() -> void:
	if GameState.prologue_mode:
		_firing = false
		return
	var wants_fire: bool = Input.is_action_pressed(&"shoot") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_firing = wants_fire
	var altura_boca: float = -60.0 if _crouching else -90.0
	_muzzle = global_position + Vector2(0.0, altura_boca)
	var aim := (get_global_mouse_position() - _muzzle).normalized()
	if aim.is_zero_approx():
		aim = Vector2(_facing, 0.0)
	_aim = aim
	if not wants_fire or _shoot_cooldown > 0.0:
		return
	var w := GameState.weapon()
	var total: int = int(w.pellets)
	if GameState.has_bug(&"threads"):
		total += 2
	var spread: float = float(w.spread) * (0.4 if _crouching else 1.0)
	var damage := GameState.bullet_damage()
	var bullet_speed := float(w.speed)
	var pierce := GameState.bullet_pierce()
	_shoot_cooldown = GameState.fire_cooldown()
	for i in total:
		var offset := 0.0
		if total > 1:
			offset = (float(i) - float(total - 1) * 0.5) * spread
		var direction: Vector2 = aim.rotated(offset)
		var bullet := BULLET_SCENE.instantiate()
		bullet.setup(direction, true, damage, bullet_speed, pierce,
				float(w.range), float(w.min_damage))
		bullet.modulate = w.color
		get_parent().add_child(bullet)
		bullet.global_position = _muzzle + direction * 36.0
	var recoil := float(w.get("recoil", 55.0))
	velocity.x -= aim.x * recoil
	if not is_on_floor():
		velocity.y -= aim.y * recoil * 0.22
		velocity.y = clampf(velocity.y, -300.0, 900.0)
	_last_recoil = recoil
	_flash_time = 0.075
	_flash_aim = aim
	var cam = get_node_or_null("Camera2D")
	if cam != null:
		if cam.has_method("shake"):
			cam.shake(2.5 if total > 3 else (4.0 if damage >= 3 else 1.2))
		if cam.has_method("kick"):
			cam.kick(aim, 3.5 + damage * 1.1 + (2.0 if total > 3 else 0.0))
	AudioManager.sfx("shoot", 0.92 + randf() * 0.16)
	AudioManager.sfx("shoot_bass", 0.95, -3.0)


func _sacudir(fuerza: float) -> void:
	var cam = get_node_or_null("Camera2D")
	if cam != null and cam.has_method("shake"):
		cam.shake(fuerza)


func _update_aim_line() -> void:
	if _muzzle_line == null:
		return
	if not _firing:
		_muzzle_line.clear_points()
		return
	var w := GameState.weapon()
	_muzzle_line.default_color = w.color
	_muzzle_line.clear_points()
	_muzzle_line.add_point(Vector2(0.0, -90.0 if not _crouching else -60.0))
	_muzzle_line.add_point(Vector2(0.0, -90.0 if not _crouching else -60.0) + _aim * 42.0)
	_muzzle_line.add_point(Vector2(0.0, -90.0 if not _crouching else -60.0) + _aim * 58.0)
	_muzzle_line.width = 2.0


func _update_weapon() -> void:
	if _weapon_sprite == null:
		return
	var mano := Vector2(0.0, -52.0 if _crouching else -62.0)
	_weapon_sprite.position = mano + _aim * 10.0
	_weapon_sprite.rotation = _aim.angle()
	_weapon_sprite.scale = Vector2(_weapon_scale, -_weapon_scale if _aim.x < 0.0 else _weapon_scale)
	_weapon_sprite.visible = not _dead


func _update_facing(direction: float) -> void:
	if _wall_lock > 0.0:
		return
	if not is_zero_approx(direction):
		_facing = signf(direction)
	else:
		var aim_x := get_global_mouse_position().x - global_position.x
		if absf(aim_x) > 12.0:
			_facing = signf(aim_x)
	sprite.flip_h = _facing < 0.0


func _update_animation(direction: float) -> void:
	var target: StringName = &"idle"
	if _dash_left > 0.0:
		target = &"dash"
	elif _wall_lock > 0.0 and not is_on_floor():
		target = &"wall_jump"
	elif not is_on_floor():
		target = &"wall_slide" if _is_wall_sliding() else &"jump"
	elif _crouching:
		target = &"shoot_crouch_diag" if _firing else &"crouch_idle"
	elif _firing:
		target = &"run_shoot" if absf(velocity.x) > 10.0 else &"shoot"
	elif absf(velocity.x) > 10.0:
		target = &"run"

	if not sprite.sprite_frames.has_animation(target):
		if not is_on_floor():
			target = &"jump"
		elif absf(velocity.x) > 10.0:
			target = &"run"
		else:
			target = &"idle"

	if sprite.animation != target:
		sprite.play(target)

	if not is_zero_approx(direction):
		sprite.flip_h = direction < 0.0


func take_damage() -> void:
	if _dead or _invuln > 0.0:
		return
	var mortal := GameState.damage_player(1)
	_invuln = invuln_time if not mortal else 0.0
	_shake = 0.35
	hurt.emit()
	AudioManager.sfx("hurt", 0.9)
	var cam = get_node_or_null("Camera2D")
	if cam != null and cam.has_method("shake"):
		cam.shake(9.0)
	if mortal:
		_die()
		return
	# Pequeño empujón para separar al jugador del peligro.
	velocity = Vector2(-_facing * 180.0, -260.0)


func _die() -> void:
	_dead = true
	velocity = Vector2.ZERO
	sprite.play(&"death")
	sprite.modulate.a = 1.0
	collision_layer = 0
	collision_mask = 0
	set_physics_process(false)
	AudioManager.sfx("death", 0.8)
	died.emit()


func force_die() -> void:
	if not _dead:
		_die()


func is_dead() -> bool:
	return _dead


func is_crouching() -> bool:
	return _crouching


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_firing() -> bool:
	return _firing


func reset_for_respawn(at: Vector2) -> void:
	global_position = at
	velocity = Vector2.ZERO
	_dead = false
	_invuln = invuln_time
	_shoot_cooldown = 0.0
	_dash_left = 0.0
	_dash_cd = 0.0
	_wall_lock = 0.0
	_firing = false
	_air_jumps_left = air_jumps
	collision_layer = 2
	collision_mask = 1
	sprite.modulate.a = 1.0
	sprite.play(&"idle")
	set_physics_process(true)


func _draw() -> void:
	if _dead:
		return
	if GameState.shield_ready:
		var pulse := 0.55 + sin(Time.get_ticks_msec() * 0.006) * 0.2
		draw_arc(Vector2(0, -72), 52.0, 0.0, TAU, 32,
				Color(0.55, 0.85, 1.0, pulse), 2.0)
		draw_arc(Vector2(0, -72), 46.0, 0.0, TAU, 32,
				Color(0.55, 0.85, 1.0, pulse * 0.35), 1.0)
	if _firing:
		var color: Color = GameState.weapon().color
		var origin := Vector2(0.0, -90.0 if not _crouching else -60.0)
		var muzzle := origin + _aim * 36.0
		draw_circle(muzzle, 7.0, Color(color.r, color.g, color.b, 0.28))
		draw_circle(muzzle, 3.2, Color.WHITE)
		draw_line(origin, muzzle, Color(color.r, color.g, color.b, 0.55), 2.0)
	if _flash_time > 0.0:
		var color: Color = GameState.weapon().color
		var origin := Vector2(0.0, -90.0 if not _crouching else -60.0)
		var muzzle := origin + _flash_aim * 38.0
		var heat := clampf(_flash_time / 0.075, 0.0, 1.0)
		draw_circle(muzzle, 14.0 + 8.0 * heat, Color(color.r, color.g, color.b, 0.20 * heat))
		draw_circle(muzzle, 6.0 + 3.0 * heat, Color(1.0, 0.92, 0.70, 0.75 * heat))
		for i in 5:
			var a := _flash_aim.angle() + (i - 2) * 0.22
			draw_line(muzzle, muzzle + Vector2.from_angle(a) * (16.0 + 14.0 * heat),
					Color(1.0, 0.86, 0.52, 0.55 * heat), 2.0)
		draw_circle(origin + _flash_aim * 8.0, 3.0, Color(0.4, 0.4, 0.4, 0.16 * heat))
