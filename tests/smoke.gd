extends SceneTree
## Run: godot --headless --path . --script tests/smoke.gd
const Equipment = preload("res://scripts/equipment.gd")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.free()
	var world: Node3D = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	await process_frame
	var player = world.get_node("Player")
	player.set_physics_process(false)
	assert(Equipment.WEAPONS.size() == 3)
	assert(Equipment.ARMOR_NAMES.size() == 10)
	for tier in range(10):
		player.hp = 100.0
		player.equip_armor(tier)
		var initial: float = player.armor
		player.take_damage(20.0)
		var absorbed: float = 20.0 * Equipment.armor_protection(tier)
		assert(is_equal_approx(player.hp, 80.0 + absorbed))
		assert(is_equal_approx(player.armor, initial - absorbed))
	player.hp = 100.0
	player.armor = 1.0
	player.take_damage(20.0)
	assert(is_equal_approx(player.hp, 81.0))
	assert(is_zero_approx(player.armor))
	player.take_damage(20.0)
	assert(is_equal_approx(player.hp, 61.0))
	player.blocked = true
	player.take_damage(20.0)
	assert(is_equal_approx(player.hp, 61.0))
	player.blocked = false
	for index in range(3):
		player.equip_weapon(index)
		assert(player.ammo == Equipment.WEAPONS[index]["mag"])
		player.shoot()
		assert(player.ammo == int(Equipment.WEAPONS[index]["mag"]) - 1)
		assert(player.bloom > 0.0)
		player.start_reload()
		assert(player.reload_left > 0.0)
		player.update_weapon(3.0)
		assert(player.ammo == Equipment.WEAPONS[index]["mag"])
	player.bloom = 0.0
	player.crouched = false
	var standing: float = player.spread_degrees()
	player.crouched = true
	assert(player.spread_degrees() < standing)
	player.crouched = false
	player.take_damage(1000.0)
	assert(player.hp == 100.0)
	assert(player.global_position.is_equal_approx(Vector3(0, 2, 6)))
	var target = load("res://scripts/target.gd").new()
	world.add_child(target)
	target.take_damage(100.0)
	assert(target.hp == 0.0 and target.collision_layer == 0)
	target._process(2.1)
	assert(target.hp == 100.0 and target.collision_layer == 1)
	print("CVO smoke checks passed")
	world.queue_free()
	await process_frame
	quit()
