
extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PauseMenuScript = preload("res://scripts/pause_menu.gd")
const CreatureVisualScript = preload("res://scripts/creature_visual.gd")
const CreatureVisualRedDarkScript = preload("res://scripts/creature_visual_red_dark.gd")
const CreatureVisualBlueLightScript = preload(
    "res://scripts/creature_visual_blue_light.gd"
)
const Stage01Script = preload("res://scripts/stage_01.gd")
const Stage02Script = preload("res://scripts/stage_02.gd")

# カメラ視点の最大段階
const CAMERA_VIEW_MAX_LEVEL := 2

var player: CharacterBody3D
var camera: Camera3D
var status_label: Label
var health_label: Label
var health_bar: ProgressBar

# 肉エネルギースロット
var meat_slot_panels: Array[Panel] = []

var enemies: Array[Node3D] = []
var meat_count := 0
var restart_button: Button
var pause_menu: CanvasLayer

# カメラの初期位置
# X：左右中央
# Y：高さ
# Z：プレイヤーの初期位置より後方
# Vector3(0, 100, 9)
# Vector3(0, 10, 9)
# カメラの追従位置
var camera_offset := Vector3(0, 3, 3)

# カメラ視点の段階（0～2）
var camera_view_level := 0

# エリア管理
var area_container: Node3D
var current_stage: Stage
var current_area_id := 1

var is_transitioning := false

# エリアの開始位置
const AREA_SPAWN_POSITION := Vector3(-30, 0.9, 0)

# ゲートの配置位置
const GATE_POSITION := Vector3(30, 1.5, 0)


func _ready() -> void:
	# エリアを格納するノード
	area_container = Node3D.new()
	area_container.name = "AreaContainer"
	add_child(area_container)

	_make_world()
	_make_player()
	_load_area(1)
	_make_ui()

	# ポーズ画面を生成
	pause_menu = PauseMenuScript.new()
	add_child(pause_menu)


## 毎フレーム実行される処理
func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var target := player.global_position + camera_offset
		
		camera.global_position = camera.global_position.lerp(
			target + camera_offset,
			0.08
		)

		camera.look_at(target, Vector3.UP)

	_update_ui()



## ゲームのワールド環境を生成する。
func _make_world() -> void:
	# 環境設定
	var world_env := WorldEnvironment.new()
	var env := Environment.new()

	# 背景色
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.16, 0.19)

	# 環境光
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.68, 0.72)
	env.ambient_light_energy = 0.8

	# 距離フォグ
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.16, 0.19)
	env.fog_light_energy = 0.8
	env.fog_density = 0.008
	env.fog_sky_affect = 0.5

	world_env.environment = env
	add_child(world_env)

	# 太陽光
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.4
	add_child(sun)

	# カメラ
	camera = Camera3D.new()
	camera.position = camera_offset
	camera.current = false
	camera.fov = 55
	add_child(camera)


func _make_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 0.9, 0)

	add_child(player)

	_add_creature_visual(
		player,
		Color(0.2, 0.65, 0.85),
		Vector3(0.9, 0.9, 1.2)
	)

	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()

	# プレイヤーの当たり判定
	capsule.radius = 0.5
	capsule.height = 1.4

	collider.shape = capsule
	player.add_child(collider)

	player.died.connect(_on_player_died)


## 指定したエリアを読み込む。
## [param area_id] 読み込むエリア番号
func _load_area(area_id: int) -> void:
	print("エリア切り替え：", current_area_id, " → ", area_id)

	current_area_id = area_id
	enemies.clear()

	# 現在のエリアを削除
	for child in area_container.get_children():
		child.queue_free()

	# エリアに応じたステージを選択
	var stage_script: Script

	if area_id == 1:
		stage_script = Stage01Script
	else:
		stage_script = Stage02Script

	# ステージを生成
	current_stage = stage_script.new()
	current_stage.name = "Stage"

	# 敵配置の通知を受け取る
	current_stage.enemy_spawn_requested.connect(_on_enemy_spawn_requested)

	# ゲート進入の通知を受け取る
	current_stage.gate_body_entered.connect(_on_gate_body_entered)

	area_container.add_child(current_stage)

	# プレイヤーの開始位置
	if area_id == 1:
		player.position = Vector3(-35, 0.9, 0)
	else:
		player.position = AREA_SPAWN_POSITION

	# 移動速度をリセット
	player.velocity = Vector3.ZERO


