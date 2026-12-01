extends CharacterBody3D
## All lengths are in metres. Change these values to tune the controller.
const Equipment = preload("res://scripts/equipment.gd")
const STANDING_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.1
const RADIUS: float = 0.3

@export var walk_speed: float = 5.0
@export var crouch_speed: float = 2.5
@export var jump_speed: float = 6.0
@export var gravity: float = 18.0
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.004

var touch_move: Vector2 = Vector2.ZERO
var touch_crouch: bool = false
var jump_requested: bool = false
var crouched: bool = false
var collider: CollisionShape3D
var head: Node3D
var camera: Camera3D
var hp: float = 100.0
var stamina: float = 100.0
var armor_tier: int = 0
var armor: float = 40.0
var exhausted: bool = false
var sprinting: bool = false
var touch_sprint: bool = false
var touch_fire: bool = false
var blocked: bool = false
var weapon_index: int = 0
var ammo: int = 30
var reload_left: float = 0.0
var shot_cooldown: float = 0.0
var bloom: float = 0.0
var hit_flash: float = 0.0
var damage_flash: float = 0.0
var score: int = 0
var gun: Node3D
var muzzle: MeshInstance3D
var flash_left: float = 0.0
var mobile: bool = false


func _ready() -> void:
	name = "Player"
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.2
	collider = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = STANDING_HEIGHT
	collider.shape = capsule
	collider.position.y = STANDING_HEIGHT / 2.0
	add_child(collider)
	head = Node3D.new()
	head.position.y = STANDING_HEIGHT - 0.15
	add_child(head)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 75.0
	camera.near = 0.05
	head.add_child(camera)
	mobile = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	build_weapon()
	if not mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if blocked:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not mobile:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)
	if event.is_action_pressed("reload"):
		start_reload()


func look(delta_look: Vector2) -> void:
	rotate_y(-delta_look.x)
	head.rotation.x = clampf(head.rotation.x - delta_look.y, deg_to_rad(-85.0), deg_to_rad(85.0))


func request_jump() -> void:
	jump_requested = true


func can_stand() -> bool:
	# Test the entire standing capsule; don't push the player into a low ceiling.
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = STANDING_HEIGHT - 0.04
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(
		Basis.IDENTITY, global_position + Vector3.UP * (STANDING_HEIGHT / 2.0 + 0.02)
	)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _physics_process(delta: float) -> void:
	if blocked:
		return
	update_weapon(delta)
	var wants_crouch := Input.is_action_pressed("crouch") or touch_crouch
	if wants_crouch:
		crouched = true
	elif crouched and can_stand():
		crouched = false
	var height: float = CROUCH_HEIGHT if crouched else STANDING_HEIGHT
	collider.shape.height = height
	collider.position.y = height / 2.0
	head.position.y = move_toward(head.position.y, height - 0.15, delta * 6.0)
	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move.length_squared() > movement.length_squared():
		movement = touch_move
	var direction := global_basis * Vector3(movement.x, 0.0, movement.y)
	if stamina <= 0.0:
		exhausted = true
	elif stamina >= 25.0:
		exhausted = false
	sprinting = (
		(Input.is_action_pressed("sprint") or touch_sprint)
		and not crouched
		and not exhausted
		and movement.length() > 0.1
		and is_on_floor()
	)
	stamina = clampf(stamina + (-25.0 if sprinting else 18.0) * delta, 0.0, 100.0)
	var speed: float = crouch_speed if crouched else (8.5 if sprinting else walk_speed)
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	if (Input.is_action_just_pressed("jump") or jump_requested) and is_on_floor() and not crouched:
		velocity.y = jump_speed
	jump_requested = false
	move_and_slide()
	if global_position.y < -20.0:
		respawn()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		reset_touch()


func reset_touch() -> void:
	touch_move = Vector2.ZERO
	touch_crouch = false
	touch_sprint = false
	touch_fire = false
	jump_requested = false


func equip_weapon(index: int) -> void:
	weapon_index = clampi(index, 0, Equipment.WEAPONS.size() - 1)
	ammo = int(Equipment.WEAPONS[weapon_index]["mag"])
	reload_left = 0.0
	shot_cooldown = 0.2
	bloom = 0.0
	build_weapon()


func equip_armor(tier: int) -> void:
	armor_tier = clampi(tier, 0, 9)
	armor = Equipment.armor_capacity(armor_tier)


