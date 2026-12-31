extends Area3D
class_name Gate


func _ready() -> void:
	_create_collision()
	_create_visual()


# ゲートの当たり判定を生成
func _create_collision() -> void:
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()

	box_shape.size = Vector3(3, 3, 3)

	collision.shape = box_shape
	add_child(collision)


# ゲートの見た目を生成
func _create_visual() -> void:
	var frame_material := StandardMaterial3D.new()
	frame_material.albedo_color = Color(0.15, 0.65, 0.95)
	frame_material.emission_enabled = true
	frame_material.emission = Color(0.1, 0.4, 1.0)
	frame_material.emission_energy_multiplier = 2.0

	# 左側の柱
	_add_frame_piece(
		Vector3(-1.2, 0, 0),
		Vector3(0.3, 3, 0.3),
		frame_material
	)

	# 右側の柱
	_add_frame_piece(
		Vector3(1.2, 0, 0),
		Vector3(0.3, 3, 0.3),
		frame_material
	)

	# 上側の梁
	_add_frame_piece(
		Vector3(0, 1.35, 0),
		Vector3(2.7, 0.3, 0.3),
		frame_material
	)


# ゲートの部品を追加
func _add_frame_piece(
	piece_position: Vector3,
	piece_size: Vector3,
	material: StandardMaterial3D
) -> void:

	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()

	box_mesh.size = piece_size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	mesh_instance.position = piece_position

	add_child(mesh_instance)
