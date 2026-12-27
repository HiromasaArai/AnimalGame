extends RefCounted

var _body_material: StandardMaterial3D
var _original_color: Color

var _damage_flash_timer := 0.0
var _damage_flash_duration := 0.15


# 対象キャラクターのマテリアルを取得する
func setup(owner: Node3D) -> void:
	var mesh_instance := _find_mesh_instance(owner)

	if mesh_instance == null:
		print("Damage material not found: ", owner.name)
		return

	var original_material = mesh_instance.material_override

	if original_material is StandardMaterial3D:
		_body_material = original_material.duplicate()
		mesh_instance.material_override = _body_material
		_original_color = _body_material.albedo_color


# 子孫ノードからMeshInstance3Dを探す
func _find_mesh_instance(node: Node) -> MeshInstance3D:
	for child in node.get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D

		var result := _find_mesh_instance(child)

		if result != null:
			return result

	return null


# 毎フレーム呼び出す
func update(delta: float) -> void:
	if _damage_flash_timer > 0.0:
		_damage_flash_timer -= delta

		if _damage_flash_timer <= 0.0 and _body_material != null:
			_body_material.albedo_color = _original_color


# ダメージを受けたときに呼び出す
func play() -> void:
	if _body_material == null:
		return

	_body_material.albedo_color = Color.RED
	_damage_flash_timer = _damage_flash_duration
