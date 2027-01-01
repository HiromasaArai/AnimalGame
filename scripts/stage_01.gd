
extends Stage
class_name Stage01

const EnemyScript = preload("res://scripts/enemy.gd")


## エリア1の床配置を登録する。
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


func _ready() -> void:
	# ステージ構造を生成
	create_stage()

	print("Stage01: 床領域数 = ", _floor_regions.size())
	print("Stage01: 子ノード数 = ", get_child_count())

	# 赤・濃・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.RED,
		EnemyScript.EnemyDensity.DARK,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(-15, 1, 0),
		90.0,
		"E001"
	)

	# 青・淡・外来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.BLUE,
		EnemyScript.EnemyDensity.LIGHT,
		EnemyScript.EnemyOrigin.FOREIGN,
		Vector3(15, 0.7, -4),
		180,
		"E002"
	)

	# 青・淡・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.BLUE,
		EnemyScript.EnemyDensity.LIGHT,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(20, 5, 10),
		0,
		"E003"
	)


# ゲートの配置位置
func _get_gate_position() -> Vector3:
	return Vector3(38, 1.5, 0)


# ゲートの向き
func _get_gate_rotation_y() -> float:
	return 90
