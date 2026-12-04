"""Build the Sahur character mesh against the game's existing humanoid rig.

Run with Blender 3.2+ from the project root:
  blender --background --factory-startup --python "models/tung tung tung sahur/rig_sahur.py"
"""

import bpy
from pathlib import Path
from mathutils import Matrix, Vector


PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "tung tung tung sahur"
SOURCE_FBX = MODEL_DIR / "source" / "T-Pose - 2025-05-01T205533_598.fbx"
TEXTURE_FILE = MODEL_DIR / "textures" / "shaded.png"
RIG_SOURCE_GLB = PROJECT_ROOT / "models" / "UAL2_Standard.glb"
OUTPUT_GLB = MODEL_DIR / "rigged_tung.glb"
TARGET_HEIGHT = 1.7


ARM_CHAINS = (
	("mixamorig:LeftArm", "mixamorig:LeftForeArm", "mixamorig:LeftHand", Vector((1, 0, 0))),
	("mixamorig:RightArm", "mixamorig:RightForeArm", "mixamorig:RightHand", Vector((-1, 0, 0))),
)


def clear_scene() -> None:
	bpy.ops.object.select_all(action="SELECT")
	bpy.ops.object.delete(use_global=False)


def import_game_rig():
	bpy.ops.import_scene.gltf(filepath=str(RIG_SOURCE_GLB))
	armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
	if not armatures:
		raise RuntimeError("The game rig source GLB has no armature")
	armature = armatures[0]
	for obj in list(bpy.context.scene.objects):
		if obj != armature:
			bpy.data.objects.remove(obj, do_unlink=True)
	return armature


