
extends Stage
class_name Stage02

const EnemyScript = preload("res://scripts/enemy.gd")


## エリア2専用の床配置を登録する。
func _create_floor() -> void:

	_floor_regions.clear()

	# 広場A（左側）
	_add_floor_region(
		Vector2(-30, 0),
		Vector2(24, 24)
	)

	# 通路A
	_add_floor_region(
		Vector2(-10, 0),
		Vector2(16, 8)
	)

	# 広場B（中央）
	_add_floor_region(
		Vector2(10, 0),
		Vector2(24, 24)
	)

	# 通路B
	_add_floor_region(
		Vector2(30, 0),
		Vector2(16, 8)
	)

	# 広場C（右側）
	_add_floor_region(
		Vector2(50, 0),
		Vector2(24, 24)
	)

	# 登録された床を生成
	for region in _floor_regions:
		var center := region.get_center()
		var size := region.size

		_create_floor_piece(
			Vector3(center.x, -floor_thickness / 2.0, center.y),
			Vector3(size.x, floor_thickness, size.y)
		)


## エリア2の敵を配置する。
func _ready() -> void:

	# ステージ構造を生成
	create_stage()

	# 黄・濃・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.YELLOW,
		EnemyScript.EnemyDensity.DARK,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(-30, 0.7, 0),
		0,
		""
	)

	# 紫・淡・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.PURPLE,
		EnemyScript.EnemyDensity.LIGHT,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(10, 0.7, 0),
		0,
		""
	)

	# 灰・濃・外来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.GRAY,
		EnemyScript.EnemyDensity.DARK,
		EnemyScript.EnemyOrigin.FOREIGN,
		0,
		Vector3(50, 0.7, 0),
		""
	)


# ゲートの配置位置
func _get_gate_position() -> Vector3:
	return Vector3(50, 1.5, 0)


# ゲートの向き
func _get_gate_rotation_y() -> float:
	return 90.0
