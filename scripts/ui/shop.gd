extends Control
## Tienda entre niveles. Es la única pantalla que ejecuta transacciones:
## cambia fragmentos de datos por mejoras permanentes de la partida.

const ARENA := "res://scenes/game/world.tscn"
const ORDER: Array[StringName] = [&"damage", &"firerate", &"life"]

@onready var data_label: Label = $Center/Panel/Box/DataLabel
@onready var rows: VBoxContainer = $Center/Panel/Box/Rows
@onready var feedback: Label = $Center/Panel/Box/Feedback
@onready var stats_label: Label = $Center/Panel/Box/Stats
@onready var continue_button: Button = $Center/Panel/Box/Continue
@onready var title: Label = $Center/Panel/Box/Title
@onready var subtitle: Label = $Center/Panel/Box/Subtitle

var _buttons: Dictionary = {}


func _ready() -> void:
	UiStyle.style_button(continue_button, UiStyle.CYAN)
	continue_button.pressed.connect(_continue)
	GameState.data_changed.connect(_refresh)
	GameState.upgrades_changed.connect(_refresh)
	GameState.hearts_changed.connect(_refresh)
	title.text = "MERCADO NEGRO DE DATOS"
	var next_world := mini(GameState.level_index + 1, LevelData.worlds().size() - 1)
	subtitle.text = "Siguiente: %s" % String(LevelData.world(next_world).name)
	_build_rows()
	_refresh()
	continue_button.grab_focus()


func _build_rows() -> void:
	for kind: StringName in ORDER:
		var info: Dictionary = GameState.UPGRADES[kind]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		var text_box := VBoxContainer.new()
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_theme_constant_override("separation", 2)
		var name_label := Label.new()
		name_label.text = info.name
		name_label.add_theme_color_override("font_color", UiStyle.TEXT)
		name_label.add_theme_font_size_override("font_size", 18)
		var desc_label := Label.new()
		desc_label.text = info.desc
		desc_label.add_theme_color_override("font_color", UiStyle.DIM)
		desc_label.add_theme_font_size_override("font_size", 13)
		text_box.add_child(name_label)
		text_box.add_child(desc_label)
		row.add_child(text_box)
		var button := Button.new()
		button.custom_minimum_size = Vector2(220, 46)
		button.pressed.connect(_buy.bind(kind))
		UiStyle.style_button(button, UiStyle.GREEN)
		row.add_child(button)
		rows.add_child(row)
		_buttons[kind] = button


func _buy(kind: StringName) -> void:
	if GameState.purchase(kind):
		feedback.text = "INSTALADO: %s" % GameState.UPGRADES[kind].name
		feedback.add_theme_color_override("font_color", UiStyle.GREEN)
	else:
		feedback.text = "TRANSACCIÓN RECHAZADA · fragmentos o límite insuficiente"
		feedback.add_theme_color_override("font_color", UiStyle.RED)
	_refresh()


func _refresh() -> void:
	data_label.text = "FRAGMENTOS DE DATOS  ◈ %02d" % GameState.data_fragments
	for kind: StringName in ORDER:
		var button: Button = _buttons[kind]
		var info: Dictionary = GameState.UPGRADES[kind]
		var maxed: bool = GameState.upgrade_level(kind) >= info.max
		if maxed:
			button.text = "MÁXIMO"
			button.disabled = true
		else:
			button.text = "COMPRAR · %d ◈" % info.cost
			button.disabled = not GameState.can_buy(kind)
	stats_label.text = "DAÑO %d   ·   CADENCIA %.2f s   ·   INTEGRIDAD %d/%d" % [
		GameState.bullet_damage(), GameState.fire_cooldown(),
		GameState.hearts, GameState.max_hearts]
	continue_button.text = "ENTRAR AL SIGUIENTE MUNDO  →"


func _continue() -> void:
	GameState.advance_world()
	get_tree().change_scene_to_file(ARENA)


func _draw() -> void:
	var view := size
	draw_rect(Rect2(Vector2.ZERO, view), UiStyle.BG)
	var grid := Color(0.08, 0.12, 0.14)
	var step: float = 48.0
	var x: float = 0.0
	while x <= view.x:
		draw_line(Vector2(x, 0.0), Vector2(x, view.y), grid, 1.0)
		x += step
	var y: float = 0.0
	while y <= view.y:
		draw_line(Vector2(0.0, y), Vector2(view.x, y), grid, 1.0)
		y += step
	for i in 6:
		var col := Rect2(70.0 + i * 180.0, 0.0, 40.0, view.y)
		draw_rect(col, Color(0.25, 0.82, 0.92, 0.025))
