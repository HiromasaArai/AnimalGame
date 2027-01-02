
extends CharacterBody3D

signal defeated(enemy: Node3D)

const DamageEffectScript = preload("res://scripts/damage_effect.gd")
const DetectionConeScript = preload("res://scripts/detection_cone.gd")
const DamageNumberScript = preload("res://scripts/damage_number.gd")
const AttackAreaScript = preload("res://scripts/attack_area.gd")

# 敵の行動状態
enum EnemyState {
	IDLE,
	CHASE,
	WIND_UP,
	ATTACK,
	RECOVERY,
	UNCONSCIOUS,
	BURROW,
	UNDERGROUND_CHASE,
	EMERGE_ATTACK
}

# 敵の分類
enum EnemyColor {
	RED,
	BLUE,
	YELLOW,
	PURPLE,
	GRAY
}

enum EnemyDensity {
	DARK,
	LIGHT
}

enum EnemyOrigin {
	NATIVE,
	FOREIGN
}

# 個体の分類情報
var enemy_color: EnemyColor = EnemyColor.RED
var enemy_density: EnemyDensity = EnemyDensity.DARK
var enemy_origin: EnemyOrigin = EnemyOrigin.NATIVE

# デバッグ用識別番号
var debug_id := ""

# デバッグ用識別番号の表示
var _debug_label: Label3D

var player: Node3D

var health := 2
var move_speed := 2.0

var attack_range := 8
var attack_cooldown := 1.4

# 突進攻撃の設定
var dash_speed := 12.0
var dash_distance := 3.0

# 攻撃判定の設定
var attack_hitbox_size := Vector3(1.5, 1.5, 1.5)
var attack_hitbox_forward_offset := 0.8

# 視覚設定
var detection_horizontal_angle := 90.0
var detection_vertical_angle := 60.0
var detection_range := 8.0

# 攻撃可能な正面角度（左右それぞれ）
@export var attack_front_angle := 15.0

# 回転速度（度/秒）
@export var rotation_speed := 90.0

# 攻撃モーションの時間
# 攻撃前の予備動作時間
var wind_up_duration := 1
# 攻撃動作の時間
var attack_duration := 1
# 攻撃後の硬直時間
var recovery_duration := 3

var _damage_effect
var _attack_area
var _detection_cone

# モーション関連
var _visual_pivot: Node3D
var _visual_tween: Tween

var _base_visual_position := Vector3.ZERO
var _base_visual_rotation := Vector3.ZERO

# 状態管理
var _current_state := EnemyState.IDLE
var _state_timer := 0.0
var _attack_timer := 0.0

# 攻撃予告マーカー
var _attack_warning_marker: Label3D = null

# 攻撃目標地点
var _attack_target_position := Vector3.ZERO

# 突進方向と移動距離
var _dash_direction := Vector3.ZERO
var _dash_travelled := 0.0

# 失神設定
var unconscious_duration := 5.0
var _unconscious_timer := 0.0

# 地中潜行状態
var is_underground := false

# 潜行前の高さ
var _burrow_original_y := 0.0

# 潜行攻撃の設定
var burrow_duration := 0.5
var underground_speed := 4.0
var emerge_duration := 0.25

# 失神時の星エフェクト
var _star_effect: Node3D
var star_effect_height := 1.2
var star_rotation_speed := 2.5
var star_orbit_radius := 0.4

# プレイヤー発見状態
var _player_detected := false

# 索敵動作の設定
## [param search_turn_angle] 左右に向く角度
@export var search_turn_angle := 45.0

## [param search_rotation_speed] 回転速度（度/秒）
@export var search_rotation_speed := 120.0

## [param search_wait_duration] 各方向で停止する時間
@export var search_wait_duration := 0.6

# 索敵動作の管理
var _search_base_rotation_y := 0.0
var _search_target_rotation_y := 0.0
var _search_phase := 0
var _search_hold_timer := 0.0
var _search_is_rotating := false

# 地中の位置表示
var _underground_shadow: MeshInstance3D
var underground_shadow_radius := 0.6
var underground_shadow_height := 0.03


