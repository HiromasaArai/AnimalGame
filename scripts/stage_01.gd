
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


## エリア1の敵を配置する。
func _ready() -> void:

	# ステージ構造を生成
	create_stage()

	# 赤・濃・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.RED,
		EnemyScript.EnemyDensity.DARK,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(0, 0.7, -4)
	)

	# 青・淡・外来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.BLUE,
		EnemyScript.EnemyDensity.LIGHT,
		EnemyScript.EnemyOrigin.FOREIGN,
		Vector3(15, 0.7, -4)
	)

	# 青・淡・在来種
	enemy_spawn_requested.emit(
		EnemyScript.EnemyColor.BLUE,
		EnemyScript.EnemyDensity.LIGHT,
		EnemyScript.EnemyOrigin.NATIVE,
		Vector3(8, 0.7, -4)
	)
