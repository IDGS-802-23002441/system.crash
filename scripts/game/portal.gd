extends Area2D
## Portal de compilación: aparece al limpiar la sala y avanza de nivel.
## El portal secreto usa el mismo nodo con otro color.

signal entered

var variant: String = "main"


func setup(p_variant: String = "main") -> void:
	variant = p_variant


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if variant == "secret":
		modulate = Color(1.0, 0.45, 0.85)
	elif variant == "shop":
		modulate = Color(1.0, 0.82, 0.35)
	var tween := create_tween().set_loops()
	tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.6)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.6)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		entered.emit()
