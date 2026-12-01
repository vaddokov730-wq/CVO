extends Control
const PlayerController = preload("res://scripts/player.gd")
const Equipment = preload("res://scripts/equipment.gd")
const UI = preload("res://scripts/ui_style.gd")
var player: PlayerController
var mobile: bool = false
var move_finger: int = -1
var look_finger: int = -1
var held: Dictionary = {}
var stick_origin := Vector2.ZERO
var stick_tip := Vector2.ZERO
var controls: Dictionary = {}
var overlay: PanelContainer
var overlay_title: Label
var shop_content: VBoxContainer
var selection: Label
var shop_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UI.theme()
	mobile = player.mobile
	shop_button = UI.button("B / ОРУЖЕЙНАЯ", func(): open_overlay(true))
	shop_button.position = Vector2(1020, 20)
	shop_button.size = Vector2(236, 48)
	add_child(shop_button)
	make_overlay()
	layout_controls()


func layout_controls() -> void:
	var screen := get_viewport_rect().size
	shop_button.position.x = screen.x - 260
	controls = {
		"fire": Rect2(screen - Vector2(290, 310), Vector2(120, 85)),
		"jump": Rect2(screen - Vector2(150, 310), Vector2(120, 85)),
		"crouch": Rect2(screen - Vector2(150, 210), Vector2(120, 75)),
		"reload": Rect2(screen - Vector2(290, 210), Vector2(120, 75)),
		"sprint": Rect2(Vector2(30, screen.y - 325), Vector2(130, 65)),
	}


