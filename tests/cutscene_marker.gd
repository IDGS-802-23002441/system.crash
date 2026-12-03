extends Node
## Marcador de fin de cinemática para la prueba automática.

func _ready() -> void:
	print("CINEMATICA_OK: el video terminó y avanzó de escena")
	get_tree().quit(0)
