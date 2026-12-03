extends SceneTree


func _init() -> void:
	print("SINGLETONS: ", Engine.get_singleton_list())
	quit()
