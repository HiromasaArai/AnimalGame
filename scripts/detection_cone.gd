extends Node3D

# 判定対象の所有者
var _owner_node: Node3D

# 判定パラメータ
var horizontal_angle := 90.0
var vertical_angle := 60.0
var detection_range := 5.0

# 表示設定
var show_visual := true
var visual_height := 0.0

# 表示用メッシュ
var _detection_visual: MeshInstance3D


# 初期化
func setup(
	owner_node: Node3D,
	h_angle: float,
	v_angle: float,
	range_value: float,
	visible_area: bool = true
) -> void:
	_owner_node = owner_node

	horizontal_angle = clampf(h_angle, 0.0, 360.0)
	vertical_angle = clampf(v_angle, 0.0, 180.0)
	detection_range = maxf(range_value, 0.0)

	show_visual = visible_area

	# 親の拡大縮小の影響を受けない
	top_level = true

	# 扇形を生成
	if show_visual:
		_create_visual()

	# 初期位置を設定
	_update_transform()


# 扇形の表示を生成
func _create_visual() -> void:
	_detection_visual = MeshInstance3D.new()

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.1, 0.6, 1.0, 0.45)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)

	var segments := 40
	var half_angle := horizontal_angle / 2.0

	for i in range(segments):
		var angle1 := deg_to_rad(
			-half_angle + horizontal_angle * float(i) / segments
		)

		var angle2 := deg_to_rad(
			-half_angle + horizontal_angle * float(i + 1) / segments
		)

		var point1 := Vector3(
			sin(angle1) * detection_range,
			0,
			-cos(angle1) * detection_range
		)

		var point2 := Vector3(
			sin(angle2) * detection_range,
			0,
			-cos(angle2) * detection_range
		)

		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_add_vertex(point1)
		mesh.surface_add_vertex(point2)

	mesh.surface_end()

	_detection_visual.mesh = mesh
	add_child(_detection_visual)


# 毎フレーム実行
func _process(_delta: float) -> void:
	if not is_instance_valid(_owner_node):
		queue_free()
		return

	_update_transform()


# 所有者に位置と向きを合わせる
func _update_transform() -> void:
	if not is_instance_valid(_owner_node):
		return

	global_position = (
		_owner_node.global_position
		+ Vector3(0, visual_height, 0)
	)

	global_rotation = _owner_node.global_rotation


# 判定範囲内の対象を取得
func get_detected_targets(
	group_name: StringName = &"creatures_enemy"
) -> Array[Node3D]:

	var detected_targets: Array[Node3D] = []

	if not is_instance_valid(_owner_node):
		return detected_targets

	var forward := -_owner_node.global_transform.basis.z
	forward.y = 0
	forward = forward.normalized()

	var horizontal_limit := cos(
		deg_to_rad(horizontal_angle / 2.0)
	)

	for node in get_tree().get_nodes_in_group(group_name):
		if not is_instance_valid(node):
			continue

		var target := node as Node3D

		if target == null or target == _owner_node:
			continue

		var offset := target.global_position - _owner_node.global_position
		var distance := offset.length()

		# 距離判定
		if distance > detection_range:
			continue

		if distance < 0.001:
			continue

		# 水平方向の判定
		var horizontal_offset := Vector3(offset.x, 0, offset.z)
		var horizontal_distance := horizontal_offset.length()

		var horizontal_dot := 1.0

		if horizontal_distance > 0.001:
			var direction := horizontal_offset / horizontal_distance
			horizontal_dot = forward.dot(direction)

		if horizontal_dot < horizontal_limit:
			continue

		# 垂直方向の判定
		var vertical_difference := rad_to_deg(
			atan2(offset.y, horizontal_distance)
		)

		if absf(vertical_difference) > vertical_angle / 2.0:
			continue

		detected_targets.append(target)

	return detected_targets
