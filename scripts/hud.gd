extends Control
## Independent finger IDs allow walking, looking and jumping simultaneously.
const PlayerController = preload("res://scripts/player.gd")
var player: PlayerController
var move_finger: int = -1
var look_finger: int = -1
var crouch_finger: int = -1
var stick_origin := Vector2.ZERO
var stick_tip := Vector2.ZERO
var mobile: bool = false
var jump_rect := Rect2()
var crouch_rect := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	var label := Label.new()
	label.text = "CVO / ПРОТОТИП 01\nWASD — ходьба   •   Пробел — прыжок   •   Ctrl / C — присесть\nМышь — обзор   •   Esc — освободить мышь   •   Клик — вернуться"
	if mobile:
		label.text = "CVO / ПРОТОТИП 01\nСлева — ходьба • Справа — обзор • Кнопки — прыжок и присед"
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
	if mobile:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_delta: float) -> void:
	var screen := get_viewport_rect().size
	jump_rect = Rect2(screen - Vector2(150, 260), Vector2(120, 100))
	crouch_rect = Rect2(screen - Vector2(150, 140), Vector2(120, 100))
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not mobile:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if jump_rect.has_point(event.position):
				player.request_jump()
			elif crouch_rect.has_point(event.position) and crouch_finger == -1:
				crouch_finger = event.index
				player.touch_crouch = true
			elif event.position.x < get_viewport_rect().size.x * 0.45 and move_finger == -1:
				move_finger = event.index
				stick_origin = event.position
				stick_tip = event.position
			elif event.position.x >= get_viewport_rect().size.x * 0.45 and look_finger == -1:
				look_finger = event.index
		else:
			if event.index == move_finger:
				move_finger = -1
				player.touch_move = Vector2.ZERO
			if event.index == look_finger:
				look_finger = -1
			if event.index == crouch_finger:
				crouch_finger = -1
				player.touch_crouch = false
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
	var screen := get_viewport_rect().size
	var center := screen / 2.0
	draw_line(center - Vector2(6, 0), center + Vector2(6, 0), Color.WHITE, 2)
	draw_line(center - Vector2(0, 6), center + Vector2(0, 6), Color.WHITE, 2)
	if not mobile:
		return
	var origin := stick_origin if move_finger != -1 else Vector2(120, screen.y - 130)
	draw_circle(origin, 75, Color(1, 1, 1, 0.15))
	draw_circle(stick_tip if move_finger != -1 else origin, 28, Color(1, 1, 1, 0.5))
	for rect in [jump_rect, crouch_rect]:
		draw_style_box(button_style(), rect)
	var font := ThemeDB.fallback_font
	draw_string(font, jump_rect.position + Vector2(12, 58), "ПРЫЖОК", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_string(font, crouch_rect.position + Vector2(12, 58), "ПРИСЕСТЬ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)

func button_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.16, 0.65)
	style.set_corner_radius_all(12)
	return style

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		move_finger = -1
		look_finger = -1
		crouch_finger = -1
