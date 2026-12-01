extends CharacterBody3D
## All lengths are in metres. Change these values to tune the controller.
@export var walk_speed: float = 5.0
@export var crouch_speed: float = 2.5
@export var jump_speed: float = 6.0
@export var gravity: float = 18.0
@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.004

const STANDING_HEIGHT: float = 1.8
const CROUCH_HEIGHT: float = 1.1
const RADIUS: float = 0.3
var touch_move: Vector2 = Vector2.ZERO
var touch_crouch: bool = false
var jump_requested: bool = false
var crouched: bool = false
var collider: CollisionShape3D
var head: Node3D
var camera: Camera3D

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
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)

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
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (STANDING_HEIGHT / 2.0 + 0.02))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _physics_process(delta: float) -> void:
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
	var speed: float = crouch_speed if crouched else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	if (Input.is_action_just_pressed("jump") or jump_requested) and is_on_floor() and not crouched:
		velocity.y = jump_speed
	jump_requested = false
	move_and_slide()
	if global_position.y < -20.0:
		global_position = Vector3(0, 2, 6)
		velocity = Vector3.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		touch_move = Vector2.ZERO
		touch_crouch = false
		jump_requested = false