func _ready() -> void:
	add_to_group("creatures_enemy")
	call_deferred("_setup_components")
	call_deferred("_create_attack_warning_marker")


## デバッグ用識別番号を設定する。
## [param value] 表示する識別番号。空文字の場合は非表示。
func set_debug_id(value: String) -> void:

	debug_id = value

	# 既存のラベルを削除
	if _debug_label != null:
		_debug_label.queue_free()
		_debug_label = null

	# 空文字なら表示しない
	if debug_id.is_empty():
		return

	# ラベルを生成
	_debug_label = Label3D.new()
	_debug_label.name = "DebugLabel"

	# 表示する文字列
	_debug_label.text = debug_id

	# 表示位置
	_debug_label.position = Vector3(0, 1.5, 0)

	# 表示設定
	_debug_label.font_size = 72
	_debug_label.modulate = Color.WHITE
	_debug_label.outline_size = 8
	_debug_label.outline_modulate = Color.BLACK

	# 常にカメラの方向を向く
	_debug_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	add_child(_debug_label)


func _setup_components() -> void:
	# 索敵の基準方向を記録
	_search_base_rotation_y = rotation.y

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

	# 攻撃判定
	_attack_area = AttackAreaScript.new()
	add_child(_attack_area)

	_attack_area.setup(
		self,
		attack_hitbox_size,
		attack_hitbox_forward_offset,
		1
	)

	# 攻撃命中シグナルを接続
	_attack_area.attack_hit.connect(_on_attack_hit)

	# 初期状態では無効
	_attack_area.deactivate()

	# 視覚判定
	_detection_cone = DetectionConeScript.new()
	add_child(_detection_cone)

	_detection_cone.setup(
		self,
		detection_horizontal_angle,
		detection_vertical_angle,
		detection_range,
		true
	)


func _process(delta: float) -> void:
	if _damage_effect != null:
		_damage_effect.update(delta)

	# 星エフェクトを回転
	if _star_effect != null:
		_star_effect.rotate_y(star_rotation_speed * delta)
	
	# 攻撃予告マーカーの更新
	_update_attack_warning_marker()


func _physics_process(delta: float) -> void:
	# 失神中
	if _current_state == EnemyState.UNCONSCIOUS:
		_process_unconscious(delta)

		velocity.y -= 22.0 * delta
		move_and_slide()
		return

	if not is_instance_valid(player):
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# プレイヤーが削除待ちなら停止
	if player.is_queued_for_deletion():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)

	# 未発見なら視覚判定
	if not _player_detected:
		_check_player_detection()

	# 未発見なら索敵
	if not _player_detected:
		_process_searching(delta)

		velocity.y -= 22.0 * delta
		move_and_slide()
		return

	# プレイヤーの方向を向く
	if (
		_current_state == EnemyState.IDLE
		or _current_state == EnemyState.CHASE
		or _current_state == EnemyState.BURROW
		or _current_state == EnemyState.UNDERGROUND_CHASE
	):
		_face_player(delta)

	# 状態に応じた行動
	match _current_state:
		EnemyState.IDLE:
			_current_state = EnemyState.CHASE

		EnemyState.CHASE:
			_process_chase(delta)

		EnemyState.WIND_UP:
			_process_wind_up(delta)

		EnemyState.ATTACK:
			_process_attack(delta)

		EnemyState.RECOVERY:
			_process_recovery(delta)

		EnemyState.BURROW:
			_process_burrow(delta)

		EnemyState.UNDERGROUND_CHASE:
			_process_underground_chase(delta)

		EnemyState.EMERGE_ATTACK:
			_process_emerge_attack(delta)

	# 重力
	if is_underground:
		velocity.y = 0.0
	else:
		velocity.y -= 22.0 * delta

	move_and_slide()
	
	# 潜行中は影を敵の真上に追従させる
	if is_underground and _underground_shadow != null:
		_underground_shadow.global_position = Vector3(
			global_position.x,
			underground_shadow_height,
			global_position.z
		)