func make_overlay() -> void:
	overlay = PanelContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.anchor_left = 0.10
	overlay.anchor_top = 0.10
	overlay.anchor_right = 0.90
	overlay.anchor_bottom = 0.90
	add_child(overlay)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	overlay.add_child(column)
	overlay_title = UI.label("ОРУЖЕЙНАЯ / БЕСПЛАТНАЯ ТРЕНИРОВКА", 24)
	column.add_child(overlay_title)
	selection = UI.label("", 17, Color("70dfc1"))
	column.add_child(selection)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	shop_content = VBoxContainer.new()
	shop_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_content.add_theme_constant_override("separation", 8)
	scroll.add_child(shop_content)
	shop_content.add_child(UI.label("ОРУЖИЕ  /  запас патронов ∞", 20))
	for i in range(Equipment.WEAPONS.size()):
		var weapon: Dictionary = Equipment.WEAPONS[i]
		var text := (
			"%s   /   урон %d   /   магазин %d   /   ВЗЯТЬ"
			% [weapon["name"], weapon["damage"], weapon["mag"]]
		)
		shop_content.add_child(UI.button(text, select_weapon.bind(i)))
	shop_content.add_child(UI.label("БРОНЯ  /  поглощает часть урона, пока есть прочность", 20))
	for i in range(10):
		var text := (
			"%02d  %s   /   защита %d%%   /   прочность %d   /   НАДЕТЬ"
			% [
				i + 1,
				Equipment.ARMOR_NAMES[i],
				roundi(Equipment.armor_protection(i) * 100),
				Equipment.armor_capacity(i)
			]
		)
		shop_content.add_child(UI.button(text, select_armor.bind(i)))
	shop_content.add_child(UI.button("АПТЕЧКА  /  Восстановить HP и стамину", heal))
	var row := HBoxContainer.new()
	column.add_child(row)
	var resume := UI.button("ПРОДОЛЖИТЬ", close_overlay)
	resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(resume)
	row.add_child(
		UI.button("ГЛАВНОЕ МЕНЮ", func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	)
	overlay.hide()


func select_weapon(index: int) -> void:
	player.equip_weapon(index)
	update_selection()


func select_armor(index: int) -> void:
	player.equip_armor(index)
	update_selection()


func heal() -> void:
	player.hp = 100.0
	player.stamina = 100.0
	player.exhausted = false
	update_selection()


func update_selection() -> void:
	selection.text = (
		"Экипировано: %s  +  %s  |  HP %d"
		% [
			Equipment.WEAPONS[player.weapon_index]["name"],
			Equipment.ARMOR_NAMES[player.armor_tier],
			player.hp
		]
	)


func open_overlay(shop: bool) -> void:
	reset_fingers()
	player.blocked = true
	player.velocity = Vector3.ZERO
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	overlay_title.text = "ОРУЖЕЙНАЯ / БЕСПЛАТНАЯ ТРЕНИРОВКА" if shop else "ПАУЗА / ТРЕНИРОВКА"
	shop_content.visible = shop
	update_selection()
	overlay.show()


func close_overlay() -> void:
	overlay.hide()
	player.blocked = false
	if not mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	layout_controls()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.is_action_pressed("shop"):
			if overlay.visible:
				close_overlay()
			else:
				open_overlay(event.keycode != KEY_ESCAPE)
			get_viewport().set_input_as_handled()
			return
	if not mobile or player.blocked:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			# Leave the top toolbar to Godot's GUI input handling.
			if event.position.y < 90:
				return
			var action := ""
			for key in controls:
				if controls[key].has_point(event.position):
					action = key
					break
			if not action.is_empty():
				held[event.index] = action
				if action == "jump":
					player.request_jump()
				if action == "reload":
					player.start_reload()
			elif event.position.x < get_viewport_rect().size.x * 0.45 and move_finger == -1:
				move_finger = event.index
				stick_origin = event.position
				stick_tip = event.position
			elif event.position.x >= get_viewport_rect().size.x * 0.45 and look_finger == -1:
				look_finger = event.index
		else:
			held.erase(event.index)
			if event.index == move_finger:
				move_finger = -1
				player.touch_move = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
		player.touch_fire = held.values().has("fire")
		player.touch_crouch = held.values().has("crouch")
		player.touch_sprint = held.values().has("sprint")
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			var displacement: Vector2 = (event.position - stick_origin).limit_length(70.0)
			stick_tip = stick_origin + displacement
			player.touch_move = displacement / 70.0
		elif event.index == look_finger:
			player.look(event.relative * player.touch_sensitivity)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	var screen := get_viewport_rect().size
	var center := screen / 2.0
	if player.damage_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0.9, 0.1, 0.1, player.damage_flash * 0.65))
	draw_style_box(UI.panel(Color("101f2a")), Rect2(20, 20, 600, 64))
	text_at(Vector2(38, 46), "CVO  /  ТРЕНИРОВКА", 22, Color("77e2c3"))
	text_at(Vector2(38, 70), "ПОПАДАНИЯ %03d   /   B оружейная   /   Esc пауза" % player.score, 16)
	draw_style_box(UI.panel(Color("101f2a")), Rect2(20, screen.y - 124, 410, 104))
	bar(Vector2(38, screen.y - 99), "HP", player.hp, 100.0, Color("ee8278"))
	bar(
		Vector2(38, screen.y - 69),
		"БРОНЯ",
		player.armor,
		Equipment.armor_capacity(player.armor_tier),
		Color("7ab9ed")
	)
	bar(Vector2(38, screen.y - 39), "БЕГ", player.stamina, 100.0, Color("74e3b8"))
	draw_style_box(UI.panel(Color("101f2a")), Rect2(screen.x - 290, screen.y - 124, 270, 104))
	text_at(
		Vector2(screen.x - 270, screen.y - 94),
		str(Equipment.WEAPONS[player.weapon_index]["name"]),
		20,
		Color("77e2c3")
	)
	text_at(Vector2(screen.x - 270, screen.y - 57), "%02d / ∞" % player.ammo, 32)
	var info := (
		"R  ПЕРЕЗАРЯДКА" if player.reload_left <= 0 else "ПЕРЕЗАРЯДКА  %.1f" % player.reload_left
	)
	text_at(Vector2(screen.x - 270, screen.y - 32), info, 15)
	if not mobile:
		text_at(Vector2(454, screen.y - 32), "SHIFT бег   •   CTRL присесть   •   ЛКМ огонь", 16)
	if not player.blocked:
		# Project the actual angular spread to screen pixels.
		var gap := clampf(
			(
				tan(deg_to_rad(player.spread_degrees()))
				/ tan(deg_to_rad(player.camera.fov * 0.5))
				* screen.y
				* 0.5
			),
			5.0,
			100.0
		)
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			draw_line(center + direction * gap, center + direction * (gap + 7), Color("e5f8ef"), 2)
		if player.hit_flash > 0.0:
			for direction in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(center + direction * 5, center + direction * 11, Color("ffcd76"), 3)
	if mobile and not player.blocked:
		var origin := stick_origin if move_finger != -1 else Vector2(120, screen.y - 215)
		draw_circle(origin, 75, Color(1, 1, 1, 0.15))
		draw_circle(stick_tip if move_finger != -1 else origin, 28, Color(1, 1, 1, 0.5))
		var captions := {
			"fire": "ОГОНЬ",
			"jump": "ПРЫЖОК",
			"crouch": "ПРИСЕСТЬ",
			"reload": "ЗАРЯДИТЬ",
			"sprint": "БЕГ"
		}
		for action in controls:
			var rect: Rect2 = controls[action]
			draw_style_box(UI.panel(Color("254a58")), rect)
			text_at(rect.position + Vector2(10, 43), captions[action], 18)


func bar(point: Vector2, caption: String, value: float, maximum: float, color: Color) -> void:
	text_at(point + Vector2(0, 5), caption, 16, color)
	draw_rect(Rect2(point + Vector2(80, -9), Vector2(235, 9)), Color("2c414c"))
	draw_rect(
		Rect2(point + Vector2(80, -9), Vector2(235 * clampf(value / maximum, 0, 1), 9)), color
	)
	text_at(point + Vector2(330, 5), "%d" % ceili(value), 16)


func text_at(point: Vector2, value: String, size: int, color: Color = Color("edf4ef")) -> void:
	draw_string(ThemeDB.fallback_font, point, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func reset_fingers() -> void:
	move_finger = -1
	look_finger = -1
	held.clear()
	player.reset_touch()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(overlay):
		open_overlay(false)
