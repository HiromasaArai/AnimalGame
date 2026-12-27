
extends CanvasLayer

var _panel: PanelContainer
var _is_open := false


func _ready() -> void:
	# ゲームが停止していてもUIを動作させる
	process_mode = Node.PROCESS_MODE_ALWAYS

	_create_ui()

	# 最初は非表示
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	# Escapeキーでポーズ切り替え
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		get_viewport().set_input_as_handled()


# ポーズ切り替え
func toggle_pause() -> void:
	if _is_open:
		resume_game()
	else:
		pause_game()


# ポーズ開始
func pause_game() -> void:
	_is_open = true
	visible = true

	get_tree().paused = true


# ゲーム再開
func resume_game() -> void:
	_is_open = false
	visible = false

	get_tree().paused = false


# リスタート
func restart_game() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


# UI生成
func _create_ui() -> void:
	# 画面全体
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# 中央配置
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	# メニュー本体
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(300, 200)
	center.add_child(_panel)

	# 縦方向の配置
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	_panel.add_child(vbox)

	# タイトル
	var title := Label.new()
	title.text = "PAUSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	# ゲーム再開ボタン
	var resume_button := Button.new()
	resume_button.text = "ゲームに戻る"
	resume_button.custom_minimum_size = Vector2(250, 45)
	resume_button.pressed.connect(resume_game)
	vbox.add_child(resume_button)

	# リスタートボタン
	var restart_button := Button.new()
	restart_button.text = "リスタート"
	restart_button.custom_minimum_size = Vector2(250, 45)
	restart_button.pressed.connect(restart_game)
	vbox.add_child(restart_button)
