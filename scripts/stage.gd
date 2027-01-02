
extends Node3D
class_name Stage

# ゲートのスクリプトを読み込みます
const GateScript = preload("res://scripts/gate.gd")


# ステージからゲートに入ったことを通知するシグナルを追加します
signal gate_body_entered(body: Node3D)

## 敵の配置を要求するシグナル。
##
## [param color] 敵の基本色[br]
## [param density] 敵の濃淡[br]
## [param origin] 在来種・外来種の区分[br]
## [param spawn_position] 敵の配置位置[br]
## [param spawn_rotation_y] 敵の向いている方向[br]
## [param debug_id] デバッグ用識別番号。空文字の場合は表示しない。[br]
signal enemy_spawn_requested(
	color: int,
	density: int,
	origin: int,
	spawn_position: Vector3,
	spawn_rotation_y: float,
	debug_id: String
)

# ステージ設定
@export var plaza_size := 30.0
@export var corridor_length := 20.0
@export var corridor_width := 10.0
@export var floor_thickness := 0.5

# 外周の壁設定
@export var wall_height := 5.0
@export var wall_thickness := 1.0

# 床の配置情報
# Rect2のXをワールドX、YをワールドZとして使用する。
var _floor_regions: Array[Rect2] = []

# ゲートのインスタンス
var _gate: Gate


## ステージを生成する。
func _ready() -> void:
	create_stage()


## ステージ全体を生成する。
func create_stage() -> void:
	_create_floor()
	_create_walls()
	_create_gate()


## 床を生成する。
func _create_floor() -> void:

	_floor_regions.clear()

	# 広場A（左側）
	_add_floor_region(
		Vector2(-plaza_size / 2.0 - corridor_length / 2.0, 0),
		Vector2(plaza_size, plaza_size)
	)

	# 中央の通路
	_add_floor_region(
		Vector2.ZERO,
		Vector2(corridor_length, corridor_width)
	)

	# 広場B（右側）
	_add_floor_region(
		Vector2(plaza_size / 2.0 + corridor_length / 2.0, 0),
		Vector2(plaza_size, plaza_size)
	)

	# 登録された床を生成
	for region in _floor_regions:
		var center := region.get_center()
		var size := region.size

		_create_floor_piece(
			Vector3(center.x, -floor_thickness / 2.0, center.y),
			Vector3(size.x, floor_thickness, size.y)
		)


## 床の配置情報を登録する。
func _add_floor_region(
	center: Vector2,
	size: Vector2
) -> void:

	var region := Rect2(
		center - size / 2.0,
		size
	)

	_floor_regions.append(region)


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


## ステージの外周を計算して壁を生成する。
func _create_walls() -> void:

	for region in _floor_regions:

		var left := region.position.x
		var right := region.end.x
		var top := region.position.y
		var bottom := region.end.y

		# 左側の辺
		_create_boundary_edge(
			Vector2(left, top),
			Vector2(left, bottom),
			Vector2(-1, 0),
			true
		)

		# 右側の辺
		_create_boundary_edge(
			Vector2(right, top),
			Vector2(right, bottom),
			Vector2(1, 0),
			true
		)

		# 上側の辺
		_create_boundary_edge(
			Vector2(left, top),
			Vector2(right, top),
			Vector2(0, -1),
			false
		)

		# 下側の辺
		_create_boundary_edge(
			Vector2(left, bottom),
			Vector2(right, bottom),
			Vector2(0, 1),
			false
		)


## 床の辺を調べ、外側に面している部分だけ壁を生成する。
func _create_boundary_edge(
	start: Vector2,
	finish: Vector2,
	outward: Vector2,
	vertical: bool
) -> void:

	var edge_start := start.y if vertical else start.x
	var edge_end := finish.y if vertical else finish.x

	# 他の床との接続位置で辺を分割する。
	var split_points: Array[float] = [
		edge_start,
		edge_end
	]

	for region in _floor_regions:

		var values: Array[float]

		if vertical:
			values = [region.position.y, region.end.y]
		else:
			values = [region.position.x, region.end.x]

		for value in values:
			if (
				value > edge_start + 0.001
				and value < edge_end - 0.001
			):
				split_points.append(value)

	split_points.sort()

	# 重複した分割位置を除去する。
	var unique_points: Array[float] = []

	for value in split_points:
		if (
			unique_points.is_empty()
			or absf(value - unique_points[-1]) > 0.001
		):
			unique_points.append(value)

	# 分割された各部分を調べる。
	for i in range(unique_points.size() - 1):

		var segment_start := unique_points[i]
		var segment_end := unique_points[i + 1]
		var segment_middle := (segment_start + segment_end) / 2.0

		var midpoint: Vector2

		if vertical:
			midpoint = Vector2(start.x, segment_middle)
		else:
			midpoint = Vector2(segment_middle, start.y)

		# 辺の外側に床が存在するか調べる。
		var outside_point := midpoint + outward * 0.05

		var has_floor := false

		for region in _floor_regions:
			if region.has_point(outside_point):
				has_floor = true
				break

		# 外側に床がなければ外周壁を生成する。
		if not has_floor:

			var segment_length := segment_end - segment_start

			if vertical:
				_create_wall(
					Vector3(midpoint.x, 0, midpoint.y),
					Vector3(
						wall_thickness,
						wall_height,
						segment_length + wall_thickness
					)
				)
			else:
				_create_wall(
					Vector3(midpoint.x, 0, midpoint.y),
					Vector3(
						segment_length + wall_thickness,
						wall_height,
						wall_thickness
					)
				)



## 壁を生成する。
func _create_wall(
	wall_position: Vector3,
	wall_size: Vector3
) -> void:

	var wall := StaticBody3D.new()

	# 壁の位置
	wall.position = Vector3(
		wall_position.x,
		wall_height / 2.0 - floor_thickness / 2.0,
		wall_position.z
	)

	# 壁の見た目
	var wall_mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()

	box_mesh.size = wall_size
	wall_mesh.mesh = box_mesh

	# 壁の色
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.16, 0.20)
	material.roughness = 1.0

	wall_mesh.material_override = material
	wall.add_child(wall_mesh)

	# 当たり判定
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()

	box_shape.size = wall_size
	collision.shape = box_shape

	wall.add_child(collision)

	add_child(wall)


## ゲートの配置位置を取得
func _get_gate_position() -> Vector3:
	return Vector3.ZERO


## ゲートの回転角度を取得
func _get_gate_rotation_y() -> float:
	return 0.0


## ゲートを生成
func _create_gate() -> void:
	_gate = GateScript.new()
	_gate.name = "AreaGate"

	# 配置位置
	_gate.position = _get_gate_position()

	# 向き
	_gate.rotation_degrees.y = _get_gate_rotation_y()

	_gate.body_entered.connect(_on_gate_body_entered)
	add_child(_gate)


## ゲートに物体が入ったとき
func _on_gate_body_entered(body: Node3D) -> void:
	gate_body_entered.emit(body)


## ゲートの活性状態を設定する。
## [param value] true：活性、false：不活性
func set_gate_active(value: bool) -> void:
	if is_instance_valid(_gate):
		_gate.set_active(value)
