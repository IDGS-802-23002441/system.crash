extends Node
## Verifica que una cinemática avanza sola al terminar.

func _ready() -> void:
	GameState.cutscene_video = "world2"
	GameState.cutscene_next = "res://tests/cutscene_marker.tscn"
	call_deferred("_start")


func _start() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/cutscene.tscn")
