class_name PlayerVisuals
extends Node
## Swaps character meshes while retaining the player's shared animated skeleton.

signal visual_changed

@export var default_visual_path: NodePath = ^"../UAL2_Standard"
@export var skeleton_path: NodePath = ^"../UAL2_Standard/Armature/Skeleton3D"

var _default_meshes: Array[MeshInstance3D] = []
var _default_visibility: Dictionary = {}
var _default_visual: Node3D
var _skeleton: Skeleton3D
var _active_character_model: Node
var _active_character_id: StringName = &""


func _ready() -> void:
	_default_visual = get_node_or_null(default_visual_path) as Node3D
	_skeleton = get_node_or_null(skeleton_path) as Skeleton3D
	if _default_visual == null or _skeleton == null:
		push_error("PlayerVisuals requires a default model and its Skeleton3D")
		return
	_collect_default_meshes(_default_visual)


func apply_character(character_id: StringName) -> void:
	if character_id == _active_character_id:
		return
	if _default_visual == null or _skeleton == null:
		return

	if is_instance_valid(_active_character_model):
		_active_character_model.free()
		_active_character_model = null

	var definition: CharacterDefinition = CharacterCatalog.get_by_id(character_id)
	_active_character_id = definition.id
	var use_default_model: bool = definition.model_scene == null
	_set_default_meshes_visible(use_default_model)

	if not use_default_model:
		_active_character_model = definition.model_scene.instantiate()
		_default_visual.add_child(_active_character_model)
		_bind_model_to_shared_skeleton(_active_character_model)

	visual_changed.emit()


func _collect_default_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		_default_meshes.append(mesh_instance)
		_default_visibility[mesh_instance] = mesh_instance.visible
	for child: Node in node.get_children():
		_collect_default_meshes(child)


func _set_default_meshes_visible(enabled: bool) -> void:
	for mesh_instance: MeshInstance3D in _default_meshes:
		if is_instance_valid(mesh_instance):
			mesh_instance.visible = bool(_default_visibility[mesh_instance]) and enabled


func _bind_model_to_shared_skeleton(root: Node) -> void:
	for node: Node in _walk_nodes(root):
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.skin != null:
				mesh_instance.skeleton = mesh_instance.get_path_to(_skeleton)


func _walk_nodes(root: Node) -> Array[Node]:
	var result: Array[Node] = [root]
	for child: Node in root.get_children():
		result.append_array(_walk_nodes(child))
	return result
