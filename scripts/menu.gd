extends Control
const UI = preload("res://scripts/ui_style.gd")


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UI.theme()
	var background := ColorRect.new()
	background.color = Color("0b1720")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)
	add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	margin.add_child(stack)
	stack.add_child(UI.label("C V O   /   BLOCK OPS", 42))
	stack.add_child(
		UI.label("ПОЛИГОН  /  02                         ОДИНОЧНАЯ ИГРА", 18, Color("69d9bf"))
	)
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(card)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	card.add_child(content)
	content.add_child(UI.label("ВЫБОР КАРТЫ", 16, Color("69d9bf")))
	content.add_child(UI.label("01   /   ТРЕНИРОВКА", 36))
	content.add_child(UI.label("Стрельбище • полоса препятствий • проверка брони", 22))
	content.add_child(
		UI.label(
			(
				"3 вида оружия. 10 видов брони. Боеприпасы в запасе: ∞.\n"
				+ "Оружейная бесплатная: экспериментируй с экипировкой.\n"
				+ "Другие карты пока не добавлены."
			),
			20
		)
	)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	content.add_child(
		UI.button(
			"▶   НАЧАТЬ ТРЕНИРОВКУ",
			func(): get_tree().change_scene_to_file("res://scenes/world.tscn")
		)
	)
	(
		stack
		. add_child(
			(
				UI
				. label(
					"WASD  движение   /   SHIFT  бег   /   ЛКМ  огонь   /   R  перезарядка   /   B  оружейная",
					17
				)
			)
		)
	)
