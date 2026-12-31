
extends CharacterBody3D

signal died

const DamageEffectScript = preload("res://scripts/damage_effect.gd")
const DetectionConeScript = preload("res://scripts/detection_cone.gd")
const AttackComponentScript = preload("res://scripts/attack_component.gd")
const DamageNumberScript = preload("res://scripts/damage_number.gd")

# 移動速度 5.5
@export var move_speed := 5.5

# 有効攻撃距離
@export var attack_range := 2.0
@export var attack_cooldown := 0.55

# 扇状判定の設定
@export var detection_horizontal_angle := 90.0
@export var detection_vertical_angle := 60.0
@export var detection_range := 5.0

var health := 5
var meat_energy := 0

var _attack_timer := 0.0
var _base_scale := Vector3.ONE

# 共通クラス
var _damage_effect
var _detection_area
var _attack_component

# ロックオン
var lock_on_enabled := false
var lock_on_target: Node3D = null

# ロックオンマーカー
var _lock_on_marker: Node3D
var _lock_on_marker_height := 0.08

# 攻撃モーション
var _visual_pivot: Node3D
var _visual_tween: Tween

var _base_visual_position := Vector3.ZERO
var _base_visual_rotation := Vector3.ZERO

var _attack_state := 0
var _attack_state_timer := 0.0

var _wind_up_duration := 0.3
var _attack_duration := 0.15
var _recovery_duration := 0.4


func _ready() -> void:
	# プレイヤーグループを追加
	add_to_group("creatures_player")

	_base_scale = scale

	# 共通クラスの初期化
	call_deferred("_setup_components")


func _setup_components() -> void:
	# 見た目の動作用ノードを取得
	_visual_pivot = get_node_or_null("VisualPivot") as Node3D

	if _visual_pivot != null:
		_base_visual_position = _visual_pivot.position
		_base_visual_rotation = _visual_pivot.rotation
	else:
		push_warning("VisualPivot was not found: " + name)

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
	_attack_component = AttackComponentScript.new()
	_attack_component.setup(
		self,
		&"creatures_enemy",
		attack_range,
		90.0,
		5
	)

	# ロックオンマーカー
	_create_lock_on_marker()


func _input(event: InputEvent) -> void:
	# Xキーでロックオンを切り替える
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_X:
			toggle_lock_on()


func _process(delta: float) -> void:
	if _damage_effect != null:
		_damage_effect.update(delta)

	_update_attack_motion(delta)

	# ロックオン対象の更新
	_update_lock_on()

	# マーカーの位置と表示を更新
	_update_lock_on_marker()


func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)

	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).normalized()

	var direction := Vector3(input_dir.x, 0, input_dir.y)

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

	velocity.y -= 22.0 * delta
	move_and_slide()

	if Input.is_action_just_pressed("attack"):
		attack()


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

		var distance: float = global_position.distance_to(enemy.global_position)

		if distance < nearest_distance:
			nearest_distance = distance
			nearest = enemy

	return nearest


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


# 通常攻撃
func attack() -> void:
	if _attack_timer > 0.0:
		return

	if _attack_state != 0:
		return

	_attack_timer = attack_cooldown

	_start_attack_motion()


# 攻撃モーション開始
func _start_attack_motion() -> void:
	_attack_state = 1
	_attack_state_timer = _wind_up_duration

	# 身体を後方に引いて沈み込む
	_play_visual_motion(
		Vector3(
			_base_visual_position.x,
			_base_visual_position.y - 0.12,
			_base_visual_position.z + 0.15
		),
		_base_visual_rotation + Vector3(deg_to_rad(-8.0), 0.0, 0.0),
		_wind_up_duration
	)


# 攻撃モーションの状態更新
func _update_attack_motion(delta: float) -> void:
	if _attack_state == 0:
		return

	_attack_state_timer -= delta

	if _attack_state_timer > 0.0:
		return

	match _attack_state:
		1:
			_start_attack_phase()

		2:
			_start_recovery_phase()

		3:
			_attack_state = 0


# 攻撃動作開始
func _start_attack_phase() -> void:
	_attack_state = 2
	_attack_state_timer = _attack_duration

	# 攻撃判定を発生
	if _attack_component != null:
		_attack_component.attack()

	# 身体を前方に突き出す
	_play_visual_motion(
		Vector3(
			_base_visual_position.x,
			_base_visual_position.y,
			_base_visual_position.z - 0.35
		),
		_base_visual_rotation + Vector3(deg_to_rad(8.0), 0.0, 0.0),
		_attack_duration
	)


# 攻撃後の復帰開始
func _start_recovery_phase() -> void:
	_attack_state = 3
	_attack_state_timer = _recovery_duration

	# 通常姿勢に戻す
	_play_visual_motion(
		_base_visual_position,
		_base_visual_rotation,
		_recovery_duration
	)


# 見た目のモーション
func _play_visual_motion(
	target_position: Vector3,
	target_rotation: Vector3,
	duration: float
) -> void:
	if _visual_pivot == null:
		return

	if _visual_tween != null and _visual_tween.is_running():
		_visual_tween.kill()

	_visual_tween = create_tween()
	_visual_tween.set_parallel(true)

	_visual_tween.tween_property(
		_visual_pivot,
		"position",
		target_position,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_visual_tween.tween_property(
		_visual_pivot,
		"rotation",
		target_rotation,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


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
