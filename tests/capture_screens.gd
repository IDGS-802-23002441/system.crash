extends Node
## Arnés de captura visual. Ejecutar con ventana:
## godot --path . res://tests/capture_screens.tscn

const MENU := preload("res://scenes/ui/main_menu.tscn")
const PROLOGUE := preload("res://scenes/game/prologue.tscn")
const ARENA := preload("res://scenes/game/arena.tscn")
const END := preload("res://scenes/ui/end_screen.tscn")

var _previous_high: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://portafolio/capturas"))
	_previous_high = GameState.high_score
	GameState.profile.character = "programador"
	GameState.profile.weapon = "teclado"
	GameState.start_run()
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	await _capture_menu()
	await _capture_prologue()
	await _capture_room(0, 0, "10_m1_recepcion.png", 1.2)
	await _capture_room(0, 1, "11_m1_ascensor.png", 1.0)
	await _capture_room(0, 2, "12_m1_tesoro.png", 0.8)
	await _capture_room(0, 3, "13_m1_tienda.png", 0.8)
	await _capture_room(0, 4, "14_m1_impresion.png", 1.0)
	await _capture_room(0, 5, "15_m1_servidores.png", 1.0)
	await _capture_room(0, 8, "16_m1_jefe.png", 1.2)
	await _capture_room(0, 9, "17_m1_secreto.png", 0.8)
	await _capture_room(1, 0, "18_m2_ciudad.png", 1.0)
	await _capture_room(1, 8, "18b_ciudad_jefe.png", 1.2)
	await _capture_room(2, 0, "19_m3_data.png", 1.0)
	await _capture_room(3, 4, "20_m4_kernel.png", 1.0)
	await _capture_end(true, "21_victoria.png")
	await _capture_end(false, "22_derrota.png")
	GameState.high_score = _previous_high
	GameState.save_record()
	print("Capturas listas en res://portafolio/capturas/")
	get_tree().quit()


func _capture_menu() -> void:
	var screen = MENU.instantiate()
	add_child(screen)
	await get_tree().create_timer(0.8).timeout
	await _shot("01_menu_principal.png")
	screen._open_characters()
	await get_tree().create_timer(0.3).timeout
	await _shot("02_menu_personaje.png")
	screen._open_arsenal()
	await get_tree().create_timer(0.3).timeout
	await _shot("03_menu_arsenal.png")
	screen._open_archive()
	await get_tree().create_timer(0.3).timeout
	await _shot("04_menu_archivo.png")
	screen.queue_free()
	await get_tree().process_frame


func _capture_prologue() -> void:
	var prologue = PROLOGUE.instantiate()
	add_child(prologue)
	await get_tree().create_timer(0.9).timeout
	await _shot("05_prologo_oficina.png")
	prologue.queue_free()
	await get_tree().process_frame


func _capture_room(world_index: int, room_index: int, file_name: String, wait: float) -> void:
	GameState.prologue_mode = false
	GameState.level_index = world_index
	GameState.room_index = room_index
	var arena = ARENA.instantiate()
	add_child(arena)
	await get_tree().create_timer(wait).timeout
	await _shot(file_name)
	arena.queue_free()
	await get_tree().process_frame


func _capture_end(victory: bool, file_name: String) -> void:
	GameState.victory = victory
	GameState.score = 3420 if victory else 860
	GameState.hearts = 3 if victory else 0
	GameState.level_index = 3 if victory else 0
	GameState.run_active = false
	GameState.last_reward = 37
	var screen = END.instantiate()
	add_child(screen)
	await get_tree().create_timer(0.4).timeout
	await _shot(file_name)
	screen.queue_free()
	await get_tree().process_frame


func _shot(file_name: String) -> void:
	get_window().mode = Window.MODE_WINDOWED
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	get_window().size = Vector2i(1152, 648)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://portafolio/capturas/%s" % file_name
	var error := image.save_png(path)
	print("CAPTURA %s -> %s" % [file_name, "OK" if error == OK else "ERROR"])
