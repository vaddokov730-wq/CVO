extends StaticBody3D
var hp: float = 100.0
var recovery: float = 0.0
var label: Label3D
var visual: MeshInstance3D


func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.6, 0.35)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	visual = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ec9367")
	visual.material_override = material
	add_child(visual)
	label = Label3D.new()
	label.position.y = 1.15
	label.font_size = 42
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
	update_label()


func take_damage(amount: float) -> void:
	if recovery > 0.0:
		return
	hp = maxf(0.0, hp - amount)
	if hp == 0.0:
		recovery = 2.0
		visual.hide()
		collision_layer = 0
	update_label()


func _process(delta: float) -> void:
	if recovery > 0.0:
		recovery = maxf(0.0, recovery - delta)
		if recovery == 0.0:
			hp = 100.0
			visual.show()
			collision_layer = 1
			update_label()


func update_label() -> void:
	label.text = "МИШЕНЬ / %d" % int(hp) if hp > 0.0 else "ПОРАЖЕНА • 2 сек"
