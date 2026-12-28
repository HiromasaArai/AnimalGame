
extends Node3D

# 肉（板）の設定
@export var meat_size := Vector3(1.0, 0.12, 1.0)
@export var meat_color := Color(0.75, 0.30, 0.16)

var _meat_count := 0


# 肉を追加する共通処理
func add_meat(
	parent_node: Node3D,
	local_position: Vector3,
	local_rotation: Vector3 = Vector3.ZERO
) -> Node3D:

	var meat := Node3D.new()

	_meat_count += 1
	meat.name = "Meat_%02d" % _meat_count
	meat.position = local_position

	meat.rotation_degrees = local_rotation

	parent_node.add_child(meat)

	_create_box(
		meat,
		"MeatMesh",
		meat_size,
		meat_color,
		Vector3.ZERO
	)

	return meat


# 直方体を生成する共通処理
func _create_box(
	parent_node: Node3D,
	node_name: String,
	box_size: Vector3,
	color: Color,
	local_position: Vector3
) -> MeshInstance3D:

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name

	var mesh := BoxMesh.new()
	mesh.size = box_size

	mesh_instance.mesh = mesh
	mesh_instance.position = local_position

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0

	mesh_instance.material_override = material

	parent_node.add_child(mesh_instance)

	return mesh_instance