# 索敵動作
func _process_searching(delta: float) -> void:
	# 水平方向の移動を停止
	velocity.x = 0.0
	velocity.z = 0.0

	# 回転中
	if _search_is_rotating:

		var rotation_speed := deg_to_rad(search_rotation_speed)

		rotation.y = rotate_toward(
			rotation.y,
			_search_target_rotation_y,
			rotation_speed * delta
		)

		# 目標角度に到達したか確認
		if absf(
			angle_difference(
				rotation.y,
				_search_target_rotation_y
			)
		) < 0.01:

			rotation.y = _search_target_rotation_y
			_search_is_rotating = false

			# 180度回転が終了した場合
			if _search_phase == 4:
				_search_base_rotation_y = rotation.y
				_search_phase = 0

			else:
				_search_phase += 1

			_search_hold_timer = search_wait_duration

		return

	# 停止時間をカウント
	if _search_hold_timer > 0.0:
		_search_hold_timer -= delta
		return

	# 次の目標角度を決定
	match _search_phase:

		# 左45度
		0:
			_search_target_rotation_y = (
				_search_base_rotation_y
				- deg_to_rad(search_turn_angle)
			)

		# 正面
		1:
			_search_target_rotation_y = _search_base_rotation_y

		# 右45度
		2:
			_search_target_rotation_y = (
				_search_base_rotation_y
				+ deg_to_rad(search_turn_angle)
			)

		# 正面
		3:
			_search_target_rotation_y = _search_base_rotation_y

		# 180度回転
		4:
			_search_target_rotation_y = (
				_search_base_rotation_y + PI
			)

	_search_is_rotating = true


# プレイヤーの発見判定
func _check_player_detection() -> void:
	if _detection_cone == null:
		return

	var detected_targets: Array[Node3D] = (
		_detection_cone.get_detected_targets(&"creatures_player")
	)

	for target in detected_targets:
		if target == player:
			_player_detected = true
			_current_state = EnemyState.CHASE
			print(name, " detected player")
			return


# プレイヤーの方向を向く
func _face_player(delta: float) -> void:
	var direction := player.global_position - global_position
	direction.y = 0.0

	if direction.length_squared() <= 0.0001:
		return

	# プレイヤーの方向に向く目標角度
	var target_rotation_y := atan2(-direction.x, -direction.z)

	# 回転速度を制限して旋回
	rotation.y = rotate_toward(
		rotation.y,
		target_rotation_y,
		deg_to_rad(rotation_speed) * delta
	)


# プレイヤーが正面にいるか判定
func _is_player_in_front() -> bool:
	var direction := player.global_position - global_position
	direction.y = 0.0

	if direction.length_squared() <= 0.0001:
		return true

	direction = direction.normalized()

	# 敵の正面方向
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()

	# 正面方向との角度を計算
	var angle := rad_to_deg(
		acos(clampf(forward.dot(direction), -1.0, 1.0))
	)

	return angle <= attack_front_angle


# 追跡状態
func _process_chase(delta: float) -> void:
	var offset := player.global_position - global_position
	var distance := offset.length()

	# 攻撃範囲内に入ったら攻撃開始を判定
	if distance <= attack_range:
		velocity.x = 0.0
		velocity.z = 0.0

		if _attack_timer <= 0.0:
			# プレイヤーが正面にいる場合のみ攻撃開始
			if _is_player_in_front():
				if _can_use_burrow_attack():
					_start_burrow()
				else:
					_start_wind_up()

		return

	# プレイヤーに接近
	var move_direction := offset.normalized()

	velocity.x = move_direction.x * move_speed
	velocity.z = move_direction.z * move_speed


## 潜行開始
func _start_burrow() -> void:
	# 潜行前の高さを保存
	_burrow_original_y = global_position.y

	# 地面の下に移動
	global_position.y -= 10.0
	
	_current_state = EnemyState.BURROW
	_state_timer = burrow_duration

	_attack_timer = attack_cooldown

	is_underground = true

	velocity.x = 0.0
	velocity.z = 0.0

	# 見た目を非表示
	if _visual_pivot != null:
		_visual_pivot.visible = false

	# 当たり判定を無効化
	var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D

	if collider != null:
		collider.set_deferred("disabled", true)

	# 地中の位置表示
	_create_underground_shadow()
	_underground_shadow.visible = true


