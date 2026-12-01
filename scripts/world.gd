extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const TargetScript = preload("res://scripts/target.gd")
const HUDScript = preload("res://scripts/hud.gd")
var trainee: PlayerScript
var hazard_timer: float = 0.0


func _ready() -> void:
	setup_input()
	RenderingServer.set_default_clear_color(Color("88b9ce"))
	var environment := WorldEnvironment.new()
	var settings := Environment.new()
	settings.background_mode = Environment.BG_COLOR
	settings.background_color = Color("88b9ce")
	settings.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color = Color.WHITE
	settings.ambient_light_energy = 0.65
	environment.environment = settings
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.1
	add_child(sun)
	# Simple square tiles and block obstacles: no external assets required.
	for x in range(-6, 7):
		for z in range(-6, 7):
			var color := Color("708c65") if (x + z) % 2 == 0 else Color("79966d")
			block(Vector3(x * 2, -0.5, z * 2), Vector3(2, 1, 2), color)
	block(Vector3(-4, 0.2, 0), Vector3(2, 0.4, 2), Color("d7a361"))
	block(Vector3(-4, 0.6, -2), Vector3(2, 1.2, 2), Color("c78954"))
	block(Vector3(-4, 1.0, -4), Vector3(2, 2, 2), Color("af714b"))
	# Tunnel: 1.3 m clearance, so standing players cannot enter.
	block(Vector3(3, 1.0, -2), Vector3(0.5, 2, 4), Color("657985"))
	block(Vector3(6, 1.0, -2), Vector3(0.5, 2, 4), Color("657985"))
	block(Vector3(4.5, 1.55, -2), Vector3(3.5, 0.5, 4), Color("a0b6bd"))
	for x in [-13.0, 13.0]:
		block(Vector3(x, 1, 0), Vector3(1, 3, 27), Color("4d646e"))
	for z in [-13.0, 13.0]:
		block(Vector3(0, 1, z), Vector3(27, 3, 1), Color("4d646e"))
	var player := PlayerScript.new()
	player.position = Vector3(0, 2, 6)
	add_child(player)
	trainee = player
	build_training()
	var hud := HUDScript.new()
	hud.player = player
	add_child(hud)


func block(center: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func setup_input() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"crouch": [KEY_CTRL, KEY_C],
		"sprint": [KEY_SHIFT],
		"reload": [KEY_R],
		"shop": [KEY_B],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func build_training() -> void:
	for x in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		block(Vector3(x, 1.5, -11.8), Vector3(3, 3, 0.4), Color("253b48"))
		var target := TargetScript.new()
		target.position = Vector3(x, 1.3, -10.8)
		add_child(target)
		block(Vector3(x, 0.02, -7), Vector3(0.10, 0.04, 5), Color("d4b775"))
	for z in [1.0, -4.0, -8.0]:
		block(Vector3(0, 0.03, z), Vector3(23, 0.06, 0.08), Color("d5d7ad"))
	block(Vector3(-8, 0.5, 5), Vector3(3, 1, 1), Color("2c7c76"))
	world_label("ОРУЖЕЙНАЯ [B]\nБесплатное снаряжение", Vector3(-8, 2.2, 5), Color("85f3cf"))
	block(Vector3(8.5, 0.015, 6), Vector3(4, 0.03, 4), Color("a84c44"))
	world_label(
		"ПРОВЕРКА БРОНИ\n20 урона / сек\nВыйди из красной зоны",
		Vector3(8.5, 2.4, 6),
		Color("ffb49a")
	)
	world_label("СТРЕЛЬБИЩЕ / МИШЕНИ ВОССТАНАВЛИВАЮТСЯ", Vector3(0, 4, -12), Color("f1dc9b"))
	world_label("ПРЫЖКИ", Vector3(-4, 3, -3), Color.WHITE)
	world_label("ПРИСЯДЬ", Vector3(4.5, 2.4, -2), Color.WHITE)


func world_label(text: String, point: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = point
	label.font_size = 40
	label.pixel_size = 0.009
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(trainee) or trainee.blocked:
		return
	var point: Vector3 = trainee.global_position
	if point.x > 6.5 and point.x < 10.5 and point.z > 4.0 and point.z < 8.0 and point.y < 2.5:
		hazard_timer += delta
		if hazard_timer >= 1.0:
			hazard_timer -= 1.0
			trainee.take_damage(20.0)
	else:
		hazard_timer = 0.0
