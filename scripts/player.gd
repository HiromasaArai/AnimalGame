
extends CharacterBody3D

signal died

const DamageEffectScript = preload("res://scripts/damage_effect.gd")
const DetectionConeScript = preload("res://scripts/detection_cone.gd")
const DamageNumberScript = preload("res://scripts/damage_number.gd")
const AttackAreaScript = preload("res://scripts/attack_area.gd")

# 攻撃状態
enum AttackState {
	IDLE,
	AIMING,
	DASHING
}

# 移動速度
@export var move_speed := 5.5

# 攻撃速度と移動距離
@export var dash_speed := 12.0
@export var dash_distance := 3.0

# 攻撃判定の設定
@export var attack_hitbox_size := Vector3(1.5, 1.5, 1.5)
@export var attack_hitbox_forward_offset := 0.8

# 扇状判定の設定
@export var detection_horizontal_angle := 90.0
@export var detection_vertical_angle := 60.0
@export var detection_range := 5.0

# 体力
const MAX_HEALTH := 5
var health := MAX_HEALTH

# 肉エネルギーのスロット
const MEAT_SLOT_MAX := 6
var meat_slots: Array[Dictionary] = []

# 現在セットされている肉エネルギーの数
var meat_energy := 0

var _base_scale := Vector3.ONE

# 共通クラス
var _damage_effect
var _detection_area
var _attack_area

# ロックオン
var lock_on_enabled := false
var lock_on_target: Node3D = null

# ロックオンマーカー
var _lock_on_marker: Node3D
var _lock_on_marker_height := 0.08

# 攻撃状態
var _attack_state := AttackState.IDLE
var _attack_target: Node3D = null

# 突進方向と移動距離
var _dash_direction := Vector3.ZERO
var _dash_travelled := 0.0

# 攻撃対象表示マーカー
var _attack_target_marker: Label3D = null
var _was_enemy_detected := false


func _ready() -> void:
	# プレイヤーグループを追加
	add_to_group("creatures_player")

	_base_scale = scale

	# 共通クラスの初期化
	call_deferred("_setup_components")


func _setup_components() -> void:
	# ダメージエフェクト
	_damage_effect = DamageEffectScript.new()
	_damage_effect.setup(self)

	# 扇状判定
	_detection_area = DetectionConeScript.new()
	add_child(_detection_area)

	_detection_area.setup(
		self,
		detection_horizontal_angle,
		detection_vertical_angle,
		detection_range,
		true
	)

	# 攻撃判定
	_attack_area = AttackAreaScript.new()
	add_child(_attack_area)

	_attack_area.setup(
		self,
		attack_hitbox_size,
		attack_hitbox_forward_offset,
		1
	)
	
	# 命中シグナルを接続
	_attack_area.attack_hit.connect(_on_attack_hit)

	# 攻撃判定は初期状態では無効
	_attack_area.deactivate()

	# ロックオンマーカー
	_create_lock_on_marker()
	
	# 攻撃可能マーカー
	_create_attack_target_marker()


func _input(event: InputEvent) -> void:
	# Xキーでロックオンを切り替える
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_X:
			toggle_lock_on()


func _process(delta: float) -> void:
	if _damage_effect != null:
		_damage_effect.update(delta)

	# ロックオン対象の更新
	_update_lock_on()

	# マーカーの位置と表示を更新
	_update_lock_on_marker()
	
	_update_attack_target_marker()


func _physics_process(delta: float) -> void:
	# 攻撃準備中
	if _attack_state == AttackState.AIMING:
		_process_aiming()

		if _attack_state == AttackState.AIMING:
			if Input.is_action_just_released("attack"):
				_release_attack()

	# 突進中
	elif _attack_state == AttackState.DASHING:
		_process_dashing(delta)
		return

	# 通常移動
	var input_dir := Vector2(
		Input.get_action_strength("move_right")
		- Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back")
		- Input.get_action_strength("move_forward")
	).normalized()

	var direction := Vector3(input_dir.x, 0.0, input_dir.y)

	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed

	# ロックオン中は対象の方向を向く
	if lock_on_enabled and is_instance_valid(lock_on_target):
		var target_position := lock_on_target.global_position
		target_position.y = global_position.y
		look_at(target_position, Vector3.UP)

	# ロックオン対象がいない場合は移動方向を向く
	elif direction.length() > 0.1:
		look_at(global_position + direction, Vector3.UP)

	# 重力
	velocity.y -= 22.0 * delta

	move_and_slide()

	# スペースキーを押したら攻撃準備
	if Input.is_action_just_pressed("attack"):
		_start_aiming()