## ステージからの敵配置要求を処理する。
## [param color] 敵の色
## [param density] 敵の濃淡
## [param origin] 在来種・外来種
## [param spawn_position] 敵の配置位置
## [param spawn_rotation_y] 敵の向いている方向
## [param debug_id] デバッグ用識別番号
func _on_enemy_spawn_requested(
	color: int,
	density: int,
	origin: int,
	spawn_position: Vector3,
	spawn_rotation_y: float,
	debug_id: String
) -> void:

	create_enemy(
		color,
		density,
		origin,
		spawn_position,
		spawn_rotation_y,
		debug_id
	)


## ゲートに入ったときの処理。
## [param body] ゲートに入った物体
func _on_gate_body_entered(body: Node3D) -> void:
	if body != player:
		return

	# 切り替え中なら処理しない
	if is_transitioning:
		return

	is_transitioning = true

	if current_area_id == 1:
		_load_area(2)
	else:
		_load_area(1)

	# 1秒間、次の切り替えを禁止
	await get_tree().create_timer(1.0).timeout

	is_transitioning = false


## 分類に応じた敵を生成する。
## [param color] 色（赤、青、黄、紫、灰）
## [param density] 濃淡
## [param origin] 在来種/外来種（白）
## [param spawn_position] 生成する敵のポジション
## [param spawn_rotation_y] 敵の向いている方向
## [param debug_id] デバッグ用識別番号
func create_enemy(
	color: int,
	density: int,
	origin: int,
	spawn_position: Vector3,
	spawn_rotation_y: float,
	debug_id: String = ""
) -> CharacterBody3D:

	var enemy := CharacterBody3D.new()
	enemy.name = "ClassifiedEnemy"
	enemy.set_script(EnemyScript)

	# デバッグ用識別番号
	enemy.set_debug_id(debug_id)

	# 分類情報を設定
	enemy.enemy_color = color
	enemy.enemy_density = density
	enemy.enemy_origin = origin

	# プレイヤーを設定
	enemy.player = player

	# 配置位置
	enemy.position = spawn_position
	
	# 向き
	enemy.rotation_degrees.y = spawn_rotation_y

	area_container.add_child(enemy)

	# 色を決定
	var body_color := _get_enemy_color(color, density, origin)

	# 使用する見た目クラス
	var visual_script: Script = CreatureVisualScript

	if (
		color == EnemyScript.EnemyColor.RED
		and density == EnemyScript.EnemyDensity.DARK
	):
		# 濃赤翼類
		visual_script = CreatureVisualRedDarkScript
	elif (
		color == EnemyScript.EnemyColor.BLUE
		and density == EnemyScript.EnemyDensity.LIGHT
	):
		# 淡青爬類
		visual_script = CreatureVisualBlueLightScript

	# 見た目を生成
	_add_creature_visual(
		enemy,
		body_color,
		Vector3(0.8, 0.75, 0.8),
		body_color,
		visual_script
	)

	# 当たり判定
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()

	capsule.radius = 0.38
	capsule.height = 1.1

	collider.shape = capsule
	enemy.add_child(collider)

	# 撃破イベント
	enemy.defeated.connect(_on_enemy_defeated)

	enemies.append(enemy)

	return enemy


