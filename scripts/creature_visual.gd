
extends Node3D

# 頭の設定
@export var head_size := Vector3(1.0, 1.0, 1.0)
@export var head_color := Color(0.85, 0.75, 0.55)

# 肉（板）の設定
@export var meat_size := Vector3(1.0, 0.12, 1.0)
@export var meat_color := Color(0.75, 0.30, 0.16)

# 目の設定
@export var eye_size := Vector3(0.12, 0.30, 0.04)
@export var eye_color := Color(0.05, 0.05, 0.05)

var _meat_count := 0


func _ready() -> void:
	create_creature()


# 生物を生成
func create_creature() -> void:
	var head := _create_head()

	# Vector3(-左/+右, -下/+上, -前/+後)
	# 1枚目：頭の上 meat_top
	add_meat(
		head,
		Vector3(0.0, 1.0, 0.2),
		Vector3(60, 0, 0)
	)

	# 2枚目：頭の左側 meat_left
	add_meat(
		head,
		Vector3(-1, 0, 0)
	)

	# 3枚目：頭の右側 meat_right
	add_meat(
		head,
		Vector3(1, 0, 0)
	)

	# 4枚目：右側の手前
	#add_meat(
	#	meat_right,
	#	Vector3(0.0, 0.0, -0.72)
	#)

	# Vector3(-左/+右, -下/+上, -前/+後)
	# 5枚目：頭の下
	add_meat(
		head,
		Vector3(0, -0.5, 1.0)
	)

	# 6枚目：左側からさらに外側
	#add_meat(
	#	meat_left,
	#	Vector3(-0.72, 0.0, 0.0)
	#)

	# 顔を生成
	_create_face(head)


# 頭を生成
func _create_head() -> Node3D:
	var head := Node3D.new()
	head.name = "Head"

	add_child(head)

	_create_box(
		head,
		"HeadMesh",
		head_size,
		head_color,
		Vector3.ZERO
	)

	return head


# 肉を追加
func add_meat(
	parent_node: Node3D,
	local_position: Vector3,
	local_rotation: Vector3 = Vector3.ZERO
) -> Node3D:

	var meat := Node3D.new()

	_meat_count += 1
	meat.name = "Meat_%02d" % _meat_count
	meat.position = local_position

	# 回転角度を設定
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


# 顔を生成
func _create_face(head: Node3D) -> void:
	_create_box(
		head,
		"Eye_Left",
		eye_size,
		eye_color,
		Vector3(-0.20, 0.12, -0.52)
	)

	_create_box(
		head,
		"Eye_Right",
		eye_size,
		eye_color,
		Vector3(0.20, 0.12, -0.52)
	)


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
