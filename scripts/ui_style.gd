extends RefCounted


static func panel(color: Color = Color("152632")) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	style.border_color = Color("314955")
	style.set_border_width_all(1)
	return style


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 18
	result.set_stylebox("panel", "PanelContainer", panel())
	result.set_stylebox("normal", "Button", panel(Color("223b49")))
	result.set_stylebox("hover", "Button", panel(Color("335e6a")))
	result.set_stylebox("pressed", "Button", panel(Color("317c78")))
	result.set_color("font_color", "Button", Color("eff8ee"))
	return result


static func label(text: String, size: int = 20, color: Color = Color("e5f0ed")) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	return result


static func button(text: String, callback: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size.y = 48
	result.pressed.connect(callback)
	return result
