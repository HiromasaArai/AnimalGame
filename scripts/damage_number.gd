
extends RefCounted


# ダメージ数値を表示
static func show_damage(target: Node3D, amount: int) -> void:
	if not is_instance_valid(target):
		return

	var scene_root := target.get_tree().current_scene

	if scene_root == null:
		return

	# 数値表示用ラベル
	var label := Label3D.new()
	label.name = "DamageNumber"
	label.text = str(amount)

	# 表示設定
	label.font_size = 48
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true

	# 文字色
	label.modulate = Color(1.0, 0.9, 0.3, 1.0)

	# 文字の縁取り
	label.outline_size = 8
	label.outline_modulate = Color(0.15, 0.08, 0.02, 1.0)

	# 表示位置
	scene_root.add_child(label)

	var start_position := target.global_position + Vector3(0.0, 1.3, 0.0)
	label.global_position = start_position

	# 上昇・フェードアウト
	var tween := label.create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		label,
		"global_position",
		start_position + Vector3(0.0, 0.9, 0.0),
		0.7
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		label,
		"modulate:a",
		0.0,
		0.7
	)

	# アニメーション終了後に削除
	tween.chain().tween_callback(label.queue_free)
