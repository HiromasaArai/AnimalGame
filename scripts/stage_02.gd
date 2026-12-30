
extends Stage
class_name Stage02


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
			Vector3(
				center.x,
				-floor_thickness / 2.0,
				center.y
			),
			Vector3(
				size.x,
				floor_thickness,
				size.y
			)
		)
