extends Area3D
class_name Gate

# ゲートの活性状態
var is_active := true

# 当たり判定
var _collision: CollisionShape3D

# 見た目のマテリアル
var _frame_material: StandardMaterial3D


func _ready() -> void:
	_create_collision()
	_create_visual()

	# 初期状態を反映
	_apply_active_state()


# ゲートを活性化する
func activate() -> void:
	set_active(true)


# ゲートを不活性化する
func deactivate() -> void:
	set_active(false)


# ゲートの活性状態を設定する
func set_active(value: bool) -> void:
	is_active = value

	# ノード生成前に呼ばれた場合も状態を保持する
	if not is_node_ready():
		return

	_apply_active_state()


# 活性状態を見た目と当たり判定に反映する
func _apply_active_state() -> void:

	# 当たり判定を切り替える
	monitoring = is_active

	if is_instance_valid(_collision):
		_collision.set_deferred("disabled", not is_active)

	# 見た目を切り替える
	if is_instance_valid(_frame_material):
		if is_active:
			# 活性時：青く発光
			_frame_material.albedo_color = Color(0.15, 0.65, 0.95)
			_frame_material.emission_enabled = true
			_frame_material.emission = Color(0.1, 0.4, 1.0)
			_frame_material.emission_energy_multiplier = 2.0
		else:
			# 不活性時：暗い灰色
			_frame_material.albedo_color = Color(0.12, 0.14, 0.16)
			_frame_material.emission_enabled = false


# ゲートの当たり判定を生成
func _create_collision() -> void:
	_collision = CollisionShape3D.new()
	var box_shape := BoxShape3D.new()

	box_shape.size = Vector3(3, 3, 3)

	_collision.shape = box_shape
	add_child(_collision)


# ゲートの見た目を生成
func _create_visual() -> void:
	_frame_material = StandardMaterial3D.new()

	# 左側の柱
	_add_frame_piece(
		Vector3(-1.2, 0, 0),
		Vector3(0.3, 3, 0.3),
		_frame_material
	)

	# 右側の柱
	_add_frame_piece(
		Vector3(1.2, 0, 0),
		Vector3(0.3, 3, 0.3),
		_frame_material
	)

	# 上側の梁
	_add_frame_piece(
		Vector3(0, 1.35, 0),
		Vector3(2.7, 0.3, 0.3),
		_frame_material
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
