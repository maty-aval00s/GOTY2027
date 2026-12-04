"""Build the Sahur character mesh against the game's existing humanoid rig.

Run with Blender 3.2+ from the project root:
  blender --background --factory-startup --python "models/tung tung tung sahur/rig_sahur.py"
"""

import bpy
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "tung tung tung sahur"
SOURCE_FBX = MODEL_DIR / "imported" / "tung tung tung sahur_lowpoly.fbx"
RIG_SOURCE_GLB = PROJECT_ROOT / "models" / "ucursitos2.glb"
OUTPUT_GLB = MODEL_DIR / "tung_tung_sahur_rigged.glb"
TARGET_HEIGHT = 1.7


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


def import_sahur_mesh(armature):
	bpy.ops.import_scene.fbx(filepath=str(SOURCE_FBX))
	meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
	if not meshes:
		raise RuntimeError("The Sahur FBX contains no mesh")
	mesh = max(meshes, key=lambda obj: len(obj.data.vertices))
	for obj in list(bpy.context.scene.objects):
		if obj != mesh and obj != armature:
			bpy.data.objects.remove(obj, do_unlink=True)
	return mesh


def bind_to_game_rig(mesh, armature) -> None:
	# Match the game's approximately 1.7 m standing height and place the feet
	# at the player root. The source FBX is centered around its origin.
	mesh.scale *= TARGET_HEIGHT / mesh.dimensions.z
	mesh.location.z = TARGET_HEIGHT * 0.5
	bpy.context.view_layer.objects.active = mesh
	mesh.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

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
	mesh = import_sahur_mesh(armature)
	bind_to_game_rig(mesh, armature)
	export_character(mesh, armature)


if __name__ == "__main__":
	main()