# ロックオンのON/OFF切り替え
func toggle_lock_on() -> void:
	lock_on_enabled = not lock_on_enabled

	if lock_on_enabled:
		print("Lock-on: ON")
		_update_lock_on()
	else:
		lock_on_target = null
		print("Lock-on: OFF")


# ロックオン対象の更新
func _update_lock_on() -> void:
	if not lock_on_enabled:
		lock_on_target = null
		return

	# 現在の対象が有効なら維持する
	if is_instance_valid(lock_on_target):
		return

	# 対象がいない場合は新しい敵を探す
	lock_on_target = _find_nearest_detected_enemy()

	if lock_on_target != null:
		print("Lock-on target: ", lock_on_target.name)


# 扇状判定内で最も近い敵を探す
func _find_nearest_detected_enemy() -> Node3D:
	if _detection_area == null:
		return null

	var enemies: Array[Node3D] = _detection_area.get_detected_targets()

	var nearest: Node3D = null
	var nearest_distance: float = INF

	for enemy: Node3D in enemies:
		if not is_instance_valid(enemy):
			continue

		var distance: float = global_position.distance_to(
			enemy.global_position
		)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy

	return nearest


# 攻撃準備を開始
func _start_aiming() -> void:
	if _attack_state != AttackState.IDLE:
		return

	# 扇状判定内の敵を探す
	_attack_target = _find_nearest_detected_enemy()

	# 敵がいなければ終了
	if _attack_target == null:
		return

	_attack_state = AttackState.AIMING


# 攻撃準備中の処理
func _process_aiming() -> void:
	if not is_instance_valid(_attack_target):
		_was_enemy_detected = false
		_cancel_attack()
		return

	var detected_enemies: Array[Node3D] = get_detected_enemies()
	var is_enemy_detected := detected_enemies.has(_attack_target)

	# 検知状態が変化したときだけログを出力する
	if is_enemy_detected != _was_enemy_detected:
		if is_enemy_detected:
			print("敵を検知中：", _attack_target.name)
		else:
			print("敵を検知できません")

		_was_enemy_detected = is_enemy_detected

	if not is_enemy_detected:
		_cancel_attack()


# 攻撃準備を終了して突進開始
func _release_attack() -> void:
	if _attack_state != AttackState.AIMING:
		return

	if not is_instance_valid(_attack_target):
		_cancel_attack()
		return

	# 敵の方向を取得
	var direction := _attack_target.global_position - global_position
	direction.y = 0.0

	if direction.length_squared() <= 0.0001:
		_cancel_attack()
		return

	# 突進方向を固定
	_dash_direction = direction.normalized()

	# 移動距離を初期化
	_dash_travelled = 0.0

	# 攻撃判定の対象を設定
	_attack_area.set_target(_attack_target)

	# 攻撃判定を有効化
	_attack_area.activate()

	# 攻撃状態を突進に変更
	_attack_state = AttackState.DASHING

	# 突進方向を向く
	look_at(
		global_position + _dash_direction,
		Vector3.UP
	)


# 突進中の処理
func _process_dashing(delta: float) -> void:
	# 対象が消滅していたら終了
	if not is_instance_valid(_attack_target):
		_cancel_attack()
		return

	# 水平方向の速度を設定
	velocity.x = _dash_direction.x * dash_speed
	velocity.z = _dash_direction.z * dash_speed

	# 重力
	velocity.y -= 22.0 * delta

	# 移動前の位置
	var previous_position := global_position

	# 移動
	move_and_slide()

	# 実際に移動した距離を計算
	var moved_distance := Vector2(
		global_position.x - previous_position.x,
		global_position.z - previous_position.z
	).length()

	_dash_travelled += moved_distance

	# 一定距離まで進んだら終了
	if _dash_travelled >= dash_distance:
		_cancel_attack()


# 攻撃をキャンセル・終了
func _cancel_attack() -> void:
	# 攻撃判定を無効化
	if _attack_area != null:
		_attack_area.deactivate()

	_attack_state = AttackState.IDLE

	_attack_target = null

	_dash_direction = Vector3.ZERO
	_dash_travelled = 0.0

	velocity.x = 0.0
	velocity.z = 0.0
	
	_was_enemy_detected = false


