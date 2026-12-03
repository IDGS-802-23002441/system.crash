class_name UiStyle
extends RefCounted
## Paleta y estilo compartido de los menús (botones planos con borde neón).

const BG := Color(0.055, 0.07, 0.095)
const PANEL := Color(0.08, 0.10, 0.14)
const TEXT := Color(0.92, 0.94, 0.98)
const DIM := Color(0.55, 0.60, 0.70)
const GREEN := Color(0.35, 0.85, 0.55)
const CYAN := Color(0.25, 0.82, 0.92)
const RED := Color(1.0, 0.32, 0.48)


static func style_button(button: Button, accent: Color = GREEN) -> void:
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color(0.02, 0.03, 0.05))
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.4, 0.42, 0.48))
	button.add_theme_font_size_override("font_size", 17)

	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.border_color = accent
	normal.set_border_width_all(2)
	normal.set_content_margin_all(12)
	normal.content_margin_left = 20
	normal.content_margin_right = 20

	var hover := normal.duplicate()
	hover.bg_color = Color(accent.r * 0.22, accent.g * 0.22, accent.b * 0.22, 1.0)
	hover.border_color = Color(accent.r, accent.g, accent.b, 1.0)

	var pressed := normal.duplicate()
	pressed.bg_color = accent
	pressed.border_color = accent

	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color(1, 1, 1, 0.55)
	focus.set_border_width_all(1)
	focus.set_content_margin_all(12)
	focus.content_margin_left = 20
	focus.content_margin_right = 20

	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.06, 0.07, 0.09)
	disabled.border_color = Color(0.22, 0.24, 0.30)

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", disabled)
