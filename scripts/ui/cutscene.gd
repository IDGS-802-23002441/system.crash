extends Control
## Reproductor de cinemáticas pregrabadas (.ogv). Si el video falta, muestra
## un panel de texto y continúa. ESC, ESPACIO o clic saltan.

@onready var video: VideoStreamPlayer = $Video
@onready var fallback: PanelContainer = $UI/Fallback
@onready var fallback_title: Label = $UI/Fallback/Box/Title
@onready var fallback_body: Label = $UI/Fallback/Box/Body
@onready var fade: ColorRect = $Fade

var _finished: bool = false
var _fallback_timer: float = 0.0


func _ready() -> void:
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	var name := GameState.cutscene_video
	if name.is_empty():
		name = "intro"
	var path := "res://art/cinematics/%s.ogv" % name
	fade.color.a = 1.0
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.35)
	if ResourceLoader.exists(path):
		video.stream = load(path)
		video.play()
		video.finished.connect(_finish)
	else:
		fallback.visible = true
		fallback_title.text = "SEÑAL PERDIDA"
		fallback_body.text = "Falta %s.\nLa simulación continúa sin cinemática." % path
		_fallback_timer = 3.2


func _process(delta: float) -> void:
	if _fallback_timer > 0.0:
		_fallback_timer -= delta
		if _fallback_timer <= 0.0:
			_finish()


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		_finish()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	video.stop()
	var next := GameState.cutscene_next
	if next.is_empty():
		next = "res://scenes/ui/main_menu.tscn"
	GameState.cutscene_video = ""
	GameState.cutscene_next = ""
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.35)
	await tween.finished
	get_tree().change_scene_to_file(next)
