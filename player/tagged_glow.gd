class_name TaggedGlow
extends Node
## Adds an emissive red silhouette pass to the player's visible model.

@export var target_path: NodePath = ^"../UAL2_Standard"

var _outline_material: ShaderMaterial
var _mesh_states: Array[Dictionary] = []
var _is_active: bool = false


func _ready() -> void:
	_outline_material = _make_outline_material()
	var target := get_node_or_null(target_path)
	if target == null:
		push_warning("TaggedGlow could not find its target model: %s" % target_path)
		return

	_collect_mesh_states(target)
	set_active(false)


func set_active(enabled: bool) -> void:
	if _is_active == enabled:
		return
	_is_active = enabled

	for state: Dictionary in _mesh_states:
		var mesh_instance: MeshInstance3D = state["mesh"]
		if not is_instance_valid(mesh_instance):
			continue
		var original_overrides: Array = state["original_overrides"]
		var glow_overrides: Array = state["glow_overrides"]
		for surface_index: int in range(original_overrides.size()):
			var material: Material = glow_overrides[surface_index] if enabled else original_overrides[surface_index]
			mesh_instance.set_surface_override_material(surface_index, material)


func refresh_targets() -> void:
	if _is_active:
		set_active(false)
	_mesh_states.clear()
	var target := get_node_or_null(target_path)
	if target != null:
		_collect_mesh_states(target)


func _collect_mesh_states(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			var originals: Array[Material] = []
			var glow_materials: Array[Material] = []
			for surface_index: int in range(mesh_instance.mesh.get_surface_count()):
				var original_override := mesh_instance.get_surface_override_material(surface_index)
				originals.append(original_override)

				var source_material: Material = original_override
				if source_material == null:
					source_material = mesh_instance.mesh.surface_get_material(surface_index)

				var glow_material: Material
				if source_material != null:
					glow_material = source_material.duplicate(true) as Material
					glow_material.next_pass = _outline_material
					glow_materials.append(glow_material)
				else:
					glow_materials.append(null)

			_mesh_states.append({
				"mesh": mesh_instance,
				"original_overrides": originals,
				"glow_overrides": glow_materials,
			})

	for child: Node in node.get_children():
		_collect_mesh_states(child)


func _make_outline_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
	shader_type spatial;
	render_mode unshaded, cull_front;

	uniform vec4 outline_color : source_color = vec4(1.0, 0.015, 0.025, 1.0);
	uniform float outline_width = 0.035;
	uniform float emission_strength = 2.5;

	void vertex() {
		VERTEX += NORMAL * outline_width;
	}

	void fragment() {
		ALBEDO = outline_color.rgb;
		EMISSION = outline_color.rgb * emission_strength;
	}
	"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material
