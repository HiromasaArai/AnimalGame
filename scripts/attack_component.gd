
extends RefCounted

var _owner_node: Node3D
var _target_group: StringName

var attack_range := 2.0
var attack_angle := 90.0
var damage := 1

# 背後攻撃のダメージ倍率
var back_attack_multiplier := 3


## 攻撃コンポーネントを初期化する。
##
## owner_node: 攻撃を行うキャラクター
## target_group: 攻撃対象のグループ名
## range_value: 攻撃が届く距離
## angle_value: 攻撃可能な角度（度数）
## damage_value: 基本ダメージ量
func setup(
	owner_node: Node3D,
	target_group: StringName,
	range_value: float = 2.0,
	angle_value: float = 90.0,
	damage_value: int = 1
) -> void:
	_owner_node = owner_node
	_target_group = target_group

	attack_range = maxf(range_value, 0.0)
	attack_angle = clampf(angle_value, 0.0, 360.0)
	damage = maxi(damage_value, 0)


# 攻撃を実行
# 命中した対象を返す。命中しなければnull。
func attack() -> Node3D:
	if not is_instance_valid(_owner_node):
		return null

	var half_angle := deg_to_rad(attack_angle / 2.0)

	# 攻撃者の正面方向
	var forward := -_owner_node.global_transform.basis.z
	forward.y = 0.0

	if forward.length_squared() <= 0.0001:
		return null

	forward = forward.normalized()

	var nearest: Node3D = null
	var nearest_distance := attack_range

	# 攻撃対象グループから検索
	var targets := _owner_node.get_tree().get_nodes_in_group(_target_group)

	for node in targets:
		if not is_instance_valid(node):
			continue

		if not node is Node3D:
			continue

		var target := node as Node3D

		# 地中にいる敵は攻撃対象から除外
		if (
			target.is_in_group("creatures_enemy")
			and target.get("is_underground") == true
		):
			continue

		# 攻撃者から対象への方向と距離
		var offset := target.global_position - _owner_node.global_position
		var distance := offset.length()

		# 攻撃距離の外なら対象外
		if distance >= attack_range:
			continue

		# 水平方向の向きを取得
		var direction := offset
		direction.y = 0.0

		if direction.length_squared() <= 0.0001:
			continue

		direction = direction.normalized()

		# 正面との角度を計算
		var dot := forward.dot(direction)
		var angle := acos(clampf(dot, -1.0, 1.0))

		# 攻撃範囲外なら対象外
		if angle > half_angle:
			continue

		# 最も近い対象を記録
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = target

	# 対象にダメージを与える
	if nearest != null and nearest.has_method("take_damage"):
		var final_damage := damage

		# 対象の背後から攻撃しているか判定
		var target_forward := -nearest.global_transform.basis.z
		target_forward.y = 0.0

		var attacker_direction := _owner_node.global_position - nearest.global_position
		attacker_direction.y = 0.0

		if target_forward.length_squared() > 0.0001 and attacker_direction.length_squared() > 0.0001:
			target_forward = target_forward.normalized()
			attacker_direction = attacker_direction.normalized()

			# 内積が0未満なら対象の背後
			if target_forward.dot(attacker_direction) < 0.0:
				final_damage *= back_attack_multiplier

		nearest.take_damage(final_damage)
		return nearest

	return null