def import_sahur_mesh():
	bpy.ops.import_scene.fbx(filepath=str(SOURCE_FBX))
	meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
	if not meshes:
		raise RuntimeError("The Sahur FBX contains no mesh")
	mesh = max(meshes, key=lambda obj: len(obj.data.vertices))
	source_armature = next(
		(obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"),
		None,
	)
	if source_armature is None:
		raise RuntimeError("The Sahur FBX contains no source armature")
	if not TEXTURE_FILE.exists():
		raise FileNotFoundError(TEXTURE_FILE)
	texture = bpy.data.images.load(str(TEXTURE_FILE), check_existing=True)
	texture.pack()
	for material in mesh.data.materials:
		if material is None:
			continue
		material.use_nodes = True
		nodes = material.node_tree.nodes
		shader = next((node for node in nodes if node.type == "BSDF_PRINCIPLED"), None)
		if shader is None:
			continue
		texture_node = next((node for node in nodes if node.type == "TEX_IMAGE"), None)
		if texture_node is None:
			texture_node = nodes.new("ShaderNodeTexImage")
		texture_node.image = texture
		for link in list(shader.inputs["Base Color"].links):
			material.node_tree.links.remove(link)
		material.node_tree.links.new(texture_node.outputs["Color"], shader.inputs["Base Color"])
	return mesh, source_armature


def put_source_arms_in_t_pose(mesh, source_armature, target_armature) -> None:
	"""Bake the source FBX's lowered arms into a horizontal T-pose."""
	depsgraph = bpy.context.evaluated_depsgraph_get()
	bpy.context.view_layer.update()
	armature_rotation = source_armature.matrix_world.to_quaternion()
	armature_rotation_inverse = armature_rotation.inverted()

	for chain in ARM_CHAINS:
		for bone_name in chain[:3]:
			pose_bone = source_armature.pose.bones.get(bone_name)
			if pose_bone is None:
				continue

			bpy.context.view_layer.update()
			head_world = source_armature.matrix_world @ pose_bone.head
			tail_world = source_armature.matrix_world @ pose_bone.tail
			current_direction = (tail_world - head_world).normalized()
			delta_world = current_direction.rotation_difference(chain[3])
			delta_armature = (
				armature_rotation_inverse
				@ delta_world
				@ armature_rotation
			)
			pose_matrix = pose_bone.matrix.copy()
			pivot = Matrix.Translation(pose_bone.head)
			rotation = delta_armature.to_matrix().to_4x4()
			pose_bone.matrix = pivot @ rotation @ pivot.inverted() @ pose_matrix

	# Bake the source skinning into the mesh before replacing its differently
	# named Mixamo armature with the game's shared skeleton.
	bpy.context.view_layer.update()
	evaluated_mesh = mesh.evaluated_get(depsgraph)
	baked_data = bpy.data.meshes.new_from_object(
		evaluated_mesh,
		preserve_all_data_layers=True,
		depsgraph=depsgraph,
	)
	old_data = mesh.data
	mesh.data = baked_data
	for modifier in list(mesh.modifiers):
		mesh.modifiers.remove(modifier)
	for group in list(mesh.vertex_groups):
		mesh.vertex_groups.remove(group)
	if old_data.users == 0:
		bpy.data.meshes.remove(old_data)

	# FBX import can leave a 100x parent-inverse scale on the mesh. Preserve its
	# world transform while detaching it from the source armature.
	mesh_world = mesh.matrix_world.copy()
	mesh.parent = None
	mesh.matrix_parent_inverse.identity()
	mesh.matrix_world = mesh_world

	for obj in list(bpy.context.scene.objects):
		if obj != mesh and obj != target_armature:
			bpy.data.objects.remove(obj, do_unlink=True)


def bind_to_game_rig(mesh, armature) -> None:
	# Match the game's approximately 1.7 m standing height and place the feet
	# at the player root.
	mesh.scale *= TARGET_HEIGHT / mesh.dimensions.z
	# The FBX mesh is ground-based, so keep its feet on the shared rig's origin.
	mesh.location = (0.0, 0.0, 0.0)
	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	bpy.context.view_layer.objects.active = mesh
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

	# The imported FBX includes its own Mixamo groups and armature modifier.
	# The source deformation was baked above, so start with clean game-rig weights.
	for modifier in list(mesh.modifiers):
		mesh.modifiers.remove(modifier)
	for group in list(mesh.vertex_groups):
		mesh.vertex_groups.remove(group)

	# Hand and finger bones remain in the skeleton so existing animation tracks
	# resolve, but are excluded from automatic weighting for this low-poly mesh.
	for bone in armature.data.bones:
		if any(token in bone.name.lower() for token in ("index_", "middle_", "ring_", "pinky_", "thumb_", "ball_leaf")):
			bone.use_deform = False

	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	armature.select_set(True)
	bpy.context.view_layer.objects.active = armature
	bpy.ops.object.parent_set(type="ARMATURE_AUTO")
	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	bpy.context.view_layer.objects.active = mesh
	bpy.ops.object.vertex_group_limit_total(limit=4)
	bpy.ops.object.vertex_group_normalize_all(lock_active=False)

	if not any(mod.type == "ARMATURE" for mod in mesh.modifiers):
		raise RuntimeError("Blender failed to create an armature modifier")
	if not mesh.vertex_groups:
		raise RuntimeError("Blender failed to create skin weights")


def export_character(mesh, armature) -> None:
	for obj in list(bpy.context.scene.objects):
		if obj != mesh and obj != armature:
			bpy.data.objects.remove(obj, do_unlink=True)
	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	armature.select_set(True)
	bpy.ops.export_scene.gltf(
		filepath=str(OUTPUT_GLB),
		export_format="GLB",
		use_selection=True,
		export_skins=True,
		export_animations=False,
		export_materials="EXPORT",
		export_image_format="AUTO",
	)
	print("Created rigged Sahur character:", OUTPUT_GLB)
	print("Mesh vertices:", len(mesh.data.vertices), "weight groups:", len(mesh.vertex_groups))


def main() -> None:
	if not SOURCE_FBX.exists():
		raise FileNotFoundError(SOURCE_FBX)
	clear_scene()
	armature = import_game_rig()
	mesh, source_armature = import_sahur_mesh()
	put_source_arms_in_t_pose(mesh, source_armature, armature)
	bind_to_game_rig(mesh, armature)
	export_character(mesh, armature)


if __name__ == "__main__":
	main()