# 分類に応じた色を取得
func _get_enemy_color(
	color: int,
	density: int,
	origin: int
) -> Color:

	# 外来種は白色
	if origin == EnemyScript.EnemyOrigin.FOREIGN:
		return Color(0.9, 0.9, 0.9)

	# 基本色
	var base_color: Color

	match color:
		EnemyScript.EnemyColor.RED:
			base_color = Color(0.85, 0.15, 0.15)

		EnemyScript.EnemyColor.BLUE:
			base_color = Color(0.15, 0.3, 0.85)

		EnemyScript.EnemyColor.YELLOW:
			base_color = Color(0.9, 0.75, 0.1)

		EnemyScript.EnemyColor.PURPLE:
			base_color = Color(0.55, 0.2, 0.75)

		EnemyScript.EnemyColor.GRAY:
			base_color = Color(0.5, 0.5, 0.5)

		_:
			base_color = Color.WHITE

	# 濃淡
	if density == EnemyScript.EnemyDensity.DARK:
		return base_color.darkened(0.3)

	return base_color.lightened(0.3)


func _add_creature_visual(
	parent: Node3D,
	color: Color,
	size: Vector3,
	meat_color: Color = Color(0.75, 0.30, 0.16),
	visual_script: Script = CreatureVisualScript
) -> void:

	# 見た目の動作用ノード
	var visual_pivot := Node3D.new()
	visual_pivot.name = "VisualPivot"
	parent.add_child(visual_pivot)

	# 生物モデルを生成
	var creature_visual = visual_script.new()
	creature_visual.name = "CreatureVisual"

	# 頭の色を設定
	creature_visual.head_color = color

	# 肉の板の色を設定
	creature_visual.meat_color = meat_color

	# キャラクターの大きさを設定
	var scale_value := size.x
	creature_visual.scale = Vector3.ONE * scale_value

	visual_pivot.add_child(creature_visual)


func _make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	status_label = Label.new()
	status_label.position = Vector2(20, 75)
	status_label.add_theme_font_size_override("font_size", 20)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(status_label)

	# 体力数値
	health_label = Label.new()
	health_label.position = Vector2(20, 18)
	health_label.text = "HP 5 / 5"
	health_label.add_theme_font_size_override("font_size", 18)
	health_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(health_label)

	# 体力ゲージ
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(20, 45)
	health_bar.size = Vector2(220, 16)

	health_bar.min_value = 0
	health_bar.max_value = player.MAX_HEALTH
	health_bar.value = player.health
	health_bar.show_percentage = false

	# ゲージの背景色
	var bar_background := StyleBoxFlat.new()
	bar_background.bg_color = Color(0.12, 0.12, 0.12)
	bar_background.set_corner_radius_all(2)

	# ゲージの色
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.1, 0.65, 0.2)
	bar_fill.set_corner_radius_all(2)

	health_bar.add_theme_stylebox_override(
		"background",
		bar_background
	)

	health_bar.add_theme_stylebox_override(
		"fill",
		bar_fill
	)

	layer.add_child(health_bar)

	# 肉エネルギースロット
	for i in range(PlayerScript.MEAT_SLOT_MAX):
		var slot := Panel.new()

		slot.position = Vector2(
			20 + i * 30,
			105
		)

		slot.size = Vector2(26, 26)

		# スロットの背景と枠線
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color.WHITE
		slot_style.border_color = Color(0.25, 0.25, 0.25)
		slot_style.set_border_width_all(1)

		slot.add_theme_stylebox_override(
			"panel",
			slot_style
		)

		layer.add_child(slot)
		meat_slot_panels.append(slot)

	var help := Label.new()
	help.text = "WASD: 移動   SPACE: 攻撃・捕食   ESC: ポーズ"
	help.position = Vector2(20, 145)
	help.add_theme_color_override(
		"font_color",
		Color(0.9, 0.9, 0.9)
	)
	layer.add_child(help)

	# ゲームオーバー画面の配置領域
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	# 再スタートボタン
	restart_button = Button.new()
	restart_button.text = "もう一度遊ぶ"
	restart_button.custom_minimum_size = Vector2(240, 60)
	restart_button.add_theme_font_size_override("font_size", 24)
	restart_button.visible = false

	center.add_child(restart_button)

	# ボタンが押されたときの処理
	restart_button.pressed.connect(_restart_game)


