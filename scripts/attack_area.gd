
extends Area3D

signal attack_hit

# 攻撃判定の設定
var hitbox_size := Vector3(1.0, 1.0, 1.0)
var hitbox_forward_offset := 0.8
var damage := 1

# 攻撃対象
var _target: Node3D = null

# 攻撃判定が有効か
var _active := false


## 攻撃判定を初期化する。
## [param owner_node] 攻撃を行うキャラクター
## [param size] 攻撃判定の大きさ
## [param forward_offset] キャラクター中心から前方への距離
## [param damage_value] ダメージ量
func setup(
	owner_node: Node3D,
	size: Vector3 = Vector3(1.0, 1.0, 1.0),
	forward_offset: float = 0.8,
	damage_value: int = 1
) -> void:
	hitbox_size = size
	hitbox_forward_offset = forward_offset
	damage = damage_value

	# 攻撃判定の設定
	monitoring = false
	monitorable = false

	# 衝突レイヤーとマスク
	collision_layer = 0
	collision_mask = 1

	# 判定形状を生成
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()

	shape.size = hitbox_size
	collision.shape = shape

	add_child(collision)

	# キャラクター前方に配置
	position = Vector3(
		0.0,
		0.0,
		-hitbox_forward_offset
	)

	# 接触シグナル
	body_entered.connect(_on_body_entered)


## 攻撃対象を設定する。
## [param target] 攻撃する敵
func set_target(target: Node3D) -> void:
	_target = target


## 攻撃判定を有効にする。
func activate() -> void:
	if not is_instance_valid(_target):
		return

	_active = true
	monitoring = true


## 攻撃判定を無効にする。
func deactivate() -> void:
	_active = false
	monitoring = false
	_target = null


## 敵との接触時に実行する。
## [param body] 接触した物体
func _on_body_entered(body: Node3D) -> void:
	if not _active:
		return

	# 選択した敵以外は対象外
	if body != _target:
		return

	if not is_instance_valid(_target):
		return

	# 地中の敵は対象外
	if _target.get("is_underground") == true:
		return

	# 攻撃対象を一時保存
	var target := _target

	# 攻撃判定を無効化
	deactivate()

	# ダメージ処理
	if target.has_method("take_damage"):
		target.take_damage(damage)

	# 攻撃命中を通知
	attack_hit.emit()


# 攻撃判定が有効な間、接触中の敵を確認
func _physics_process(_delta: float) -> void:
	if not _active:
		return

	for body in get_overlapping_bodies():
		_on_body_entered(body)