# ロックオンマーカーを生成
func _create_lock_on_marker() -> void:
	_lock_on_marker = Node3D.new()
	_lock_on_marker.name = "LockOnMarker"

	# マーカーの色
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.1, 0.85, 1.0, 1.0)
	material.emission_enabled = true
	material.emission = Color(0.1, 0.85, 1.0)
	material.emission_energy_multiplier = 1.5

	# マーカーの大きさ
	var marker_size: float = 1.4
	var corner_length: float = 0.35
	var thickness: float = 0.06

	var half_size: float = marker_size / 2.0
	var half_corner: float = corner_length / 2.0

	# 四隅の位置
	var corners: Array[Vector2] = [
		Vector2(-half_size, -half_size),
		Vector2(half_size, -half_size),
		Vector2(-half_size, half_size),
		Vector2(half_size, half_size)
	]

	for corner: Vector2 in corners:
		var x: float = corner.x
		var z: float = corner.y

		# 左右方向のパーツ
		var horizontal_x: float = x

		if x < 0.0:
			horizontal_x += half_corner
		else:
			horizontal_x -= half_corner

		_add_marker_segment(
			_lock_on_marker,
			Vector3(horizontal_x, 0.0, z),
			Vector3(corner_length, thickness, thickness),
			material
		)

		# 前後方向のパーツ
		var vertical_z: float = z

		if z < 0.0:
			vertical_z += half_corner
		else:
			vertical_z -= half_corner

		_add_marker_segment(
			_lock_on_marker,
			Vector3(x, 0.0, vertical_z),
			Vector3(thickness, thickness, corner_length),
			material
		)

	# 初期状態では非表示
	_lock_on_marker.visible = false

	add_child(_lock_on_marker)


# マーカーのパーツを追加
func _add_marker_segment(
	parent: Node3D,
	segment_position: Vector3,
	segment_size: Vector3,
	material: StandardMaterial3D
) -> void:
	var mesh_instance := MeshInstance3D.new()

	var mesh := BoxMesh.new()
	mesh.size = segment_size

	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = segment_position

	parent.add_child(mesh_instance)


# ロックオンマーカーの更新
func _update_lock_on_marker() -> void:
	if _lock_on_marker == null:
		return

	# ロックオン対象がいなければ非表示
	if not lock_on_enabled or not is_instance_valid(lock_on_target):
		_lock_on_marker.visible = false
		return

	_lock_on_marker.visible = true

	# 対象の足元に配置
	_lock_on_marker.global_position = Vector3(
		lock_on_target.global_position.x,
		lock_on_target.global_position.y + _lock_on_marker_height,
		lock_on_target.global_position.z
	)


# 肉エネルギーをスロットに登録
func add_meat_energy(
	color: int,
	density: int
) -> bool:

	# スロットが満杯なら登録しない
	if meat_slots.size() >= MEAT_SLOT_MAX:
		return false

	# 肉エネルギーを登録
	var meat_data := {
		"color": color,
		"density": density
	}

	meat_slots.append(meat_data)

	# 登録数を更新
	meat_energy = meat_slots.size()

	return true


# 肉を食べたときの成長
func grow_from_meat() -> void:
	var growth := 1.0 + minf(float(meat_energy) * 0.06, 0.36)

	scale = _base_scale * growth
	move_speed = 5.5 + minf(float(meat_energy) * 0.12, 1.2)


# ダメージ処理
func take_damage(amount: int) -> void:
	# ダメージ数値を表示
	DamageNumberScript.show_damage(self, amount)

	health -= amount

	# 被弾演出
	if _damage_effect != null:
		_damage_effect.play()

	if health <= 0:
		died.emit()
		queue_free()


# 扇状判定内の敵を取得
func get_detected_enemies() -> Array[Node3D]:
	if _detection_area == null:
		return []

	return _detection_area.get_detected_targets()


# 攻撃命中時
func _on_attack_hit() -> void:
	if _attack_state == AttackState.DASHING:
		_cancel_attack()


# 攻撃対象表示マーカーを生成する
# 攻撃対象表示マーカーを生成する
func _create_attack_target_marker() -> void:
	_attack_target_marker = Label3D.new()
	_attack_target_marker.text = "▼"

	# 文字の大きさ
	_attack_target_marker.font_size = 64
	_attack_target_marker.pixel_size = 0.015

	# 文字の色と縁取り
	_attack_target_marker.modulate = Color.YELLOW
	_attack_target_marker.outline_size = 10

	# 常にカメラの方向を向く
	_attack_target_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	# 他のオブジェクトに隠れない
	_attack_target_marker.no_depth_test = true
	_attack_target_marker.visible = false
	get_tree().current_scene.add_child(_attack_target_marker)


# 攻撃対象表示マーカーを更新する
func _update_attack_target_marker() -> void:
	if not is_instance_valid(_attack_target_marker):
		return

	if _attack_state != AttackState.AIMING:
		_attack_target_marker.visible = false
		return

	if not is_instance_valid(_attack_target):
		_attack_target_marker.visible = false
		return

	if not _was_enemy_detected:
		_attack_target_marker.visible = false
		return

	_attack_target_marker.visible = true

	# 敵の頭上に表示する
	_attack_target_marker.global_position = (
		_attack_target.global_position + Vector3(0.0, 1.5, 0.0)
	)
