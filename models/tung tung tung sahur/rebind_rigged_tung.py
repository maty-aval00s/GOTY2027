"""Rebind rigged_tung.glb to the game's shared UAL2 skeleton.

Run from the project root with Blender 3.2+:
  blender --background --factory-startup --python "models/tung tung tung sahur/rebind_rigged_tung.py"
"""

import bpy
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "tung tung tung sahur"
SOURCE_GLB = MODEL_DIR / "rigged_tung.glb"
RIG_SOURCE_GLB = PROJECT_ROOT / "models" / "UAL2_Standard.glb"
TEMP_OUTPUT_GLB = MODEL_DIR / "rigged_tung_rebound_tmp.glb"


def clear_scene() -> None:
	bpy.ops.object.select_all(action="SELECT")
	bpy.ops.object.delete(use_global=False)


def import_shared_rig():
	bpy.ops.import_scene.gltf(filepath=str(RIG_SOURCE_GLB))
	armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
	if not armatures:
		raise RuntimeError("UAL2_Standard.glb contains no armature")
	armature = armatures[0]
	for obj in list(bpy.context.scene.objects):
		if obj != armature:
			bpy.data.objects.remove(obj, do_unlink=True)
	return armature


def import_mesh_and_detach() -> object:
	bpy.ops.import_scene.gltf(filepath=str(SOURCE_GLB))
	meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
	if not meshes:
		raise RuntimeError("rigged_tung.glb contains no mesh")
	mesh = max(meshes, key=lambda obj: len(obj.data.vertices))

	# Preserve the visible T-pose, texture, and existing vertex weights while
	# removing the old rig's modifier and parent.
	world_matrix = mesh.matrix_world.copy()
	mesh.parent = None
	mesh.matrix_parent_inverse.identity()
	mesh.matrix_world = world_matrix
	for modifier in list(mesh.modifiers):
		mesh.modifiers.remove(modifier)

	return mesh


def bind_to_shared_rig(mesh, armature) -> None:
	# Keep every animation bone in the armature, but let this character's hands
	# deform as a unit. Existing groups already use the game's bone names.
	for bone in armature.data.bones:
		if any(token in bone.name.lower() for token in (
			"index_", "middle_", "ring_", "pinky_", "thumb_", "ball_leaf",
		)):
			bone.use_deform = False

	group_names = {group.name for group in mesh.vertex_groups}
	weighted_bones = {
		armature.data.bones[group.name].name
		for group in mesh.vertex_groups
		if group.name in armature.data.bones
		}
	if not weighted_bones:
		raise RuntimeError("rigged_tung.glb has no vertex groups matching the shared skeleton")
	missing_groups = {
		group.name for group in mesh.vertex_groups
		if group.name not in armature.data.bones
	}
	if missing_groups:
		raise RuntimeError("Vertex groups do not match UAL2 bones: " + ", ".join(sorted(missing_groups)))

	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	bpy.context.view_layer.objects.active = mesh
	bpy.ops.object.vertex_group_limit_total(limit=4)
	bpy.ops.object.vertex_group_normalize_all(lock_active=False)

	# Rebind the existing weights to the exact runtime rest skeleton. Automatic
	# heat weighting fails on this character's intersecting/closed geometry.
	mesh.parent = armature
	mesh.matrix_parent_inverse = armature.matrix_world.inverted()
	modifier = mesh.modifiers.new(name="Armature", type="ARMATURE")
	modifier.object = armature

	if not any(mod.type == "ARMATURE" and mod.object == armature for mod in mesh.modifiers):
		raise RuntimeError("Failed to bind the mesh to the UAL2 armature")
	if not group_names:
		raise RuntimeError("The source mesh has no vertex groups")


def export_and_replace(mesh, armature) -> None:
	for obj in list(bpy.context.scene.objects):
		if obj != mesh and obj != armature:
			bpy.data.objects.remove(obj, do_unlink=True)
	bpy.ops.object.select_all(action="DESELECT")
	mesh.select_set(True)
	armature.select_set(True)
	bpy.ops.export_scene.gltf(
		filepath=str(TEMP_OUTPUT_GLB),
		export_format="GLB",
		use_selection=True,
		export_skins=True,
		export_animations=False,
		export_materials="EXPORT",
		export_image_format="AUTO",
	)
	TEMP_OUTPUT_GLB.replace(SOURCE_GLB)
	print("Rebound model:", SOURCE_GLB)
	print("Mesh vertices:", len(mesh.data.vertices), "weights:", len(mesh.vertex_groups))
	print("Shared skeleton bones:", len(armature.data.bones))


def main() -> None:
	if not SOURCE_GLB.exists():
		raise FileNotFoundError(SOURCE_GLB)
	clear_scene()
	armature = import_shared_rig()
	mesh = import_mesh_and_detach()
	bind_to_shared_rig(mesh, armature)
	export_and_replace(mesh, armature)


if __name__ == "__main__":
	main()
