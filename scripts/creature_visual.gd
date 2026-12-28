
extends "res://scripts/creature_visual_base.gd"

# 頭の設定
@export var head_size := Vector3(1.0, 1.0, 1.0)
@export var head_color := Color(0.85, 0.75, 0.55)

# 目の設定
@export var eye_size := Vector3(0.12, 0.30, 0.04)
@export var eye_color := Color(0.05, 0.05, 0.05)


func _ready() -> void:
	create_creature()


# 生物を生成
func create_creature() -> void:
	var head := _create_head()

	# Vector3(-左/+右, -下/+上, -前/+後)

	# 1枚目：頭の上
	add_meat(
		head,
		Vector3(0.0, 1.0, 0.2),
		Vector3(60, 0, 0)
	)

	# 2枚目：頭の左側
	add_meat(
		head,
		Vector3(-1, 0, 0)
	)

	# 3枚目：頭の右側
	add_meat(
		head,
		Vector3(1, 0, 0)
	)

	# 4枚目：右側の手前
	#add_meat(
	#	meat_right,
	#	Vector3(0.0, 0.0, -0.72)
	#)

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
