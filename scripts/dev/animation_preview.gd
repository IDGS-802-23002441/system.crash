extends Node2D
## Escena de prueba de las animaciones del jugador.
## 1-6: cambiar animación | ESPACIO: pausar | R: reiniciar | ESC: salir
##
## El origen del AnimatedSprite2D coincide con los pies del personaje
## (offset 0,-140 sobre un lienzo de 384x320 con el pivote en 192,300).

const ANIMATIONS: Array[StringName] = [
	&"idle",
	&"crouch_idle",
	&"run",
	&"jump",
	&"shoot_crouch_diag",
	&"death",
	&"shoot",
	&"dash",
	&"wall_slide",
	&"wall_jump",
	&"run_shoot",
]

const LABELS: Array[String] = [
	"1  idle (de pie)",
	"2  crouch_idle (agachado)",
	"3  run (correr)",
	"4  jump (aire)",
	"5  shoot_crouch_diag (disparo agachado)",
	"6  death (muerte)",
	"7  shoot (disparo de pie)",
	"8  dash (impulso)",
	"9  wall_slide (deslizar pared)",
	"0  wall_jump (salto de pared)",
	"Q  run_shoot (correr y disparar)",
]

const BG := Color(0.09, 0.10, 0.13)
const FLOOR_COLOR := Color(0.35, 0.85, 0.55)
const GUIDE_COLOR := Color(0.35, 0.55, 0.85, 0.5)
const TEXT_COLOR := Color(0.85, 0.88, 0.95)
const DIM_COLOR := Color(0.55, 0.60, 0.70)

@onready var player: AnimatedSprite2D = $Player

var _current: int = 0
var _paused: bool = false


func _ready() -> void:
	_play(_current)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			_play(event.keycode - KEY_1)
		KEY_0:
			_play(9)
		KEY_Q:
			_play(10)
		KEY_SPACE:
			_paused = not _paused
			player.speed_scale = 0.0 if _paused else 1.0
		KEY_R:
			player.frame = 0
			player.play(ANIMATIONS[_current])
		KEY_ESCAPE:
			get_tree().quit()


func _play(index: int) -> void:
	_current = clampi(index, 0, ANIMATIONS.size() - 1)
	player.play(ANIMATIONS[_current])


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var view: Rect2 = get_viewport_rect()
	draw_rect(view, BG)

	var feet: Vector2 = player.position
	# Línea de suelo: el pivote del sprite está en los pies.
	draw_line(Vector2(0.0, feet.y), Vector2(view.size.x, feet.y), FLOOR_COLOR, 2.0)
	draw_line(Vector2(feet.x, 40.0), Vector2(feet.x, feet.y), GUIDE_COLOR, 1.0)
	draw_circle(feet, 4.0, FLOOR_COLOR)

	var font: Font = ThemeDB.fallback_font
	var anim: StringName = ANIMATIONS[_current]
	var frame: int = player.frame
	var count: int = player.sprite_frames.get_frame_count(anim)
	var fps: float = player.sprite_frames.get_animation_speed(anim)
	var loop: bool = player.sprite_frames.get_animation_loop(anim)

	draw_string(font, Vector2(24.0, 40.0), "System.crash() — preview de animaciones",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, TEXT_COLOR)
	draw_string(font, Vector2(24.0, 70.0),
			"1-9, 0 y Q animación   ESPACIO pausa   R reiniciar   ESC salir",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, DIM_COLOR)

	draw_string(font, Vector2(24.0, 110.0), LABELS[_current],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, TEXT_COLOR)
	draw_string(font, Vector2(24.0, 138.0),
			"frame %d/%d   %.0f fps   loop=%s   %s" % [
				frame + 1, count, fps, str(loop), "(PAUSADO)" if _paused else ""],
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, DIM_COLOR)

	var y: float = 190.0
	for i in LABELS.size():
		var color: Color = TEXT_COLOR if i == _current else DIM_COLOR
		draw_string(font, Vector2(24.0, y), LABELS[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, color)
		y += 22.0

	draw_string(font, Vector2(view.size.x - 260.0, view.size.y - 24.0),
			"lienzo 384x320 · pivote (192,300) · escala 0.75",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, DIM_COLOR)