func _restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _update_ui() -> void:
	if not is_instance_valid(player):
		return

	# 体力数値
	if is_instance_valid(health_label):
		health_label.text = "HP %d / %d" % [
			player.health,
			player.MAX_HEALTH
		]

	# 体力ゲージ
	if is_instance_valid(health_bar):
		health_bar.max_value = player.MAX_HEALTH
		health_bar.value = player.health

	# その他のステータス
	if is_instance_valid(status_label):
		status_label.text = "捕食数: %d   肉エネルギー: %d / %d" % [
			meat_count,
			player.meat_energy,
			player.MEAT_SLOT_MAX
		]

	# 肉エネルギースロットの表示更新
	for i in range(meat_slot_panels.size()):
		var slot := meat_slot_panels[i]

		# 空きスロットは白
		var slot_color := Color.WHITE

		# 肉エネルギーが登録されている場合
		if i < player.meat_slots.size():
			var meat_data: Dictionary = player.meat_slots[i]

			slot_color = _get_meat_energy_color(
				int(meat_data["color"]),
				int(meat_data["density"])
			)

		slot.modulate = slot_color


func _on_enemy_defeated(enemy: Node3D) -> void:
	meat_count += 1

	if is_instance_valid(player):
		# 在来種から肉エネルギーを取得
		if (
			is_instance_valid(enemy)
			and int(enemy.get("enemy_origin"))
				== EnemyScript.EnemyOrigin.NATIVE
		):
			var added: bool = player.add_meat_energy(
				int(enemy.get("enemy_color")),
				int(enemy.get("enemy_density"))
			)

			# 登録できた場合のみ成長
			if added:
				player.grow_from_meat()

		# 最大体力の25％を回復（端数切り上げ）
		var heal_amount := ceili(player.MAX_HEALTH * 0.25)

		player.health = mini(
			player.health + heal_amount,
			player.MAX_HEALTH
		)

	if is_instance_valid(enemy):
		enemies.erase(enemy)
		enemy.queue_free()


func _on_player_died() -> void:
	status_label.text = "力尽きた。"

	# ゲームオーバー時はポーズメニューを開かない
	restart_button.visible = true


## カメラ視点のキー入力を処理する。
func _unhandled_key_input(event: InputEvent) -> void:
	# キーが押されたときだけ処理する
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	# Qキー：カメラを遠ざける
	if event.keycode == KEY_Q:
		if camera_view_level < CAMERA_VIEW_MAX_LEVEL:
			camera_view_level += 1

	# Eキー：カメラを近づける
	elif event.keycode == KEY_E:
		if camera_view_level > 0:
			camera_view_level -= 1

	# カメラ位置を更新
	camera_offset = Vector3(
		0,
		3 + camera_view_level * 3,
		3 + camera_view_level * 3
	)


# 肉エネルギーの色を取得
func _get_meat_energy_color(
	color: int,
	density: int
) -> Color:

	var base_color: Color

	match color:
		EnemyScript.EnemyColor.RED:
			base_color = Color(0.85, 0.15, 0.15)

		EnemyScript.EnemyColor.BLUE:
			base_color = Color(0.15, 0.3, 0.85)

		EnemyScript.EnemyColor.YELLOW:
			base_color = Color(0.9, 0.75, 0.1)

		EnemyScript.EnemyColor.PURPLE:
			base_color = Color(0.55, 0.2, 0.75)

		EnemyScript.EnemyColor.GRAY:
			base_color = Color(0.5, 0.5, 0.5)

		_:
			base_color = Color.WHITE

	# 濃淡
	if density == EnemyScript.EnemyDensity.DARK:
		return base_color.darkened(0.3)

	return base_color.lightened(0.3)