# 潜行動作
func _process_burrow(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	_state_timer -= delta

	if _state_timer <= 0.0:
		_current_state = EnemyState.UNDERGROUND_CHASE


# 地中追跡
func _process_underground_chase(delta: float) -> void:
	var offset := player.global_position - global_position
	offset.y = 0.0

	if offset.length() <= attack_range / 2:
		velocity.x = 0.0
		velocity.z = 0.0

		_start_emerge_attack()
		return

	var direction := offset.normalized()

	velocity.x = direction.x * underground_speed
	velocity.z = direction.z * underground_speed
	
	# 地中の影を敵の水平位置に追従させる
	if _underground_shadow != null:
		_underground_shadow.global_position = Vector3(
			global_position.x,
			underground_shadow_height,
			global_position.z
		)


# 飛び出し攻撃開始
func _start_emerge_attack() -> void:
	# 攻撃目標地点を保存
	_attack_target_position = player.global_position

	# 地上の高さに戻す
	global_position.y = _burrow_original_y
	_current_state = EnemyState.EMERGE_ATTACK
	_state_timer = emerge_duration

	# 地上に復帰
	is_underground = false

	# 見た目を表示
	if _visual_pivot != null:
		_visual_pivot.visible = true

	# 当たり判定を復帰
	var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D

	if collider != null:
		collider.set_deferred("disabled", false)

	# 身体を下から突き上げる演出
	_play_visual_motion(
		Vector3(
			_base_visual_position.x,
			_base_visual_position.y + 0.35,
			_base_visual_position.z
		),
		_base_visual_rotation + Vector3(deg_to_rad(-12.0), 0.0, 0.0),
		emerge_duration
	)

	# 地中の位置表示を消す
	if _underground_shadow != null:
		_underground_shadow.visible = false


# 飛び出し攻撃の処理
func _process_emerge_attack(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	_state_timer -= delta

	if _state_timer <= 0.0:
		_start_attack()


# 攻撃予備動作開始
func _start_wind_up() -> void:
	_current_state = EnemyState.WIND_UP
	_state_timer = wind_up_duration

	# 構え開始時のプレイヤー位置を保存
	_attack_target_position = player.global_position

	# 次の攻撃までの時間を設定
	_attack_timer = attack_cooldown

	# 身体を後方に引いて沈み込む
	_play_visual_motion(
		Vector3(
			_base_visual_position.x,
			_base_visual_position.y - 0.12,
			_base_visual_position.z + 0.15
		),
		_base_visual_rotation + Vector3(deg_to_rad(-8.0), 0.0, 0.0),
		wind_up_duration
	)


# 攻撃予備動作
func _process_wind_up(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	_state_timer -= delta

	if _state_timer <= 0.0:
		_start_attack()


# 攻撃動作開始
func _start_attack() -> void:
	# プレイヤーが消滅していたら中止
	if not is_instance_valid(player):
		_start_recovery()
		return

	# 保存した攻撃目標地点への方向を取得
	var direction := _attack_target_position - global_position
	direction.y = 0.0

	if direction.length_squared() <= 0.0001:
		_start_recovery()
		return

	# 突進方向を固定
	_dash_direction = direction.normalized()

	# 移動距離を初期化
	_dash_travelled = 0.0

	# 攻撃対象を設定
	_attack_area.set_target(player)

	# 攻撃判定を有効化
	_attack_area.activate()

	# 攻撃状態に変更
	_current_state = EnemyState.ATTACK

	# 突進方向を向く
	look_at(
		global_position + _dash_direction,
		Vector3.UP
	)

	# 身体を前方に突き出す
	_play_visual_motion(
		Vector3(
			_base_visual_position.x,
			_base_visual_position.y,
			_base_visual_position.z - 0.35
		),
		_base_visual_rotation + Vector3(deg_to_rad(8.0), 0.0, 0.0),
		attack_duration
	)


# 突進攻撃
func _process_attack(delta: float) -> void:
	# 水平方向の速度を設定
	velocity.x = _dash_direction.x * dash_speed
	velocity.z = _dash_direction.z * dash_speed

	# 移動前の位置
	var previous_position := global_position

	# 移動
	move_and_slide()

	# 実際の移動距離を計算
	var moved_distance := Vector2(
		global_position.x - previous_position.x,
		global_position.z - previous_position.z
	).length()

	_dash_travelled += moved_distance

	# 一定距離まで進んだら終了
	if _dash_travelled >= dash_distance:
		_start_recovery()


# 攻撃命中時
func _on_attack_hit() -> void:
	if _current_state == EnemyState.ATTACK:
		_start_recovery()


# 攻撃後の硬直開始
func _start_recovery() -> void:
	# 攻撃判定を無効化
	if _attack_area != null:
		_attack_area.deactivate()

	# 突進情報を初期化
	_dash_direction = Vector3.ZERO
	_dash_travelled = 0.0

	_current_state = EnemyState.RECOVERY
	_state_timer = recovery_duration

	# 身体を通常姿勢に戻す
	_reset_visual_motion(recovery_duration)


# 攻撃後の硬直
func _process_recovery(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	_state_timer -= delta

	if _state_timer <= 0.0:
		_current_state = EnemyState.CHASE


# 失神開始
func _start_unconscious() -> void:
	_current_state = EnemyState.UNCONSCIOUS
	_unconscious_timer = unconscious_duration

	velocity.x = 0.0
	velocity.z = 0.0

	# プレイヤーの追跡を解除
	_player_detected = false

	# 視覚を削除
	if _detection_cone != null:
		_detection_cone.queue_free()
		_detection_cone = null

	# 進行中のモーションを停止
	if _visual_tween != null and _visual_tween.is_running():
		_visual_tween.kill()

	# 身体を横倒しにする
	_play_visual_motion(
		_base_visual_position,
		_base_visual_rotation + Vector3(0.0, 0.0, deg_to_rad(90.0)),
		0.2
	)

	# 星エフェクトを生成
	_create_star_effect()


# 失神中
func _process_unconscious(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0

	_unconscious_timer -= delta

	if _unconscious_timer <= 0.0:
		_recover_from_unconscious()


# 失神から復帰
func _recover_from_unconscious() -> void:
	health = 1

	# 通常姿勢に戻す
	_reset_visual_motion(0.2)

	# 星エフェクトを削除
	_remove_star_effect()

	# プレイヤーの追跡を解除
	_player_detected = false

	# 待機状態に戻す
	_current_state = EnemyState.IDLE

	# 視覚を再生成
	_detection_cone = DetectionConeScript.new()
	add_child(_detection_cone)

	_detection_cone.setup(
		self,
		detection_horizontal_angle,
		detection_vertical_angle,
		detection_range,
		true
	)

	print(name, " recovered from unconsciousness")


# 星エフェクト生成
func _create_star_effect() -> void:
	if _star_effect != null:
		return

	_star_effect = Node3D.new()
	_star_effect.name = "StarEffect"

	add_child(_star_effect)

	_star_effect.position = Vector3(
		0.0,
		star_effect_height,
		0.0
	)

	# 星のマテリアル
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.85, 0.1)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.7, 0.0)
	material.emission_energy_multiplier = 1.5
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 星のメッシュ
	var star_mesh := ImmediateMesh.new()
	star_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)

	var outer_radius := 0.18
	var inner_radius := 0.08

	for i in range(10):
		var angle1 := deg_to_rad(-90.0 + 36.0 * i)
		var angle2 := deg_to_rad(-90.0 + 36.0 * (i + 1))

		var radius1 := outer_radius if i % 2 == 0 else inner_radius
		var radius2 := outer_radius if (i + 1) % 2 == 0 else inner_radius

		var point1 := Vector3(
			cos(angle1) * radius1,
			0.0,
			sin(angle1) * radius1
		)

		var point2 := Vector3(
			cos(angle2) * radius2,
			0.0,
			sin(angle2) * radius2
		)

		star_mesh.surface_add_vertex(Vector3.ZERO)
		star_mesh.surface_add_vertex(point1)
		star_mesh.surface_add_vertex(point2)

	star_mesh.surface_end()

	# 星を3つ配置
	for i in range(3):
		var star := MeshInstance3D.new()
		star.mesh = star_mesh

		var angle := deg_to_rad(120.0 * i)

		star.position = Vector3(
			cos(angle) * star_orbit_radius,
			0.0,
			sin(angle) * star_orbit_radius
		)

		_star_effect.add_child(star)


# 星エフェクト削除
func _remove_star_effect() -> void:
	if _star_effect == null:
		return

	_star_effect.queue_free()
	_star_effect = null


# 見た目のモーション
func _play_visual_motion(
	target_position: Vector3,
	target_rotation: Vector3,
	duration: float
) -> void:
	if _visual_pivot == null:
		return

	# 前のTweenが残っていれば停止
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


# 通常姿勢に戻す
func _reset_visual_motion(duration: float) -> void:
	_play_visual_motion(
		_base_visual_position,
		_base_visual_rotation,
		duration
	)


# ダメージ処理
func take_damage(amount: int) -> void:
	# ダメージ数値を表示
	DamageNumberScript.show_damage(self, amount)

	# 失神中に攻撃を受けたら死亡
	if _current_state == EnemyState.UNCONSCIOUS:
		defeated.emit(self)
		return

	health -= amount

	# 被弾演出
	if _damage_effect != null:
		_damage_effect.play()

	# プレイヤーに攻撃されたら追跡開始
	_player_detected = true
	_current_state = EnemyState.CHASE

	# HPが0以下になったら失神
	if health <= 0:
		_start_unconscious()


## 地中潜行攻撃を使用する敵か判定する。
func _can_use_burrow_attack() -> bool:
	return (
		enemy_color == EnemyColor.BLUE
		and enemy_density == EnemyDensity.LIGHT
		and enemy_origin == EnemyOrigin.FOREIGN
	)


## 地中潜行中の位置を示す影を生成する。
func _create_underground_shadow() -> void:
	if _underground_shadow != null:
		return

	_underground_shadow = MeshInstance3D.new()
	_underground_shadow.name = "UndergroundShadow"

	# 円形メッシュ
	var mesh := CylinderMesh.new()
	mesh.top_radius = underground_shadow_radius
	mesh.bottom_radius = underground_shadow_radius
	mesh.height = 0.01
	mesh.radial_segments = 48

	_underground_shadow.mesh = mesh

	# 黒い半透明マテリアル
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED

	_underground_shadow.material_override = material

	# 敵の真上の地面に配置
	_underground_shadow.global_position = Vector3(
		global_position.x,
		underground_shadow_height,
		global_position.z
	)

	_underground_shadow.visible = false

	get_tree().current_scene.add_child(_underground_shadow)


# 攻撃予告マーカーを生成
func _create_attack_warning_marker() -> void:
	_attack_warning_marker = Label3D.new()
	_attack_warning_marker.name = "AttackWarningMarker"

	# 表示文字
	_attack_warning_marker.text = "▼"

	# 文字の大きさ
	_attack_warning_marker.font_size = 64
	_attack_warning_marker.pixel_size = 0.015

	# 色と縁取り
	_attack_warning_marker.modulate = Color.YELLOW
	_attack_warning_marker.outline_size = 10

	# カメラの方向を向く
	_attack_warning_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED

	# 他のオブジェクトに隠れない
	_attack_warning_marker.no_depth_test = true

	# 初期状態では非表示
	_attack_warning_marker.visible = false

	get_tree().current_scene.add_child(_attack_warning_marker)


# 攻撃予告マーカーを更新
func _update_attack_warning_marker() -> void:
	if not is_instance_valid(_attack_warning_marker):
		return

	# 突進準備中以外は非表示
	if _current_state != EnemyState.WIND_UP:
		_attack_warning_marker.visible = false
		return

	# プレイヤーが存在しない場合は非表示
	if not is_instance_valid(player):
		_attack_warning_marker.visible = false
		return

	_attack_warning_marker.visible = true

	# プレイヤーの頭上に表示
	_attack_warning_marker.global_position = (
		player.global_position + Vector3(0.0, 1.5, 0.0)
	)
