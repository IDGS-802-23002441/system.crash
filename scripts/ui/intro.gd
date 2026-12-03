extends Control
## La intro es una cinemática pregrabada. Este nodo solo redirige al
## reproductor de video para conservar la escena histórica del proyecto.

const CUTSCENE := "res://scenes/ui/cutscene.tscn"
const ARENA := "res://scenes/game/world.tscn"


func _ready() -> void:
	GameState.cutscene_video = "intro"
	GameState.cutscene_next = ARENA
	get_tree().change_scene_to_file(CUTSCENE)