func take_damage(amount: float) -> void:
	if blocked or amount <= 0.0:
		return
	var absorbed := minf(armor, amount * Equipment.armor_protection(armor_tier))
	armor -= absorbed
	hp = maxf(0.0, hp - (amount - absorbed))
	damage_flash = 0.3
	if hp <= 0.0:
		respawn()


func respawn() -> void:
	global_position = Vector3(0, 2, 6)
	velocity = Vector3.ZERO
	hp = 100.0
	stamina = 100.0
	exhausted = false
	equip_armor(armor_tier)
	equip_weapon(weapon_index)
	reset_touch()


func start_reload() -> void:
	if blocked or reload_left > 0.0 or ammo == int(Equipment.WEAPONS[weapon_index]["mag"]):
		return
	reload_left = float(Equipment.WEAPONS[weapon_index]["reload"])


func spread_degrees() -> float:
	var value: float = float(Equipment.WEAPONS[weapon_index]["spread"]) + bloom
	if Vector2(velocity.x, velocity.z).length() > 0.5:
		value += 1.5 if not sprinting else 3.5
	if not is_on_floor():
		value += 3.0
	if crouched:
		value *= 0.55
	return value


func update_weapon(delta: float) -> void:
	shot_cooldown = maxf(0.0, shot_cooldown - delta)
	bloom = maxf(0.0, bloom - delta * 2.5)
	hit_flash = maxf(0.0, hit_flash - delta)
	damage_flash = maxf(0.0, damage_flash - delta)
	flash_left = maxf(0.0, flash_left - delta)
	muzzle.visible = flash_left > 0.0
	gun.position.z = move_toward(gun.position.z, 0.0, delta * 0.5)
	gun.rotation.x = -0.3 if reload_left > 0.0 else 0.0
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left == 0.0:
			ammo = int(Equipment.WEAPONS[weapon_index]["mag"])
		return
	var trigger := (
		touch_fire
		or (
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		)
	)
	if trigger and shot_cooldown <= 0.0:
		if ammo > 0:
			shoot()
		else:
			start_reload()


func shoot() -> void:
	var weapon: Dictionary = Equipment.WEAPONS[weapon_index]
	ammo -= 1
	shot_cooldown = float(weapon["interval"])
	# Uniform disk sampling gives a circular, rather than square, cone of spread.
	var radius := tan(deg_to_rad(spread_degrees())) * sqrt(randf())
	var angle := randf() * TAU
	var direction := (
		(camera.global_basis * Vector3(cos(angle) * radius, sin(angle) * radius, -1.0)).normalized()
	)
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100.0, 1)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var object: Object = hit["collider"]
		if object.has_method("take_damage"):
			object.call("take_damage", float(weapon["damage"]))
			hit_flash = 0.15
			score += 1
		impact(hit["position"])
	bloom = minf(5.0, bloom + float(weapon["bloom"]))
	gun.position.z = 0.045
	flash_left = 0.045
	muzzle.visible = true


func impact(point: Vector3) -> void:
	var marker := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.08
	marker.mesh = cube
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffe4a0")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = material
	get_parent().add_child(marker)
	marker.global_position = point
	get_tree().create_timer(0.18).timeout.connect(marker.queue_free)


func build_weapon() -> void:
	if is_instance_valid(gun):
		gun.free()
	gun = Node3D.new()
	camera.add_child(gun)
	var wood: Color = Equipment.WEAPONS[weapon_index]["color"]
	var metal := Color("263541")
	var length: float = 0.24 if weapon_index == 1 else 0.55
	gun_part(Vector3(0.28, -0.23, -0.45), Vector3(0.13, 0.13, length), metal)
	gun_part(Vector3(0.28, -0.32, -0.28), Vector3(0.09, 0.22, 0.12), wood)
	if weapon_index != 1:
		gun_part(Vector3(0.28, -0.23, -0.63), Vector3(0.15, 0.12, 0.24), wood)
		var magazine := gun_part(Vector3(0.28, -0.37, -0.48), Vector3(0.09, 0.23, 0.14), metal)
		magazine.rotation.x = -0.22
		gun_part(Vector3(0.28, -0.23, -0.87), Vector3(0.055, 0.055, 0.28), metal)
	gun_part(Vector3(0.28, -0.14, -0.50), Vector3(0.035, 0.055, 0.04), metal)
	var tip: float = -0.62 if weapon_index == 1 else -1.03
	muzzle = gun_part(Vector3(0.28, -0.23, tip), Vector3(0.10, 0.10, 0.14), Color("ffd37c"))
	muzzle.visible = false


func gun_part(center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = center
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	part.material_override = material
	gun.add_child(part)
	return part
