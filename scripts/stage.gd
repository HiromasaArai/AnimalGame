
extends Node3D
class_name Stage

# ステージ設定
@export var plaza_size := 30.0
@export var corridor_length := 20.0
@export var corridor_width := 10.0
@export var floor_thickness := 0.5

# 外周の壁設定
@export var wall_height := 5.0
@export var wall_thickness := 1.0


## ステージを生成する。
func _ready() -> void:
	create_stage()


## ステージ全体を生成する。
func create_stage() -> void:
	_create_floor()
	_create_walls()


## 床を生成する。
func _create_floor() -> void:

	# 広場A（左側）
	_create_floor_piece(
		Vector3(-plaza_size / 2.0 - corridor_length / 2.0, -floor_thickness / 2.0, 0),
		Vector3(plaza_size, floor_thickness, plaza_size)
	)

	# 中央の通路
	_create_floor_piece(
		Vector3(0, -floor_thickness / 2.0, 0),
		Vector3(corridor_length, floor_thickness, corridor_width)
	)

	# 広場B（右側）
	_create_floor_piece(
		Vector3(plaza_size / 2.0 + corridor_length / 2.0, -floor_thickness / 2.0, 0),
		Vector3(plaza_size, floor_thickness, plaza_size)
	)


## 床の一部分を生成する。
func _create_floor_piece(
	floor_position: Vector3,
	floor_size: Vector3
) -> void:

	var floor_body := StaticBody3D.new()

	var floor_mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = floor_size

	floor_mesh.mesh = box_mesh

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.32, 0.22)
	material.roughness = 1.0

	floor_mesh.material_override = material
	floor_body.add_child(floor_mesh)

	# 当たり判定
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = floor_size

	collision.shape = box_shape
	floor_body.add_child(collision)

	floor_body.position = floor_position

	add_child(floor_body)


## ステージの外周に見えない壁を生成する。
func _create_walls() -> void:

	var half_plaza := plaza_size / 2.0
	var half_width := plaza_size / 2.0
	var half_corridor := corridor_width / 2.0

	var left_center := -plaza_size / 2.0 - corridor_length / 2.0
	var right_center := plaza_size / 2.0 + corridor_length / 2.0

	# 左側広場の外壁（左端）
	_create_wall(
		Vector3(-plaza_size - corridor_length / 2.0, wall_height / 2.0, 0),
		Vector3(wall_thickness, wall_height, plaza_size)
	)

	# 右側広場の外壁（右端）
	_create_wall(
		Vector3(plaza_size + corridor_length / 2.0, wall_height / 2.0, 0),
		Vector3(wall_thickness, wall_height, plaza_size)
	)

	# ステージ上側の壁
	_create_wall(
		Vector3(left_center, wall_height / 2.0, half_width),
		Vector3(plaza_size, wall_height, wall_thickness)
	)

	_create_wall(
		Vector3(0, wall_height / 2.0, half_corridor),
		Vector3(corridor_length, wall_height, wall_thickness)
	)

	_create_wall(
		Vector3(right_center, wall_height / 2.0, half_width),
		Vector3(plaza_size, wall_height, wall_thickness)
	)

	# ステージ下側の壁
	_create_wall(
		Vector3(left_center, wall_height / 2.0, -half_width),
		Vector3(plaza_size, wall_height, wall_thickness)
	)

	_create_wall(
		Vector3(0, wall_height / 2.0, -half_corridor),
		Vector3(corridor_length, wall_height, wall_thickness)
	)

	_create_wall(
		Vector3(right_center, wall_height / 2.0, -half_width),
		Vector3(plaza_size, wall_height, wall_thickness)
	)


## 見えない壁を生成する。
func _create_wall(
	wall_position: Vector3,
	wall_size: Vector3
) -> void:

	var wall := StaticBody3D.new()
	wall.position = wall_position

	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = wall_size

	collision.shape = box_shape
	wall.add_child(collision)

	add_child(wall)
